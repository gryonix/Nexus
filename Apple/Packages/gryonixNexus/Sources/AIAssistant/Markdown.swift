import Foundation

public enum MarkdownBlock: Equatable, Sendable {
    case paragraph(String)
    case heading(Int, String)
    case code(language: String, text: String)
    case bullets([String])
    case numbered([String])
    case quote(String)
}

/// Block parser; an open fence runs on.
public enum MarkdownBlocks {
    public static func parse(_ text: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        var paragraph: [String] = []
        var lines = text.components(separatedBy: "\n")[...]
        func flush() {
            if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: "\n"))) }
            paragraph = []
        }
        while let line = lines.popFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("```") {
                flush()
                blocks.append(fence(language: String(trimmed.dropFirst(3)), lines: &lines))
            } else if let item = listItem(trimmed) {
                flush()
                append(item, to: &blocks)
            } else if let heading = heading(trimmed) {
                flush()
                blocks.append(heading)
            } else if trimmed.hasPrefix(">") {
                flush()
                blocks.append(.quote(String(trimmed.dropFirst()).trimmingCharacters(in: .whitespaces)))
            } else if trimmed.isEmpty {
                flush()
            } else {
                paragraph.append(trimmed)
            }
        }
        flush()
        return blocks
    }

    private static func fence(language: String, lines: inout ArraySlice<String>) -> MarkdownBlock {
        var body: [String] = []
        while let next = lines.popFirst() {
            if next.trimmingCharacters(in: .whitespaces).hasPrefix("```") { break }
            body.append(next)
        }
        return .code(language: language.trimmingCharacters(in: .whitespaces),
                     text: body.joined(separator: "\n"))
    }

    private static func heading(_ line: String) -> MarkdownBlock? {
        let level = line.prefix { $0 == "#" }.count
        guard (1...6).contains(level), line.dropFirst(level).hasPrefix(" ") else { return nil }
        return .heading(level, line.dropFirst(level).trimmingCharacters(in: .whitespaces))
    }

    private static func listItem(_ line: String) -> (ordered: Bool, text: String)? {
        for marker in ["- ", "* ", "+ "] where line.hasPrefix(marker) {
            return (false, String(line.dropFirst(2)))
        }
        let digits = line.prefix { $0.isNumber }
        guard !digits.isEmpty, line.dropFirst(digits.count).hasPrefix(". ") else { return nil }
        return (true, String(line.dropFirst(digits.count + 2)))
    }

    private static func append(_ item: (ordered: Bool, text: String), to blocks: inout [MarkdownBlock]) {
        switch (blocks.last, item.ordered) {
        case (.bullets(let items)?, false):
            blocks[blocks.count - 1] = .bullets(items + [item.text])
        case (.numbered(let items)?, true):
            blocks[blocks.count - 1] = .numbered(items + [item.text])
        default:
            blocks.append(item.ordered ? .numbered([item.text]) : .bullets([item.text]))
        }
    }
}

public extension MarkdownBlocks {
    /// JSON objects the model invented become plain paragraphs
    static func readable(_ blocks: [MarkdownBlock]) -> [MarkdownBlock] {
        blocks.flatMap { block -> [MarkdownBlock] in
            guard case .code(_, let text) = block, let values = jsonTexts(text) else { return [block] }
            return values.map { MarkdownBlock.paragraph($0) }
        }
    }

    /// String values of a JSON object, in written order
    static func jsonTexts(_ text: String) -> [String]? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{"), trimmed.hasSuffix("}"),
              (try? JSONSerialization.jsonObject(with: Data(trimmed.utf8))) is [String: Any],
              let pair = try? NSRegularExpression(pattern: #""(?:[^"\\]|\\.)*"\s*:\s*"((?:[^"\\]|\\.)*)""#)
        else { return nil }
        let range = NSRange(trimmed.startIndex..., in: trimmed)
        let values = pair.matches(in: trimmed, range: range).compactMap { match -> String? in
            guard let raw = Range(match.range(at: 1), in: trimmed) else { return nil }
            return try? JSONDecoder().decode(String.self, from: Data("\"\(trimmed[raw])\"".utf8))
        }
        let shown = values.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return shown.isEmpty ? nil : shown
    }

    /// The redaction mark, in the reader's own word
    static func hidingSecrets(_ text: String, as word: String) -> String {
        text.replacingOccurrences(of: #"\[REDACTED[^\]]*\]"#, with: word, options: .regularExpression)
    }
}
