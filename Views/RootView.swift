import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(AppState.self) private var appState
    @State private var tab = 0

    var body: some View {
        ZStack {
            TabView(selection: $tab) {
                BinderView()
                    .tabItem { Label("Binder", systemImage: "book.closed.fill") }
                    .tag(0)

                HuntListView()
                    .tabItem { Label("Hunt", systemImage: "binoculars.fill") }
                    .tag(1)
            }

            if let pin = appState.celebrationPin {
                CollectCelebrationView(pin: pin) {
                    withAnimation(.easeOut(duration: 0.3)) {
                        appState.celebrationPin = nil
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeOut(duration: 0.25), value: appState.celebrationPin == nil)
    }
}
