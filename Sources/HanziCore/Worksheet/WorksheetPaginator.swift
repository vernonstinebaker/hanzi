import Foundation

/// Cuts the text of a page into sheets of paper.
///
/// A sheet holds as many rows of the practice worksheet as fit on the paper,
/// and as much of the reading column as fits beside them: whichever runs out
/// first ends the sheet. Both are counted on the paper, so the sheet on the
/// screen and the page that comes out of the printer are the same sheet, and
/// a text of any length is drawn as sheets of paper rather than as one page
/// that grows.
struct WorksheetPaginator {
    /// The layout the sheets are cut to.
    let layout: WorksheetLayout
    /// The builder that reads the text and cuts its rows.
    let builder: WorksheetBuilder

    /// The sheets the text of one page is cut into.
    ///
    /// - Parameters:
    ///   - annotated: the characters of the page, already read.
    ///   - title: the heading of the page, empty when it has none.
    ///   - source: the text the page was written from.
    func sheets(of annotated: [AnnotatedCharacter], title: String, source: String) -> [WorksheetPage] {
        let paper = layout.onPaper
        let isTitled = !title.isEmpty
        let rows = builder.rows(of: annotated, charactersPerRow: paper.cellsPerRow)
        guard !rows.isEmpty else { return [] }

        let mostRows = isTitled ? paper.rowsPerPageAfterHeading : paper.rowsPerPage
        let room = paper.rowsHeight(heading: isTitled)

        var sheets: [[WorksheetBuilder.Row]] = []
        var current: [WorksheetBuilder.Row] = []
        for row in rows {
            if !current.isEmpty {
                let candidate = current + [row]
                if candidate.count > mostRows || readingHeight(of: candidate) > room {
                    sheets.append(current)
                    current = []
                }
            }
            current.append(row)
        }
        if !current.isEmpty { sheets.append(current) }

        let characters = annotated.filter { $0.syllable != nil }
        let count = sheets.count
        return sheets.enumerated().map { number, sheet in
            let ids = Set(sheet.flatMap(\.cells).map(\.id))
            return WorksheetPage(
                id: number,
                title: sheetTitle(title, number: number, of: count),
                worksheet: Worksheet(
                    groups: [
                        WorksheetGroup(
                            id: 0,
                            group: .plain,
                            rows: sheet.enumerated().map { WorksheetRow(id: $0.offset, cells: $0.element.cells) }
                        )
                    ],
                    lines: readingLines(of: sheet).enumerated().map {
                        WorksheetLine(id: $0.offset, cells: $0.element)
                    },
                    characters: characters.filter { ids.contains($0.id) },
                    source: source
                )
            )
        }
    }

    /// The heading of a sheet: the heading of the page, and which sheet of
    /// how many it is when the page is cut into more than one.
    ///
    /// A sheet that says only "（2）" looks as though the text was cut off:
    /// "（2/3）" says that it goes on, and where it ends.
    private func sheetTitle(_ title: String, number: Int, of count: Int) -> String {
        guard !title.isEmpty, count > 1, number > 0 else { return title }
        return "\(title)（\(number + 1)/\(count)）"
    }

    /// The rows of the reading column a sheet is written in: the cells of
    /// each line of the text, wrapped to the width of the column.
    private func readingLines(of sheet: [WorksheetBuilder.Row]) -> [[WorksheetCell]] {
        var lines: [[WorksheetCell]] = []
        var line: [WorksheetCell] = []

        for row in sheet {
            if row.startsLine, !line.isEmpty {
                lines += layout.onPaper.readingRows(of: line)
                line = []
            }
            line += row.cells
        }
        if !line.isEmpty { lines += layout.onPaper.readingRows(of: line) }
        return lines
    }

    /// The height the reading column takes on the paper, for a sheet of rows.
    private func readingHeight(of sheet: [WorksheetBuilder.Row]) -> CGFloat {
        let rows = readingLines(of: sheet).count
        guard rows > 0 else { return 0 }
        let paper = layout.onPaper
        return CGFloat(rows) * paper.readingUnitHeight + CGFloat(rows - 1) * paper.readingLineSpacing
    }
}
