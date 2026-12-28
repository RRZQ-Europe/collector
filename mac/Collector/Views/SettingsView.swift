import SwiftUI

/// Sync switch, server details, and the connection check.
struct SettingsView: View {
    @Environment(SyncCoordinator.self) private var coordinator
    @Environment(\.dismiss) private var dismiss
    var onClose: (() -> Void)? = nil
    @State private var keyDraft = ""

    var body: some View {
        @Bindable var coordinator = coordinator
        VStack(spacing: 0) {
            CollectorPanelHeader(title: String(localized: "Settings")) {
                Button("Done") {
                    storeKey()
                    if let onClose {
                        onClose()
                    } else {
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
            Form {
                Section {
                    Toggle("Sync", isOn: $coordinator.isEnabled)
                    if coordinator.isEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Sync with")
                                .foregroundStyle(.secondary)
                            Picker("Sync with", selection: $coordinator.backend) {
                                ForEach(SyncBackend.allCases) { backend in
                                    Text(backend.label).tag(backend)
                                }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .accessibilityLabel("Sync with")
                        }
                        .padding(.vertical, 2)
                    }
                } footer: {
                    wrappingFooter("Sync stays off until you turn it on. Your collections remain on this device either way.")
                }

                if coordinator.isEnabled && coordinator.backend == .rest {
                    Section("Server") {
                        TextField("Server URL", text: $coordinator.serverURL)
                            .autocorrectionDisabled()
                            .accessibilityLabel("Server URL")
                        if coordinator.hasUserKey {
                            Text("A user key is saved on this device.")
                                .font(.callout)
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
                                    .controlSize(.small)
                            } else {
                                Text("Test connection")
                            }
                        }
                        .disabled(coordinator.isTesting)
                        if let message = coordinator.connectionMessage {
                            Text(message)
                                .foregroundStyle(coordinator.connectionSucceeded ? Color.green : Color.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } footer: {
                        wrappingFooter("Test connection calls the server’s alive check.")
                    }

                    Section {
                        LabeledContent("Last sync", value: lastSyncText)
                        Text(coordinator.statusMessage)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Sync now") {
                            storeKey()
                            coordinator.syncNow()
                        }
                        .disabled(coordinator.phase == .syncing)
                    }
                }

                if coordinator.isEnabled && coordinator.backend == .iCloud {
                    Section("iCloud") {
                        Text(coordinator.iCloudAccount)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if let error = coordinator.iCloudError {
                            Text(error)
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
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
                    VStack(alignment: .leading, spacing: 2) {
                        Text("by RRZQ")
                        Text("for setup sync, check:")
                        Link("github.com/RRZQ-Europe/collector", destination: Self.siteURL)
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
        }
        .background(CollectorPaperBackground())
        .tint(CollectorChrome.barButton)
        .frame(minWidth: 520, idealWidth: 560, minHeight: 560, idealHeight: 640)
    }

    private func wrappingFooter(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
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
