import Foundation

/// Finds URLs, email addresses, and inline/fenced backtick code spans so formatting
/// passes leave code and links untouched.
nonisolated enum ProtectedSpans {
    private static let linkOrEmail = try! NSRegularExpression(
        pattern: #"https?://[^\s]+|[\w.+-]+@[^\s]+"#,
        options: [.caseInsensitive]
    )

    static func ranges(in text: String) -> [NSRange] {
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        var protected = linkOrEmail.matches(in: text, range: full).map(\.range)
        guard text.contains("`") else { return protected }

        // Scan UTF-16 backtick runs and pair matching lengths (CommonMark inline/fenced spans).
        var runs: [(location: Int, length: Int)] = []
        var offset = 0
        while offset < ns.length {
            if ns.character(at: offset) == 0x60 { // '`'
                let start = offset
                while offset < ns.length && ns.character(at: offset) == 0x60 {
                    offset += 1
                }
                runs.append((start, offset - start))
            } else {
                offset += 1
            }
        }

        var index = 0
        while index < runs.count {
            let open = runs[index]
            if let closeIdx = ((index + 1)..<runs.count).first(where: { runs[$0].length == open.length }) {
                let close = runs[closeIdx]
                protected.append(NSRange(location: open.location, length: (close.location + close.length) - open.location))
                index = closeIdx + 1
            } else {
                protected.append(NSRange(location: open.location, length: ns.length - open.location))
                break
            }
        }
        return protected
    }
}
