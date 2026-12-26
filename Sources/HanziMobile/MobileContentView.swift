import HanziCore
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// The text the reader types, and the pictures they bring.
///
/// The bar is a view of its own, so that typing in it does not re-evaluate
/// the page above it.
struct MobileTextInputView: View {
    @Bindable var model: WorksheetSession
    @Binding var pickedItem: PhotosPickerItem?
    let takeAPicture: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !model.status.isEmpty {
                Text(model.status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 12) {
                TextField("Chinese text", text: Binding(
                    get: { model.text },
                    set: { model.type($0) }
                ), axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...3)

                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Image(systemName: "photo")
                }
                .labelStyle(.iconOnly)

                Button {
                    takeAPicture()
                } label: {
                    Image(systemName: "camera")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Take a photo of a page of Chinese")
            }
        }
        .padding(12)
        .background(.bar)
        .overlay {
            if model.isReading {
                ProgressView()
                    .controlSize(.small)
            }
        }
    }
}

/// The phone window: the text fills the screen, the Chinese goes in at the
/// bottom, and a page of Chinese can be photographed or picked from the
/// photo library.
struct MobileContentView: View {
    @State private var model = WorksheetSession()
    @State private var pickedItem: PhotosPickerItem?
    @State private var isTakingAPicture = false
    @State private var isImporting = false
    @State private var isShowingSettings = false
    @State private var isShowingCameraRefused = false

    var body: some View {
        NavigationStack {
            output
                .navigationTitle("Hanzi")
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
                            Label("Display", systemImage: "textformat.size")
                        }
                        if let data = model.pdfData() {
                            ShareLink(item: PDFShareItem(data: data), preview: SharePreview("Hanzi Worksheet")) {
                                Label("Share", systemImage: "square.and.arrow.up")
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
                    Task {
                        if let data = try? await item.loadTransferable(type: Data.self),
                           let image = UIImage(data: data)?.cgImage {
                            await model.read(image: image)
                        }
                    }
                }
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

    /// The texts the reader can choose from.
    private var texts: some View {
        Menu {
            ForEach(TextLibrary.builtIn) { document in
                Button(document.title) { model.choose(document) }
            }
            Divider()
            Button("Import a text file…") { isImporting = true }
        } label: {
            Label("Texts", systemImage: "books.vertical")
        }
    }

    private var output: some View {
        WorksheetPagesView(session: model)
    }
}

/// A PDF that can be shared.
struct PDFShareItem: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { item in
            item.data
        }
        .suggestedFileName("Hanzi Worksheet")
    }
}
