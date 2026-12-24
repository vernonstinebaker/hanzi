import Foundation
import Testing
@testable import HanziCore

@Suite("The settings")
struct WorksheetSettingsTests {
    @Test("the settings start at the standard ones")
    func startsAtTheStandardOnes() {
        let store = makeStore()

        #expect(store.load() == .standard)
        #expect(store.load().navigation == .continuous)
    }

    @Test("the settings are remembered")
    func theSettingsAreRemembered() {
        let store = makeStore()
        var settings = WorksheetSettings.standard
        settings.navigation = .paged
        settings.swipesTurnPages = false

        store.save(settings)

        #expect(store.load() == settings)
        #expect(store.load().navigation == .paged)
    }

    @Test("a reader starts with the text to read, not a grid")
    func aReaderStartsWithTheText() {
        let settings = WorksheetSettings.standard

        #expect(!settings.showsGrid)
        #expect(settings.showsPinyin)
        #expect(!settings.showsToneColors)
    }

    @Test("the display settings are remembered")
    func theDisplaySettingsAreRemembered() {
        let store = makeStore()
        var settings = WorksheetSettings.standard
        settings.showsGrid = true
        settings.showsPinyin = false
        settings.showsToneColors = true

        store.save(settings)

        #expect(store.load().showsGrid)
        #expect(!store.load().showsPinyin)
        #expect(store.load().showsToneColors)
    }

    @Test("the page setup is remembered")
    func thePageSetupIsRemembered() {
        let store = makeStore()
        var settings = WorksheetSettings.standard
        settings.paperSize = .letter
        settings.characterSize = 48
        settings.showsGridLines = false

        store.save(settings)

        #expect(store.load().paperSize == .letter)
        #expect(store.load().characterSize == 48)
        #expect(store.load().showsGridLines == false)
    }

    /// A store of its own, so that no two tests share their settings.
    private func makeStore() -> SettingsStore {
        let key = "hanzi.tests." + UUID().uuidString
        return SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key)
    }
}
