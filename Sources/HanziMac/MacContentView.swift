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
        // The field is the one the system draws in a toolbar, with no
        // background of its own: a field that is styled by hand does not
        // match the fields of the other apps beside it.
        TextField("Type or paste Chinese…", text: $session.typedText)
            .textFieldStyle(.roundedBorder)
            .frame(minWidth: 180, idealWidth: 300, maxWidth: 420)
            .help("Type or paste the Chinese text to read")
    }
}

/// The Mac window: the text is read on the page, the display settings are in
/// the inspector, and a file or a piece of text can be dropped on it.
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
                        Label("Open a File…", systemImage: "folder")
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
                    .disabled(!session.commandAvailability.canPrint)

                    Button {
                        isShowingSettings.toggle()
                    } label: {
                        Label("Page Setup", systemImage: "sidebar.right")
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
            .onDrop(of: [.fileURL, .text], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers)
            }
            // A message that is only drawn is a message a reader who is
            // listening never gets.
            .announcesStatus(session.status)
            // The menus act on the window in front: the window says what its
            // commands may do, and the menus are told when that changes.
            .focusedSceneValue(\.commandAvailability, session.commandAvailability)
    }

    /// What the app says about what just happened, in a banner under the
    /// page.
    ///
    /// The banner has a room of its own, so that it never lies over the
    /// sheet the reader is reading, and it stays until it is dismissed or
    /// something else happens: a message that goes away by itself can go
    /// before it has been read. It is there while a picture or a PDF is
    /// being read, too, with a progress indicator beside the words: the
    /// window is not doing nothing.
    @ViewBuilder
    private var statusBanner: some View {
        if session.isReading || !session.status.isEmpty {
            HStack(alignment: .center, spacing: 12) {
                if session.isReading {
                    ProgressView()
                        .controlSize(.small)
                    Text("Reading the text…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if !session.status.isEmpty {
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
                }

                Spacer(minLength: 12)

                if !session.status.isEmpty {
                    Button {
                        session.status = ""
                    } label: {
                        Label("Dismiss", systemImage: "xmark")
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .controlSize(.small)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.bar)
            .overlay(alignment: .top) { Divider() }
        }
    }

    private var output: some View {
        WorksheetPagesView(session: session) { emptyActions }
            .overlay {
                if isDropTargeted { dropIndicator }
            }
    }

    /// What the empty canvas offers to do about having nothing on it: the
    /// controls the canvas names, where the reader is looking.
    private var emptyActions: some View {
        HStack(spacing: 12) {
            Menu {
                ForEach(TextLibrary.builtIn) { document in
                    Button(document.title) { session.choose(document) }
                }
            } label: {
                Label("Texts", systemImage: "books.vertical")
            }

            Button("Open a File…") { isImporting = true }
        }
    }

    /// What the window shows while a file or a piece of text is over it.
    ///
    /// A tint over the whole window says that something is happening; it
    /// does not say what may be dropped, or where. The outline says both.
    private var dropIndicator: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .strokeBorder(Color.accentColor, lineWidth: 2)
            .padding(10)
            .overlay {
                Label("Drop a file or text to read it", systemImage: "arrow.down.doc")
                    .font(.headline)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: .capsule)
            }
            .allowsHitTesting(false)
    }

    /// Reads a file or a piece of text that was dropped on the window.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                Task { @MainActor in
                    await session.open(file: url)
                }
            }
            return true
        }

        // Text that is dragged from another app is text to read, like text
        // that is pasted into the field.
        if provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
            _ = provider.loadObject(ofClass: NSString.self) { text, _ in
                guard let text = text as? String else { return }
                Task { @MainActor in
                    session.type(text)
                }
            }
            return true
        }

        return false
    }
}
