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
        guard let line = before.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).last,
              line.range(of: linePrefix, options: .regularExpression) == nil else { return false }
        var rest = line
        while let last = rest.last, last.isWhitespace { rest.removeLast() }
        while let last = rest.last, closers.contains(last) {
            if endsInOpeningStraightQuote(rest) { return false }
            rest.removeLast()
        }
        guard let last = rest.last else { return false }
        return isWordCharacter(last) || ",;—–-&/%".contains(last)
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
        let lowered = word.lowercased().replacingOccurrences(of: "’", with: "'")
        guard !startsWithTerm, terms.contains(lowered) || isOrdinary(lowered) else { return text }
        // "A" alone is a grade or a label; the article has a word after it.
        if lowered == "a", text.dropFirst(2).first?.isLowercase != true { return text }
        return first.lowercased() + text.dropFirst()
    }

    private static func isOrdinary(_ word: String) -> Bool {
        if word.hasSuffix("n't") { return true }
        let parts = word.split(separator: "'", maxSplits: 1, omittingEmptySubsequences: false)
        guard let base = parts.first, ordinaryWords.contains(String(base)) else { return false }
        return parts.count == 1 || ["s", "re", "ve", "ll", "d"].contains(parts[1])
    }

    /// Common words that start dictated phrases and are not also names. Left out on
    /// purpose: "I", "will", "may", "mark", "go", "first" (First Street).
    private static let ordinaryWords = Set("""
        a an the this that these those some any each every either neither both all most many much few several \
        another other such no not more less enough one two three \
        he she it we you they him her us them my your his its our their mine yours hers ours theirs \
        someone somebody something anyone anybody anything everyone everybody everything nobody nothing \
        and or but nor so yet because although though unless until while whereas if whether since than as \
        about above across after against along among around at before behind below beside besides between beyond by \
        despite down during except for from in inside into like near of off on onto out outside over past per \
        through throughout to toward towards under up upon via with within without \
        who whom whose what which when where why how whenever wherever however whatever whichever whoever \
        am is are was were be been being do does did doing done has have had having can could should would might must \
        actually again almost already also always anyway basically certainly clearly currently definitely especially \
        even eventually ever exactly finally generally here honestly hopefully instead just last later maybe mostly \
        never next now obviously often once only otherwise perhaps possibly probably quite rather really recently \
        simply sometimes soon still then there therefore thus today together tomorrow tonight too usually very well \
        yesterday ok okay yeah yes please thanks \
        let get getting going gonna make making take taking see seeing want need know think try trying use using \
        keep put give tell ask say look looking come coming
        """.split(separator: " ").map(String.init))
}
