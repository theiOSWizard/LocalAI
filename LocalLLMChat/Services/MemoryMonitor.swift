import Foundation
import Combine

/// Monitors available device memory and warns before model load
final class MemoryMonitor: ObservableObject {
    @Published var availableGB: Double = 0
    @Published var totalGB: Double = 0
    @Published var usagePercent: Double = 0
    @Published var isLow: Bool = false

    private var timer: Timer?

    init() {
        totalGB = Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824
        refresh()
    }

    func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    func refresh() {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }

        if result == KERN_SUCCESS {
            let used = Double(info.resident_size) / 1_073_741_824
            availableGB = max(0, totalGB - used)
            usagePercent = used / totalGB
            isLow = availableGB < 1.0
        }
    }

    /// Check if a specific model can safely be loaded
    func canLoad(_ model: LLMModel) -> Bool {
        refresh()
        return availableGB >= model.ramRequiredGB * 0.8  // 20% tolerance
    }

    var usageString: String {
        let used = totalGB - availableGB
        return String(format: "%.1f / %.0f GB used", used, totalGB)
    }
}
