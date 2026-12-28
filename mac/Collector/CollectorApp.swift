import SwiftData
import SwiftUI

@main
struct CollectorApp: App {
    private let container: ModelContainer?

    init() {
        CollectorChrome.applyBarButtonColor()
        container = try? Persistence.makeContainer()
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                RootView(container: container)
            } else {
                ContentUnavailableView(
                    "Could not open your library",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Collector could not open the data stored on this Mac.")
                )
            }
        }
        .defaultSize(width: 1180, height: 780)
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Collection") {
                    NotificationCenter.default.post(name: .collectorNewCollection, object: nil)
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") {
                    NotificationCenter.default.post(name: .collectorOpenSettings, object: nil)
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

private struct RootView: View {
    let container: ModelContainer
    @State private var coordinator: SyncCoordinator
    @Environment(\.scenePhase) private var scenePhase

    init(container: ModelContainer) {
        self.container = container
        _coordinator = State(initialValue: SyncCoordinator(context: container.mainContext))
    }

    var body: some View {
        HomeView()
            .frame(minWidth: 760, minHeight: 540)
            .modelContainer(container)
            .environment(coordinator)
            .overlay(alignment: .bottom) {
                if coordinator.phase == .syncing {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Syncing")
                            .font(.footnote)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
                    .padding(.bottom, 12)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Syncing")
                }
            }
            .task {
                SyncCenter.shared.attach(coordinator)
                coordinator.syncAfterActivation()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    coordinator.syncAfterActivation()
                }
            }
    }
}
