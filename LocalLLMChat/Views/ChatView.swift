import SwiftUI

struct ChatView: View {
    @ObservedObject var viewModel: ChatViewModel
    @EnvironmentObject var modelManager: ModelManager
    @Binding var showModelPicker: Bool
    @State private var showSidebar = false
    @State private var showExportSheet = false
    @State private var exportText = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Memory low warning
                if modelManager.memoryMonitor.isLow && modelManager.isModelLoaded {
                    MemoryLowBanner()
                }

                // No model banner
                if !modelManager.isModelLoaded {
                    ModelStatusBanner(showModelPicker: $showModelPicker)
                }

                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            if viewModel.currentConversation?.messages.isEmpty ?? true {
                                WelcomeView(showModelPicker: $showModelPicker)
                            } else {
                                ForEach(viewModel.currentConversation?.messages ?? []) { message in
                                    MessageBubble(message: message)
                                        .id(message.id)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: viewModel.currentConversation?.messages.count) { _, _ in
                        scrollToBottom(proxy: proxy)
                    }
                    .onChange(of: viewModel.currentConversation?.messages.last?.content) { _, _ in
                        scrollToBottom(proxy: proxy)
                    }
                }

                // Token speed bar (visible while generating)
                if viewModel.isGenerating {
                    GeneratingStatusBar(tracker: viewModel.tokenTracker) {
                        viewModel.stopGeneration()
                    }
                }

                Divider()

                // Input
                InputBar(
                    text: $viewModel.inputText,
                    isGenerating: viewModel.isGenerating,
                    isModelLoaded: modelManager.isModelLoaded,
                    onSend: { Task { await viewModel.sendMessage() } },
                    onStop: { viewModel.stopGeneration() }
                )
            }
            .navigationTitle(viewModel.currentConversation?.title ?? "Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showSidebar.toggle() } label: {
                        Image(systemName: "sidebar.left")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            viewModel.newConversation()
                        } label: {
                            Label("New Chat", systemImage: "square.and.pencil")
                        }
                        Button {
                            viewModel.clearCurrentConversation()
                        } label: {
                            Label("Clear Chat", systemImage: "trash")
                        }
                        Divider()
                        Button {
                            exportText = viewModel.exportCurrentConversation() ?? ""
                            showExportSheet = true
                        } label: {
                            Label("Export as Markdown", systemImage: "square.and.arrow.up")
                        }
                        .disabled(viewModel.currentConversation?.messages.isEmpty ?? true)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showSidebar) {
                ConversationSidebar(viewModel: viewModel)
            }
            .sheet(isPresented: $showExportSheet) {
                ExportSheet(text: exportText)
            }
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let lastId = viewModel.currentConversation?.messages.last?.id {
            withAnimation(.easeOut(duration: 0.2)) {
                proxy.scrollTo(lastId, anchor: .bottom)
            }
        }
    }
}

// MARK: - Generating Status Bar

struct GeneratingStatusBar: View {
    @ObservedObject var tracker: TokenSpeedTracker
    let onStop: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            ProgressView()
                .scaleEffect(0.75)
                .tint(.secondary)

            Text(tracker.displayString.isEmpty ? "Generating…" : tracker.displayString)
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            if tracker.totalTokens > 0 {
                Text("·")
                    .foregroundStyle(.tertiary)
                Text("\(tracker.totalTokens) tokens")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }

            Spacer()

            Button(action: onStop) {
                Label("Stop", systemImage: "stop.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.red)
            }
            .buttonStyle(.bordered)
            .tint(.red)
            .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Color(.systemGray6))
    }
}

// MARK: - Memory Low Banner

struct MemoryLowBanner: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "memorychip")
                .foregroundStyle(.orange)
                .font(.caption)
            Text("RAM is low — responses may be slow or unstable")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
        .background(Color.orange.opacity(0.1))
    }
}

// MARK: - Welcome View
struct WelcomeView: View {
    @Binding var showModelPicker: Bool

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.10))
                    .frame(width: 120, height: 120)
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(Color.blue.gradient)
            }

            VStack(spacing: 10) {
                Text("Local AI Chat")
                    .font(.title.bold())
                Text("Private. Offline. On-device.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 14) {
                FeatureRow(icon: "lock.shield.fill", color: .green,   text: "100% private — nothing leaves your device")
                FeatureRow(icon: "wifi.slash",       color: .blue,    text: "Works fully offline after model download")
                FeatureRow(icon: "bolt.fill",        color: .orange,  text: "Metal GPU acceleration on Apple Silicon")
                FeatureRow(icon: "cpu.fill",         color: .purple,  text: "Powered by llama.cpp — open-source inference")
            }
            .padding(.horizontal, 36)

            Button(action: { showModelPicker = true }) {
                Label("Download a Model to Start", systemImage: "arrow.down.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.blue.gradient)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 36)

            Spacer()
        }
        .padding(.top, 20)
    }
}

