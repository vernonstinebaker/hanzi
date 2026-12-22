import HanziCore
import SwiftUI
import UniformTypeIdentifiers

/// The Mac window: the Chinese goes in at the top, the worksheet comes out
/// below, and a picture can be dropped on it.
struct MacContentView: View {
    @State private var model = WorksheetSession()
    @State private var isImporting = false
    @State private var isExporting = false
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
                Task { await model.read(file: url) }
            }
        }
        .fileExporter(
            isPresented: $isExporting,
            document: PDFDocument(data: currentPDF()),
            contentType: .pdf,
            defaultFilename: "Hanzi Worksheet"
        ) { result in
            if case .failure(let error) = result {
                model.status = "The PDF could not be saved: \(error.localizedDescription)"
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers)
        }
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Type or paste Chinese characters", text: $model.text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 15))
                .lineLimit(1...3)
                .onChange(of: model.text) { model.rebuild() }

            HStack(spacing: 10) {
                Button("Read a picture…") { isImporting = true }
                    .disabled(model.isReading)

                Button("Save PDF…") { isExporting = true }
                    .disabled(model.worksheet?.isEmpty ?? true)

                if model.isReading {
                    ProgressView().controlSize(.small)
                }

                if !model.status.isEmpty {
                    Text(model.status)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
    }

    private var output: some View {
        ScrollView {
            if let worksheet = model.worksheet, !worksheet.isEmpty {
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

    private func currentPDF() -> Data {
        guard let worksheet = model.worksheet else { return Data() }
        return (try? WorksheetPDF.data(for: worksheet)) ?? Data()
    }

    /// Reads the picture that was dropped on the window.
    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let url else { return }
            Task { @MainActor in await model.read(file: url) }
        }
        return true
    }
}
