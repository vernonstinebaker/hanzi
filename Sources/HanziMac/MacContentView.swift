import HanziCore
import SwiftUI
import UniformTypeIdentifiers

/// The Mac window: the Chinese goes in at the top, the worksheet comes out
/// below, and a picture can be dropped on it.
struct MacContentView: View {
    @Bindable var session: WorksheetSession
    @State private var isImporting = false
    @State private var isDropTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            input
            Divider()
            output
        }
        .frame(minWidth: 720, minHeight: 520)
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                Task { await session.read(file: url) }
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Type or paste Chinese characters", text: $session.text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15))
                .lineLimit(1...3)
                .onChange(of: session.text) { session.rebuild() }

            HStack(spacing: 10) {
                Button("Read a picture…") { isImporting = true }
                    .disabled(session.isReading)

                if session.isReading {
                    ProgressView().controlSize(.small)
                }

                if !session.status.isEmpty {
                    Text(session.status)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
    }

    private var output: some View {
        ScrollView {
            if let worksheet = session.worksheet, !worksheet.isEmpty {
                WorksheetView(worksheet: worksheet)
                    .padding(20)
            } else {
                Text("Type some Chinese, or drop a picture of Chinese here.")
                    .foregroundStyle(.secondary)
                    .padding(40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
    }

    /// Reads the picture that was dropped on the window.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let url else { return }
            Task { @MainActor in await session.read(file: url) }
        }
        return true
    }
}
