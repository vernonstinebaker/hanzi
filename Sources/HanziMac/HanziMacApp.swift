import SwiftUI

@main
struct HanziMacApp: App {
    var body: some Scene {
        WindowGroup("Hanzi") {
            MacContentView()
        }
        .defaultSize(width: 900, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
    }
}
