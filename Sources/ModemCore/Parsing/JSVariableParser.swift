import Foundation

public struct JSVariableParser: Sendable {
    public init() {}

    public func parse(_ html: String, path: String, fetchedAt: Date = Date(), sensitive: Bool = false) -> PageSnapshot {
        var blocks: [String] = []
        let regex = try? NSRegularExpression(pattern: "<script\\b[^>]*>([\\s\\S]*?)</script>", options: [.caseInsensitive])
        if let regex {
            let ns = html as NSString
            for match in regex.matches(in: html, range: NSRange(location: 0, length: ns.length)) where match.numberOfRanges > 1 {
                blocks.append(ns.substring(with: match.range(at: 1)))
            }
        }
        var values: [String: String] = [:]
        var arrays: [String: String] = [:]
        var order: [String] = []
        for block in blocks { scan(block, values: &values, arrays: &arrays, order: &order) }
        let ordered = order.reduce(into: [String: String]()) { $0[$1] = values[$1] }
        return PageSnapshot(path: path, fetchedAt: fetchedAt, variables: ordered, arrays: arrays, variableOrder: order, rawLength: sensitive ? 0 : html.utf8.count)
    }

    private func scan(_ source: String, values: inout [String: String], arrays: inout [String: String], order: inout [String]) {
        let chars = Array(source); var i = 0
        while i < chars.count {
            if chars[i] == "'" || chars[i] == "\"" {
                let quote = chars[i]; i += 1
                while i < chars.count { if chars[i] == "\\" { i = min(i + 2, chars.count) } else if chars[i] == quote { i += 1; break } else { i += 1 } }
                continue
            }
            if chars[i] == "/", i + 1 < chars.count, chars[i + 1] == "/" {
                i += 2; while i < chars.count && chars[i] != "\n" { i += 1 }; continue
            }
            if chars[i] == "/", i + 1 < chars.count, chars[i + 1] == "*" {
                i += 2
                while i + 1 < chars.count && !(chars[i] == "*" && chars[i + 1] == "/") { i += 1 }
                i = min(i + 2, chars.count); continue
            }
            guard isIdentifierStart(chars[i]) else { i += 1; continue }
            let start = i; i += 1
            while i < chars.count && isIdentifierPart(chars[i]) { i += 1 }
            let name = String(chars[start..<i])
            var j = i; while j < chars.count && chars[j].isWhitespace { j += 1 }
            if j < chars.count && chars[j] == "=" && (j + 1 == chars.count || chars[j + 1] != "=") {
                j += 1; while j < chars.count && chars[j].isWhitespace { j += 1 }
                let (value, end, isArray) = readValue(chars, from: j)
                if end > j {
                    if !order.contains(name) { order.append(name) }
                    let safeValue = SensitiveKeys().mask(value, for: name)
                    values[name] = safeValue
                    if isArray { arrays[name] = safeValue } else { arrays.removeValue(forKey: name) }
                    i = end
                }
            }
        }
    }

    private func readValue(_ c: [Character], from start: Int) -> (String, Int, Bool) {
        guard start < c.count else { return ("", start, false) }
        if c[start] == "'" || c[start] == "\"" {
            let quote = c[start]; var i = start + 1; var out = ""
            while i < c.count {
                if c[i] == "\\", i + 1 < c.count {
                    let next = c[i + 1]
                    switch next { case "n": out.append("\n"); case "r": out.append("\r"); case "t": out.append("\t"); default: out.append(next) }
                    i += 2
                } else if c[i] == quote { return (out, i + 1, false) }
                else { out.append(c[i]); i += 1 }
            }
            return (out, start, false)
        }
        var i = start; let array = c[start] == "[" || String(c[start...]).hasPrefix("new Array")
        if array || c[start] == "{" {
            var depth = 0; var quote: Character?; var escaped = false
            while i < c.count {
                let ch = c[i]
                if let q = quote {
                    if escaped { escaped = false } else if ch == "\\" { escaped = true } else if ch == q { quote = nil }
                } else if ch == "'" || ch == "\"" { quote = ch }
                else if ch == "[" || ch == "(" || ch == "{" { depth += 1 }
                else if ch == "]" || ch == ")" || ch == "}" { depth -= 1; if depth == 0 { i += 1; break } }
                i += 1
            }
            return (String(c[start..<i]), i, true)
        }
        while i < c.count && c[i] != ";" && c[i] != "," && c[i] != "\n" && c[i] != "\r" { i += 1 }
        return (String(c[start..<i]).trimmingCharacters(in: .whitespaces), i, false)
    }

    private func isIdentifierStart(_ c: Character) -> Bool { c == "_" || c == "$" || c.isLetter }
    private func isIdentifierPart(_ c: Character) -> Bool { isIdentifierStart(c) || c.isNumber }
}
