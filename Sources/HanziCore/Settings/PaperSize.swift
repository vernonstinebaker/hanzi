import CoreGraphics
import Foundation

/// The paper a worksheet is printed on.
public enum PaperSize: String, CaseIterable, Sendable, Identifiable, Codable {
    case a4
    case letter
    case a5
    case legal

    public var id: String { rawValue }

    /// The name shown in the settings.
    public var name: LocalizedStringResource {
        switch self {
        case .a4: "A4"
        case .letter: "Letter"
        case .a5: "A5"
        case .legal: "Legal"
        }
    }

    /// The size of the paper, in points.
    public var size: CGSize {
        switch self {
        case .a4: CGSize(width: 595.28, height: 841.89)
        case .letter: CGSize(width: 612, height: 792)
        case .a5: CGSize(width: 419.53, height: 595.28)
        case .legal: CGSize(width: 612, height: 1008)
        }
    }

    /// The width of the paper, in points.
    public var width: CGFloat { size.width }

    /// The height of the paper, in points.
    public var height: CGFloat { size.height }
}
