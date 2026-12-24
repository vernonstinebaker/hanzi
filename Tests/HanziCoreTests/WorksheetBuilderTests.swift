import Foundation
import Testing
@testable import HanziCore

@Suite("WorksheetBuilder")
struct WorksheetBuilderTests {
    private let builder = WorksheetBuilder()

    // MARK: - Grouping

    @Test("files a character under the medial its final opens with")
    func groupsByMedial() {
        let sheet = builder.build(from: "天下坐全")

        #expect(sheet.groups.map(\.group) == [.i, .u, .ü])
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["天", "下"])
        #expect(sheet.groups[1].rows[0].cells.map(\.character) == ["坐"])
        #expect(sheet.groups[2].rows[0].cells.map(\.character) == ["全"])
    }

    @Test("gives a final with no medial its own group")
    func plainGroup() {
        let sheet = builder.build(from: "妈天下坐全")

        #expect(sheet.groups.map(\.group) == [.plain, .i, .u, .ü])
        #expect(SyllableGroup.plain.label == "a")
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["妈"])
    }

    @Test("orders the groups the way they are taught")
    func groupOrder() {
        let sheet = builder.build(from: "全坐下天妈")

        #expect(sheet.groups.map(\.group) == [.plain, .i, .u, .ü])
    }

    @Test("keeps the source order inside a group")
    func keepsSourceOrderWithinAGroup() {
        let sheet = builder.build(from: "天下鸟")

        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["天", "下", "鸟"])
    }

    @Test("keeps a character that appears more than once")
    func keepsRepeatedCharacters() {
        // The reference sheet writes 穿 twice, once in each of two rows.
        let sheet = builder.build(from: "穿关多穿")

        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["穿", "关", "多", "穿"])
    }

    // MARK: - Rows

    @Test("puts eight characters on a row")
    func eightPerRow() {
        let text = "天田鸟家小桥片两见江莲尖夏边校条年前点亮笑向加变"
        let sheet = builder.build(from: text)

        #expect(sheet.groups[0].rows.map(\.cells.count) == [8, 8, 8])
    }

    @Test("puts the last row short when the characters do not fill it")
    func shortLastRow() {
        let sheet = builder.build(from: "天田鸟家小桥片两见江")

        #expect(sheet.groups[0].rows.map(\.cells.count) == [8, 2])
    }

    @Test("takes the number of characters on a row from the builder")
    func configurableRowLength() {
        let sheet = WorksheetBuilder(charactersPerRow: 4).build(from: "天田鸟家小桥片两见江莲尖")

        #expect(sheet.groups[0].rows.map(\.cells.count) == [4, 4, 4])
    }

    @Test("gives every row on the worksheet its own identity")
    func rowIdentitiesAreUnique() {
        // SwiftUI's ForEach traps on a repeated identity, and the rows of
        // different groups are all numbered from zero.
        let sheet = builder.build(from: ReferenceWorksheet.source)
        let rowIDs = sheet.groups.flatMap(\.rows).map(\.id)

        #expect(Set(rowIDs).count == rowIDs.count)
    }

    @Test("gives every cell on the worksheet its own identity")
    func cellIdentitiesAreUnique() {
        let sheet = builder.build(from: ReferenceWorksheet.source)
        let cellIDs = sheet.groups.flatMap(\.rows).flatMap(\.cells).map(\.id)

        #expect(Set(cellIDs).count == cellIDs.count)
    }

    // MARK: - The reference worksheet

    @Test("reproduces the reference worksheet")
    func reproducesTheReferenceWorksheet() {
        let sheet = builder.build(from: ReferenceWorksheet.source)

        #expect(sheet.groups.map(\.group) == ReferenceWorksheet.groups)
        for group in ReferenceWorksheet.groups {
            #expect(rows(of: sheet, in: group) == ReferenceWorksheet.rows[group])
            #expect(pinyinRows(of: sheet, in: group) == ReferenceWorksheet.pinyinRows[group])
        }
    }

    @Test("counts every character on the reference worksheet")
    func referenceWorksheetCount() {
        let sheet = builder.build(from: ReferenceWorksheet.source)

        #expect(sheet.characterCount == 47)
    }

    // MARK: - Characters without a reading

    @Test("leaves out a character that has no reading")
    func skipsCharactersWithoutReading() {
        let sheet = builder.build(from: "天A下")

        #expect(sheet.characterCount == 2)
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["天", "下"])
    }

    @Test("marks a character that reads differently in another context")
    func marksPolyphonicCharacters() {
        let sheet = builder.build(from: "行天")

        #expect(sheet.groups[0].rows[0].cells[0].isPolyphonic)
        #expect(sheet.groups[0].rows[0].cells[1].isPolyphonic == false)
    }

    // MARK: - The ungrouped worksheet

    @Test("keeps the source order when the worksheet is not grouped")
    func ungroupedKeepsSourceOrder() {
        let sheet = builder.buildUngrouped(from: "坐天全下")

        #expect(sheet.groups.count == 1)
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["坐", "天", "全", "下"])
    }

    @Test("keeps the source order on an ungrouped worksheet")
    func ungroupedKeepsTheSourceOrder() {
        // An ungrouped worksheet is not filed under any medial: the text
        // stays in the order it was written.
        let sheet = builder.buildUngrouped(from: "坐天全下")

        #expect(sheet.groups.count == 1)
        #expect(sheet.groups[0].rows[0].cells.map(\.character) == ["坐", "天", "全", "下"])
    }

    // MARK: - The punctuation and the lines of the text

    @Test("writes the punctuation with the character it follows")
    func writesThePunctuation() {
        let sheet = builder.buildUngrouped(from: "道可道，非常道。")
        let cells = sheet.groups[0].rows[0].cells

        // A comma is not a cell of its own: it is written after the
        // character before it.
        #expect(cells.map(\.character) == ["道", "可", "道", "非", "常", "道"])
        #expect(cells.map(\.trailing) == ["", "", "，", "", "", "。"])
    }

    @Test("a punctuation that opens a line belongs to the line before")
    func aPunctuationAtTheStartOfALineBelongsToTheLineBefore() {
        // A line break between a character and its comma must not leave the
        // comma alone at the start of a row.
        let sheet = builder.buildUngrouped(from: "天下\n，田鸟")

        let lines = sheet.lines.map { $0.cells.map(\.character) }
        #expect(lines == [["天", "下"], ["田", "鸟"]])
        #expect(sheet.lines[0].cells.map(\.trailing) == ["", "，"])
    }

    @Test("a punctuation never opens a row")
    func aPunctuationNeverOpensARow() {
        let sheet = WorksheetBuilder(charactersPerRow: 2).buildUngrouped(from: "天下田，鸟")

        for row in sheet.groups[0].rows {
            #expect(!row.cells.isEmpty)
            #expect(row.cells[0].character != "，")
        }
    }

    @Test("a line of the text starts a new row")
    func aLineStartsANewRow() {
        let sheet = builder.buildUngrouped(from: "天下\n日月")

        #expect(sheet.groups[0].rows.map { $0.cells.map(\.character) } == [["天", "下"], ["日", "月"]])
    }

    @Test("leaves no empty cell at the end of a row")
    func leavesNoEmptyCell() {
        let sheet = builder.buildUngrouped(from: "天下")

        #expect(sheet.groups[0].rows.map(\.cells.count) == [2])
    }

    @Test("fills a row to the width of the paper")
    func fillsARowToTheWidth() {
        let sheet = WorksheetBuilder(charactersPerRow: 4).buildUngrouped(from: "天下田鸟家小桥片")

        #expect(sheet.groups[0].rows.map(\.cells.count) == [4, 4])
    }

    // MARK: - Helpers

    private func rows(of sheet: Worksheet, in group: SyllableGroup) -> [String] {
        sheet.groups.first { $0.group == group }?.rows.map { String($0.cells.map(\.character)) } ?? []
    }

    private func pinyinRows(of sheet: Worksheet, in group: SyllableGroup) -> [String] {
        sheet.groups.first { $0.group == group }?.rows.map { $0.cells.map(\.pinyin).joined(separator: " ") } ?? []
    }
}

