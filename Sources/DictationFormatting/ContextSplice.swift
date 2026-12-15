import Foundation

/// Fits dictated text into the text around the cursor: the space on each side, the
/// period before a sentence that goes on, and the capital on a word that no longer
/// starts one. `before` and `after` are the host's text on each side of the cursor or
/// selection. Hosts may hide or truncate either, so a nil side changes nothing.
public nonisolated enum ContextSplice {
    /// Returns exactly the text to insert. Run it last, after `DictationFormatting.finalize`.
    public static func apply(
        _ text: String,
        before: String?,
        after: String?,
        vocabularyTerms: [String] = []
    ) -> String {
        var result = text
        if let before, endsMidSentence(before) {
            result = lowercasingFirstWord(of: result, terms: vocabularyTerms)
        }
        if let after { result = droppingPeriod(of: result, before: after) }
        if let before, needsSpace(after: before, beforeInsert: result) { result = " " + result }
        if let after, needsSpace(afterInsert: result, before: after) { result += " " }
        return result
    }

    // MARK: Spaces

    private static let openers = "([{“‘"
    private static let closers = ")]}”’\"'"

    private static func needsSpace(after before: String, beforeInsert text: String) -> Bool {
        guard let last = before.last, let first = text.first else { return false }
        return !last.isWhitespace && !openers.contains(last) && !"/-–—".contains(last)
            && !endsInOpeningStraightQuote(before[...])
            && !first.isWhitespace && !".,;:!?…".contains(first) && !closers.contains(first)
    }

    private static func needsSpace(afterInsert text: String, before after: String) -> Bool {
        guard let last = text.last, let next = after.first,
              !last.isWhitespace, !openers.contains(last), !"/-–—".contains(last),
              !endsInOpeningStraightQuote(text[...]) else { return false }
        if isWordCharacter(next) || openers.contains(next) { return true }
        // A straight quote opens only when a word follows it; an apostrophe ('s) never does.
        return next == "\"" && after.dropFirst().first.map(isWordCharacter) == true
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }

    /// A straight quote after a space, an opening bracket, or nothing opens; any other closes.
    private static func endsInOpeningStraightQuote(_ text: Substring) -> Bool {
        guard let last = text.last, last == "\"" || last == "'" else { return false }
        guard let previous = text.dropLast().last else { return true }
        return previous.isWhitespace || openers.contains(previous)
    }

    // MARK: Trailing period

    private static func droppingPeriod(of text: String, before after: String) -> String {
        if after.hasPrefix(".") {
            // The host's own period takes the place of this one, even in "etc." or "p.m.".
            guard text.hasSuffix("."), let last = text.dropLast().last,
                  !last.isWhitespace, !".…?!".contains(last) else { return text }
            return String(text.dropLast())
        }
        return sentenceContinues(in: after) ? TrailingPeriod.stripLastSentence(text) : text
    }

    /// Whether the same line goes on in lowercase or with punctuation, looking past
    /// quotes and brackets: `) and`, `, then`, `" she said`.
    private static func sentenceContinues(in after: String) -> Bool {
        let next = after.first {
            $0.isNewline || !($0.isWhitespace || openers.contains($0) || closers.contains($0))
        }
        guard let next else { return false }
        return next.isLowercase || ",;:—–-.?!…".contains(next)
    }

    // MARK: Leading capital

    /// A whole line of list, quote, or heading markup: "- ", "2) ", "- [x] ", "> ", "## ".
    private static let linePrefix =
        #"^[\s>]*(?:[-*+•◦▪‣–—#]+|\(?(?:\d+|\p{L})[.)])?\s*(?:\[[ xX]?\])?\s*$"#

    private static func endsMidSentence(_ before: String) -> Bool {
        before.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).last.map(lineEndsMidSentence) ?? false
    }

    /// A word, comma, or semicolon at the end means the sentence goes on. Brackets, dashes,
    /// slashes, and closing quotes do not decide, so the text before them does: "a jacket ("
    /// goes on, "Done. (" does not. An opening quote starts its own sentence, and after a
    /// colon either case is right, so both keep the capital.
    private static func lineEndsMidSentence(_ line: Substring) -> Bool {
        guard line.range(of: linePrefix, options: .regularExpression) == nil,
              let end = line.lastIndex(where: { !$0.isWhitespace }) else { return false }
        let text = line[...end], last = line[end]
        if isWordCharacter(last) || ",;&%".contains(last) { return true }
        let closes = closers.contains(last) && !endsInOpeningStraightQuote(text)
        return (closes || "([{-–—/".contains(last)) && lineEndsMidSentence(text.dropLast())
    }

    /// Lowercases the first word only when it is known to be an ordinary word. A name
    /// made lowercase is a new mistake, while a capital left in place is only what the
    /// speech engine wrote, so any unknown word keeps its capital.
    private static func lowercasingFirstWord(of text: String, terms: [String]) -> String {
        let token = text.prefix { !$0.isWhitespace }
        let word = token.trimmingCharacters(in: CharacterSet(charactersIn: ",;:.!?…)\"”"))
        guard text.hasPrefix(word), let first = word.first, first.isUppercase,
              !word.dropFirst().contains(where: \.isUppercase) else { return text }

        let terms = terms.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let startsWithTerm = terms.contains { term in
            term.first?.isUppercase == true && text.hasPrefix(term)
                && text.dropFirst(term.count).first.map(isWordCharacter) != true
        }
        guard !startsWithTerm else { return text }

        let lowered = word.lowercased().replacingOccurrences(of: "’", with: "'")
        // The word right after this one, unless punctuation comes between.
        let next = word.count == token.count
            ? text.dropFirst(word.count).drop(while: \.isWhitespace).prefix { !$0.isWhitespace } : ""
        // "A" alone is a grade or a label; the article has a word after it.
        if lowered == "a", next.first.map(isWordCharacter) != true { return text }
        let beforeCapital = next.first?.isUppercase == true && next.range(of: #"^I\b"#, options: .regularExpression) == nil
        guard terms.contains(lowered) || CommonWords.contains(lowered, beforeCapital: beforeCapital) else { return text }
        return first.lowercased() + text.dropFirst()
    }
}
