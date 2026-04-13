import UIKit

/// Centralized haptic feedback manager
final class HapticsManager {
    static let shared = HapticsManager()
    private init() {}

    private let impact = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notification = UINotificationFeedbackGenerator()
    private let selection = UISelectionFeedbackGenerator()

    func prepare() {
        impact.prepare()
        medium.prepare()
        notification.prepare()
        selection.prepare()
    }

    /// Light tap — button presses, toggles
    func tap() { impact.impactOccurred() }

    /// Medium tap — send message, load model
    func send() { medium.impactOccurred() }

    /// Selection changed — picker, tab switch
    func select() { selection.selectionChanged() }

    /// Success — model loaded, download complete
    func success() { notification.notificationOccurred(.success) }

    /// Error — generation failed, load failed
    func error() { notification.notificationOccurred(.error) }

    /// Warning — incompatible model, low RAM
    func warning() { notification.notificationOccurred(.warning) }
}