/// The reference worksheet, transcribed from the printed sheet.
///
/// The sheet groups characters by 介音 — the medial the final opens with — and
/// lays them out eight to a row. These are its groups, its rows of characters,
/// and the pinyin written above them.
private enum ReferenceWorksheet {
    /// Every character on the sheet, in the order the sheet lists them.
    static let source = "天下田鸟家小桥片两见江莲尖夏边校条年前点亮笑向加变坐火花画桌穿关多黄果作双国昨左短串快挂活穿全"

    static let groups: [SyllableGroup] = [.i, .u, .ü]

    static let rows: [SyllableGroup: [String]] = [
        .i: ["天下田鸟家小桥片", "两见江莲尖夏边校", "条年前点亮笑向加", "变"],
        .u: ["坐火花画桌穿关多", "黄果作双国昨左短", "串快挂活穿"],
        .ü: ["全"],
    ]

    static let pinyinRows: [SyllableGroup: [String]] = [
        .i: [
            "tiān xià tián niǎo jiā xiǎo qiáo piàn",
            "liǎng jiàn jiāng lián jiān xià biān xiào",
            "tiáo nián qián diǎn liàng xiào xiàng jiā",
            "biàn",
        ],
        .u: [
            "zuò huǒ huā huà zhuō chuān guān duō",
            "huáng guǒ zuò shuāng guó zuó zuǒ duǎn",
            "chuàn kuài guà huó chuān",
        ],
        .ü: ["quán"],
    ]
}
