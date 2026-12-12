import Foundation

struct CertificateDetails {
    let subject: String
    let issuer: String
    let validFrom: Date?
    let validUntil: Date?

    init(der: Data) {
        let bytes = [UInt8](der)
        guard let certificate = Self.node(bytes, at: 0),
              let outer = Self.children(bytes, in: certificate), outer.count >= 1,
              let tbs = Self.children(bytes, in: outer[0]) else {
            subject = "Unavailable"; issuer = "Unavailable"; validFrom = nil; validUntil = nil
            return
        }
        var fields = tbs
        if fields.first?.tag == 0xA0 { fields.removeFirst() }
        guard fields.count > 5 else {
            subject = "Unavailable"; issuer = "Unavailable"; validFrom = nil; validUntil = nil
            return
        }
        issuer = Self.name(bytes, fields[3])
        subject = Self.name(bytes, fields[5])
        let dates = Self.children(bytes, in: fields[4]) ?? []
        validFrom = dates.first.flatMap { Self.date(bytes, $0) }
        validUntil = dates.dropFirst().first.flatMap { Self.date(bytes, $0) }
    }

    private struct Node {
        let tag: UInt8
        let content: Range<Int>
        let next: Int
    }

    private static func node(_ bytes: [UInt8], at start: Int) -> Node? {
        guard start + 2 <= bytes.count else { return nil }
        let tag = bytes[start]
        var cursor = start + 1
        let firstLength = Int(bytes[cursor]); cursor += 1
        let length: Int
        if firstLength < 0x80 { length = firstLength }
        else {
            let count = firstLength & 0x7F
            guard count > 0, count <= MemoryLayout<Int>.size, cursor + count <= bytes.count else { return nil }
            var value = 0
            for byte in bytes[cursor..<(cursor + count)] { value = (value << 8) | Int(byte) }
            length = value; cursor += count
        }
        guard length >= 0, cursor + length <= bytes.count else { return nil }
        return Node(tag: tag, content: cursor..<(cursor + length), next: cursor + length)
    }

    private static func children(_ bytes: [UInt8], in parent: Node) -> [Node]? {
        var result: [Node] = []; var cursor = parent.content.lowerBound
        while cursor < parent.content.upperBound {
            guard let child = node(bytes, at: cursor), child.next <= parent.content.upperBound else { return nil }
            result.append(child); cursor = child.next
        }
        return cursor == parent.content.upperBound ? result : nil
    }

    private static func name(_ bytes: [UInt8], _ nameNode: Node) -> String {
        guard let sets = children(bytes, in: nameNode) else { return "Unavailable" }
        let entries = sets.flatMap { children(bytes, in: $0) ?? [] }.compactMap { attribute -> String? in
            guard let pair = children(bytes, in: attribute), pair.count >= 2 else { return nil }
            let oid = oidString(Array(bytes[pair[0].content]))
            let label: String
            switch oid { case "2.5.4.3": label = "CN"; case "2.5.4.6": label = "C"; case "2.5.4.7": label = "L"; case "2.5.4.8": label = "ST"; case "2.5.4.10": label = "O"; case "2.5.4.11": label = "OU"; default: label = oid }
            let data = Data(bytes[pair[1].content])
            let value: String
            switch pair[1].tag {
            case 0x1E: value = String(data: data, encoding: .utf16BigEndian) ?? "?"
            default: value = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            }
            return "\(label)=\(value)"
        }
        return entries.isEmpty ? "Unavailable" : entries.joined(separator: ", ")
    }

    private static func oidString(_ bytes: [UInt8]) -> String {
        guard let first = bytes.first else { return "?" }
        let firstArc = first < 80 ? Int(first) / 40 : 2
        let secondArc = first < 80 ? Int(first) % 40 : Int(first) - 80
        var parts = [String(firstArc), String(secondArc)]
        var value = 0
        for byte in bytes.dropFirst() {
            value = (value << 7) | Int(byte & 0x7F)
            if byte & 0x80 == 0 { parts.append(String(value)); value = 0 }
        }
        return parts.joined(separator: ".")
    }

    private static func date(_ bytes: [UInt8], _ node: Node) -> Date? {
        let value = String(decoding: bytes[node.content], as: UTF8.self)
        let formats = node.tag == 0x17 ? ["yyMMddHHmmss'Z'", "yyMMddHHmmssXXXXX"] : ["yyyyMMddHHmmss'Z'", "yyyyMMddHHmmssXXXXX"]
        for format in formats {
            let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.timeZone = TimeZone(secondsFromGMT: 0); formatter.dateFormat = format
            if node.tag == 0x17 { formatter.twoDigitStartDate = ISO8601DateFormatter().date(from: "1950-01-01T00:00:00Z") }
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }
}
