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
        // The app is started by its binary from a job, not by a reader
        // double-clicking it: it comes to the front itself, as an app that
        // is opened does.
        NSApp.activate()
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
            await send(key: value)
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
        case "menuinfo":
            log(menuInfo())
        case "validate":
            updateAllMenus()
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

    /// Sends a key equivalent the way a key press does.
    ///
    /// A key press reaches the app that is in front, and the menu bar of that
    /// app is asked first; a key equivalent that no menu item takes is then
    /// offered to the window in front. The log says which items carry the
    /// key and whether each of them is offered, so that a key which does
    /// nothing says why: an item that is disabled matches the key and does
    /// not act.
    private static func send(key: String) async {
        var flags: NSEvent.ModifierFlags = []
        var characters = ""
        for part in key.split(separator: "+") {
            switch part.lowercased() {
            case "cmd": flags.insert(.command)
            case "shift": flags.insert(.shift)
            case "opt", "option": flags.insert(.option)
            case "ctrl": flags.insert(.control)
            case "left": characters = String(UnicodeScalar(NSLeftArrowFunctionKey)!)
            case "right": characters = String(UnicodeScalar(NSRightArrowFunctionKey)!)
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

        // A key is pressed in the app that is in front: an app behind another
        // one is not the app being used, and its menu bar has not been
        // validated.
        NSApp.windows.first?.makeKeyAndOrderFront(nil)
        NSRunningApplication.current.activate(options: [.activateAllWindows])
        try? await Task.sleep(for: .milliseconds(600))
        log(
            "activate: active=\(NSApp.isActive) key=\(NSApp.keyWindow != nil) "
            + "main=\(NSApp.mainWindow != nil) front=\(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "none")"
        )

        for candidate in candidates(for: event) {
            log("candidate \(candidate)")
        }
        let menu = NSApp.mainMenu?.performKeyEquivalent(with: event) ?? false
        let window = menu ? false : (NSApp.keyWindow?.performKeyEquivalent(with: event) ?? false)
        log("key \(key) handled=\(menu || window) menu=\(menu) window=\(window)")
    }

    /// The menu items that carry the key that was sent, and whether each of
    /// them is offered.
    private static func candidates(for event: NSEvent) -> [String] {
        guard let menu = NSApp.mainMenu else { return [] }
        let characters = event.charactersIgnoringModifiers ?? ""
        let sent = event.modifierFlags.intersection([.command, .option, .shift, .control])
        var found: [String] = []

        func walk(_ menu: NSMenu, under path: String) {
            for item in menu.items {
                let name = path.isEmpty ? item.title : path + " > " + item.title
                let mask = item.keyEquivalentModifierMask
                    .intersection([.command, .option, .shift, .control])
                if !item.keyEquivalent.isEmpty, item.keyEquivalent == characters, mask == sent {
                    found.append("\(name) enabled=\(item.isEnabled) action=\(item.action != nil)")
                }
                if let submenu = item.submenu { walk(submenu, under: name) }
            }
        }
        walk(menu, under: "")
        return found
    }

    /// What AppKit knows about the menu bar: whether it validates its own
    /// items, and whether the items carry a target and an action.
    private static func menuInfo() -> String {
        guard let menu = NSApp.mainMenu else { return "no main menu" }
        var lines: [String] = []

        func walk(_ menu: NSMenu, under path: String) {
            lines.append("menuinfo \(path.isEmpty ? "main" : path) autoenables=\(menu.autoenablesItems)")
            for item in menu.items where !item.title.isEmpty {
                let name = path.isEmpty ? item.title : path + " > " + item.title
                lines.append("  item \(name) enabled=\(item.isEnabled) target=\(item.target != nil) action=\(item.action != nil)")
                if let submenu = item.submenu { walk(submenu, under: name) }
            }
        }
        walk(menu, under: "")
        return lines.joined(separator: "\n")
    }

    /// Asks AppKit to validate the menu bar, as it does when the app comes to
    /// the front or a menu is about to be shown.
    private static func updateAllMenus() {
        func walk(_ menu: NSMenu) {
            menu.update()
            for item in menu.items {
                if let submenu = item.submenu { walk(submenu) }
            }
        }
        if let menu = NSApp.mainMenu { walk(menu) }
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
        status=\(session.status) windows=\(NSApp.windows.count) \
        active=\(NSApp.isActive) key=\(NSApp.keyWindow != nil)
        """
    }

    /// Writes a picture of the window of the app, with its title bar and
    /// toolbar, to a file of its own.
    ///
    /// What is written is the window as the window server has it: the pixels
    /// that are on the screen, with the same views, the same size and the
    /// same state. The window server is asked for them directly, which needs
    /// no permission from the reader.
    ///
    /// Where the window server cannot be asked, the window draws itself
    /// instead. That is a drawing of the views rather than a picture of the
    /// window: it leaves out the row backgrounds and the unfilled track of
    /// the controls of a grouped form, so it is the second choice.
    private static func capture(named name: String) async {
        // The window is drawn as it is when the app is in front: a window
        // that is not in front is drawn in the colours of one behind another.
        NSApp.activate()
        // Coming to the front takes a moment, and a picture drawn before the
        // window is in front shows a window that is not in use.
        try? await Task.sleep(for: .milliseconds(400))
        guard let window = NSApp.windows.first(where: { $0.isVisible }) ?? NSApp.windows.first else {
            log("capture \(name): no window")
            return
        }

        if let image = windowServerImage(of: window) {
            let representation = NSBitmapImageRep(cgImage: image)
            guard let data = representation.representation(using: .png, properties: [:]) else {
                log("capture \(name): no png")
                return
            }
            let url = folder.appendingPathComponent("\(name).png")
            try? data.write(to: url)
            log("capture \(name) how=window-server size=\(image.width)x\(image.height) bytes=\(data.count)")
            return
        }

        guard let view = window.contentView?.superview ?? window.contentView else {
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
        log("capture \(name) how=cache-display size=\(Int(bounds.width))x\(Int(bounds.height)) bytes=\(data.count)")
    }

    /// The window as the window server has it, or nothing when it cannot be
    /// asked.
    ///
    /// The function that does this is not available to Swift in the SDK of
    /// this system, so it is looked up by its name and called through a
    /// function type of the shape it has. It is the only way to ask the
    /// window server for the pixels of a window from inside the app without
    /// the reader's permission, and what comes back is the window at twice
    /// its size in points, title bar and toolbar included.
    private static func windowServerImage(of window: NSWindow) -> CGImage? {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else {
            return nil
        }
        typealias Copy = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> CGImage?
        let copy = unsafeBitCast(symbol, to: Copy.self)
        // The options were tried on the Air: the window itself (8), its
        // bounds without the frame the window server would draw around it
        // (1), and the resolution of the screen (4).
        return copy(CGRect.null, 8, UInt32(window.windowNumber), 1 | 4)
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

    static func log(_ line: String) {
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
