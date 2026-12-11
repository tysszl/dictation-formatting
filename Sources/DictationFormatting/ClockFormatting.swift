// Adapted from Hex (github.com/anomalyco/hex, ios/HEXMobile/CleanupV3/CleanupV3Clock.swift and
// norm/unit tables from CleanupV3ITN.swift at 5f009c9, 2026-12-11), MIT License,
// Copyright (c) 2026 Christopher Langton.
// Changes: made public for DictationFormatting, inlined token normalization and unit/currency tables,
// added range-continuation dot times ("from 2 to 4.30" -> "from 2 to 4:30"), financial/unit
// guards ("rate at 4.25", "at 2.50 million", "at 3.25 degrees"), protected-range skipping
// (URLs, emails, backtick code spans), and numeric spoken slash ("115 slash 75" -> "115/75").
import Foundation

/// Deterministic formatting for ASR-emitted clock times (dot-separated `3.30`, 24-hour `1430`,
/// split ranges `from 09 to 08, 30`) and numeric spoken slashes (`115 slash 75` -> `115/75`).
public nonisolated enum ClockFormatting {
    private static let clockDotRegex = try! NSRegularExpression(
        pattern: "^([(\"'\\[]*)(\\d{1,2})\\.([0-5]\\d)(am|pm)?([,.?!;:)\"'\\]]*)$",
        options: [.caseInsensitive]
    )
    private static let numericSlashRegex = try! NSRegularExpression(
        pattern: #"(?<![\p{L}\p{N}_./-])(\d+(?:\s+(?:forward\s+)?slash\s+\d+)+)(?![\p{L}\p{N}_/-]|\.+[\p{L}\p{N}_])"#,
        options: [.caseInsensitive]
    )
    private static let slashStepRegex = try! NSRegularExpression(
        pattern: #"\s+(?:forward\s+)?slash\s+"#,
        options: [.caseInsensitive]
    )

    private static let leads: Set<String> = [
        "at", "by", "around", "until", "till", "til", "before", "after", "from", "between",
    ]
    private static let rangeJoiners: Set<String> = [
        "to", "through", "until", "till", "til", "or", "and",
    ]
    private static let meridiems: Set<String> = [
        "am", "pm", "a.m", "p.m", "a.m.", "p.m.",
    ]
    private static let amountLeads: Set<String> = [
        "priced", "trading", "trades", "traded", "valued", "sold", "selling",
        "costs", "cost", "rated", "capped", "pegged", "peaked", "pinned",
        "locked", "measured", "clocked", "benchmarked", "stayed",
        "rate", "rates", "mortgage", "yield", "interest", "apr", "apy", "loan", "refi",
        "version",
    ]
    private static let amountWords: Set<String> = [
        // Currencies
        "dollar", "dollars", "buck", "bucks", "cent", "cents",
        "euro", "euros", "pound", "pounds",
        // Units
        "millisecond", "milliseconds", "ms", "second", "seconds", "sec", "secs",
        "minute", "minutes", "min", "mins", "hour", "hours", "hr", "hrs",
        "kilogram", "kilograms", "kilo", "kilos", "kg", "gram", "grams", "g",
        "milligram", "milligrams", "mg", "mcg", "ml", "iu",
        "lb", "lbs", "ounce", "ounces", "oz",
        "kilometer", "kilometers", "kilometre", "kilometres", "km",
        "meter", "meters", "metre", "metres", "m",
        "centimeter", "centimeters", "cm", "millimeter", "millimeters", "mm",
        "mile", "miles", "mi", "foot", "feet", "ft", "inch", "inches", "in",
        "byte", "bytes", "b", "kilobyte", "kilobytes", "kb",
        "megabyte", "megabytes", "meg", "megs", "mb",
        "gigabyte", "gigabytes", "gig", "gigs", "gb",
        "terabyte", "terabytes", "tb",
        "hertz", "hz", "kilohertz", "khz", "megahertz", "mhz", "gigahertz", "ghz",
        "watt", "watts", "w", "kilowatt", "kilowatts", "kw",
        "volt", "volts", "v", "amp", "amps", "pixel", "pixels", "px",
        "mph", "kph", "degree", "degrees",
        // Followers & scales
        "percent", "percentage", "per", "times", "x", "a", "an", "each", "apiece",
        "points", "point", "bps", "basis",
        "ns", "us", "fps", "db", "rem", "em",
        "million", "billion", "thousand", "hundred",
        "people", "words", "lines", "items", "requests", "records", "users",
        "files", "rows", "columns", "ports", "years",
    ]
    private static let nonTimeLeads: Set<String> = [
        "in", "since", "year", "port", "rfc", "iso", "over", "under",
    ]
    private static let directTimeAnchors: Set<String> = [
        "hours", "local", "utc", "gmt", "est", "pst", "cet",
    ]
    private static let possessiveTimeAnchors: Set<String> = [
        "your", "my", "our",
    ]
    private static let quoteBracketScalars: Set<Unicode.Scalar> = [
        "\"", "'", "(", ")", "[", "]", "{", "}", "\u{201c}", "\u{201d}", "\u{2018}", "\u{2019}", "`",
    ]
    private static let sentenceWrappers: Set<Unicode.Scalar> = [
        "\"", "'", "(", ")", "[", "]", "}", "\u{201d}", "\u{2019}",
    ]
    private static let sentenceEnds: Set<Unicode.Scalar> = [".", "?", "!"]
    private static let trailingPunct: Set<Unicode.Scalar> = [",", ".", "?", "!", ";", ":"]

    /// Formats English clock times and numeric spoken slashes while preserving untouched whitespace
    /// and leaving URLs, emails, and backtick code spans untouched. Non-English text passes through.
    public static func apply(_ text: String, language: String? = "en-US") -> String {
        guard isEnglish(language), !text.isEmpty, text.utf8.count <= 65_536 else { return text }
        let clocked = formatClocks(text)
        return formatNumericSlashes(clocked)
    }

    private static func isEnglish(_ language: String?) -> Bool {
        guard let language else { return true }
        return Locale(identifier: language).language.languageCode?.identifier == "en"
    }

    // MARK: Clock times

    private static func norm(_ token: String) -> String {
        let scalars = Array(token.unicodeScalars)
        var start = 0
        while start < scalars.count && quoteBracketScalars.contains(scalars[start]) {
            start += 1
        }
        var end = scalars.count
        while end > start && quoteBracketScalars.contains(scalars[end - 1]) {
            end -= 1
        }
        while end > start && trailingPunct.contains(scalars[end - 1]) {
            end -= 1
        }
        guard start < end else { return "" }
        var view = String.UnicodeScalarView()
        view.append(contentsOf: scalars[start..<end])
        return String(view).lowercased()
    }

    private static func endsSentence(_ word: String) -> Bool {
        let scalars = Array(word.unicodeScalars)
        var end = scalars.count
        while end > 0 && sentenceWrappers.contains(scalars[end - 1]) {
            end -= 1
        }
        guard end > 0 else { return false }
        return sentenceEnds.contains(scalars[end - 1])
    }

    private static func isAmount(_ word: String) -> Bool {
        amountWords.contains(norm(word))
    }

    private static func isTimeAnchor(next: String, following: String) -> Bool {
        let n = norm(next)
        if directTimeAnchors.contains(n) { return true }
        return possessiveTimeAnchors.contains(n) && norm(following) == "time"
    }

    private static func hasTimeContext(before: String, lead: String, next: String, following: String) -> Bool {
        let normLead = norm(lead)
        let normBefore = norm(before)
        return !nonTimeLeads.contains(normLead)
            && !nonTimeLeads.contains(normBefore)
            && !amountLeads.contains(normBefore)
            && !isAmount(next)
            && (leads.contains(normLead) || isTimeAnchor(next: next, following: following))
    }

    private static func isRangeHourOrClock(_ token: String) -> Bool {
        let clean = norm(token)
        if let h = UInt32(clean), (1...23).contains(h) { return true }
        let parts = clean.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        if parts.count == 2, let h = UInt32(parts[0]), (1...23).contains(h),
           parts[1].count == 2, let m = UInt32(parts[1]), m <= 59 {
            return true
        }
        let dotParts = clean.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false)
        if dotParts.count == 2, let h = UInt32(dotParts[0]), (1...23).contains(h),
           dotParts[1].count == 2, let m = UInt32(dotParts[1]), m <= 59 {
            return true
        }
        return false
    }

    private static func militaryTime(_ word: String, anchored: Bool) -> String? {
        let (core, suffix) = splitTrailingPunct(word)
        guard core.utf8.count == 4,
              core.utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) else {
            return nil
        }
        let hhText = String(core.prefix(2))
        let mmText = String(core.suffix(2))
        guard let hour = UInt32(hhText), let minute = UInt32(mmText),
              hour <= 23, minute <= 59,
              anchored || (hour != 19 && hour != 20) else {
            return nil
        }
        return "\(hhText):\(mmText)\(suffix)"
    }

    private static func clockTime(
        beforeBeforeLead: String, beforeLead: String, lead: String, word: String, next: String
    ) -> String? {
        let nsWord = word as NSString
        guard let found = clockDotRegex.firstMatch(
            in: word,
            options: [],
            range: NSRange(location: 0, length: nsWord.length)
        ),
              let prefixRange = Range(found.range(at: 1), in: word),
              let hourRange = Range(found.range(at: 2), in: word),
              let minuteRange = Range(found.range(at: 3), in: word),
              let trailRange = Range(found.range(at: 5), in: word) else {
            return nil
        }
        let hourText = String(word[hourRange])
        guard let hour = UInt32(hourText), (1...23).contains(hour) else {
            return nil
        }
        let prefix = String(word[prefixRange])
        let minute = String(word[minuteRange])
        let meridiem: String = if found.range(at: 4).location != NSNotFound,
                                  let mRange = Range(found.range(at: 4), in: word) {
            String(word[mRange])
        } else {
            ""
        }
        let trail = String(word[trailRange])
        let follows = trail.isEmpty
            ? norm(next).replacingOccurrences(of: "\u{2019}", with: "'")
            : ""
        if amountWords.contains(follows) {
            return nil
        }
        let timed = !meridiem.isEmpty || meridiems.contains(follows) || follows == "o'clock"
        if !timed {
            let normLead = norm(lead)
            let directLead = leads.contains(normLead) && !amountLeads.contains(norm(beforeLead))
            // Range continuation: "from 2 to 4.30", "from 2.30 to 4.30", "between 2 and 4.30", "at 3 or 3.30".
            let rangeLead = rangeJoiners.contains(normLead)
                && !endsSentence(beforeLead)
                && isRangeHourOrClock(beforeLead)
                && leads.contains(norm(beforeBeforeLead))
            guard directLead || rangeLead else { return nil }
        }
        return "\(prefix)\(hourText):\(minute)\(meridiem)\(trail)"
    }

    private static func formatClocks(_ text: String) -> String {
        guard text.contains(where: \.isNumber) else { return text }
        let protected = ProtectedSpans.ranges(in: text)
        var spans: [(range: Range<String.Index>, nsRange: NSRange, raw: String, protected: Bool)] = []
        var cursor = text.startIndex
        while cursor < text.endIndex {
            while cursor < text.endIndex,
                  text[cursor].unicodeScalars.allSatisfy(\.properties.isWhitespace) {
                cursor = text.index(after: cursor)
            }
            let start = cursor
            while cursor < text.endIndex,
                  !text[cursor].unicodeScalars.allSatisfy(\.properties.isWhitespace) {
                cursor = text.index(after: cursor)
            }
            if start < cursor {
                let nsRange = NSRange(start..<cursor, in: text)
                let isProtected = protected.contains { NSIntersectionRange($0, nsRange).length > 0 }
                spans.append((start..<cursor, nsRange, String(text[start..<cursor]), isProtected))
            }
        }
        guard !spans.isEmpty else { return text }

        let raw = spans.map(\.raw)
        var words = raw
        for at in words.indices where !spans[at].protected {
            var lead = at >= 1 ? raw[at - 1] : ""
            var beforeLead = at >= 2 ? raw[at - 2] : ""
            var beforeBeforeLead = at >= 3 ? raw[at - 3] : ""
            if !lead.isEmpty && endsSentence(lead) {
                lead = ""
                beforeLead = ""
                beforeBeforeLead = ""
            } else if !beforeLead.isEmpty && endsSentence(beforeLead) {
                beforeLead = ""
                beforeBeforeLead = ""
            } else if !beforeBeforeLead.isEmpty && endsSentence(beforeBeforeLead) {
                beforeBeforeLead = ""
            }
            let next = at + 1 < raw.count ? raw[at + 1] : ""
            let following = at + 2 < raw.count ? raw[at + 2] : ""
            let military: String? = hasTimeContext(
                before: beforeLead,
                lead: lead,
                next: next,
                following: following
            ) ? militaryTime(raw[at], anchored: isTimeAnchor(next: next, following: following)) : nil
            if let written = military ?? clockTime(
                beforeBeforeLead: beforeBeforeLead,
                beforeLead: beforeLead,
                lead: lead,
                word: raw[at],
                next: next
            ) {
                words[at] = written
            }
        }

        // Split ranges: "from 09 to 08, 30" -> "from 09:00 to 08:30".
        var i = 0
        while i + 3 < raw.count {
            if spans[i].protected || spans[i + 1].protected || spans[i + 2].protected || spans[i + 3].protected {
                i += 1
                continue
            }
            let h1 = UInt8(raw[i])
            let h2: UInt8? = raw[i + 2].hasSuffix(",") ? UInt8(raw[i + 2].dropLast()) : nil
            let (minute, minuteTrail) = splitTrailingPunct(raw[i + 3])
            let mm = UInt8(minute)
            let lead = i >= 1 ? raw[i - 1] : ""
            let before = i >= 2 ? raw[i - 2] : ""
            let next = i + 4 < raw.count ? raw[i + 4] : ""
            let following = i + 5 < raw.count ? raw[i + 5] : ""
            if (raw[i + 1] == "to" || raw[i + 1] == "until" || raw[i + 1] == "through"),
               raw[i].utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }),
               let h1, h1 <= 23,
               let h2, h2 <= 23,
               minute.utf8.count == 2,
               minute.utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }),
               let mm, mm <= 55, mm % 5 == 0,
               !endsSentence(lead),
               hasTimeContext(before: before, lead: lead, next: next, following: following) {
                let h2Prefix = String(raw[i + 2].dropLast())
                words[i] = "\(raw[i]):00"
                words[i + 2] = "\(h2Prefix):\(minute)\(minuteTrail)"
                words[i + 3] = ""
                i += 4
                continue
            }
            i += 1
        }

        guard words != raw else { return text }
        var out = ""
        var end = text.startIndex
        for (idx, span) in spans.enumerated() {
            if !words[idx].isEmpty {
                out.append(contentsOf: text[end..<span.range.lowerBound])
                out.append(words[idx])
            }
            end = span.range.upperBound
        }
        out.append(contentsOf: text[end...])
        return out
    }

    // MARK: Numeric spoken slash

    /// Turns `"115 slash 75"`, `"115 forward slash 75"`, and `"12 slash 10 slash 26"` into
    /// `"115/75"` and `"12/10/26"`, leaving prose `"slash"` and code/URLs untouched.
    private static func formatNumericSlashes(_ text: String) -> String {
        guard text.range(of: "slash", options: .caseInsensitive) != nil else { return text }
        let source = text as NSString
        let full = NSRange(location: 0, length: source.length)
        let matches = numericSlashRegex.matches(in: text, range: full)
        guard !matches.isEmpty else { return text }
        let protected = ProtectedSpans.ranges(in: text)
        let result = NSMutableString(string: text)
        for match in matches.reversed() {
            guard !protected.contains(where: { NSIntersectionRange($0, match.range).length > 0 }) else { continue }
            let matched = source.substring(with: match.range)
            let compact = slashStepRegex.stringByReplacingMatches(
                in: matched,
                range: NSRange(location: 0, length: (matched as NSString).length),
                withTemplate: "/"
            )
            result.replaceCharacters(in: match.range, with: compact)
        }
        return result as String
    }

    private static func splitTrailingPunct(_ word: String) -> (String, String) {
        let scalars = Array(word.unicodeScalars)
        var end = scalars.count
        while end > 0 && trailingPunct.contains(scalars[end - 1]) {
            end -= 1
        }
        var head = String.UnicodeScalarView()
        head.append(contentsOf: scalars[0..<end])
        var tail = String.UnicodeScalarView()
        tail.append(contentsOf: scalars[end..<scalars.count])
        return (String(head), String(tail))
    }
}
