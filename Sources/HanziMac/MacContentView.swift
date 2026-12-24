import HanziCore
import SwiftUI
import UniformTypeIdentifiers

/// The text the reader types, in the toolbar.
///
/// The field is a view of its own, so that typing in it does not re-evaluate
/// the page below it.
struct MacTextInputView: View {
    @Bindable var session: WorksheetSession

    var body: some View {
        TextField("Type or paste Chinese…", text: $session.text)
            .textFieldStyle(.roundedBorder)
            .font(.system(size: 13))
            .frame(width: 320)
            .help("Type or paste the Chinese text to read")
            .onChange(of: session.text) { _, _ in session.rebuild() }
    }
}

/// The Mac window: the text is read on the page, the display settings are in
/// the inspector, and a picture can be dropped on it.
struct MacContentView: View {
    @Bindable var session: WorksheetSession
    @Binding var isShowingSettings: Bool
    @Binding var isImporting: Bool
    let printWorksheet: () -> Void
    @State private var isDropTargeted = false

    var body: some View {
        output
            .frame(minWidth: 760, minHeight: 560)
            // The window is named after the text being read, not after the
            // settings beside it.
            .navigationTitle(session.windowTitle)
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    MacTextInputView(session: session)
                }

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
                    .help("Choose a text to read")

                    Button {
                        printWorksheet()
                    } label: {
                        Label("Print", systemImage: "printer")
                    }
                    .help("Print the worksheet")

                    Button {
                        isShowingSettings.toggle()
                    } label: {
                        Label("Display", systemImage: "sidebar.right")
                    }
                    .help("Show the display settings")
                }
            }
            .inspector(isPresented: $isShowingSettings) {
                WorksheetSettingsView(session: session, showsDoneButton: false)
                    .inspectorColumnWidth(min: 260, ideal: 300, max: 380)
                    // The pane is opaque, so that nothing behind the window
                    // can colour the edge between the page and the settings.
                    .background(Color(nsColor: .windowBackgroundColor))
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
            .overlay(alignment: .bottom) {
                if !session.status.isEmpty {
                    Text(session.status)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                        .padding(.bottom, 14)
                }
            }
    }

    private var output: some View {
        WorksheetPagesView(session: session)
            .background(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
    }

    /// Reads a file: a picture of Chinese, or a text to read.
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
