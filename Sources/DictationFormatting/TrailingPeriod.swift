import Foundation

/// Drops the trailing period ending a single sentence ("On my way." -> "On my way").
/// Multi-sentence text and multi-line text keep all punctuation. A period belonging
/// to the last word ("etc.", "5 p.m.", "J.", "v2.0.1") stays, as do "?", "!" and "…".
public nonisolated enum TrailingPeriod {
    private static let abbreviations: Set<String> = [
        "dr", "mr", "mrs", "ms", "jr", "sr", "prof", "st", "vs", "etc", "inc", "ltd",
    ]

    public static func strip(_ text: String) -> String {
        guard text.dropLast().range(of: #"[.?!…]["”’')\]]*\s"#, options: .regularExpression) == nil else { return text }
        return stripLastSentence(text)
    }

    /// `strip` without the single-sentence limit, for a last sentence known to go on
    /// after the text ("I got home. Then I slept." before " and woke up").
    static func stripLastSentence(_ text: String) -> String {
        guard text.hasSuffix(".") else { return text }
        let body = text.dropLast()
        guard let last = body.last, !last.isWhitespace, !".…?!".contains(last),
              !body.contains(where: \.isNewline),
              let word = body.split(whereSeparator: \.isWhitespace).last,
              !keepsPeriod(word.trimmingCharacters(in: CharacterSet(charactersIn: "\"“”‘’'()[],")).lowercased(),
                           isWholeText: word.count == body.count)
        else { return text }
        return String(body)
    }

    private static func keepsPeriod(_ word: String, isWholeText: Bool) -> Bool {
        if abbreviations.contains(word) { return true }
        if word.count == 1, word != "i", word.first?.isLetter == true { return true }
        if isWholeText, word.allSatisfy(\.isNumber) { return true }
        return word.range(of: #"^(\p{L}{1,2}\.)+\p{L}$|\d\.\d"#, options: .regularExpression) != nil
    }
}
