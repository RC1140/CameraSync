import SwiftUI

struct ContentView: View {
    @ObservedObject var settings: AppSettings
    @StateObject private var service: CameraService
    @State private var showSettings = false
    @State private var typeFilter: String = "All"  // All, CR3, JPG

    init(settings: AppSettings) {
        self.settings = settings
        _service = StateObject(wrappedValue: CameraService(settings: settings))
    }

    private var filteredFiles: [CameraFile] {
        guard typeFilter != "All" else { return service.files }
        return service.files.filter { $0.ext == typeFilter }
    }

    private var allSelected: Bool {
        !filteredFiles.isEmpty && filteredFiles.allSatisfy(\.isSelected)
    }

    var body: some View {
        VSplitView {
            // ── File list ────────────────────────────────────────────────
            VStack(spacing: 0) {
                // Toolbar
                HStack(spacing: 8) {
                    // Select all toggle
                    Button {
                        let selectAll = !allSelected
                        for file in filteredFiles {
                            if let idx = service.files.firstIndex(where: { $0.id == file.id }) {
                                service.files[idx].isSelected = selectAll
                            }
                        }
                    } label: {
                        Image(systemName: allSelected ? "checkmark.square" : "square")
                    }
                    .buttonStyle(.borderless)
                    .help(allSelected ? "Deselect all" : "Select all")

                    Text("\(service.files.count) files")
                        .foregroundStyle(.secondary)
                        .font(.caption)

                    // Type filter
                    Picker("", selection: $typeFilter) {
                        Text("All").tag("All")
                        Text("CR3").tag("CR3")
                        Text("JPG").tag("JPG")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 150)

                    Spacer()

                    Text("\(service.downloadedCount) downloaded")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Button {
                        service.refresh()
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .disabled(service.isRefreshing || service.isDownloading)
                    .keyboardShortcut("r", modifiers: .command)

                    Toggle(service.isPolling ? "Auto-polling" : "Auto-poll", isOn: Binding(
                        get: { service.isPolling },
                        set: { on in on ? service.start() : service.stop() }
                    ))
                    .toggleStyle(.button)
                    .tint(.green)

                    let selectedCount = service.files.filter { $0.isSelected && !$0.isDownloaded }.count
                    Button {
                        service.downloadSelected()
                    } label: {
                        Label(selectedCount > 0 ? "Download (\(selectedCount))" : "Download",
                              systemImage: "arrow.down.circle")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedCount == 0 || service.isDownloading)

                    Button("Settings") { showSettings = true }
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.bar)

                Divider()

                if service.files.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "camera")
                            .font(.largeTitle)
                            .foregroundStyle(.tertiary)
                        Text("No files — press Refresh to list files from the camera")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredFiles) { file in
                            FileRow(file: file) { selected in
                                if let idx = service.files.firstIndex(where: { $0.id == file.id }) {
                                    service.files[idx].isSelected = selected
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .frame(minHeight: 200)

            // ── Log ──────────────────────────────────────────────────────
            VStack(spacing: 0) {
                HStack {
                    Text("Activity Log")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(service.currentActivity)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color(nsColor: .controlBackgroundColor))

                Divider()

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(service.log) { entry in
                                HStack(alignment: .top, spacing: 8) {
                                    Text(entry.timestamp)
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                        .frame(width: 55, alignment: .leading)
                                    Text(entry.message)
                                        .font(.system(.caption, design: .monospaced))
                                        .foregroundStyle(entry.isError ? .red : .primary)
                                        .textSelection(.enabled)
                                    Spacer()
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 1)
                                .id(entry.id)
                            }
                        }
                        .padding(.vertical, 6)
                    }
                    .onChange(of: service.log.count) { _ in
                        if let last = service.log.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }
                .background(Color(nsColor: .textBackgroundColor))
            }
            .frame(minHeight: 100, idealHeight: 150)
        }
        .frame(minWidth: 650, minHeight: 400)
        .sheet(isPresented: $showSettings) {
            SettingsView(settings: settings)
        }
    }
}

struct FileRow: View {
    let file: CameraFile
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 10) {
            // Checkbox
            Button {
                onToggle(!file.isSelected)
            } label: {
                Image(systemName: file.isSelected ? "checkmark.square.fill" : "square")
                    .foregroundStyle(file.isSelected ? .blue : .secondary)
            }
            .buttonStyle(.borderless)
            .disabled(file.isDownloaded)

            // File type badge
            Text(file.ext)
                .font(.system(.caption2, design: .monospaced))
                .bold()
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(badgeColor(file.ext).opacity(0.15))
                .foregroundStyle(badgeColor(file.ext))
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .frame(width: 38)

            // Name
            Text(file.name)
                .font(.system(.body, design: .monospaced))
                .foregroundStyle(file.isDownloaded ? .secondary : .primary)

            Spacer()

            if let size = file.fileSizeFormatted {
                Text(size)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 70, alignment: .trailing)
            }

            if let date = file.fileDateFormatted {
                Text(date)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .frame(width: 120, alignment: .trailing)
            }

            if file.isDownloaded {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .font(.caption)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { if !file.isDownloaded { onToggle(!file.isSelected) } }
    }

    private func badgeColor(_ ext: String) -> Color {
        switch ext {
        case "CR3": return .orange
        case "JPG", "JPEG": return .blue
        default: return .secondary
        }
    }
}
