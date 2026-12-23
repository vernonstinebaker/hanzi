import Foundation

/// The texts that ship with the app.
public enum TextLibrary {
    /// The Dao De Jing, in its eighty-one chapters.
    public static let daoDeJing = TextDocument(
        id: "dao-de-jing",
        title: "道德经",
        pages: DaoDeJingData.chapters.enumerated().map { index, text in
            TextPage(id: index, title: "第\(index + 1)章", text: text)
        }
    )

    /// The texts the reader can choose from without importing anything.
    public static let builtIn: [TextDocument] = [daoDeJing]
}
