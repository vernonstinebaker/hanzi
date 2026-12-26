import CoreGraphics
import SwiftUI
import Testing
@testable import HanziCore

@Suite("Text recognition")
@MainActor
struct TextRecognizerTests {
    @Test("reads Chinese out of a picture")
    func readsChinese() async throws {
        let result = try await readingOnePictureAtATime { try await TextRecognizer().recognize(picture("天下田鸟家小桥片")) }

        #expect(result.lines.count == 1)
        #expect(result.text.contains("天下田鸟家小桥片"))
        // The exact confidence differs between the platforms, but the
        // recogniser must have believed what it read.
        #expect(result.confidence > 0)
    }

    @Test("reads traditional Chinese as well")
    func readsTraditionalChinese() async throws {
        let result = try await readingOnePictureAtATime { try await TextRecognizer(language: .traditional).recognize(picture("天下田鳥家小橋片")) }

        #expect(result.text.contains("天下田鳥家小橋片"))
    }

    @Test("reads each line of a page on its own")
    func readsEachLine() async throws {
        let result = try await readingOnePictureAtATime { try await TextRecognizer().recognize(picture("天下田鸟\n家小桥片", height: 260)) }

        #expect(result.lines.count == 2)
        #expect(result.lines[0].contains("天下田鸟"))
        #expect(result.lines[1].contains("家小桥片"))
    }

    @Test("reads characters that are small on the page")
    func readsSmallCharacters() async throws {
        // A photograph of a page of Chinese holds the characters small in the
        // frame. Vision must not be told to ignore the small ones: what it is
        // told is a fraction of the height of the picture, and these
        // characters are under a tenth of it.
        //
        // The picture is drawn at twice the resolution it used to be, with
        // the characters as small in the frame as they were. The threshold
        // is a fraction of the frame, so this is the same test; but at 36
        // pixels the recogniser of the iOS Simulator cannot tell 鸟 from 乌,
        // and reads the whole line with a confidence of 0.5. At 72 pixels it
        // reads every character, on both platforms.
        let result = try await readingOnePictureAtATime {
            try await TextRecognizer().recognize(
                picture("天下田鸟家小桥片", width: 2800, height: 520, fontSize: 36)
            )
        }

        #expect(result.text.contains("天下田鸟家小桥片"))
    }

    @Test("finds nothing in a blank picture")
    func findsNothingInABlankPicture() async throws {
        let result = try await readingOnePictureAtATime { try await TextRecognizer().recognize(picture("", height: 120)) }

        #expect(result.lines.isEmpty)
        #expect(result.confidence == 0)
    }

    @Test("keeps only the Chinese characters of what was read")
    func keepsOnlyTheChineseCharacters() {
        // Vision reads the pinyin written above the characters as well, and
        // it leaves spaces between the characters of a grid. Neither belongs
        // on the worksheet.
        let result = TextRecognizer.Result(
            lines: ["tiān xià tián niǎo", "天下田鸟家 小 桥 片", "家小桥片"],
            confidence: 1
        )

        #expect(result.characters == "天下田鸟家小桥片家小桥片")
    }

    @Test("keeps the punctuation of what was read")
    func keepsThePunctuation() {
        let result = TextRecognizer.Result(
            lines: ["道可道，非常道。", "名可名，非常名。"],
            confidence: 1
        )

        #expect(result.writing == "道可道，非常道。\n名可名，非常名。")
    }

    @Test("drops the pinyin but keeps the punctuation")
    func dropsThePinyin() {
        let result = TextRecognizer.Result(
            lines: ["tiān xià tián niǎo", "天下田鸟，"],
            confidence: 1
        )

        #expect(result.writing == "天下田鸟，")
    }

    @Test("the recogniser is told to read small text accurately")
    func isToldToReadSmallText() {
        let request = TextRecognizer().makeRequest()

        // A page of Chinese holds its characters small in the frame, and
        // what Vision is told is a fraction of the height of the picture.
        // Whatever Vision does with it, the recogniser says what it means:
        // read text down to a hundredth of the picture.
        #expect(request.minimumTextHeight == 0.01)
        #expect(request.recognitionLevel == .accurate)
    }

    @Test("the recogniser reads the language it was made for, and corrects only when asked")
    func readsItsOwnLanguage() {
        #expect(TextRecognizer().makeRequest().recognitionLanguages == ["zh-Hans"])
        #expect(TextRecognizer(language: .traditional).makeRequest().recognitionLanguages == ["zh-Hant"])
        #expect(TextRecognizer().makeRequest().usesLanguageCorrection == false)
        #expect(TextRecognizer(usesLanguageCorrection: true).makeRequest().usesLanguageCorrection)
    }

    @Test("the language correction stays off by default")
    func correctionIsOffByDefault() {
        #expect(TextRecognizer().usesLanguageCorrection == false)
        #expect(TextRecognizer().language == .simplified)
        #expect(TextRecognizer(language: .traditional).language == .traditional)
    }

    // MARK: - Helpers

    /// A picture of some text, the way a photograph of a page would be.
    private func picture(
        _ text: String,
        width: CGFloat = 700,
        height: CGFloat = 130,
        fontSize: CGFloat = 64
    ) throws -> CGImage {
        let renderer = ImageRenderer(
            content: Text(text)
                .font(.system(size: fontSize))
                .foregroundStyle(.black)
                .frame(width: width, height: height)
                .background(.white)
        )
        renderer.scale = 2
        return try #require(renderer.cgImage)
    }
}
