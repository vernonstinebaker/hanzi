import HanziCore
import SwiftUI
import UniformTypeIdentifiers

/// The text the reader types, and what happened last.
///
/// The field is a view of its own, so that typing in it does not re-evaluate
/// the worksheet below it.
struct MacTextInputView: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Chinese text", text: $session.text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15))
                .lineLimit(1...4)
                .onChange(of: session.text) { _, _ in session.rebuild() }
                .frame(maxWidth: 560)

            if !session.status.isEmpty {
                Text(session.status)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }
}

/// The Mac window: the Chinese goes in at the top, the worksheet comes out
/// below, and a picture can be dropped on it.
struct MacContentView: View {
    @Bindable var session: WorksheetSession
    @Binding var isShowingSettings: Bool
    @Binding var isImporting: Bool
    @State private var isDropTargeted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            MacTextInputView(session: session)
            Divider()
            output
        }
        .frame(minWidth: 720, minHeight: 520)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    isImporting = true
                } label: {
                    Label("Read a picture", systemImage: "photo.on.rectangle")
                }
                .help("Read Chinese from a picture")

                Menu {
                    ForEach(TextLibrary.builtIn) { document in
                        Button(document.title) { session.choose(document) }
                    }
                    Divider()
                    Button("Import a text file…") { isImporting = true }
                } label: {
                    Label("Texts", systemImage: "books.vertical")
                }
                .help("Choose a text to write out")
            }

            ToolbarItem(placement: .secondaryAction) {
                Button {
                    isShowingSettings = true
                } label: {
                    Label("Page Setup", systemImage: "printer")
                }
                .help("Choose the paper, the grid lines, and the size of the characters")
            }
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.image, .plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                open(url)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
        .sheet(isPresented: $isShowingSettings) {
            WorksheetSettingsView(session: session)
        }
    }

    private var output: some View {
        WorksheetPagesView(session: session)
            .background(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
    }

    /// Reads a file: a picture of Chinese, or a text to write out.
    private func open(_ url: URL) {
        switch url.pathExtension.lowercased() {
        case "png", "jpg", "jpeg", "heic", "tif", "tiff", "gif", "bmp", "webp":
            Task { await session.read(file: url) }
        default:
            session.importText(from: url)
        }
    }

    /// Reads the picture that was dropped on the window.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let url else { return }
            Task { @MainActor in
                switch url.pathExtension.lowercased() {
                case "png", "jpg", "jpeg", "heic", "tif", "tiff", "gif", "bmp", "webp":
                    await session.read(file: url)
                default:
                    session.importText(from: url)
                }
            }
        }
        return true
    }
}
