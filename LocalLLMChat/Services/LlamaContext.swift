import Foundation

// MARK: - LlamaContext
// This is the Swift wrapper around llama.cpp
// It communicates with the LlamaBridge Objective-C++ wrapper

actor LlamaContext {
    private var context: OpaquePointer?
    private var model: OpaquePointer?
    private let maxTokens: Int32 = 2048
    
    static func createContext(path: String) async throws -> LlamaContext {
        let ctx = LlamaContext()
        try await ctx.load(path: path)
        return ctx
    }
    
    private func load(path: String) throws {
        // This calls into our Obj-C++ bridge
        let result = LlamaBridge.loadModel(path)
        if !result {
            throw LLMError.inferenceError("Failed to load model from \(path)")
        }
    }
    
    func completion(prompt: String, onToken: @escaping (String) -> Void) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            LlamaBridge.runInference(prompt, maxTokens: maxTokens) { token, isDone, error in
                if let error = error {
                    continuation.resume(throwing: LLMError.inferenceError(error))
                    return
                }
                if let token = token {
                    onToken(token)
                }
                if isDone {
                    continuation.resume()
                }
            }
        }
    }
    
    deinit {
        LlamaBridge.unloadModel()
    }
}
