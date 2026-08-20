import CryptoKit
import Foundation
import SwiftUI

@MainActor
final class ModelStore: NSObject, ObservableObject {
    static let shared = ModelStore()

    nonisolated static let modelFileName = "Qwen3VL-2B-Instruct-Q4_K_M.gguf"
    nonisolated static let mmprojFileName = "mmproj-Qwen3VL-2B-Instruct-Q8_0.gguf"
    nonisolated static let modelDownloadURL = URL(string: "https://modelscope.cn/models/Qwen/Qwen3-VL-2B-Instruct-GGUF/resolve/master/Qwen3VL-2B-Instruct-Q4_K_M.gguf")!
    nonisolated static let mmprojDownloadURL = URL(string: "https://modelscope.cn/models/Qwen/Qwen3-VL-2B-Instruct-GGUF/resolve/master/mmproj-Qwen3VL-2B-Instruct-Q8_0.gguf")!
    nonisolated static let modelScopePageURL = URL(string: "https://modelscope.cn/models/Qwen/Qwen3-VL-2B-Instruct-GGUF")!
    nonisolated static let backgroundSessionIdentifier = "com.heo.wordlens.model-download"
    static let totalSizeDescription = "约 1.6 GB"
    private static let maxRetryCount = 3
    private nonisolated static let expectedModelSize: Int64 = 1_107_409_952
    private nonisolated static let expectedMmprojSize: Int64 = 445_053_216
    private nonisolated static let expectedModelSHA256 = "089d75c52f4b7ffc56ba998ffc50aae89fcafc755f9e7208aacca281dca6c2ae"
    private nonisolated static let expectedMmprojSHA256 = "f9a68fabba69c3b81e153367b2c7521030b0fa8bb0de400c9599c8e6725f9c82"

    @Published private(set) var isDownloading = false
    @Published var downloadProgress: Double?
    @Published private(set) var downloadStage = 0
    @Published var downloadError: String?
    @Published var retryCount = 0

