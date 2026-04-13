import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var modelManager: ModelManager
    @AppStorage("systemPrompt") var systemPrompt: String = "You are a helpful, harmless, and honest AI assistant running locally on device. Be concise and helpful."
    @AppStorage("temperature") var temperature: Double = 0.7
    @AppStorage("maxTokens") var maxTokens: Double = 512
    @AppStorage("contextLength") var contextLength: Double = 4096
    @State private var showResetAlert = false
    @State private var showAbout = false
    
    var body: some View {
        NavigationStack {
            List {
                // MARK: Active Model
                Section("Active Model") {
                    if let model = modelManager.activeModel {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(model.name)
                                    .font(.headline)
                                Text("Context: \(Int(contextLength)) tokens · Metal GPU")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                        
                        // RAM usage
                        HStack {
                            Text("Est. RAM Usage")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(model.ramString)
                                .font(.subheadline.weight(.medium))
                        }
                    } else {
                        Label("No model loaded", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                    }
                }
                
                // MARK: Generation Settings
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Temperature")
                            Spacer()
                            Text(String(format: "%.2f", temperature))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: $temperature, in: 0.0...1.5, step: 0.05)
                            .tint(.blue)
                        Text("Lower = more focused, Higher = more creative")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Max Tokens")
                            Spacer()
                            Text("\(Int(maxTokens))")
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                        Slider(value: $maxTokens, in: 128...2048, step: 64)
                            .tint(.blue)
                        Text("Maximum length of each response")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                } header: {
                    Text("Generation Settings")
                }
                
                // MARK: System Prompt
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        TextEditor(text: $systemPrompt)
                            .font(.subheadline)
                            .frame(minHeight: 100)
                        Button("Reset to Default") {
                            systemPrompt = "You are a helpful, harmless, and honest AI assistant running locally on device. Be concise and helpful."
                        }
                        .font(.caption)
                        .foregroundStyle(.blue)
                    }
                } header: {
                    Text("System Prompt")
                } footer: {
                    Text("Defines the AI's personality and behavior. Applied to every conversation.")
                }
                
                // MARK: Storage
                Section("Storage") {
                    StorageRow()
                        .environmentObject(modelManager)
                    
                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        Label("Clear All Conversations", systemImage: "trash")
                    }
                }
                
                // MARK: About
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0.0")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Inference Engine")
                        Spacer()
                        Text("llama.cpp")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Acceleration")
                        Spacer()
                        Text("Metal GPU")
                            .foregroundStyle(.secondary)
                    }
                    
                    Link(destination: URL(string: "https://github.com/ggerganov/llama.cpp")!) {
                        HStack {
                            Text("llama.cpp on GitHub")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Link(destination: URL(string: "https://huggingface.co/models?library=gguf")!) {
                        HStack {
                            Text("Find More GGUF Models")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                // MARK: Privacy
                Section("Privacy") {
                    InfoRow(icon: "lock.fill", color: .green,
                            title: "Fully Private",
                            detail: "All inference runs on your device. No data is ever sent to any server.")
                    InfoRow(icon: "wifi.slash", color: .blue,
                            title: "Works Offline",
                            detail: "After model download, no internet connection is needed.")
                    InfoRow(icon: "eye.slash.fill", color: .purple,
                            title: "No Tracking",
                            detail: "No analytics, telemetry, or usage tracking of any kind.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .alert("Clear All Conversations?", isPresented: $showResetAlert) {
                Button("Clear", role: .destructive) {
                    UserDefaults.standard.removeObject(forKey: "saved_conversations")
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will permanently delete all chat history. Downloaded models will not be affected.")
            }
        }
    }
}

// MARK: - Storage Row
struct StorageRow: View {
    @EnvironmentObject var modelManager: ModelManager
    
    var totalStorageUsed: String {
        let totalBytes = LLMModel.catalog
            .filter { modelManager.isModelDownloaded($0) }
            .reduce(0) { $0 + modelManager.downloadedModelSize($1) }
        
        let gb = Double(totalBytes) / 1_073_741_824
        if gb > 0.1 {
            return String(format: "%.1f GB", gb)
        }
        return "0 GB"
    }
    
    var downloadedCount: Int {
        LLMModel.catalog.filter { modelManager.isModelDownloaded($0) }.count
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Downloaded Models")
                Text("\(downloadedCount) model\(downloadedCount == 1 ? "" : "s") · \(totalStorageUsed) used")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "internaldrive")
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Info Row
struct InfoRow: View {
    let icon: String
    let color: Color
    let title: String
    let detail: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
