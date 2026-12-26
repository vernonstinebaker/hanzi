import CoreGraphics
import Foundation
import SwiftUI
import Testing
@testable import HanziCore

/// Lets one test read a picture at a time.
///
/// Vision reads on an engine of its own, and several requests at once can
/// leave one of them waiting for an engine that never comes back: the whole
/// suite was seen to hang with its tests running in parallel, and to pass
/// when they ran one at a time. The app reads one picture at a time, so this
/// is a property of the tests and not of the app.
final class ReadingGate: @unchecked Sendable {
    static let shared = ReadingGate()

    private let lock = NSLock()
    private var isReading = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    /// Waits until no other test is reading a picture.
    func enter() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            lock.lock()
            if isReading {
                waiting.append(continuation)
                lock.unlock()
            } else {
                isReading = true
                lock.unlock()
                continuation.resume()
            }
        }
    }

    /// Lets the next test read a picture.
    func leave() {
        var next: CheckedContinuation<Void, Never>?
        lock.lock()
        if waiting.isEmpty {
            isReading = false
        } else {
            next = waiting.removeFirst()
        }
        lock.unlock()
        next?.resume()
    }
}

/// Does the work while no other test is reading a picture.
@MainActor
func readingOnePictureAtATime<T>(_ work: @MainActor () async throws -> T) async rethrows -> T {
    await ReadingGate.shared.enter()
    defer { ReadingGate.shared.leave() }
    return try await work()
}

@Suite("Reading a picture into a worksheet")
@MainActor
struct WorksheetReaderTests {
    @Test("a picture of Chinese becomes a worksheet")
    func aPictureBecomesAWorksheet() async throws {
        let image = try picture("天下田鸟家小桥片")
        let sheet = try await readingOnePictureAtATime { try await WorksheetReader().worksheet(from: image) }

        #expect(sheet.characterCount == 8)
        // The worksheet of a picture keeps the order the characters were
        // written in: they are not filed under a medial.
        #expect(sheet.groups.map(\.group) == [.plain])
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["天", "下", "田", "鸟", "家", "小", "桥", "片"])
    }

    @Test("the pinyin above the characters is left out of the worksheet")
    func thePinyinIsLeftOut() async throws {
        // A photograph of a worksheet carries the pinyin above the characters.
        // It must not end up on the new worksheet as characters of their own.
        let image = try picture("tiān xià tián niǎo\n天下田鸟家小桥片", height: 260)
        let sheet = try await readingOnePictureAtATime { try await WorksheetReader().worksheet(from: image) }

        #expect(sheet.characterCount == 8)
    }

    @Test("the lines of a picture are kept in the text")
    func theLinesAreKept() async throws {
        // The lines of the picture are the lines of the text: a paragraph
        // break in the text is a paragraph break on the worksheet.
        let image = try picture("天下田鸟\n家小桥片", height: 260)
        let read = try await readingOnePictureAtATime { try await WorksheetReader().read(from: image) }

        #expect(read.text.contains("\n"))
        #expect(read.text.contains("天下田鸟"))
        #expect(read.text.contains("家小桥片"))
    }

    @Test("the punctuation of a picture is kept")
    func thePunctuationIsKept() async throws {
        let image = try picture("天下，田鸟。")
        let read = try await readingOnePictureAtATime { try await WorksheetReader().read(from: image) }

        #expect(read.text.contains("，"))
        #expect(read.text.contains("。"))
    }

    private func picture(_ text: String, width: CGFloat = 700, height: CGFloat = 130) throws -> CGImage {
        let renderer = ImageRenderer(
            content: Text(text)
                .font(.system(size: 48))
                .foregroundStyle(.black)
                .frame(width: width, height: height)
                .background(.white)
        )
        renderer.scale = 2
        return try #require(renderer.cgImage)
    }
}
