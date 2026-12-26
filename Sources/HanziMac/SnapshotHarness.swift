#if DEBUG
import AppKit
import HanziCore
import SwiftUI

/// A scripted run of the real window.
///
/// The app is launched with `--hanzi-script <path>` and a file of steps, one
/// to a line: `text 天下`, `document dao-de-jing`, `settings {…}`,
/// `window 1040 760`, `appearance dark`, `key cmd+=`, `open /path`,
/// `page 3`, `inspector on`, `wait 1`, `menus`, `state`, `shot name`,
/// `quit`.
///
/// A step that sends a key sends it to the real menu bar, the way ⌘= reaches
/// the View menu. A `shot` step stops until the script outside the app has
/// captured the screen, so that what is captured is the state the step left.
/// Nothing of this is in a Release build.
@MainActor
enum SnapshotHarness {
    /// The folder the shots and the log are written to.
    static let folder = URL(fileURLWithPath: "/tmp/hanzi-shots")

    /// Runs the script named on the command line, when there is one.
    static func runIfRequested(
        session: WorksheetSession,
        setShowingSettings: @escaping (Bool) -> Void,
        setImporting: @escaping (Bool) -> Void
    ) {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--hanzi-script"),
              arguments.indices.contains(index + 1) else { return }

        let path = arguments[index + 1]
        guard let script = try? String(contentsOfFile: path, encoding: .utf8) else {
            FileHandle.standardError.write(Data("hanzi: no script at \(path)\n".utf8))
            return
        }

        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        Task { @MainActor in
            // The window needs a moment before it can be resized or keyed.
            try? await Task.sleep(for: .seconds(1.5))
            for line in script.split(separator: "\n") {
                let parts = line.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
                guard let command = parts.first.map(String.init) else { continue }
                let value = parts.count > 1 ? String(parts[1]) : ""
                await step(
                    command,
                    value: value,
                    session: session,
                    setShowingSettings: setShowingSettings,
                    setImporting: setImporting
                )
            }
            NSApp.terminate(nil)
        }
    }

    private static func step(
        _ command: String,
        value: String,
        session: WorksheetSession,
        setShowingSettings: @escaping (Bool) -> Void,
        setImporting: @escaping (Bool) -> Void
    ) async {
        switch command {
        case "text":
            session.text = value
            session.rebuild()
        case "document":
            if value == "dao-de-jing" { session.choose(TextLibrary.daoDeJing) }
        case "settings":
            if let data = value.data(using: .utf8),
               let settings = try? JSONDecoder().decode(WorksheetSettings.self, from: data) {
                session.settings = settings
            } else {
                log("settings could not be read: \(value)")
            }
        case "window":
            let size = value.split(separator: " ").compactMap { Double($0) }
            guard size.count == 2 else { return }
            NSApp.windows.first?.setContentSize(NSSize(width: size[0], height: size[1]))
        case "appearance":
            NSApp.appearance = NSAppearance(named: value == "dark" ? .darkAqua : .aqua)
        case "key":
            send(key: value)
        case "open":
            await session.open(file: URL(fileURLWithPath: value))
        case "page":
            session.go(to: Int(value) ?? 0)
        case "inspector":
            setShowingSettings(value == "on")
        case "import":
            setImporting(value == "on")
        case "wait":
            try? await Task.sleep(for: .seconds(Double(value) ?? 1))
        case "menus":
            log(menuTree())
        case "state":
            log(state(session))
        case "shot":
            await shot(named: value)
        case "capture":
            await capture(named: value)
        case "quit":
            NSApp.terminate(nil)
        default:
            log("unknown step: \(command)")
        }
    }

    /// Sends a key equivalent to the menu bar, the way the key press does.
    private static func send(key: String) {
        var flags: NSEvent.ModifierFlags = []
        var characters = ""
        for part in key.split(separator: "+") {
            switch part.lowercased() {
            case "cmd": flags.insert(.command)
            case "shift": flags.insert(.shift)
            case "opt", "option": flags.insert(.option)
            case "ctrl": flags.insert(.control)
            default: characters = String(part)
            }
        }
        guard let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: flags,
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0,
            context: nil,
            characters: characters,
            charactersIgnoringModifiers: characters,
            isARepeat: false,
            keyCode: 0
        ) else { return }

