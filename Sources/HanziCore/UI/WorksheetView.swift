import SwiftUI

/// A single 田字格 cell: a square with a dashed cross, holding one character.
public struct WorksheetCellView: View {
    public let cell: WorksheetCell?
    /// Whether the cell is one of the blank practice cells.
    public let isPractice: Bool
    /// The layout the cell is drawn in.
    public let layout: WorksheetLayout

    public init(cell: WorksheetCell?, isPractice: Bool = false, layout: WorksheetLayout = .standard) {
        self.cell = cell
        self.isPractice = isPractice
        self.layout = layout
    }

    public var body: some View {
        ZStack {
            Rectangle()
                .fill(WorksheetTheme.page)
                .frame(width: layout.cellWidth, height: layout.cellHeight)
                .overlay {
                    if layout.showsGridLines {
                        Rectangle()
                            .stroke(WorksheetTheme.grid, lineWidth: 1)
                    }
                }
                .overlay {
                    if layout.showsGridLines {
                        // The dashed cross that makes the square a 田字格.
                        Path { path in
                            path.move(to: CGPoint(x: layout.cellWidth / 2, y: 0))
                            path.addLine(to: CGPoint(x: layout.cellWidth / 2, y: layout.cellHeight))
                            path.move(to: CGPoint(x: 0, y: layout.cellHeight / 2))
                            path.addLine(to: CGPoint(x: layout.cellWidth, y: layout.cellHeight / 2))
                        }
                        .stroke(WorksheetTheme.grid.opacity(0.55), style: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                    }
                }

            if let cell {
                Text(String(cell.character))
                    .font(WorksheetFonts.character(size: layout.characterFontSize))
                    .foregroundStyle(WorksheetTheme.character)
            }
        }
        .frame(width: layout.cellWidth, height: layout.cellHeight)
    }
}

/// One worksheet row: the cells, then the pinyin written under them.
public struct WorksheetRowView: View {
    public let row: WorksheetRow
    /// The number of cells the row holds, including empty trailing cells.
    public let cellCount: Int
    /// The layout the row is drawn in.
    public let layout: WorksheetLayout

    public init(row: WorksheetRow, cellCount: Int, layout: WorksheetLayout = .standard) {
        self.row = row
        self.cellCount = cellCount
        self.layout = layout
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(0..<cellCount, id: \.self) { index in
                    let cell = index < row.cells.count ? row.cells[index] : nil
                    WorksheetCellView(cell: cell, layout: layout)
                }
            }
            HStack(spacing: 0) {
                ForEach(0..<cellCount, id: \.self) { index in
                    let cell = index < row.cells.count ? row.cells[index] : nil
                    Text(cell?.pinyin ?? "")
                        .font(WorksheetFonts.pinyin(size: layout.pinyinFontSize))
                        .foregroundStyle(WorksheetTheme.pinyin)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(width: layout.cellWidth, height: layout.pinyinHeight)
                }
            }
        }
        .padding(.bottom, layout.rowSpacing)
    }
}

/// A group of characters sharing a medial.
public struct WorksheetGroupView: View {
    public let group: WorksheetGroup
    public let cellCount: Int
    /// The layout the group is drawn in.
    public let layout: WorksheetLayout

    public init(group: WorksheetGroup, cellCount: Int, layout: WorksheetLayout = .standard) {
        self.group = group
        self.cellCount = cellCount
        self.layout = layout
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(group.rows) { row in
                WorksheetRowView(row: row, cellCount: cellCount, layout: layout)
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
    /// The layout the worksheet is drawn in.
    public let layout: WorksheetLayout

    public init(
        worksheet: Worksheet,
        cellCount: Int? = nil,
        practiceRows: Int = 2,
        layout: WorksheetLayout = .standard
    ) {
        self.worksheet = worksheet
        self.cellCount = cellCount ?? layout.cellsPerRow
        self.practiceRows = practiceRows
        self.layout = layout
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18 * layout.scale) {
            ForEach(worksheet.groups) { group in
                WorksheetGroupView(group: group, cellCount: cellCount, layout: layout)
            }

            if practiceRows > 0 {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(0..<practiceRows, id: \.self) { _ in
                        HStack(spacing: 0) {
                            ForEach(0..<cellCount, id: \.self) { _ in
                                WorksheetCellView(cell: nil, isPractice: true, layout: layout)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, layout.margin * layout.scale)
        .padding(.bottom, layout.margin * layout.scale)
        .background(WorksheetTheme.page)
    }
}
