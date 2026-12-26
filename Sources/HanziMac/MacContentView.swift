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
        TextField("Type or paste Chinese…", text: Binding(
            get: { session.text },
            set: { session.type($0) }
        ))
        .textFieldStyle(.plain)
        .font(.system(size: 13))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(0.55), in: .rect(cornerRadius: 7))
        .frame(width: 320)
        .help("Type or paste the Chinese text to read")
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
            .safeAreaInset(edge: .bottom) { statusBanner }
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
                        Label("Open a file…", systemImage: "folder")
                    }
                    .help("Open a picture, a PDF, a Word document or a text file")

                    Menu {
                        ForEach(TextLibrary.builtIn) { document in
                            Button(document.title) { session.choose(document) }
                        }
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
                    // The menu item for the same command is disabled when
                    // there is no worksheet: the toolbar button says so too,
                    // rather than looking as though it will do something.
                    .disabled(session.worksheet == nil)

                    Button {
                        isShowingSettings.toggle()
                    } label: {
                        Label("Page setup", systemImage: "sidebar.right")
                    }
                    .help("Show the page setup")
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
                allowedContentTypes: ImportableFiles.contentTypes,
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    Task { await session.open(file: url) }
                }
            }
            .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers)
            }
    }

    /// What the app says about what just happened, in a banner under the
    /// page.
    ///
    /// The banner has a room of its own, so that it never lies over the
    /// sheet the reader is reading, and it stays until it is dismissed or
    /// something else happens: a message that goes away by itself can go
    /// before it has been read.
    @ViewBuilder
    private var statusBanner: some View {
        if !session.status.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(session.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    // The window is never made taller than it is for the
                    // message under the page. A message that is measured at
                    // no width at all is one character to a line, and a
                    // window that takes its least size from its content
                    // grows to hold it: the first message took the window
                    // from 760 to 1533 points on a screen 923 points tall.
                    .lineLimit(4)
                Spacer(minLength: 12)
                Button {
                    session.status = ""
                } label: {
                    Label("Dismiss", systemImage: "xmark")
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .controlSize(.small)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.bar)
            .overlay(alignment: .top) { Divider() }
        }
    }

    private var output: some View {
        WorksheetPagesView(session: session)
            .background(isDropTargeted ? Color.accentColor.opacity(0.08) : Color.clear)
    }

    /// Reads a file that was dropped on the window.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let url else { return }
            Task { @MainActor in
                await session.open(file: url)
            }
        }
        return true
    }
}