        let handled = NSApp.mainMenu?.performKeyEquivalent(with: event) ?? false
        log("key \(key) handled=\(handled)")
    }

    /// The menu bar of the app, with the key equivalent of every item.
    private static func menuTree() -> String {
        guard let menu = NSApp.mainMenu else { return "no main menu" }
        var lines: [String] = []
        for item in menu.items {
            lines.append("menu \(item.title)")
            for child in item.submenu?.items ?? [] {
                let shortcut = child.keyEquivalent.isEmpty
                    ? ""
                    : " [\(modifiers(child.keyEquivalentModifierMask))\(child.keyEquivalent)]"
                lines.append("  \(child.title)\(shortcut)\(child.isEnabled ? "" : " (disabled)")")
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func modifiers(_ flags: NSEvent.ModifierFlags) -> String {
        var text = ""
        if flags.contains(.control) { text += "⌃" }
        if flags.contains(.option) { text += "⌥" }
        if flags.contains(.shift) { text += "⇧" }
        if flags.contains(.command) { text += "⌘" }
        return text
    }

    /// What the app is showing, so that a step can be checked without a
    /// picture.
    private static func state(_ session: WorksheetSession) -> String {
        let page = session.pages.indices.contains(session.index) ? session.pages[session.index] : nil
        return """
        title=\(session.windowTitle) pages=\(session.pages.count) index=\(session.index) \
        rows=\(page?.worksheet.groups.first?.rows.count ?? 0) lines=\(page?.worksheet.lines.count ?? 0) \
        zoom=\(String(describing: session.settings.zoom)) paper=\(session.settings.paperSize.rawValue) \
        grid=\(session.settings.showsGrid) nav=\(session.settings.navigation.rawValue) \
        status=\(session.status) windows=\(NSApp.windows.count)
        """
    }

    /// Draws the window of the app, with its title bar and toolbar, into a
    /// picture of its own.
    ///
    /// The screen cannot be captured from outside the app without the
    /// reader's permission, so the window draws itself instead. What is
    /// written is the window as it is on screen: the same views, the same
    /// size, the same state.
    private static func capture(named name: String) async {
        // The window is drawn as it is when the app is in front: a window
        // that is not in front is drawn in the colours of one behind another.
        NSApp.activate(ignoringOtherApps: true)
        // Coming to the front takes a moment, and a picture drawn before the
        // window is in front shows a window that is not in use.
        try? await Task.sleep(for: .milliseconds(400))
        guard let window = NSApp.windows.first(where: { $0.isVisible }) ?? NSApp.windows.first,
              let view = window.contentView?.superview ?? window.contentView else {
            log("capture \(name): no window")
            return
        }
        let bounds = view.bounds
        guard let rep = view.bitmapImageRepForCachingDisplay(in: bounds) else {
            log("capture \(name): no bitmap")
            return
        }
        view.cacheDisplay(in: bounds, to: rep)
        guard let data = rep.representation(using: .png, properties: [:]) else {
            log("capture \(name): no png")
            return
        }
        let url = folder.appendingPathComponent("\(name).png")
        try? data.write(to: url)
        log("capture \(name) size=\(Int(bounds.width))x\(Int(bounds.height)) bytes=\(data.count)")
    }

    /// Waits for the script outside the app to capture the screen.
    private static func shot(named name: String) async {
        let ready = folder.appendingPathComponent("\(name).ready")
        let go = folder.appendingPathComponent("\(name).go")
        try? FileManager.default.removeItem(at: go)
        try? Data().write(to: ready)

        // The capture happens outside the app: this waits for it, and gives
        // up after a while so that a run can never hang.
        for _ in 0..<200 {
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
