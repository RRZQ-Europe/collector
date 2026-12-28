import SwiftUI

/// Sync switch, server details, and the connection check.
struct SettingsView: View {
    @Environment(SyncCoordinator.self) private var coordinator
    @Environment(\.dismiss) private var dismiss
    @State private var keyDraft = ""

    var body: some View {
        @Bindable var coordinator = coordinator
        NavigationStack {
            Form {
                Section {
                    Toggle("Sync", isOn: $coordinator.isEnabled)
                    if coordinator.isEnabled {
                        Picker("Sync with", selection: $coordinator.backend) {
                            ForEach(SyncBackend.allCases) { backend in
                                Text(backend.label).tag(backend)
                            }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityLabel("Sync with")
                    }
                } footer: {
                    Text("Sync stays off until you turn it on. Your collections remain on this device either way.")
                }

                if coordinator.isEnabled && coordinator.backend == .rest {
                    Section("Server") {
                        TextField("Server URL", text: $coordinator.serverURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .accessibilityLabel("Server URL")
                        if coordinator.hasUserKey {
                            Text("A user key is saved on this device.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            Button("Remove saved key", role: .destructive) {
                                coordinator.clearUserKey()
                                keyDraft = ""
                            }
                        } else {
                            SecureField("User key", text: $keyDraft)
                                .accessibilityLabel("User key")
                        }
                    }

                    Section {
                        Button {
                            storeKey()
                            Task { await coordinator.testConnection() }
                        } label: {
                            if coordinator.isTesting {
                                ProgressView()
                            } else {
                                Text("Test connection")
                            }
                        }
                        .disabled(coordinator.isTesting)
                        if let message = coordinator.connectionMessage {
                            Text(message)
                                .foregroundStyle(coordinator.connectionSucceeded ? Color.green : Color.red)
                        }
                    } footer: {
                        Text("Test connection calls the server’s alive check.")
                    }

                    Section {
                        LabeledContent("Last sync", value: lastSyncText)
                        Text(coordinator.statusMessage)
                            .foregroundStyle(.secondary)
                        Button("Sync now") {
                            storeKey()
                            coordinator.syncNow()
                        }
                        .disabled(coordinator.phase == .syncing)
                    }
                }

                if coordinator.isEnabled && coordinator.backend == .iCloud {
                    Section {
                        Text(coordinator.iCloudAccount)
                            .foregroundStyle(.secondary)
                        if let error = coordinator.iCloudError {
                            Text(error)
                                .font(.footnote)
                                .foregroundStyle(.red)
                        }
                        LabeledContent("Last sync", value: iCloudLastSyncText)
                        Button("Sync now") {
                            coordinator.syncNow()
                        }
                        .disabled(coordinator.phase == .syncing)
                    }
                    .onAppear { coordinator.refreshICloudAccount() }
                }

                Section {
                    Text("")
                        .frame(height: 0)
                        .accessibilityHidden(true)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                } footer: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("by RRZQ")
                        Text("for setup sync, check:")
                        Link("https://github.com/RRZQ-Europe/collector", destination: Self.siteURL)
                    }
                    .font(.footnote)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .tint(CollectorChrome.barButton)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        storeKey()
                        dismiss()
                    }
                    .collectorBarButton()
                }
            }
        }
    }

    private static let siteURL = URL(string: "https://github.com/RRZQ-Europe/collector")!

    private var lastSyncText: String {
        formatted(coordinator.lastSync)
    }

    private var iCloudLastSyncText: String {
        formatted(coordinator.iCloudLastSync)
    }

    private func formatted(_ date: Date?) -> String {
        guard let date else { return String(localized: "Never") }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    private func storeKey() {
        let trimmed = keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        coordinator.setUserKey(trimmed)
        keyDraft = ""
    }
}
