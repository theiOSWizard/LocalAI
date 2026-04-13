import Foundation
import Combine

/// Tracks tokens-per-second during generation for live performance display
final class TokenSpeedTracker: ObservableObject {
    @Published var tokensPerSecond: Double = 0
    @Published var totalTokens: Int = 0
    @Published var elapsedSeconds: Double = 0

    private var startTime: Date?
    private var tokenCount: Int = 0
    private var timer: Timer?

    func start() {
        startTime = Date()
        tokenCount = 0
        tokensPerSecond = 0
        totalTokens = 0
        elapsedSeconds = 0

        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    func recordToken() {
        tokenCount += 1
        totalTokens += 1
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        update()
    }

    private func update() {
        guard let start = startTime else { return }
        let elapsed = Date().timeIntervalSince(start)
        elapsedSeconds = elapsed
        if elapsed > 0 {
            tokensPerSecond = Double(tokenCount) / elapsed
        }
    }

    var displayString: String {
        if tokensPerSecond > 0 {
            return String(format: "%.1f tok/s", tokensPerSecond)
        }
        return ""
    }
}
