import SwiftUI

@main
struct LocalLLMChatApp: App {
    @StateObject private var modelManager = ModelManager()
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasCompletedOnboarding {
                ContentViewWrapper()
                    .environmentObject(modelManager)
            } else {
                OnboardingView()
            }
        }
    }
}
