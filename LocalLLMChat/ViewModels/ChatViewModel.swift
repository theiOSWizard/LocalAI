import Foundation
import Combine
import SwiftUI

@MainActor
class ChatViewModel: ObservableObject {
    @Published var conversations: [Conversation] = []
    @Published var currentConversation: Conversation?
    @Published var inputText: String = ""
    @Published var isGenerating: Bool = false
    @Published var errorMessage: String? = nil
    @Published var tokenTracker = TokenSpeedTracker()

    private var isCancelled = false
    private let modelManager: ModelManager

    init(modelManager: ModelManager) {
        self.modelManager = modelManager
        loadConversations()
        if conversations.isEmpty { newConversation() }
        else { currentConversation = conversations.first }
    }

    // MARK: - Conversation Management

    func newConversation() {
        let conv = Conversation()
        conversations.insert(conv, at: 0)
        currentConversation = conv
        saveConversations()
    }

    func selectConversation(_ conversation: Conversation) {
        currentConversation = conversation
    }

    func deleteConversation(_ conversation: Conversation) {
        conversations.removeAll { $0.id == conversation.id }
        if currentConversation?.id == conversation.id {
            currentConversation = conversations.first
            if currentConversation == nil { newConversation() }
        }
        saveConversations()
    }

    func clearCurrentConversation() {
        guard let idx = conversations.firstIndex(where: { $0.id == currentConversation?.id }) else { return }
        conversations[idx].messages = []
        conversations[idx].title = "New Chat"
        currentConversation = conversations[idx]
        saveConversations()
    }

    // MARK: - Sending Messages

    func sendMessage() async {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, modelManager.isModelLoaded, !isGenerating else { return }

        inputText = ""
        isGenerating = true
        isCancelled = false
        errorMessage = nil

        let systemPrompt = UserDefaults.standard.string(forKey: "systemPrompt")
            ?? "You are a helpful, harmless, and honest AI assistant running fully on-device. Be concise and helpful."

        appendMessage(Message(role: .user, content: trimmed))
        appendMessage(Message(role: .assistant, content: "", isGenerating: true))

        if (currentConversation?.messages.filter { $0.role == .user }.count ?? 0) == 1 {
            updateTitle(String(trimmed.prefix(45)))
        }

        tokenTracker.start()

        do {
            var fullResponse = ""

            try await modelManager.generate(prompt: trimmed, systemPrompt: systemPrompt) { [weak self] token in
                guard let self = self, !self.isCancelled else { return }
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    fullResponse += token
                    self.tokenTracker.recordToken()
                    self.updateLastAssistantMessage(content: fullResponse, isGenerating: true)
                }
            }

            tokenTracker.stop()
            updateLastAssistantMessage(
                content: isCancelled ? fullResponse + " ▌" : fullResponse,
                isGenerating: false
            )
        } catch {
            tokenTracker.stop()
            updateLastAssistantMessage(content: "⚠️ \(error.localizedDescription)", isGenerating: false)
            errorMessage = error.localizedDescription
            HapticsManager.shared.error()
        }

        isGenerating = false
        saveConversations()
    }

    func stopGeneration() {
        isCancelled = true
        isGenerating = false
        tokenTracker.stop()
        updateLastAssistantMessage(
            content: (currentConversation?.messages.last?.content ?? "") + " ▌",
            isGenerating: false
        )
    }

    func exportCurrentConversation() -> String? {
        guard let conv = currentConversation else { return nil }
        return ConversationExporter.exportAsMarkdown(conv)
    }

    // MARK: - Private helpers

    private func appendMessage(_ message: Message) {
        guard let idx = conversations.firstIndex(where: { $0.id == currentConversation?.id }) else { return }
        conversations[idx].messages.append(message)
        conversations[idx].updatedAt = Date()
        currentConversation = conversations[idx]
    }

    private func updateLastAssistantMessage(content: String, isGenerating: Bool) {
        guard
            let convIdx = conversations.firstIndex(where: { $0.id == currentConversation?.id }),
            let msgIdx = conversations[convIdx].messages.lastIndex(where: { $0.role == .assistant })
        else { return }
        conversations[convIdx].messages[msgIdx].content = content
        conversations[convIdx].messages[msgIdx].isGenerating = isGenerating
        currentConversation = conversations[convIdx]
    }

    private func updateTitle(_ title: String) {
        guard let idx = conversations.firstIndex(where: { $0.id == currentConversation?.id }) else { return }
        conversations[idx].title = title
        currentConversation = conversations[idx]
    }

    private func saveConversations() {
        if let data = try? JSONEncoder().encode(conversations) {
            UserDefaults.standard.set(data, forKey: "saved_conversations")
        }
    }

    private func loadConversations() {
        guard
            let data = UserDefaults.standard.data(forKey: "saved_conversations"),
            let saved = try? JSONDecoder().decode([Conversation].self, from: data)
        else { return }
        conversations = saved
        for i in conversations.indices {
            for j in conversations[i].messages.indices {
                conversations[i].messages[j].isGenerating = false
            }
        }
    }
}
