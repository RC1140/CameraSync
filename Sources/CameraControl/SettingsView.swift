import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Settings")
                .font(.title2)
                .bold()

            // Camera
            GroupBox("Camera") {
                VStack(alignment: .leading, spacing: 12) {
                    row("IP Address") {
                        HStack(spacing: 4) {
                            TextField("192.168.1.50", text: $settings.cameraIP)
                            Text(":").foregroundStyle(.secondary)
                            TextField("8080", text: $settings.cameraPort)
                                .frame(width: 60)
                        }
                    }
                    Divider()
                    row("Username") {
                        TextField("admin", text: $settings.username)
                    }
                    Divider()
                    row("Password") {
                        SecureField("password", text: $settings.password)
                    }
                    Divider()
                    row("Folder Path") {
                        TextField("sd/100CANON", text: $settings.folderPath)
                            .help("Relative path on camera, e.g. sd/100CANON or sd2/100CANON")
                    }
                }
                .padding(4)
            }

            // Transfer
            GroupBox("Transfer") {
                VStack(alignment: .leading, spacing: 12) {
                    row("Download Folder") {
                        HStack {
                            TextField("Path", text: $settings.downloadDir)
                            Button("Choose…") { chooseDirectory() }
                        }
                    }
                    Divider()
                    row("Poll Interval") {
                        HStack {
                            Slider(value: $settings.pollInterval, in: 1...60, step: 1)
                            Text("\(Int(settings.pollInterval))s")
                                .frame(width: 30, alignment: .trailing)
                                .monospacedDigit()
                        }
                    }
                }
                .padding(4)
            }

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 480)
    }

    @ViewBuilder
    private func row<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(label)
                .frame(width: 120, alignment: .leading)
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Select Folder"
        if panel.runModal() == .OK, let url = panel.url {
            settings.downloadDir = url.path
        }
    }
}
