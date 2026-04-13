import SwiftUI

struct ModelLibraryView: View {
    @EnvironmentObject var modelManager: ModelManager
    
    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let active = modelManager.activeModel {
                        ActiveModelCard(model: active)
                    } else {
                        Text("No model loaded. Download and load a model below.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .listRowBackground(Color(.systemGroupedBackground))
                    }
                } header: {
                    Text("Active Model")
                }
                
                Section {
                    ForEach(LLMModel.catalog) { model in
                        ModelRow(model: model)
                    }
                } header: {
                    Text("Available Models")
                } footer: {
                    Text("Models marked ★ are recommended. Smaller models work on all devices. Larger models need more RAM.")
                        .font(.caption)
                }
            }
            .navigationTitle("Models")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Active Model Card
struct ActiveModelCard: View {
    let model: LLMModel
    @EnvironmentObject var modelManager: ModelManager
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(model.name)
                        .font(.headline)
                }
                Text("\(model.contextLength / 1024)K context · \(model.fileSizeString) · Metal GPU")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Unload", role: .destructive) {
                modelManager.unloadModel()
            }
            .font(.caption)
            .buttonStyle(.borderedProminent)
            .tint(.red.opacity(0.8))
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Model Row
struct ModelRow: View {
    let model: LLMModel
    @EnvironmentObject var modelManager: ModelManager
    
    var downloadState: ModelDownloadState {
        modelManager.downloadStates[model.id] ?? .notDownloaded
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(model.name)
                            .font(.headline)
                        if model.recommended {
                            Text("★ Best")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.2))
                                .foregroundStyle(.orange)
                                .clipShape(Capsule())
                        }
                        if !model.isCompatible {
                            Text("Needs more RAM")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.red.opacity(0.15))
                                .foregroundStyle(.red)
                                .clipShape(Capsule())
                        }
                    }
                    Text(model.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(model.fileSizeString)
                        .font(.caption.weight(.medium))
//                    Text(model.ramString)
//                        .font(.caption2)
//                        .foregroundStyle(.secondary)
                }
            }
            
            // Tags
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(model.tags, id: \.self) { tag in
                        Text(tag)
                            .font(.caption2.weight(.medium))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.systemGray5))
                            .clipShape(Capsule())
                    }
                }
            }
            
            // Action buttons
            ModelActionButton(model: model, state: downloadState)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Model Action Button
struct ModelActionButton: View {
    let model: LLMModel
    let state: ModelDownloadState
    @EnvironmentObject var modelManager: ModelManager
    
    var canLoadNow: Bool {
        modelManager.memoryMonitor.canLoad(model)
    }
    
    var isSupportedFormat: Bool {
        modelManager.supportsLoading(model)
    }
    
    var body: some View {
        switch state {
        case .notDownloaded:
            Button(action: { modelManager.downloadModel(model) }) {
                Label("Download", systemImage: "arrow.down.circle")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(!model.isCompatible)
            
        case .downloading(let progress):
            VStack(spacing: 6) {
                ProgressView(value: progress)
                    .tint(.blue)
                HStack {
                    Text("Downloading... \(Int(progress * 100))%")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel", role: .destructive) {
                        modelManager.cancelDownload(model)
                    }
                    .font(.caption)
                }
            }
            
        case .downloaded:
            HStack(spacing: 10) {
                Button(action: {
                    Task { await modelManager.loadModel(model) }
                }) {
                    Label("Load Model", systemImage: "play.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canLoadNow || !isSupportedFormat)
                
                Button(role: .destructive, action: {
                    modelManager.deleteModel(model)
                }) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }
            if !canLoadNow {
                Text("Not enough free memory right now. Close other apps or use a smaller model.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if !isSupportedFormat {
                Text("This file format is not supported yet. The app can currently load GGUF models only.")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            
        case .loading:
            HStack {
                ProgressView()
                    .scaleEffect(0.8)
                Text("Loading into memory...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            
        case .loaded:
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Text("Model Active")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.green)
                Spacer()
                Button("Unload") {
                    modelManager.unloadModel()
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
            }
            
        case .error(let msg):
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.red)
                    Text("Error: \(msg)")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Button(action: { modelManager.downloadModel(model) }) {
                    Label("Retry", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

// MARK: - Model Picker Sheet (used from Chat tab)
struct ModelPickerSheet: View {
    @EnvironmentObject var modelManager: ModelManager
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List(LLMModel.catalog) { model in
                ModelRow(model: model)
                    .environmentObject(modelManager)
            }
            .navigationTitle("Choose a Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
