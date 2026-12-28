import SwiftData
import SwiftUI
import UIKit

/// Collections on the home screen.
struct HomeView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(
        filter: #Predicate<Collection> { $0.deletedAt == nil },
        sort: \Collection.name
    )
    private var collections: [Collection]

    @State private var showingCreate = false
    @State private var renameID: UUID?
    @State private var iconID: UUID?
    @State private var deleteID: UUID?
    @State private var deleteName = ""
    @State private var revealedID: UUID?
    @State private var actionError: String?
    @State private var path = NavigationPath()
    @State private var showingSettings = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if collections.isEmpty {
                    emptyState
                } else {
                    collectionGrid
                }
            }
            .background {
                CollectorPaperBackground()
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .background(HomeTitleColor())
            .navigationTitle("Collector")
            .tint(CollectorChrome.barButton)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        revealedID = nil
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .collectorBarButton()
                    .accessibilityLabel("Settings")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        revealedID = nil
                        showingCreate = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .collectorBarButton()
                    .accessibilityLabel("New collection")
                }
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingCreate) {
                CollectionEditorSheet(purpose: .create)
            }
            .sheet(isPresented: renamePresented) {
                if let collection = collection(for: renameID) {
                    CollectionEditorSheet(purpose: .rename, collection: collection)
                }
            }
            .sheet(isPresented: iconPresented) {
                if let collection = collection(for: iconID) {
                    CollectionEditorSheet(purpose: .changeIcon, collection: collection)
                }
            }
            .alert("Delete this collection?", isPresented: deletePresented) {
                Button("Delete", role: .destructive) { confirmDelete() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("“\(deleteName)” will be removed from your home screen.")
            }
            .alert("Something went wrong", isPresented: errorPresented) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(actionError ?? "")
            }
            .navigationDestination(for: CollectionRoute.self) { route in
                if let collection = collections.first(where: { $0.id == route.collectionID }) {
                    CollectionScreen(collection: collection, path: $path)
                } else {
                    MissingRecordView(title: "Collection removed")
                }
            }
            .navigationDestination(for: FieldsRoute.self) { route in
                if let collection = collections.first(where: { $0.id == route.collectionID }) {
                    FieldConfigurationScreen(collection: collection)
                } else {
                    MissingRecordView(title: "Collection removed")
                }
            }
            .navigationDestination(for: ItemEditRoute.self) { route in
                if let collection = collections.first(where: { $0.id == route.collectionID }) {
                    ItemScreen(collection: collection, itemID: route.itemID)
                } else {
                    MissingRecordView(title: "Collection removed")
                }
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No collections yet", systemImage: "square.stack.3d.up")
        } description: {
            Text("Start a collection for cards, comics, coins, or anything you keep.")
        } actions: {
            Button("New collection") {
                showingCreate = true
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var collectionGrid: some View {
        GeometryReader { proxy in
            ScrollView {
                LazyVGrid(columns: CollectorLayout.columns(for: proxy.size.width), spacing: 16) {
                    gridCards
                }
                .padding(16)
            }
            .scrollContentBackground(.hidden)
        }
    }

    private var gridCards: some View {
        ForEach(collections) { collection in
                    CollectionCard(
                        collection: collection,
                        path: $path,
                        isRevealed: revealedID == collection.id,
                        onReveal: { revealed in
                            revealedID = revealed ? collection.id : nil
                        },
                        onRename: { beginRename(collection) },
                        onChangeIcon: { beginIconChange(collection) },
                        onDelete: { beginDelete(collection) }
                    )
        }
    }

    private var renamePresented: Binding<Bool> {
        Binding(
            get: { renameID != nil },
            set: { if !$0 { renameID = nil } }
        )
    }

    private var iconPresented: Binding<Bool> {
        Binding(
            get: { iconID != nil },
            set: { if !$0 { iconID = nil } }
        )
    }

    private var deletePresented: Binding<Bool> {
        Binding(
            get: { deleteID != nil },
            set: { if !$0 { deleteID = nil } }
        )
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { actionError != nil },
            set: { if !$0 { actionError = nil } }
        )
    }

    private func collection(for id: UUID?) -> Collection? {
        guard let id else { return nil }
        return collections.first { $0.id == id }
    }

    private func beginRename(_ collection: Collection) {
        revealedID = nil
        renameID = collection.id
    }

    private func beginIconChange(_ collection: Collection) {
        revealedID = nil
        iconID = collection.id
    }

    private func beginDelete(_ collection: Collection) {
        revealedID = nil
        deleteName = collection.name
        deleteID = collection.id
    }

    private func confirmDelete() {
        guard let collection = collection(for: deleteID) else { return }
        do {
            try CollectorRepository(context: modelContext).softDelete(collection)
            CollectorHaptics.warning()
        } catch {
            actionError = String(localized: "The collection could not be deleted.")
            CollectorHaptics.error()
        }
    }
}

/// Keeps the large title dark on the cream paper, including when the system is in dark mode.
private struct HomeTitleColor: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.apply()
    }

    final class Controller: UIViewController {
        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            apply()
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            restore()
        }

        func apply() {
            hostingController?.overrideUserInterfaceStyle = .light
        }

        func restore() {
            hostingController?.overrideUserInterfaceStyle = .unspecified
        }

        /// The home stack host. Styling this keeps the large title dark without forcing later screens into light mode.
        private var hostingController: UIViewController? {
            var responder: UIResponder? = view
            while let current = responder {
                if let controller = current as? UIViewController,
                   String(describing: type(of: controller)).contains("NavigationStackHostingController") {
                    return controller
                }
                responder = current.next
            }
            return nil
        }
    }
}

#Preview {
    HomePreview()
}

private struct HomePreview: View {
    private let container: ModelContainer? = try? Persistence.makeContainer(inMemory: true)

    var body: some View {
        if let container {
            HomeView()
                .modelContainer(container)
        }
    }
}
