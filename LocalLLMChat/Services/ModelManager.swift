import Foundation
import Combine
import SwiftUI

@MainActor
class ModelManager: ObservableObject {
    @Published var downloadStates: [String: ModelDownloadState] = [:]
    @Published var activeModel: LLMModel? = nil
    @Published var isModelLoaded: Bool = false
    @Published var errorMessage: String? = nil

    let memoryMonitor = MemoryMonitor()
    private var llamaContext: LlamaContext? = nil
    private let downloader = BackgroundDownloadManager.shared

    init() {
        for model in LLMModel.catalog {
            downloadStates[model.id] = isModelDownloaded(model) ? .downloaded : .notDownloaded
        }
        downloader.onProgress = { [weak self] modelId, progress in
            Task { @MainActor [weak self] in
                self?.downloadStates[modelId] = .downloading(progress: progress)
            }
        }
        downloader.onComplete = { [weak self] modelId, _ in
            Task { @MainActor [weak self] in
                self?.downloadStates[modelId] = .downloaded
                HapticsManager.shared.success()
            }
        }
        downloader.onError = { [weak self] modelId, error in
            Task { @MainActor [weak self] in
                self?.downloadStates[modelId] = .error(error.localizedDescription)
                HapticsManager.shared.error()
            }
        }
        memoryMonitor.startMonitoring()
    }

    // MARK: - File paths

    var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    func modelFileURL(_ model: LLMModel) -> URL {
        documentsDirectory.appendingPathComponent(model.filename)
    }
    
    func supportsLoading(_ model: LLMModel) -> Bool {
        model.filename.lowercased().hasSuffix(".gguf")
    }

    func isModelDownloaded(_ model: LLMModel) -> Bool {
        FileManager.default.fileExists(atPath: modelFileURL(model).path)
    }

    func downloadedModelSize(_ model: LLMModel) -> Int64 {
        let url = modelFileURL(model)
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int64 else { return 0 }
        return size
    }

    // MARK: - Download

    func downloadModel(_ model: LLMModel) {
        if case .downloading(_) = downloadStates[model.id] ?? .notDownloaded { return }
        downloadStates[model.id] = .downloading(progress: 0)
        downloader.startDownload(model: model)
    }

    func cancelDownload(_ model: LLMModel) {
        downloader.cancelDownload(modelId: model.id)
        downloadStates[model.id] = .notDownloaded
    }

    func deleteModel(_ model: LLMModel) {
        if activeModel?.id == model.id { unloadModel() }
        try? FileManager.default.removeItem(at: modelFileURL(model))
        downloadStates[model.id] = .notDownloaded
    }

    // MARK: - Load / Unload

    func loadModel(_ model: LLMModel) async {
        guard isModelDownloaded(model) else { return }
        guard supportsLoading(model) else {
            let message = "\(model.name) uses \(modelFileURL(model).pathExtension.uppercased()) format. This app currently loads GGUF models only."
            downloadStates[model.id] = .error(message)
            errorMessage = message
            HapticsManager.shared.warning()
            return
        }
        guard isValidModelFile(model) else {
            downloadStates[model.id] = .error("Downloaded file is invalid. Please delete it and download again.")
            errorMessage = "Invalid GGUF model file."
            HapticsManager.shared.error()
            return
        }
        guard memoryMonitor.canLoad(model) else {
            let message = "Not enough free memory to load \(model.name). Try a smaller model or close background apps."
            downloadStates[model.id] = .error(message)
            errorMessage = message
            HapticsManager.shared.warning()
            return
        }
        unloadModel()
        downloadStates[model.id] = .loading
        isModelLoaded = false
        errorMessage = nil
        let fileURL = modelFileURL(model)
        do {
            llamaContext = try await LlamaContext.createContext(path: fileURL.path)
            activeModel = model
            isModelLoaded = true
            downloadStates[model.id] = .loaded
            HapticsManager.shared.success()
        } catch {
            downloadStates[model.id] = .error(error.localizedDescription)
            errorMessage = error.localizedDescription
            print(error.localizedDescription)
            HapticsManager.shared.error()
        }
    }

    func unloadModel() {
        if let current = activeModel, downloadStates[current.id] == .loaded {
            downloadStates[current.id] = .downloaded
        }
        llamaContext = nil
        activeModel = nil
        isModelLoaded = false
        memoryMonitor.refresh()
    }

    // MARK: - Inference

    func generate(
        prompt: String,
        systemPrompt: String = "You are a helpful, harmless, and honest AI assistant running fully on-device. Be concise and helpful.",
        onToken: @escaping (String) -> Void
    ) async throws {
        guard let context = llamaContext else { throw LLMError.modelNotLoaded }
        let fullPrompt = buildChatPrompt(user: prompt, system: systemPrompt)
        try await context.completion(prompt: fullPrompt, onToken: onToken)
    }

    private func buildChatPrompt(user: String, system: String) -> String {
        guard let model = activeModel else {
            return "<|system|>\n\(system)<|end|>\n<|user|>\n\(user)<|end|>\n<|assistant|>\n"
        }
        let effectiveSystem = effectiveSystemPrompt(for: model, base: system)
        switch model.id {
        case let id where id.contains("llama3"):
            return "<|begin_of_text|><|start_header_id|>system<|end_header_id|>\n\(effectiveSystem)<|eot_id|><|start_header_id|>user<|end_header_id|>\n\(user)<|eot_id|><|start_header_id|>assistant<|end_header_id|>\n"
        case let id where id.contains("qwen"):
            return "<|im_start|>system\n\(effectiveSystem)<|im_end|>\n<|im_start|>user\n\(user)<|im_end|>\n<|im_start|>assistant\n"
        case let id where id.contains("gemma"):
            return "<start_of_turn>system\n\(effectiveSystem)<end_of_turn>\n<start_of_turn>user\n\(user)<end_of_turn>\n<start_of_turn>model\n"
        default:
            return "<|system|>\n\(effectiveSystem)<|end|>\n<|user|>\n\(user)<|end|>\n<|assistant|>\n"
        }
    }

    private func effectiveSystemPrompt(for model: LLMModel, base: String) -> String {
        guard model.id.contains("qwen") else { return base }
        return """
        \(base)
        Answer directly and concisely.
        Do not output thinking, reasoning traces, or <think> tags.
        """
    }

    private func isValidModelFile(_ model: LLMModel) -> Bool {
        let url = modelFileURL(model)
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        guard let data = try? handle.read(upToCount: 4) else { return false }
        return data == Data("GGUF".utf8)
    }
}

enum LLMError: LocalizedError {
    case modelNotLoaded
    case inferenceError(String)
    var errorDescription: String? {
        switch self {
        case .modelNotLoaded: return "No model is loaded. Please select and load a model first."
        case .inferenceError(let msg): return "Inference error: \(msg)"
        }
    }
}
