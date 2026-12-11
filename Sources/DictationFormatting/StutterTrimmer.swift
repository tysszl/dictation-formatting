import Foundation

/// Words said twice by accident written once, with string rules and no model:
/// "the the plan" becomes "the plan", "I want, I want to go" "I want to go".
/// English. Only exact repeats of one or two words with spaces or one comma
/// between them, so never across a sentence, clause, quote or line. When a
/// repeat could be meant, it stays: a stutter left in costs less than a word lost.
public nonisolated enum StutterTrimmer {
    public static func apply(_ text: String, language: String? = "en-US") -> String {
        guard isEnglish(language), !text.isEmpty else { return text }
        let tokens = tokenize(text)
        var out = ""
        out.reserveCapacity(text.utf8.count)
        var index = 0
        while index < tokens.count {
            if tokens[index].isWord, startsCleanly(tokens, index) {
                if let (end, collapses) = phraseRun(tokens, at: index) {
                    out += tokens[index..<(collapses ? index + 3 : end)].map(\.text).joined()
                    index = end
                    continue
                }
                if let end = wordRun(tokens, at: index) {
                    out += tokens[index].text
                    index = end
                    continue
                }
            }
            out += tokens[index].text
            index += 1
        }
        return out
    }

    private static func isEnglish(_ language: String?) -> Bool {
        guard let language else { return true }
        return Locale(identifier: language).language.languageCode?.identifier == "en"
    }

    // MARK: Repeats

    /// Where a stuttered word's repeats end, or nil.
    private static func wordRun(_ tokens: [Token], at index: Int) -> Int? {
        let word = tokens[index]
        guard isSpeech(word), !keptWords.contains(word.key), word.key.count > 1 || ["a", "i"].contains(word.key) else { return nil }
        var end = index + 1
        while isPause(tokens, end), repeats(tokens, index, end + 1) { end += 2 }
        return end > index + 1 && endsCleanly(tokens, end) ? end : nil
    }

    /// Where a repeated two-word phrase ends and whether to write it once; nil
    /// when there is none. "day by day by day" is one saying, kept whole.
    private static func phraseRun(_ tokens: [Token], at index: Int) -> (end: Int, collapses: Bool)? {
        guard index + 6 < tokens.count, isSpaces(tokens[index + 1].text) else { return nil }
        let first = tokens[index], second = tokens[index + 2]
        guard isSpeech(first), isSpeech(second), first.key != second.key else { return nil }
        var end = index + 3
        while end + 3 < tokens.count, isPause(tokens, end), isSpaces(tokens[end + 2].text),
              repeats(tokens, index, end + 1), repeats(tokens, index + 2, end + 3) {
            end += 4
        }
        guard end > index + 3 else { return nil }
        if isPause(tokens, end), tokens[end + 1].key == first.key { return (end + 2, false) }
        return isStutter(first.key, second.key) && endsCleanly(tokens, end) ? (end, true) : nil
    }

    /// The same word again. A capital on the repeat is a name ("Duran Duran"),
    /// and one on only the first is too ("ask Mark mark it"), except at a sentence start.
    private static func repeats(_ tokens: [Token], _ first: Int, _ again: Int) -> Bool {
        guard tokens[again].isWord, tokens[again].key == tokens[first].key else { return false }
        let key = tokens[first].key
        if key == "i" || key.hasPrefix("i'") { return tokens[again].text == tokens[first].text }
        guard tokens[again].text == tokens[again].text.lowercased() else { return false }
        return tokens[first].text == tokens[again].text || startsSentence(tokens, first)
    }

    private static func isStutter(_ first: String, _ second: String) -> Bool {
        let words = [first, second]
        if words.contains(where: commands.contains) || words.allSatisfy(keptWords.contains) { return false }
        if keptPhrases.contains("\(first) \(second)") { return false }
        // "if you know you know", "what it is it is".
        if pronouns.contains(first), clauseVerbs.contains(second) { return false }
        // "over and over and", "hand in hand in", "to back to back"; but "in the in the" is a stutter.
        if connectors.contains(second) { return false }
        return !connectors.contains(first) || pronouns.contains(second) || determiners.contains(second)
    }

    // MARK: Words that repeat on purpose

    /// Emphasis ("very very"), sayings ("there there"), and words that end one
    /// clause and start the next ("I told you you could", "kicks in in 2027").
    private static let keptWords: Set<String> = commands.union([
        "that", "had", "for", "is", "was", "do", "can", "in", "on", "out", "up", "down", "it", "no", "yes",
        "very", "really", "so", "much", "many", "bye", "night", "ha", "blah", "knock", "chop", "boom", "oh",
        "you", "her", "his", "this", "there", "here", "are", "were", "does", "did", "has", "have", "will", "may",
        "over", "off", "with", "about", "by", "from", "not",
        "now", "well", "wait", "please", "yeah", "yep", "nope", "nah", "okay", "ok", "hey", "hear", "go", "stop",
        "long", "far", "big", "more", "never", "too", "super", "win", "la", "hee", "tut", "choo", "beep",
    ])

    private static let keptPhrases: Set<String> = [
        "thank you", "love you", "come on", "no way", "oh my", "good night", "all right", "of course",
        "let's go", "right now", "hurry up", "wake up",
    ]

    /// Numbers, and marks and emoji said by name: "dash dash help", "new line new line".
    private static let commands: Set<String> = [
        "zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
        "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "thirty",
        "forty", "fifty", "sixty", "seventy", "eighty", "ninety", "hundred", "thousand", "million", "billion", "trillion",
        "emoji", "line", "paragraph", "bullet", "dash", "hyphen", "dot", "period", "point", "comma", "colon", "semicolon",
        "mark", "quote", "unquote", "slash", "backslash", "underscore", "hash", "hashtag", "star", "asterisk", "plus",
        "minus", "equals", "smiley", "space", "tab", "paren", "parenthesis", "bracket",
    ]

    private static let connectors: Set<String> = [
        "and", "or", "but", "by", "to", "after", "upon", "for", "in", "on", "over", "against", "with", "of", "at", "from", "than", "as",
    ]
    private static let determiners: Set<String> = ["the", "a", "an", "my", "your", "our", "his", "her", "their", "this", "that", "these", "those"]
    private static let pronouns: Set<String> = ["i", "you", "we", "he", "she", "it", "they", "that", "this"]
    private static let clauseVerbs: Set<String> = ["know", "do", "does", "did", "is", "are", "was", "were", "can", "will", "have", "had"]

    // MARK: Tokens

    private struct Token {
        let text: String
        let isWord: Bool
        /// Lowercased, curly apostrophes straight.
        let key: String
    }

    /// Alternating words (letters, digits, apostrophes) and the separators between them.
    private static func tokenize(_ text: String) -> [Token] {
        var tokens: [Token] = []
        var start = text.startIndex
        func isWord(_ character: Character) -> Bool {
            character.isLetter || character.isNumber || character == "'" || character == "’"
        }
        while start < text.endIndex {
            let word = isWord(text[start])
            let end = text[start...].firstIndex { isWord($0) != word } ?? text.endIndex
            let piece = String(text[start..<end])
            tokens.append(Token(text: piece, isWord: word,
                                key: word ? piece.lowercased().replacingOccurrences(of: "’", with: "'") : ""))
            start = end
        }
        return tokens
    }

    /// Letters, with apostrophes only inside: not a number, and not a quoted word.
    private static func isSpeech(_ token: Token) -> Bool {
        token.isWord && token.key.allSatisfy { $0.isLetter || $0 == "'" } && token.key.first != "'" && token.key.last != "'"
    }

    private static func isSpaces(_ text: String) -> Bool { !text.isEmpty && text.allSatisfy { $0 == " " } }

    /// Spaces, or one comma and spaces, with a word after.
    private static func isPause(_ tokens: [Token], _ index: Int) -> Bool {
        guard index + 1 < tokens.count, !tokens[index].isWord else { return false }
        let text = tokens[index].text
        return isSpaces(text) || (text.first == "," && isSpaces(String(text.dropFirst())))
    }

    private static func startsSentence(_ tokens: [Token], _ index: Int) -> Bool {
        index == 0 || tokens[index - 1].text.contains { ".?!…\n\"“(".contains($0) }
    }

    /// Not the end of a compound: "co-op op".
    private static func startsCleanly(_ tokens: [Token], _ index: Int) -> Bool {
        guard index > 0, let last = tokens[index - 1].text.last else { return true }
        return last.isWhitespace || "\"“(".contains(last)
    }

    /// Not the start of a compound or an address: "to to-do", "the the.com".
    private static func endsCleanly(_ tokens: [Token], _ end: Int) -> Bool {
        guard end < tokens.count, let next = tokens[end].text.first else { return true }
        if "-/_@&".contains(next) { return false }
        return !(tokens[end].text == "." && end + 1 < tokens.count)
    }
}
