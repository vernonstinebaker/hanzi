#!/usr/bin/env swift
// Fetches the text of the Dao De Jing and writes it to Vendor/dao-de-jing.txt.
//
// The text comes from the Chinese Wikisource edition of the Wang Bi
// recension, 道德經 (王弼本). The book itself is by Laozi and long out of
// copyright; the Wikisource transcription is shared under CC BY-SA 4.0.
//
// Wang Bi's commentary is set in angle brackets in that edition and is
// stripped here, so what is left is the bare text of the eighty-one
// chapters. The text is written in traditional characters and converted to
// simplified ones.
//
//     swift Scripts/FetchDaoDeJing.swift

import Foundation

/// The page the text is taken from.
let page = "道德經 (王弼本)"

/// Where the cleaned text is written.
let output = URL(fileURLWithPath: "Vendor/dao-de-jing.txt")

// MARK: - Fetching

/// The address of the plain-text export of the page.
var components = URLComponents(string: "https://zh.wikisource.org/w/api.php")!
components.queryItems = [
    URLQueryItem(name: "action", value: "query"),
    URLQueryItem(name: "prop", value: "extracts"),
    URLQueryItem(name: "explaintext", value: "1"),
    URLQueryItem(name: "format", value: "json"),
    URLQueryItem(name: "formatversion", value: "2"),
    URLQueryItem(name: "redirects", value: "1"),
    URLQueryItem(name: "titles", value: page),
]

let semaphore = DispatchSemaphore(value: 0)
var body = Data()
var failure: String?

URLSession.shared.dataTask(with: components.url!) { data, response, error in
    if let error {
        failure = error.localizedDescription
    } else if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
        failure = "HTTP \(http.statusCode)"
    } else {
        body = data ?? Data()
    }
    semaphore.signal()
}.resume()
semaphore.wait()

guard failure == nil else {
    FileHandle.standardError.write(Data("fetch failed: \(failure!)\n".utf8))
    exit(1)
}

guard
    let json = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
    let query = json["query"] as? [String: Any],
    let pages = query["pages"] as? [[String: Any]],
    let extract = pages.first?["extract"] as? String
else {
    FileHandle.standardError.write(Data("the page could not be read\n".utf8))
    exit(1)
}

// MARK: - Cleaning

/// The Wang Bi commentary, which is written inside these brackets.
private let open = "\u{3008}"
private let close = "\u{3009}"

/// Removes the commentary and the headings, leaving the text of the chapter.
private func clean(_ chapter: String) -> String {
    var text = ""
    var insideCommentary = false
    for line in chapter.split(separator: "\n") {
        var line = String(line)
        if line.hasPrefix("=") { continue }
        if insideCommentary {
            if let end = line.range(of: close) {
                line = String(line[end.upperBound...])
                insideCommentary = false
            } else {
                continue
            }
        }
        while let start = line.range(of: open) {
            let after = line[start.upperBound...]
            if let end = after.range(of: close) {
                line = String(line[..<start.lowerBound]) + String(after[end.upperBound...])
            } else {
                line = String(line[..<start.lowerBound])
                insideCommentary = true
            }
        }
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { continue }
        text += trimmed
    }
    return text
}

/// The eighty-one chapters, in the order they appear in the page.
private func chapters(in extract: String) -> [(heading: String, text: String)] {
    var result: [(heading: String, text: String)] = []
    var heading = ""
    var body: [String] = []

    for line in extract.split(separator: "\n") {
        let line = String(line)
        if line.hasPrefix("=") {
            // Any heading ends the chapter being read: after the last
            // chapter come the colophons and the glossaries, and they are
            // not part of the book.
            if !heading.isEmpty {
                result.append((heading, clean(body.joined(separator: "\n"))))
            }
            let name = line
                .trimmingCharacters(in: CharacterSet(charactersIn: "="))
                .trimmingCharacters(in: .whitespaces)
            // Only the chapters are wanted. The page closes with two
            // glossaries, 老子道經音義 and 老子德經音義.
            heading = name.hasSuffix("章") ? name : ""
            body = []
        } else if !heading.isEmpty {
            body.append(line)
        }
    }
    if !heading.isEmpty {
        result.append((heading, clean(body.joined(separator: "\n"))))
    }
    return result
}

let found = chapters(in: extract)
guard found.count == 81 else {
    FileHandle.standardError.write(Data("expected 81 chapters, found \(found.count)\n".utf8))
    exit(1)
}

// MARK: - Writing

/// The characters as they are written in simplified Chinese.
private func simplified(_ text: String) -> String {
    let mutable = NSMutableString(string: text)
    CFStringTransform(mutable as CFMutableString, nil, "Traditional-Simplified" as CFString, false)
    return mutable as String
}

var out = """
Dao De Jing (道德经), the Wang Bi recension.
Source: Chinese Wikisource, 道德經 (王弼本).
The text of Laozi is in the public domain; the Wikisource transcription is
shared under CC BY-SA 4.0. Wang Bi's commentary is not included.

"""

for (index, chapter) in found.enumerated() {
    out += "\n第\(index + 1)章\n"
    out += simplified(chapter.text) + "\n"
}

try out.write(to: output, atomically: true, encoding: .utf8)
print("chapters: \(found.count) | characters: \(out.count) | written to \(output.path)")