struct FeatureRow: View {
    let icon: String; let color: Color; let text: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.body)
                .frame(width: 26)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}

// MARK: - Model Status Banner
struct ModelStatusBanner: View {
    @Binding var showModelPicker: Bool
    var body: some View {
        Button(action: { showModelPicker = true }) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                Text("No model loaded — tap to choose a model")
                    .font(.caption).foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.yellow.opacity(0.12))
        }
    }
}

// MARK: - Message Bubble
struct MessageBubble: View {
    let message: Message
    @State private var copied = false

    var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser { Spacer(minLength: 54) }

            if !isUser {
                ZStack {
                    Circle().fill(Color.blue.opacity(0.12)).frame(width: 30, height: 30)
                    Image(systemName: "brain.head.profile")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.blue)
                }
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 5) {
                Group {
                    if message.content.isEmpty && message.isGenerating {
                        HStack(spacing: 6) {
                            ForEach(0..<3, id: \.self) { i in
                                BouncingDot(index: i)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    } else {
                        Text(message.content)
                            .font(.body)
                            .textSelection(.enabled)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                    }
                }
                .background(isUser ? Color.blue : Color(.systemGray6))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                if !message.isGenerating && !message.content.isEmpty {
                    HStack(spacing: 6) {
                        Text(message.timestamp.formatted(date: .omitted, time: .shortened))
                            .font(.caption2).foregroundStyle(.tertiary)
                        Button(action: copyText) {
                            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                                .font(.caption2).foregroundStyle(.tertiary)
                        }
                    }
                }
            }

            if isUser {
                ZStack {
                    Circle().fill(Color.blue).frame(width: 30, height: 30)
                    Image(systemName: "person.fill")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                }
            }

            if !isUser { Spacer(minLength: 54) }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 3)
    }

    func copyText() {
        UIPasteboard.general.string = message.content
        HapticsManager.shared.tap()
        withAnimation { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { copied = false } }
    }
}

struct BouncingDot: View {
    let index: Int
    @State private var offset: CGFloat = 0

    var body: some View {
        Circle()
            .fill(Color.secondary.opacity(0.6))
            .frame(width: 7, height: 7)
            .offset(y: offset)
            .onAppear {
                let delay = Double(index) * 0.18
                withAnimation(
                    .easeInOut(duration: 0.5)
                    .repeatForever()
                    .delay(delay)
                ) { offset = -5 }
            }
    }
}

// MARK: - Input Bar
struct InputBar: View {
    @Binding var text: String
    let isGenerating: Bool
    let isModelLoaded: Bool
    let onSend: () -> Void
    let onStop: () -> Void

    var canSend: Bool { isModelLoaded && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isGenerating }

    var body: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Message", text: $text, axis: .vertical)
                .lineLimit(1...6)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .disabled(!isModelLoaded)
                .onSubmit { if canSend { onSend() } }

            Button(action: isGenerating ? onStop : onSend) {
                Image(systemName: isGenerating ? "stop.circle.fill" : "arrow.up.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(isGenerating ? .red : (canSend ? Color.blue : Color.secondary))
            }
            .disabled(!isGenerating && !canSend)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }
}

// MARK: - Conversation Sidebar
struct ConversationSidebar: View {
    @ObservedObject var viewModel: ChatViewModel
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(viewModel.conversations) { conv in
                    Button {
                        viewModel.selectConversation(conv)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(conv.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            HStack {
                                Text("\(conv.messages.count) messages")
                                Text("·")
                                Text(conv.updatedAt.formatted(date: .abbreviated, time: .omitted))
                            }
                            .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 3)
                    }
                    .swipeActions {
                        Button(role: .destructive) { viewModel.deleteConversation(conv) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("Chats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { viewModel.newConversation(); dismiss() } label: {
                        Image(systemName: "square.and.pencil")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Export Sheet
struct ExportSheet: View {
    let text: String
    @Environment(\.dismiss) var dismiss
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.system(.caption, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Exported Chat")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        UIPasteboard.general.string = text
                        withAnimation { copied = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { withAnimation { copied = false } }
                    } label: {
                        Label(copied ? "Copied!" : "Copy All", systemImage: copied ? "checkmark" : "doc.on.doc")
                    }
                }
            }
        }
    }
}
