import SwiftData
import SwiftUI

struct CollectionRoute: Hashable {
    let collectionID: UUID
}

struct FieldsRoute: Hashable {
    let collectionID: UUID
}

/// Items in one collection, as a grid or a list.
struct CollectionScreen: View {
    let collection: Collection
    @Binding var path: NavigationPath

    @Environment(\.modelContext) private var modelContext

    @State private var items: [Item] = []
    @State private var fields: [FieldDefinition] = []
    @State private var snapshots: [ItemSnapshot] = []
    @State private var searchText = ""
    @State private var statusFilter: ItemStatusFilter = .all
    @State private var sort: ItemSort = .name
    @State private var mode: CollectionDisplayMode = .grid
    @State private var didLoadMode = false
    @State private var isLoading = true
    @State private var actionError: String?
    @State private var totalDraft = ""
    @FocusState private var totalFocused: Bool

    private let preferences = CollectionPreferences()

    var body: some View {
        VStack(spacing: 0) {
            filterBar
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            CollectorPaperBackground()
        }
        .scrollContentBackground(.hidden)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .preferredColorScheme(.light)
        .navigationTitle(collection.name)
        .navigationBarTitleDisplayMode(.inline)
        .tint(CollectorChrome.barButton)
        .searchable(text: $searchText, prompt: "Search items")
        .toolbar { toolbar }
        .simultaneousGesture(modeSwipe)
        .animation(.snappy, value: mode)
        .onAppear {
            if !didLoadMode {
                mode = preferences.displayMode(for: collection.id)
                didLoadMode = true
            }
            reload()
        }
        .alert("Something went wrong", isPresented: errorPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(actionError ?? "")
        }
    }

