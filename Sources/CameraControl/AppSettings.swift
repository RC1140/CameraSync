import Foundation

class AppSettings: ObservableObject {
    @Published var cameraIP: String {
        didSet { UserDefaults.standard.set(cameraIP, forKey: "cameraIP") }
    }
    @Published var username: String {
        didSet { UserDefaults.standard.set(username, forKey: "username") }
    }
    @Published var password: String {
        didSet { UserDefaults.standard.set(password, forKey: "password") }
    }
    @Published var downloadDir: String {
        didSet { UserDefaults.standard.set(downloadDir, forKey: "downloadDir") }
    }
    @Published var pollInterval: Double {
        didSet { UserDefaults.standard.set(pollInterval, forKey: "pollInterval") }
    }
    @Published var cameraPort: String {
        didSet { UserDefaults.standard.set(cameraPort, forKey: "cameraPort") }
    }
    @Published var folderPath: String {
        didSet { UserDefaults.standard.set(folderPath, forKey: "folderPath") }
    }

    init() {
        let defaults = UserDefaults.standard
        self.cameraIP = defaults.string(forKey: "cameraIP") ?? "192.168.1.50"
        self.cameraPort = defaults.string(forKey: "cameraPort") ?? "8080"
        self.username = defaults.string(forKey: "username") ?? "admin"
        self.password = defaults.string(forKey: "password") ?? ""
        self.downloadDir = defaults.string(forKey: "downloadDir") ?? (
            FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first?.path ?? "./photos"
        )
        self.pollInterval = defaults.double(forKey: "pollInterval") == 0 ? 5 : defaults.double(forKey: "pollInterval")
        self.folderPath = defaults.string(forKey: "folderPath") ?? "sd/100CANON"
    }

    var baseURL: String { "http://\(cameraIP):\(cameraPort)/ccapi/ver110" }
}
