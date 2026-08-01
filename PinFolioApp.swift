import SwiftUI
import SwiftData

@main
struct PinFolioApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .fontDesign(.rounded)
                .tint(Theme.raspberry)
        }
        .modelContainer(for: Pin.self)
    }
}