    private var filterBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("Show", selection: $statusFilter) {
                ForEach(ItemStatusFilter.allCases) { filter in
                    Text(filter.label).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            Text(counterText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityLabel(counterText)
            if showsTotalInSet {
                totalInSetRow
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && snapshots.isEmpty {
            ProgressView("Loading items")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if snapshots.isEmpty {
            emptyCollection
        } else if visibleSnapshots.isEmpty {
            emptyResults
        } else if mode == .grid {
            itemGrid
        } else {
            itemList
        }
    }

    private var emptyCollection: some View {
        ContentUnavailableView {
            Label("No items yet", systemImage: "square.grid.2x2")
        } description: {
            Text("Add the first item in \(collection.name).")
        } actions: {
            Button("Add item") { openItem(nil) }
        }
    }

    private var emptyResults: some View {
        Group {
            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ContentUnavailableView {
                    Label("No items with this status", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("Try All, or add an item with this status.")
                }
            } else {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    private var showsTotalInSet: Bool {
        fields.contains { $0.key == FieldCatalog.totalInSet && $0.isEnabled }
    }

    private var totalInSetRow: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text("Total in set")
                Spacer(minLength: 8)
                TextField("Not set", text: $totalDraft)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 88)
                    .focused($totalFocused)
                    .accessibilityLabel("Total in set")
            }
            .font(.subheadline)
            Text("Used for every item. Changing it updates the whole set.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .onChange(of: totalFocused) { _, focused in
            if !focused { commitTotal() }
        }
    }

    private var itemGrid: some View {
        GeometryReader { proxy in
            ScrollView {
                LazyVGrid(columns: CollectorLayout.columns(for: proxy.size.width), spacing: 16) {
                    ForEach(visibleSnapshots) { snapshot in
                        Button {
                            openItem(snapshot.id)
                        } label: {
                            ItemGridCard(content: snapshot.content, photoData: snapshot.thumbnail)
                        }
                        .buttonStyle(.plain)
                        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                        .accessibilityHint("Shows item details")
                    }
                }
                .padding()
            }
            .scrollContentBackground(.hidden)
        }
    }

    private var itemList: some View {
        List {
            ForEach(visibleSnapshots) { snapshot in
                Button {
                    openItem(snapshot.id)
                } label: {
                    ItemListRow(content: snapshot.content, photoData: snapshot.thumbnail)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Shows item details")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        delete(snapshot.item)
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    Button {
                        toggleStatus(snapshot.item)
                    } label: {
                        Label(
                            snapshot.status == .owned ? String(localized: "Wanted") : String(localized: "Owned"),
                            systemImage: snapshot.status == .owned ? "star" : "checkmark"
                        )
                    }
                    .tint(snapshot.status == .owned ? .orange : .green)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Fields") {
                path.append(FieldsRoute(collectionID: collection.id))
            }
            .collectorBarButton()
            Menu {
                Picker("Sort", selection: $sort) {
                    ForEach(ItemSort.allCases) { option in
                        Text(option.label).tag(option)
                    }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
            }
            .collectorBarButton()
            .accessibilityLabel("Sort")
            Button {
                setMode(mode == .grid ? .list : .grid)
            } label: {
                Image(systemName: mode == .grid ? "list.bullet" : "square.grid.2x2")
            }
            .collectorBarButton()
            .accessibilityLabel(mode == .grid ? "Show as list" : "Show as grid")
            .accessibilityHint("Switches between a photo grid and a list")
            Button {
                openItem(nil)
            } label: {
                Image(systemName: "plus")
            }
            .collectorBarButton()
            .accessibilityLabel("Add item")
        }
        ToolbarItemGroup(placement: .keyboard) {
            Spacer()
            Button("Done") { totalFocused = false }
        }
    }

    private var modeSwipe: some Gesture {
        DragGesture(minimumDistance: 140)
            .onEnded { value in
                guard value.startLocation.x > 32 else { return }
                let dx = value.translation.width
                let dy = value.translation.height
                guard abs(dx) > 140, abs(dx) > abs(dy) * 1.6 else { return }
                setMode(dx < 0 ? .list : .grid)
            }
    }

    private var counterText: String {
        let owned = items.filter { $0.status == .owned }.count
        let wanted = items.filter { $0.status == .wanted }.count
        let ownedText = String(localized: "\(owned) owned")
        let wantedText = String(localized: "\(wanted) wanted")
        return "\(ownedText), \(wantedText)"
    }

    private var visibleSnapshots: [ItemSnapshot] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = snapshots.filter { snapshot in
            if let status = statusFilter.status, snapshot.status != status {
                return false
            }
            guard !query.isEmpty else { return true }
            return snapshot.searchBlob.localizedStandardContains(query)
        }
        let order = ItemCardBuilder.sorted(matched.map(\.sortable), by: sort)
        let byID = Dictionary(uniqueKeysWithValues: matched.map { ($0.id, $0) })
        return order.compactMap { byID[$0.id] }
    }

    private func openItem(_ itemID: UUID?) {
        path.append(ItemEditRoute(collectionID: collection.id, itemID: itemID))
    }

    private func setMode(_ newMode: CollectionDisplayMode) {
        guard mode != newMode else { return }
        CollectorHaptics.selection()
        withAnimation(.snappy) {
            mode = newMode
        }
        preferences.setDisplayMode(newMode, for: collection.id)
    }

    private func reload() {
        let repository = CollectorRepository(context: modelContext)
        defer { isLoading = false }
        do {
            fields = try repository.fetchFields(for: collection.id)
            items = try repository.fetchItems(in: collection.id)
            snapshots = makeSnapshots(items: items, fields: fields)
            if !totalFocused {
                totalDraft = collection.totalInSet.map(ItemFieldFormatter.plain) ?? ""
            }
            actionError = nil
        } catch {
            actionError = String(localized: "The items could not be loaded.")
            CollectorHaptics.error()
        }
    }

    private func makeSnapshots(items: [Item], fields: [FieldDefinition]) -> [ItemSnapshot] {
        let cardFields = ItemCardBuilder.fields(from: fields)
        let yearEnabled = cardFields.contains { $0.key == FieldCatalog.year && $0.isEnabled }
        let numberEnabled = cardFields.contains { $0.key == FieldCatalog.itemNumber && $0.isEnabled }
        return items.map { item in
            var values = ItemCardBuilder.values(on: item, fields: fields)
            if let total = collection.totalInSet {
                values[FieldCatalog.totalInSet] = ItemCardBuilder.Value(
                    stringValue: nil,
                    numberValue: total,
                    dateValue: nil,
                    boolValue: nil
                )
            }
            let content = ItemCardBuilder.content(fields: cardFields, values: values)
            let thumbnail = content.showsPhoto ? item.mainPhoto?.thumbnailData : nil
            return ItemSnapshot(
                item: item,
                content: content,
                thumbnail: (thumbnail?.isEmpty == false) ? thumbnail : nil,
                searchBlob: ItemCardBuilder.searchBlob(fields: cardFields, values: values),
                sortable: ItemCardBuilder.Sortable(
                    id: item.id,
                    createdAt: item.createdAt,
                    name: content.name == "Untitled" ? "" : content.name,
                    year: yearEnabled ? values[FieldCatalog.year]?.numberValue : nil,
                    number: numberEnabled ? values[FieldCatalog.itemNumber]?.numberValue : nil,
                    status: item.status
                )
            )
        }
    }

    private func commitTotal() {
        let parsed = ItemFieldFormatter.parseNumber(totalDraft)
        guard parsed != collection.totalInSet else { return }
        do {
            try CollectorRepository(context: modelContext).setTotalInSet(parsed, on: collection)
            CollectorHaptics.success()
            reload()
        } catch {
            actionError = String(localized: "The total could not be saved.")
            CollectorHaptics.error()
        }
    }

    private func delete(_ item: Item) {
        let repository = CollectorRepository(context: modelContext)
        do {
            try repository.softDelete(item)
            CollectorHaptics.warning()
            reload()
        } catch {
            actionError = String(localized: "The item could not be deleted.")
            CollectorHaptics.error()
        }
    }

    private func toggleStatus(_ item: Item) {
        let repository = CollectorRepository(context: modelContext)
        do {
            try repository.setStatus(item.status == .owned ? .wanted : .owned, on: item)
            CollectorHaptics.selection()
            reload()
        } catch {
            actionError = String(localized: "The status could not be changed.")
            CollectorHaptics.error()
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(
            get: { actionError != nil },
            set: { if !$0 { actionError = nil } }
        )
    }
}

/// Card text and a thumbnail, prepared once so filtering a large collection stays light.
private struct ItemSnapshot: Identifiable {
    var item: Item
    var content: ItemCardBuilder.Content
    var thumbnail: Data?
    var searchBlob: String
    var sortable: ItemCardBuilder.Sortable

    var id: UUID { item.id }
    var status: ItemStatus { item.status }
}
