import Foundation
import UIKit

/// Exports conversations to shareable formats
struct ConversationExporter {

    // MARK: - Plain Text

    static func exportAsText(_ conversation: Conversation) -> String {
        var lines: [String] = []
        lines.append("# \(conversation.title)")
        lines.append("Exported: \(Date().formatted(date: .long, time: .shortened))")
        lines.append(String(repeating: "-", count: 50))
        lines.append("")

        for message in conversation.messages {
            let role = message.role == .user ? "You" : "AI"
            let time = message.timestamp.formatted(date: .omitted, time: .shortened)
            lines.append("[\(role)] \(time)")
            lines.append(message.content)
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - Markdown

    static func exportAsMarkdown(_ conversation: Conversation) -> String {
        var lines: [String] = []
        lines.append("# \(conversation.title)")
        lines.append("")
        lines.append("> Exported \(Date().formatted(date: .long, time: .shortened))")
        lines.append("")

        for message in conversation.messages {
            let role = message.role == .user ? "**You**" : "**AI Assistant**"
            let time = message.timestamp.formatted(date: .omitted, time: .shortened)
            lines.append("### \(role) — \(time)")
            lines.append("")
            lines.append(message.content)
            lines.append("")
            lines.append("---")
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    // MARK: - JSON

    static func exportAsJSON(_ conversation: Conversation) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(conversation),
              let str = String(data: data, encoding: .utf8) else { return "{}" }
        return str
    }

    // MARK: - Share Sheet

    static func share(_ conversation: Conversation, format: ExportFormat, from viewController: UIViewController) {
        let content: String
        let filename: String
        let safeTitle = conversation.title.replacingOccurrences(of: "/", with: "-")

        switch format {
        case .text:
            content = exportAsText(conversation)
            filename = "\(safeTitle).txt"
        case .markdown:
            content = exportAsMarkdown(conversation)
            filename = "\(safeTitle).md"
        case .json:
            content = exportAsJSON(conversation)
            filename = "\(safeTitle).json"
        }

        // Write to temp file for sharing
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try? content.write(to: tempURL, atomically: true, encoding: .utf8)

        let activityVC = UIActivityViewController(activityItems: [tempURL], applicationActivities: nil)
        viewController.present(activityVC, animated: true)
    }

    enum ExportFormat: String, CaseIterable, Identifiable {
        case text = "Plain Text"
        case markdown = "Markdown"
        case json = "JSON"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .text: return "doc.text"
            case .markdown: return "doc.richtext"
            case .json: return "curlybraces"
            }
        }
        var fileExtension: String {
            switch self {
            case .text: return ".txt"
            case .markdown: return ".md"
            case .json: return ".json"
            }
        }
    }
}
