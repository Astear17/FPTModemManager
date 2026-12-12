import Foundation

public struct LogTailUpdate: Sendable, Equatable {
    public let appendedLines: [String]
    public let didRotateOrTruncate: Bool
}

public enum LogTailDiff {
    /// Compares snapshots without assuming a timestamp or line grammar.
    public static func update(previous: [String], current: [String]) -> LogTailUpdate {
        guard !previous.isEmpty else { return LogTailUpdate(appendedLines: current, didRotateOrTruncate: false) }
        guard !current.isEmpty else { return LogTailUpdate(appendedLines: [], didRotateOrTruncate: true) }
        let overlapLimit = min(previous.count, current.count)
        for size in stride(from: overlapLimit, through: 1, by: -1) where Array(previous.suffix(size)) == Array(current.prefix(size)) {
            return LogTailUpdate(appendedLines: Array(current.dropFirst(size)), didRotateOrTruncate: false)
        }
        return LogTailUpdate(appendedLines: current, didRotateOrTruncate: true)
    }
}
