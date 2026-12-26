#if DEBUG
import HanziCore
import SwiftUI
import UIKit

/// A scripted run of the phone app.
///
/// The app is launched with `--hanzi-script <path>` and a file of steps, one
/// to a line: `text 天下`, `document dao-de-jing`, `settings {…}`,
/// `page 3`, `sheet on`, `zoom in`, `camera`, `open <path>`,
/// `appearance dark`, `wait 1`, `state`, `shot name`, `quit`.
///
/// A `zoom` step is what the Smaller and Larger buttons of Page Setup do;
/// the phone has no menu to send a key to.
///
/// A `shot` step stops until the script outside the app has captured the
/// screen of the Simulator. Nothing of this is in a Release build.
@MainActor
enum MobileSnapshotHarness {
    /// The folder the shots and the log are written to: the documents of the
    /// app, which the script outside can find.
    static var folder: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("hanzi-shots")
    }

    /// Runs the script named on the command line, when there is one.
    static func runIfRequested(
        model: WorksheetSession,
        setShowingSettings: @escaping (Bool) -> Void,
        takeAPicture: @escaping () -> Void
    ) {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--hanzi-script"),
              arguments.indices.contains(index + 1) else { return }

        let path = arguments[index + 1]
        guard let script = try? String(contentsOfFile: path, encoding: .utf8) else {
            log("no script at \(path)")
            return
        }

        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            for line in script.split(separator: "\n") {
                let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
                guard let command = parts.first.map(String.init) else { continue }
                let value = parts.count > 1 ? String(parts[1]) : ""
                await step(
                    command,
                    value: value,
                    model: model,
                    setShowingSettings: setShowingSettings,
                    takeAPicture: takeAPicture
                )
            }
            // The script outside waits for this before it stops the app.
            try? Data().write(to: folder.appendingPathComponent("done"))
            exit(0)
        }
    }

    private static func step(
        _ command: String,
        value: String,
        model: WorksheetSession,
        setShowingSettings: @escaping (Bool) -> Void,
        takeAPicture: @escaping () -> Void
    ) async {
        switch command {
        case "text":
            model.type(value)
        case "document":
            if value == "dao-de-jing" { model.choose(TextLibrary.daoDeJing) }
        case "settings":
            if let data = value.data(using: .utf8),
               let settings = try? JSONDecoder().decode(WorksheetSettings.self, from: data) {
                model.settings = settings
            } else {
                log("settings could not be read: \(value)")
            }
        case "page":
            model.go(to: Int(value) ?? 0)
        case "sheet":
            setShowingSettings(value == "on")
        case "zoom":
            switch value {
            case "in": model.zoomIn()
            case "out": model.zoomOut()
            case "actual": model.zoomToActualSize()
            case "fit": model.zoomToFit()
            default: log("unknown zoom: \(value)")
            }
        case "camera":
            takeAPicture()
        case "open":
            await model.open(file: URL(fileURLWithPath: value))
        case "appearance":
            // The whole device is put into dark or light by the script
            // outside; this puts the windows of the app there, so that a
            // picture taken while the script is still running shows it.
            let style: UIUserInterfaceStyle = value == "dark" ? .dark : .light
            for scene in UIApplication.shared.connectedScenes {
                for window in (scene as? UIWindowScene)?.windows ?? [] {
                    window.overrideUserInterfaceStyle = style
                }
            }
        case "wait":
            try? await Task.sleep(for: .seconds(Double(value) ?? 1))
        case "state":
            log(state(model))
        case "shot":
            await shot(named: value)
        case "quit":
            exit(0)
        default:
            log("unknown step: \(command)")
        }
    }

    /// What the app is showing, so that a step can be checked without a
    /// picture.
    private static func state(_ model: WorksheetSession) -> String {
        let page = model.pages.indices.contains(model.index) ? model.pages[model.index] : nil
        return """
        title=\(model.windowTitle) pages=\(model.pages.count) index=\(model.index) \
        rows=\(page?.worksheet.groups.first?.rows.count ?? 0) \
        grid=\(model.settings.showsGrid) nav=\(model.settings.navigation.rawValue) \
        zoom=\(String(describing: model.settings.zoom)) \
        fitted=\(String(describing: model.fittedScale)) \
        status=\(model.status)
        """
    }

    /// Waits for the script outside the app to capture the screen.
    private static func shot(named name: String) async {
        let ready = folder.appendingPathComponent("\(name).ready")
        let go = folder.appendingPathComponent("\(name).go")
        try? FileManager.default.removeItem(at: go)
        try? Data().write(to: ready)

        for _ in 0..<300 {
            if FileManager.default.fileExists(atPath: go.path) { break }
            try? await Task.sleep(for: .milliseconds(100))
        }
        try? FileManager.default.removeItem(at: ready)
        try? FileManager.default.removeItem(at: go)
    }

    private static func log(_ line: String) {
        let url = folder.appendingPathComponent("log.txt")
        let text = line + "\n"
        if let handle = try? FileHandle(forWritingTo: url) {
            handle.seekToEndOfFile()
            handle.write(Data(text.utf8))
            try? handle.close()
        } else {
            try? text.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
#endif
