import Testing
@testable import HanziCore

@Suite("Turning the pages")
@MainActor
struct PageNavigatorTests {
    @Test("the reader starts on the first page")
    func startsOnTheFirstPage() {
        let navigator = PageNavigator(count: 3)

        #expect(navigator.index == 0)
        #expect(navigator.hasPrevious == false)
        #expect(navigator.hasNext == true)
    }

    @Test("the reader turns to the next page")
    func turnsToTheNextPage() {
        let navigator = PageNavigator(count: 3)

        navigator.goToNext()

        #expect(navigator.index == 1)
    }

    @Test("the reader stops at the last page")
    func stopsAtTheLastPage() {
        let navigator = PageNavigator(count: 2)

        navigator.goToNext()
        navigator.goToNext()

        #expect(navigator.index == 1)
        #expect(navigator.hasNext == false)
    }

    @Test("the reader stops at the first page")
    func stopsAtTheFirstPage() {
        let navigator = PageNavigator(count: 3)

        navigator.goToPrevious()

        #expect(navigator.index == 0)
    }

    @Test("the reader turns back a page")
    func turnsBackAPage() {
        let navigator = PageNavigator(count: 3)

        navigator.goToNext()
        navigator.goToNext()
        navigator.goToPrevious()

        #expect(navigator.index == 1)
    }

    @Test("the reader turns to a page inside the text")
    func turnsToAPageInside() {
        let navigator = PageNavigator(count: 5)

        navigator.go(to: 3)

        #expect(navigator.index == 3)
    }

    @Test("the reader cannot turn past the ends of the text")
    func cannotTurnPastTheEnds() {
        let navigator = PageNavigator(count: 3)

        navigator.go(to: 99)
        #expect(navigator.index == 2)

        navigator.go(to: -5)
        #expect(navigator.index == 0)
    }
}
