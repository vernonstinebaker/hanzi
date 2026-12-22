import SwiftUI

/// A single 田字格 cell: a square with a dashed cross, holding one character.
public struct WorksheetCellView: View {
    public let cell: WorksheetCell?
    /// Whether the cell is one of the blank practice cells.
    public let isPractice: Bool

    public init(cell: WorksheetCell?, isPractice: Bool = false) {
        self.cell = cell
        self.isPractice = isPractice
    }

    public var body: some View {
        ZStack {
            Rectangle()
                .fill(WorksheetTheme.page)
                .frame(width: WorksheetTheme.cellWidth, height: WorksheetTheme.cellHeight)
                .overlay(
                    Rectangle()
                        .stroke(WorksheetTheme.grid, lineWidth: 1)
                )
                .overlay {
                    // The dashed cross that makes the square a 田字格.
                    Path { path in
                        path.move(to: CGPoint(x: WorksheetTheme.cellWidth / 2, y: 0))
                        path.addLine(to: CGPoint(x: WorksheetTheme.cellWidth / 2, y: WorksheetTheme.cellHeight))
                        path.move(to: CGPoint(x: 0, y: WorksheetTheme.cellHeight / 2))
                        path.addLine(to: CGPoint(x: WorksheetTheme.cellWidth, y: WorksheetTheme.cellHeight / 2))
                    }
                    .stroke(WorksheetTheme.grid.opacity(0.55), style: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                }

            if let cell {
                Text(String(cell.character))
                    .font(WorksheetFonts.character(size: 28))
                    .foregroundStyle(WorksheetTheme.character)
            }
        }
        .frame(width: WorksheetTheme.cellWidth, height: WorksheetTheme.cellHeight)
    }
}

/// One worksheet row: the pinyin written above each cell, then the cells.
public struct WorksheetRowView: View {
    public let row: WorksheetRow
    /// The number of cells the row holds, including empty trailing cells.
    public let cellCount: Int

    public init(row: WorksheetRow, cellCount: Int) {
        self.row = row
        self.cellCount = cellCount
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<cellCount, id: \.self) { index in
                    let cell = index < row.cells.count ? row.cells[index] : nil
                    Text(cell?.pinyin ?? "")
                        .font(WorksheetFonts.pinyin(size: 12))
                        .foregroundStyle(WorksheetTheme.pinyin)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(width: WorksheetTheme.cellWidth, height: WorksheetTheme.pinyinHeight)
                }
            }
            HStack(spacing: 0) {
                ForEach(0..<cellCount, id: \.self) { index in
                    let cell = index < row.cells.count ? row.cells[index] : nil
                    WorksheetCellView(cell: cell)
                }
            }
        }
    }
}

/// A group of characters sharing a medial, with the label in the left margin.
public struct WorksheetGroupView: View {
    public let group: WorksheetGroup
    public let cellCount: Int

    public init(group: WorksheetGroup, cellCount: Int) {
        self.group = group
        self.cellCount = cellCount
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                // The medial is written on the pinyin line, and the caption
                // 介音 beside the characters below it, the way a printed
                // worksheet does it. A worksheet that keeps the source order
                // has no medial to name, so its margin stays blank.
                Text(group.label ?? "")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(WorksheetTheme.label)
                    .frame(width: WorksheetTheme.marginWidth, height: WorksheetTheme.pinyinHeight)

                Text(WorksheetTheme.groupCaption)
                    .font(.system(size: 11))
                    .foregroundStyle(WorksheetTheme.label)
                    .frame(width: WorksheetTheme.marginWidth, height: WorksheetTheme.cellHeight)
            }

            VStack(alignment: .leading, spacing: 0) {
                ForEach(group.rows) { row in
                    WorksheetRowView(row: row, cellCount: cellCount)
                }
            }
        }
    }
}

/// A finished worksheet, rendered as a page.
public struct WorksheetView: View {
    public let worksheet: Worksheet
    /// The number of cells per row.
    public let cellCount: Int
    /// Blank rows added at the end for practice.
    public let practiceRows: Int

    public init(worksheet: Worksheet, cellCount: Int = 8, practiceRows: Int = 2) {
        self.worksheet = worksheet
        self.cellCount = cellCount
        self.practiceRows = practiceRows
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(worksheet.groups) { group in
                WorksheetGroupView(group: group, cellCount: cellCount)
            }

            if practiceRows > 0 {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(0..<practiceRows, id: \.self) { _ in
                        HStack(spacing: 0) {
                            ForEach(0..<cellCount, id: \.self) { _ in
                                WorksheetCellView(cell: nil, isPractice: true)
                            }
                        }
                    }
                }
                .padding(.leading, WorksheetTheme.marginWidth)
            }
        }
        .padding(20)
        .background(WorksheetTheme.page)
    }
}
