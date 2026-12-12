import Foundation

public struct PageSnapshot: Sendable, Equatable {
    public let path: String
    public let fetchedAt: Date
    public let variables: [String: String]
    public let arrays: [String: String]
    public let variableOrder: [String]
    public let rawLength: Int

    public init(path: String, fetchedAt: Date = Date(), variables: [String: String], arrays: [String: String] = [:], variableOrder: [String]? = nil, rawLength: Int) {
        self.path = path
        self.fetchedAt = fetchedAt
        self.variables = variables
        self.arrays = arrays
        self.variableOrder = variableOrder ?? Array(variables.keys)
        self.rawLength = rawLength
    }

    public func indexedRows(prefix: String, fields: [String], countHint: String? = nil) -> [[String: String]] {
        let indices = variables.keys.compactMap { key -> Int? in
            for field in fields {
                let head = prefix + field
                if key.hasPrefix(head), let index = Int(key.dropFirst(head.count)) { return index }
            }
            return nil
        }
        let hint = countHint.flatMap { variables[$0] }.flatMap(Int.init) ?? 0
        let upper = max(indices.max().map { $0 + 1 } ?? 0, min(hint, 512))
        return (0..<upper).map { index in
            Dictionary(uniqueKeysWithValues: fields.compactMap { field in
                variables[prefix + field + String(index)].map { (field, $0) }
            })
        }
    }
}
