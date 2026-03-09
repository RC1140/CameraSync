import Foundation

struct LogEntry: Identifiable {
    let id = UUID()
    let date: Date
    let message: String
    let isError: Bool

    var timestamp: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f.string(from: date)
    }
}

struct CameraFile: Identifiable {
    let id: String          // the API path, e.g. /ccapi/ver110/contents/sd1/100FLOWE/_W6A0926.CR3
    var isSelected: Bool = false
    var isDownloaded: Bool = false
    var fileDate: Date?
    var fileSize: Int?

    var name: String { id.split(separator: "/").last.map(String.init) ?? id }
    var ext: String { (name.split(separator: ".").last.map(String.init) ?? "").uppercased() }

    var fileDateFormatted: String? {
        guard let fileDate else { return nil }
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd HH:mm"
        return f.string(from: fileDate)
    }

    var fileSizeFormatted: String? {
        guard let fileSize else { return nil }
        let mb = Double(fileSize) / 1_000_000
        return mb >= 1 ? String(format: "%.1f MB", mb) : String(format: "%.0f KB", Double(fileSize) / 1000)
    }

    func downloadURL(host: String, port: String) -> URL? {
        URL(string: "http://\(host):\(port)\(id)")
    }
}

@MainActor
class CameraService: NSObject, ObservableObject {
    @Published var isPolling = false
    @Published var isRefreshing = false
    @Published var isDownloading = false
    @Published var files: [CameraFile] = []
    @Published var log: [LogEntry] = []
    @Published var downloadedCount = 0
    @Published var currentActivity: String = "Idle"

    private var pollTask: Task<Void, Never>?
    private var settings: AppSettings

    private lazy var session: URLSession = {
        URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    }()

    init(settings: AppSettings) {
        self.settings = settings
    }

    // MARK: - Polling

    func start() {
        guard !isPolling else { return }
        isPolling = true
        currentActivity = "Polling..."
        appendLog("Auto-poll started on \(settings.cameraIP)...")
        pollTask = Task {
            while !Task.isCancelled {
                await fetchAndAutoDownload()
                try? await Task.sleep(nanoseconds: UInt64(settings.pollInterval * 1_000_000_000))
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
        isPolling = false
        currentActivity = "Idle"
        appendLog("Auto-poll stopped.")
    }

    // MARK: - Manual refresh

    func refresh() {
        guard !isRefreshing else { return }
        isRefreshing = true
        Task {
            await fetchFiles()
            isRefreshing = false
            currentActivity = isPolling ? "Polling..." : "Idle"
        }
    }

    // MARK: - Download selected

    func downloadSelected() {
        guard !isDownloading else { return }
        let toDownload = files.filter { $0.isSelected && !$0.isDownloaded }
        guard !toDownload.isEmpty else {
            appendLog("No files selected.")
            return
        }
        isDownloading = true
        Task {
            for file in toDownload {
                await downloadFile(file)
            }
            isDownloading = false
            currentActivity = isPolling ? "Polling..." : "Idle"
        }
    }

    // MARK: - Internal

    private func fetchAndAutoDownload() async {
        await fetchFiles()
        // Auto-download any new files not yet downloaded
        let newFiles = files.filter { !$0.isDownloaded }
        for file in newFiles {
            await downloadFile(file)
        }
    }

    private func fetchFiles() async {
        let urlString = "\(settings.baseURL)/contents/\(settings.folderPath)"
        guard let url = URL(string: urlString) else {
            appendLog("Bad URL: \(urlString)", isError: true)
            return
        }

        do {
            let (data, response) = try await session.data(from: url)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0

            guard status == 200 else {
                let body = String(data: data, encoding: .utf8) ?? "<binary>"
                appendLog("HTTP \(status): \(body)", isError: true)
                return
            }

            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let paths = json["path"] as? [String] else {
                let body = String(data: data, encoding: .utf8) ?? "<binary>"
                appendLog("Unexpected response: \(body)", isError: true)
                return
            }

            // Merge with existing list, preserving state
            let existing = Dictionary(uniqueKeysWithValues: files.map { ($0.id, $0) })
            files = paths.map { path in
                existing[path] ?? CameraFile(id: path)
            }
            appendLog("Found \(files.count) file(s)")

            // Fetch metadata for files that don't have it yet
            let needInfo = files.enumerated().filter { $0.element.fileDate == nil }
            if !needInfo.isEmpty {
                await fetchFileInfo(indices: needInfo.map(\.offset))
            }

        } catch {
            if !Task.isCancelled {
                appendLog("Connection error: \(error.localizedDescription)", isError: true)
            }
        }
    }

    private func fetchFileInfo(indices: [Int]) async {
        let dateParser = DateFormatter()
        dateParser.locale = Locale(identifier: "en_US_POSIX")
        // "Sun, 18 Jan 2026 12:43:08 GMT"
        dateParser.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"

        let host = settings.cameraIP
        let port = settings.cameraPort

        await withTaskGroup(of: (Int, Date?, Int?).self) { group in
            for idx in indices {
                let path = files[idx].id
                group.addTask {
                    let urlString = "http://\(host):\(port)\(path)?kind=info"
                    guard let url = URL(string: urlString) else { return (idx, nil, nil) }
                    do {
                        let (data, response) = try await self.session.data(from: url)
                        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                        guard status == 200,
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                            return (idx, nil, nil)
                        }
                        let dateStr = json["lastmodifieddate"] as? String
                        let date = dateStr.flatMap { dateParser.date(from: $0) }
                        let size = json["filesize"] as? Int
                        return (idx, date, size)
                    } catch {
                        return (idx, nil, nil)
                    }
                }
            }
            for await (idx, date, size) in group {
                if idx < files.count {
                    if let date { files[idx].fileDate = date }
                    if let size { files[idx].fileSize = size }
                }
            }
        }
    }

    private func downloadFile(_ file: CameraFile) async {
        guard let url = file.downloadURL(host: settings.cameraIP, port: settings.cameraPort) else { return }
        let destDir = URL(fileURLWithPath: settings.downloadDir)
        let destURL = destDir.appendingPathComponent(file.name)

        try? FileManager.default.createDirectory(at: destDir, withIntermediateDirectories: true)

        currentActivity = "Downloading \(file.name)"
        appendLog("Downloading \(file.name)...")

        do {
            let (tempURL, response) = try await session.download(from: url)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else {
                appendLog("HTTP \(status) for \(file.name)", isError: true)
                return
            }
            // Remove existing file if present (re-download)
            try? FileManager.default.removeItem(at: destURL)
            try FileManager.default.moveItem(at: tempURL, to: destURL)

            if let idx = files.firstIndex(where: { $0.id == file.id }) {
                files[idx].isDownloaded = true
                files[idx].isSelected = false
            }
            downloadedCount += 1
            appendLog("Saved: \(file.name)")
        } catch {
            appendLog("Failed \(file.name): \(error.localizedDescription)", isError: true)
        }
    }

    private func appendLog(_ message: String, isError: Bool = false) {
        let entry = LogEntry(date: Date(), message: message, isError: isError)
        log.append(entry)
        if log.count > 500 { log.removeFirst(log.count - 500) }
    }
}

extension CameraService: URLSessionDelegate, URLSessionTaskDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodHTTPDigest ||
              challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodHTTPBasic else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        if challenge.previousFailureCount > 0 {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        Task { @MainActor in
            let credential = URLCredential(
                user: self.settings.username,
                password: self.settings.password,
                persistence: .forSession
            )
            completionHandler(.useCredential, credential)
        }
    }
}
