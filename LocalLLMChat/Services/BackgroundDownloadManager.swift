import Foundation
import UIKit

/// Handles large model downloads with progress callbacks.
/// We intentionally use a regular URLSession here because background sessions
/// can be aggressively throttled for multi-GB downloads initiated in-app.
final class BackgroundDownloadManager: NSObject, ObservableObject {
    static let shared = BackgroundDownloadManager()

    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.waitsForConnectivity = true
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 60 * 60 * 6
        config.allowsCellularAccess = true
        config.allowsExpensiveNetworkAccess = true
        config.allowsConstrainedNetworkAccess = true
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    // modelId → task identifier mapping (persisted across launches)
    private var taskMap: [Int: String] = [:]  // taskIdentifier → modelId

    // Progress callbacks (set by ModelManager)
    var onProgress: ((String, Double) -> Void)?
    var onComplete: ((String, URL) -> Void)?
    var onError: ((String, Error) -> Void)?

    private override init() { super.init() }

    /// Start a model download.
    func startDownload(model: LLMModel) {
        guard let url = URL(string: model.downloadURL) else { return }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 60 * 60 * 6
        request.setValue("application/octet-stream", forHTTPHeaderField: "Accept")
        request.setValue("LocalLLMChat/1.0", forHTTPHeaderField: "User-Agent")

        let task = session.downloadTask(with: request)
        task.priority = URLSessionTask.highPriority
        task.earliestBeginDate = nil
        task.taskDescription = model.id
        taskMap[task.taskIdentifier] = model.id
        task.resume()
    }

    /// Cancel an in-flight download.
    func cancelDownload(modelId: String) {
        session.getAllTasks { tasks in
            for task in tasks where self.taskMap[task.taskIdentifier] == modelId {
                task.cancel()
                self.taskMap.removeValue(forKey: task.taskIdentifier)
            }
        }
    }

    /// Kept for compatibility with the app entry point.
    func handleEventsForBackgroundURLSession(completionHandler: @escaping () -> Void) {
        DispatchQueue.main.async(execute: completionHandler)
    }
}

// MARK: - URLSessionDownloadDelegate
extension BackgroundDownloadManager: URLSessionDownloadDelegate {

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {

        guard let modelId = taskMap[downloadTask.taskIdentifier],
              totalBytesExpectedToWrite > 0 else { return }

        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        DispatchQueue.main.async {
            self.onProgress?(modelId, progress)
        }
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {

        guard let modelId = taskMap[downloadTask.taskIdentifier] else { return }
        taskMap.removeValue(forKey: downloadTask.taskIdentifier)

        // Move from temp location to permanent Documents location
        guard let model = LLMModel.catalog.first(where: { $0.id == modelId }) else { return }
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dest = docs.appendingPathComponent(model.filename)

        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.moveItem(at: location, to: dest)
            DispatchQueue.main.async { self.onComplete?(modelId, dest) }
        } catch {
            DispatchQueue.main.async { self.onError?(modelId, error) }
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error,
              let modelId = taskMap[task.taskIdentifier] else { return }
        taskMap.removeValue(forKey: task.taskIdentifier)
        DispatchQueue.main.async { self.onError?(modelId, error) }
    }
}
