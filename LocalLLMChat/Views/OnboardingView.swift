import SwiftUI

struct OnboardingView: View {
    @AppStorage("hasCompletedOnboarding") var hasCompleted = false
    @State private var page = 0

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()

            TabView(selection: $page) {
                OnboardingPage(
                    icon: "brain.head.profile",
                    iconColor: .blue,
                    title: "AI That Stays\nOn Your Device",
                    message: "Run powerful language models locally. Your conversations never leave your iPhone — no server, no cloud, no account needed.",
                    tag: 0
                )
                OnboardingPage(
                    icon: "lock.shield.fill",
                    iconColor: .green,
                    title: "Completely\nPrivate",
                    message: "Zero telemetry. Zero tracking. After you download a model, the app works fully offline. Your data is yours.",
                    tag: 1
                )
                OnboardingPage(
                    icon: "bolt.fill",
                    iconColor: .orange,
                    title: "Metal GPU\nAcceleration",
                    message: "llama.cpp uses Apple's Metal framework to run inference on your GPU and Neural Engine — fast, efficient, battery-friendly.",
                    tag: 2
                )
                OnboardingPage(
                    icon: "arrow.down.circle.fill",
                    iconColor: .purple,
                    title: "Pick Your\nModel",
                    message: "Choose from curated GGUF models sized for your device — from 1.5 GB for older iPhones to 4.7 GB for Pro models.",
                    tag: 3,
                    isLast: true,
                    onFinish: { hasCompleted = true }
                )
            }
            .tabViewStyle(.page)
            .indexViewStyle(.page(backgroundDisplayMode: .always))
            .animation(.easeInOut, value: page)
        }
    }
}

// MARK: - Single Page
struct OnboardingPage: View {
    let icon: String
    let iconColor: Color
    let title: String
    let message: String
    let tag: Int
    var isLast: Bool = false
    var onFinish: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 140, height: 140)
                Image(systemName: icon)
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundStyle(iconColor.gradient)
            }
            .padding(.bottom, 48)

            // Text
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 34, weight: .bold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 8)
            }
            .padding(.horizontal, 32)

            Spacer()
            Spacer()

            if isLast {
                Button(action: { onFinish?() }) {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(iconColor.gradient)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 56)
            } else {
                Color.clear.frame(height: 72).padding(.bottom, 56)
            }
        }
        .tag(tag)
    }
}
