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

    @Test("the zoom is remembered")
    func theZoomIsRemembered() {
        let store = makeStore()
        var settings = WorksheetSettings.standard
        settings.zoom = 1.5

        store.save(settings)

        #expect(store.load().zoom == 1.5)
    }

    @Test("settings written before there was a zoom still load")
    func oldSettingsStillLoad() throws {
        let key = "hanzi.tests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: key))
        // The settings as they were written before the page could be zoomed.
        let old = """
        {"navigation":"paged","swipesTurnPages":false,"paperSize":"letter",\
        "characterSize":48,"showsGridLines":false,"showsGrid":true,\
        "showsPinyin":false,"showsToneColors":true}
        """
        defaults.set(Data(old.utf8), forKey: key)

        let settings = SettingsStore(defaults: defaults, key: key).load()

        #expect(settings.paperSize == .letter)
        #expect(settings.characterSize == 48)
        #expect(settings.showsGrid)
        #expect(!settings.showsPinyin)
        #expect(settings.zoom == nil)
    }

    @Test("the ways of showing the pages are named for what they do")
    func theWaysOfShowingThePagesAreNamed() {
        #expect(String(localized: NavigationMode.continuous.name) == "Scroll")
        #expect(String(localized: NavigationMode.paged.name) == "Paged")
    }

    /// A store of its own, so that no two tests share their settings.
    private func makeStore() -> SettingsStore {
        let key = "hanzi.tests." + UUID().uuidString
        return SettingsStore(defaults: UserDefaults(suiteName: key)!, key: key)
    }
}
