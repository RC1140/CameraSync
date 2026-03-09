import SwiftUI

@main
struct CameraControlApp: App {
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            ContentView(settings: settings)
                .frame(minWidth: 600, minHeight: 500)
        }
        .windowResizability(.contentMinSize)

    }
}
