import Foundation
import os

/// Thread-safe cache of compiled regular expressions keyed by pattern and options.
public nonisolated enum RegexCache {
    private struct Key: Hashable {
        let pattern: String
        let options: UInt
    }

    private static let cache = OSAllocatedUnfairLock<[Key: NSRegularExpression]>(initialState: [:])
    private static let limit = 2_000

    public static func expression(_ pattern: String, options: NSRegularExpression.Options = []) -> NSRegularExpression? {
        let key = Key(pattern: pattern, options: options.rawValue)
        if let hit = cache.withLock({ $0[key] }) { return hit }
        guard let compiled = try? NSRegularExpression(pattern: pattern, options: options) else { return nil }
        cache.withLock { entries in
            if entries.count >= limit { entries.removeAll() }
            entries[key] = compiled
        }
        return compiled
    }
}
