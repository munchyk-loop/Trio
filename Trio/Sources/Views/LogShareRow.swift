import SwiftUI

struct LogShareRow: View {
    let title: LocalizedStringKey
    var footnote: LocalizedStringKey?
    let kinds: [LogExport.Kind]
    let logExport: LogExport?

    @State private var isPreparing = false
    @State private var file: URL?
    @State private var sharedFile: SharedFile?
    @State private var showError = false

    var body: some View {
        VStack(alignment: .leading) {
            Menu {
                if let kind = kinds.first, kinds.count == 1 {
                    dateRangeButtons(for: kind)
                } else {
                    ForEach(kinds, id: \.self) { kind in
                        Menu(kind.label) {
                            dateRangeButtons(for: kind)
                        }
                    }
                }
            } label: {
                if isPreparing {
                    LabeledContent {
                        ProgressView()
                    } label: {
                        Text(title)
                    }
                } else {
                    Label(title, systemImage: "square.and.arrow.up")
                }
            }
            .disabled(isPreparing || logExport == nil || kinds.isEmpty)
            .accessibilityHint("Your Nightscout address, passwords and device serial numbers are removed.")

            if let footnote {
                Text(footnote).font(.footnote).foregroundStyle(.secondary)
            }
        }
        // item: hands the file to the sheet; isPresented: could build it before file was set and share nothing
        .sheet(item: $sharedFile, onDismiss: discardFile) { shared in
            // The share sheet takes seconds to build on device; keep the spinner until it shows
            ShareSheet(activityItems: [shared.url])
                .presentationDetents([.large])
                .onAppear { isPreparing = false }
        }
        .alert("Could not prepare logs", isPresented: $showError) {
            Button("OK", role: .cancel) {}
        }
    }

    @ViewBuilder private func dateRangeButtons(for kind: LogExport.Kind) -> some View {
        Button("Last 24 Hours") { share(kind, days: 1) }
        Button("Last 3 Days") { share(kind, days: 3) }
        Button("Last 7 Days") { share(kind, days: 7) }
    }

    private func share(_ kind: LogExport.Kind, days: Int) {
        guard !isPreparing, let logExport else { return }
        isPreparing = true
        Task { @MainActor in
            do {
                let url = try await logExport.makeFile(kind, days: days)
                file = url
                sharedFile = SharedFile(url: url)
            } catch {
                isPreparing = false
                warning(.ui, "Preparing logs for sharing failed", error: error)
                showError = true
            }
        }
    }

    private func discardFile() {
        isPreparing = false
        guard let file else { return }
        self.file = nil
        Task.detached(priority: .utility) {
            LogExport.discard(file)
        }
    }
}

private struct SharedFile: Identifiable {
    let url: URL
    var id: URL { url }
}

private extension LogExport.Kind {
    var label: LocalizedStringKey {
        switch self {
        case .all: return "All Logs"
        case .pump: return "Pump Logs"
        case .cgm: return "CGM Logs"
        }
    }
}
