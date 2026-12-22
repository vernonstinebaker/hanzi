import HanziCore
import PhotosUI
import SwiftUI

/// The phone window: the Chinese goes in at the top, the worksheet comes out
/// below, and a page of Chinese can be photographed or picked from the photo
/// library.
struct MobileContentView: View {
    @State private var model = WorksheetSession()
    @State private var pickedItem: PhotosPickerItem?
    @State private var isTakingAPicture = false
    @State private var isSharing = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                input
                Divider()
                output
            }
            .navigationTitle("Hanzi")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let data = model.pdfData() {
                        ShareLink(item: PDFShareItem(data: data), preview: SharePreview("Hanzi Worksheet")) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    }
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
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Type or paste Chinese characters", text: $model.text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(1...3)
                .onChange(of: model.text) { model.rebuild() }

            HStack(spacing: 12) {
                PhotosPicker(selection: $pickedItem, matching: .images) {
                    Label("Photo library", systemImage: "photo")
                }

                Button {
                    isTakingAPicture = true
                } label: {
                    Label("Camera", systemImage: "camera")
                }

                if model.isReading {
                    ProgressView()
                }
            }
            .font(.system(size: 15))

            if !model.status.isEmpty {
                Text(model.status)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
    }

    private var output: some View {
        ScrollView {
            if let worksheet = model.worksheet, !worksheet.isEmpty {
                WorksheetView(worksheet: worksheet)
                    .padding(16)
            } else {
                Text("Type some Chinese, or take a picture of a page of Chinese.")
                    .foregroundStyle(.secondary)
                    .padding(40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