    private var downloadTask: URLSessionDownloadTask?
    private var pendingMmproj = false
    private var resumeData: Data?
    private var resumeStage = 0
    private var backgroundEventsCompletion: (() -> Void)?

    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.background(
            withIdentifier: Self.backgroundSessionIdentifier)
        configuration.sessionSendsLaunchEvents = true
        configuration.isDiscretionary = false
        configuration.waitsForConnectivity = true
        configuration.timeoutIntervalForResource = 24 * 60 * 60
        return URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
    }()

    nonisolated static var modelsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appendingPathComponent("Models", isDirectory: true)
        if !FileManager.default.fileExists(atPath: directory.path) {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            var mutableDirectory = directory
            try? mutableDirectory.setResourceValues(values)
        }
        return directory
    }

    nonisolated static var installedModelURL: URL? {
        installedURL(named: modelFileName)
    }

    nonisolated static var installedMmprojURL: URL? {
        installedURL(named: mmprojFileName)
    }

    private nonisolated static func installedURL(named name: String) -> URL? {
        let url = modelsDirectory.appendingPathComponent(name)
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? NSNumber,
              size.int64Value == expectedSize(for: name) else { return nil }
        return url
    }

    private nonisolated static func expectedSize(for name: String) -> Int64 {
        name == modelFileName ? expectedModelSize : expectedMmprojSize
    }

    private nonisolated static func expectedHash(for name: String) -> String {
        name == modelFileName ? expectedModelSHA256 : expectedMmprojSHA256
    }

    private nonisolated static func validateDownloadedFile(at url: URL, named name: String) throws {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard let size = attributes[.size] as? NSNumber,
              size.int64Value == expectedSize(for: name) else {
            throw NSError(domain: "ModelStore", code: 1001,
                          userInfo: [NSLocalizedDescriptionKey: "模型文件大小校验失败"])
        }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var hasher = SHA256()
        while let chunk = try handle.read(upToCount: 8 * 1024 * 1024), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()
        guard digest == expectedHash(for: name) else {
            throw NSError(domain: "ModelStore", code: 1002,
                          userInfo: [NSLocalizedDescriptionKey: "模型文件完整性校验失败"])
        }
    }

    var isInstalled: Bool {
        Self.installedModelURL != nil && Self.installedMmprojURL != nil
    }

    func download() {
        guard downloadTask == nil else { return }
        guard DeviceRestriction.isSupported else {
            downloadError = DeviceRestriction.unsupportedReason ?? "This device is not supported"
            return
        }
        downloadError = nil
        downloadProgress = 0
        retryCount = 0
        isDownloading = true
        if Self.installedModelURL == nil {
            downloadStage = 1
            pendingMmproj = Self.installedMmprojURL == nil
            startDownload(Self.modelDownloadURL)
        } else if Self.installedMmprojURL == nil {
            downloadStage = 2
            pendingMmproj = false
            startDownload(Self.mmprojDownloadURL)
        } else {
            isDownloading = false
        }
    }

    /// Retry the current download stage
    func retryDownload() {
        guard retryCount < Self.maxRetryCount else {
            downloadError = "下载失败次数过多，请检查网络后重试"
            isDownloading = false
            return
        }
        retryCount += 1
        downloadError = nil
        downloadProgress = 0
        isDownloading = true
        if downloadStage == 1 {
            startDownload(Self.modelDownloadURL)
        } else if downloadStage == 2 {
            startDownload(Self.mmprojDownloadURL)
        }
    }

    func cancelDownload() {
        guard let task = downloadTask else { return }
        let stage = downloadStage
        downloadTask = nil
        downloadProgress = nil
        isDownloading = false
        pendingMmproj = false
        task.cancel { data in
            guard let data else { return }
            Task { @MainActor in
                guard self.downloadTask == nil else { return }
                self.resumeData = data
                self.resumeStage = stage
            }
        }
    }

    func deleteModel() {
        downloadTask?.cancel()
        downloadTask = nil
        resumeData = nil
        Task { @MainActor in
            await LlamaRuntime.shared.unload()
            try? FileManager.default.removeItem(at: Self.modelsDirectory.appendingPathComponent(Self.modelFileName))
            try? FileManager.default.removeItem(at: Self.modelsDirectory.appendingPathComponent(Self.mmprojFileName))
            self.objectWillChange.send()
        }
    }

    func setBackgroundEventsCompletion(_ completion: @escaping () -> Void) {
        backgroundEventsCompletion = completion
        // Recreate the background session when iOS relaunches the app for a
        // download event; otherwise URLSession cannot deliver the queued
        // delegate callbacks to this process.
        _ = session
    }

    private func startDownload(_ url: URL) {
        let task: URLSessionDownloadTask
        if let resumeData, resumeStage == downloadStage {
            task = session.downloadTask(withResumeData: resumeData)
            self.resumeData = nil
        } else {
            task = session.downloadTask(with: url)
        }
        downloadTask = task
        task.resume()
    }
}

extension ModelStore: URLSessionDownloadDelegate {
    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                                didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                                totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        Task { @MainActor in self.downloadProgress = progress }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                                didFinishDownloadingTo location: URL) {
        let fileName = downloadTask.originalRequest?.url?.lastPathComponent ?? "model.gguf"
        let destination = Self.modelsDirectory.appendingPathComponent(fileName)
        var errorMessage: String?
        do {
            let status = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? -1
            guard status == 200 else {
                throw NSError(domain: "ModelStore", code: status,
                              userInfo: [NSLocalizedDescriptionKey: "下载失败（HTTP \(status)）"])
            }
            try Self.validateDownloadedFile(at: location, named: fileName)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: location, to: destination)
        } catch {
            errorMessage = error.localizedDescription
        }
        Task { @MainActor in
            self.downloadTask = nil
            if let errorMessage {
                self.downloadProgress = nil
                self.isDownloading = false
                self.pendingMmproj = false
                self.downloadError = errorMessage
                return
            }
            if self.pendingMmproj {
                self.pendingMmproj = false
                self.downloadStage = 2
                self.downloadProgress = 0
                self.startDownload(Self.mmprojDownloadURL)
            } else {
                self.downloadProgress = nil
                self.isDownloading = false
                self.objectWillChange.send()
            }
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error, (error as NSError).code != NSURLErrorCancelled else { return }
        Task { @MainActor in
            // Check if we should retry
            if self.retryCount < Self.maxRetryCount {
                // Reset and retry
                self.downloadTask = nil
                self.downloadProgress = nil
                self.retryDownload()
                return
            }
            self.downloadTask = nil
            self.downloadProgress = nil
            self.isDownloading = false
            self.pendingMmproj = false
            self.downloadError = error.localizedDescription
        }
    }

    nonisolated func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Task { @MainActor in
            self.backgroundEventsCompletion?()
            self.backgroundEventsCompletion = nil
        }
    }
}
