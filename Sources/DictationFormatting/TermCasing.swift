import Foundation

/// Restores custom vocabulary terms to their configured casing after cleanup or
/// lowercasing (for example OpenAI, iPhone, ApoB). A term is restored only where
/// the text before cleanup wrote it in that form, so ordinary homographs stay
/// lowercase unless the speaker intended the term. Whole words only.
public nonisolated enum TermCasing {
    public static func apply(_ terms: [String], to cleaned: String, before raw: String) -> String {
        terms.reduce(cleaned) { result, term in
            let term = term.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !term.isEmpty, term != term.lowercased() else { return result }
            let source = raw as NSString
            let said = matches(of: term, in: raw, caseInsensitive: true).map { source.substring(with: $0) == term }
            let found = matches(of: term, in: result, caseInsensitive: true)
            guard said.contains(true) else { return result }
            let restore: [NSRange]
            if said.count == found.count {
                restore = zip(found, said).filter(\.1).map(\.0)
            } else if !said.contains(false) {
                restore = found
            } else {
                return result
            }
            let output = NSMutableString(string: result)
            for range in restore.reversed() {
                output.replaceCharacters(in: range, with: term)
            }
            return output as String
        }
    }

    private static func matches(of term: String, in text: String, caseInsensitive: Bool) -> [NSRange] {
        let pattern = "(?<![\\p{L}\\p{N}_/-])" + NSRegularExpression.escapedPattern(for: term) + "(?![\\p{L}\\p{N}_-])"
        guard let regex = RegexCache.expression(pattern, options: caseInsensitive ? .caseInsensitive : []) else { return [] }
        return regex.matches(in: text, range: NSRange(location: 0, length: (text as NSString).length)).map(\.range)
    }
}
