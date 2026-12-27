import HanziCore
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// The square a button of the bar of the phone can be hit in: a photo and
/// a camera are small marks, and a small mark is a small thing to hit.
///
/// It is a constant of the file rather than of the view, because the label
/// of a photo picker is a closure that may be called from anywhere.
private let barHitTarget: CGFloat = 44

/// The text the reader types, the pictures they bring, and the two things
/// the app does with them.
///
/// The bar is a view of its own, so that typing in it does not re-evaluate
/// the page above it.
struct MobileTextInputView: View {
    @Bindable var model: WorksheetSession
    @Binding var pickedItem: PhotosPickerItem?
    let takeAPicture: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // The page to read and the worksheet to write in are the two
            // things the app does, and they are said in words here: a
            // reader should not have to find them behind an icon.
            Picker("Show", selection: $model.settings.showsGrid) {
                Text("Read").tag(false)
                Text("Worksheet").tag(true)
            }
            .pickerStyle(.segmented)

            // What the app is doing, in the line that says what it has done.
            // A progress indicator laid over the bar said nothing about what
            // it was waiting for.
            if model.isReading {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Reading the picture…")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } else if !model.status.isEmpty {
                Text(model.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 8) {
                TextField("Chinese text", text: $model.typedText, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .lineLimit(1...3)

                if !model.text.isEmpty {
                    Button {
                        model.typedText = ""
                    } label: {
                        Label("Clear the text", systemImage: "xmark.circle.fill")
                            .labelStyle(.iconOnly)
                            .foregroundStyle(.secondary)
                            .frame(width: barHitTarget, height: barHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                }

                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Label("Choose a photo of Chinese text", systemImage: "photo")
                        .labelStyle(.iconOnly)
                        .frame(width: barHitTarget, height: barHitTarget)
                        .contentShape(Rectangle())
                }
                // Nothing is brought in while a picture is being read: the
                // reader is not left waiting for one picture to be read
                // before they can hand over another.
                .disabled(model.isReading)

                Button {
                    takeAPicture()
                } label: {
                    Label("Take a photo of a page of Chinese", systemImage: "camera")
                        .labelStyle(.iconOnly)
                        .frame(width: barHitTarget, height: barHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .disabled(model.isReading)
            }
        }
        .padding(12)
        // On a tablet the field and the two buttons stay a comfortable
        // width, and are centred: a phone bar stretched across a tablet
        // sends the eye from one edge of the screen to the other.
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}

/// The phone window: the text fills the screen, the Chinese goes in at the
/// bottom, and a page of Chinese can be photographed or picked from the
/// photo library.
struct MobileContentView: View {
    // The app starts with nothing on the page: the empty canvas says what
    // the app is for and what to do first.
    @State private var model = WorksheetSession(text: "")
    @State private var pickedItem: PhotosPickerItem?
    @State private var isTakingAPicture = false
    @State private var isImporting = false
    @State private var isShowingSettings = false
    @State private var isShowingCameraRefused = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        NavigationStack {
            output
                // The name of the text being read, so that a reader who has
                // opened one knows which it is.
                .navigationTitle(model.documentName)
                .navigationBarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom) {
                    MobileTextInputView(
                        model: model,
                        pickedItem: $pickedItem,
                        takeAPicture: takeAPicture
                    )
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        texts
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            isShowingSettings = true
                        } label: {
                            Label("Page Setup", systemImage: "slider.horizontal.3")
                        }
                        // The PDF is written when it is shared, and the
                        // button is there when there are pages to write.
                        if !model.pages.isEmpty {
                            ShareLink(
                                item: PDFShareItem(render: { model.pdfData() }),
                                preview: SharePreview("Hanzi Worksheet")
                            ) {
                                Label("Share or print the worksheet as a PDF", systemImage: "square.and.arrow.up")
                            }
                        }
                    }
                }
                .fileImporter(
                    isPresented: $isImporting,
                    allowedContentTypes: ImportableFiles.contentTypes,
                    allowsMultipleSelection: false
                ) { result in
                    if case .success(let urls) = result, let url = urls.first {
                        Task { await model.open(file: url) }
                    }
                }
                .fullScreenCover(isPresented: $isTakingAPicture) {
                    CameraPicker { image in
                        guard let cgImage = image.cgImage else { return }
                        Task { await model.read(image: cgImage) }
                    }
                    .ignoresSafeArea()
                }
                .onChange(of: pickedItem) { _, item in
                    guard let item else { return }
                    read(item)
                }
                // A message that is only drawn is a message a reader who is
                // listening never gets.
                .announcesStatus(model.status)
        }
        .alert("Hanzi needs the camera", isPresented: $isShowingCameraRefused) {
            Button("Open Settings") { CameraAuthorization.openSettings() }
            Button("Not Now", role: .cancel) {}
        } message: {
            Text("Hanzi reads Chinese from a photo you take, and the photo never leaves this device. Turn the camera on in Settings to take one.")
        }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack {
                WorksheetSettingsView(session: model)
                    .navigationTitle("Page Setup")
            }
            // On a phone the page setup comes up half way, where the reader
            // can still see the page it sets up, and can be pulled to the
            // whole screen. On a tablet it is a sheet of its own size.
            .presentationDetents(horizontalSizeClass == .compact ? [.medium, .large] : [.large])
            .presentationDragIndicator(horizontalSizeClass == .compact ? .visible : .automatic)
        }
        .task {
            #if DEBUG
            MobileSnapshotHarness.runIfRequested(
                model: model,
                setShowingSettings: { isShowingSettings = $0 },
                takeAPicture: takeAPicture
            )
            #endif
        }
    }

    /// Takes a photo of a page of Chinese.
    ///
    /// The camera is asked for here, and nowhere else: the app never asks for
    /// it until the reader wants to take a photo. When it has been refused,
    /// the app says what to do instead of showing a black screen.
    private func takeAPicture() {
        Task {
            switch await CameraAuthorization.request() {
            case .authorized:
                isTakingAPicture = true
            case .denied:
                isShowingCameraRefused = true
            case .unavailable:
                model.status = "This device has no camera. Choose a picture from the photo library instead."
            }
        }
    }

    /// Reads the picture the reader picked from the photo library.
    private func read(_ item: PhotosPickerItem) {
        // The picker hands the same picture over again if it is asked
        // twice, so it is taken once and read once.
        pickedItem = nil
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    model.pictureCouldNotBeOpened()
                    return
                }
                guard let image = UIImage(data: data)?.cgImage else {
                    model.pictureCouldNotBeRead()
                    return
                }
                await model.read(image: image)
            } catch {
                model.pictureCouldNotBeOpened()
            }
        }
    }

    /// The texts the reader can choose from, and the files they can open.
    private var texts: some View {
        Menu {
            ForEach(TextLibrary.builtIn) { document in
                Button(document.title) { model.choose(document) }
            }
            Divider()
            // One name for opening a file, and it says what a file may be:
            // the reader who has a PDF or a photo has no reason to look for
            // it under a name that says text.
            Button("Open a File…") { isImporting = true }
        } label: {
            Label("Texts", systemImage: "books.vertical")
        }
    }

    private var output: some View {
        WorksheetPagesView(session: model) { emptyActions }
    }

    /// What the empty canvas offers to do about having nothing on it: the
    /// controls the canvas names, where the reader is looking.
    private var emptyActions: some View {
        Menu {
            ForEach(TextLibrary.builtIn) { document in
                Button(document.title) { model.choose(document) }
            }
            Divider()
            Button("Open a File…") { isImporting = true }
        } label: {
            Label("Texts", systemImage: "books.vertical")
        }
        .buttonStyle(.borderedProminent)
    }
}

/// The worksheet as a PDF that can be shared.
///
/// The PDF is written when it is asked for, and not before: a text of a
/// hundred and fifty pages is a long thing to draw every time the bar of the
/// window is drawn.
struct PDFShareItem: Transferable {
    /// Writes the worksheet as a PDF. It is called on the main actor, where
    /// the pages are.
    let render: @MainActor @Sendable () -> Data?

    /// The worksheet could not be written.
    enum Failure: Error {
        case cannotWrite
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { item in
            guard let data = await MainActor.run(body: { item.render() }) else {
                throw Failure.cannotWrite
            }
            return data
        }
        .suggestedFileName("Hanzi Worksheet")
    }
}
