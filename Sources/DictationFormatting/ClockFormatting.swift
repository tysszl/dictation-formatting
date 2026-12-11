// Adapted from Hex (github.com/anomalyco/hex, ios/HEXMobile/CleanupV3/CleanupV3Clock.swift and
// norm/unit tables from CleanupV3ITN.swift at 5f009c9, 2026-12-11), MIT License,
// Copyright (c) 2026 Christopher Langton.
// Changes: made public for DictationFormatting, inlined token normalization and unit/currency tables,
// added range-continuation dot times ("from 2 to 4.30" -> "from 2 to 4:30"), space-separated digit
// clock times ("from 2 30 to 4 30" -> "from 2:30 to 4:30"), strictly anchored 3-digit clock times
// ("230 pm", "230 to 430 pm", "from 2:30 to 430") and ascending bare quarter-hour ranges
// ("from 230 to 430" -> "from 2:30 to 4:30"), financial/unit guards ("rate at 4.25",
// "at 2.50 million", "at 3.25 degrees"), protected-range skipping (URLs, emails, backtick code
// spans), and numeric spoken slash ("115 slash 75" -> "115/75").
import Foundation

/// Deterministic formatting for ASR-emitted clock times (dot-separated `3.30`, space-separated
/// `2 30`, 24-hour `1430`, meridiem-anchored 3-digit `230 pm`, split ranges `from 09 to 08, 30`)
/// and numeric spoken slashes (`115 slash 75` -> `115/75`).
public nonisolated enum ClockFormatting {
    private static let clockDotRegex = try! NSRegularExpression(
        pattern: "^([(\"'\\[]*)(\\d{1,2})\\.([0-5]\\d)(am|pm)?([,.?!;:)\"'\\]]*)$",
        options: [.caseInsensitive]
    )
    private static let spacedHourRegex = try! NSRegularExpression(
        pattern: "^([(\"'\\[]*)(\\d{1,2})$"
    )
    private static let spacedMinuteRegex = try! NSRegularExpression(
        pattern: "^([0-5]\\d)(am|pm)?([,.?!;:)\"'\\]]*)$",
        options: [.caseInsensitive]
    )
    private static let threeDigitClockRegex = try! NSRegularExpression(
        pattern: "^([(\"'\\[]*)([1-9])([0-5]\\d)(am|pm)?([,.?!;:)\"'\\]]*)$",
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
        "mile", "miles", "mi", "foot", "feet", "ft", "inch", "inches",
        "calorie", "calories", "kcal", "bpm", "beat", "beats", "rep", "reps", "set", "sets",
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
    /// Time anchors safe for 3-digit glued times (excludes `"hours"`, since `"230 hours"` is a duration).
    private static let threeDigitTimeAnchors: Set<String> = [
        "local", "utc", "gmt", "est", "pst", "cet",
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

    private static func isExplicitColonClock(_ token: String) -> Bool {
        let clean = norm(token)
        let parts = clean.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        return parts.count == 2
            && UInt32(parts[0]).map({ (1...23).contains($0) }) == true
            && parts[1].count == 2
            && UInt32(parts[1]).map({ $0 <= 59 }) == true
    }

    private static func isExplicitClockWithSeparator(_ token: String) -> Bool {
        if isExplicitColonClock(token) { return true }
        let clean = norm(token)
        let dotParts = clean.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false)
        return dotParts.count == 2
            && UInt32(dotParts[0]).map({ (1...23).contains($0) }) == true
            && dotParts[1].count == 2
            && UInt32(dotParts[1]).map({ $0 <= 59 }) == true
    }

    private static func isThreeDigitTimeAnchor(next: String, following: String) -> Bool {
        let n = norm(next)
        if threeDigitTimeAnchors.contains(n) { return true }
        return possessiveTimeAnchors.contains(n) && norm(following) == "time"
    }

    private static func hasAttachedOrFollowingMeridiem(at index: Int, raw: [String]) -> Bool {
        guard index < raw.count else { return false }
        let token = raw[index]
        let lower = norm(token)
        if lower.hasSuffix("am") || lower.hasSuffix("pm") {
            let stem = String(lower.dropLast(2))
            if isRangeHourOrClock(stem) || isValidThreeDigitClockCore(stem) { return true }
        }
        let (core, trail) = splitTrailingPunct(token)
        guard trail.isEmpty, index + 1 < raw.count else { return false }
        let after = norm(raw[index + 1]).replacingOccurrences(of: "\u{2019}", with: "'")
        guard meridiems.contains(after) || after == "o'clock" else { return false }
        return isRangeHourOrClock(core) || isValidThreeDigitClockCore(core)
    }

    private static func isValidThreeDigitClockCore(_ core: String) -> Bool {
        guard core.utf8.count == 3, core.utf8.allSatisfy({ $0 >= 0x30 && $0 <= 0x39 }) else { return false }
        guard let h = UInt32(core.prefix(1)), (1...9).contains(h),
              let m = UInt32(core.suffix(2)), m <= 59 else { return false }
        return true
    }

    /// True for bare 3-digit quarter-hour clocks (`:15`, `:30`, `:45`), which do not overlap
    /// round decimal quantities (`00`, `25`, `50`, `75`).
    private static func isGluedQuarterHour(_ core: String) -> Bool {
        isValidThreeDigitClockCore(core) && ["15", "30", "45"].contains(String(core.suffix(2)))
    }

    /// True for an ascending `from`/`between` range whose both ends are bare 3-digit quarter-hours
    /// (e.g. `"from 230 to 430"`, `"between 230 and 430"`), guarded against trailing amount words.
    private static func isGluedQuarterHourRange(lead: String, at: Int, raw: [String]) -> Bool {
        let normLead = norm(lead)
        guard normLead == "from" || normLead == "between" else { return false }
        let (partner, partnerTrail) = splitTrailingPunct(raw[at + 2])
        guard isGluedQuarterHour(raw[at]), isGluedQuarterHour(partner) else { return false }
        guard let start = UInt32(raw[at]), let end = UInt32(partner), start < end else { return false }
        if partnerTrail.isEmpty, at + 3 < raw.count, isAmount(raw[at + 3]) { return false }
        return true
    }

    /// True when `index` (the token immediately after the candidate) is a range joiner (`to`, `and`, etc.)
    /// whose partner is meridiem-anchored (e.g. `"2 30 to 4 30 pm"`, `"230 to 430 pm"`, `"230 to 4 pm"`).
    private static func hasRangeMeridiemPartner(startingAt joinerIndex: Int, raw: [String], spans: [(range: Range<String.Index>, nsRange: NSRange, raw: String, protected: Bool)], text: String) -> Bool {
        guard joinerIndex + 1 < raw.count,
              !spans[joinerIndex].protected,
              !spans[joinerIndex + 1].protected,
              rangeJoiners.contains(norm(raw[joinerIndex])) else {
            return false
        }
        let partnerIndex = joinerIndex + 1
        if hasAttachedOrFollowingMeridiem(at: partnerIndex, raw: raw) { return true }
        // Space-separated partner: "2 30 to 4 30 pm" or "230 to 4 30 pm"
        if partnerIndex + 1 < raw.count,
           !spans[partnerIndex + 1].protected,
           !text[spans[partnerIndex].range.upperBound..<spans[partnerIndex + 1].range.lowerBound].contains(where: \.isNewline),
           let h = UInt32(raw[partnerIndex]), (1...23).contains(h) {
            let nsMin = raw[partnerIndex + 1] as NSString
            if let match = spacedMinuteRegex.firstMatch(in: raw[partnerIndex + 1], options: [], range: NSRange(location: 0, length: nsMin.length)) {
                let hasMeridiem = match.range(at: 2).location != NSNotFound
                let trailEmpty = match.range(at: 3).length == 0
                if hasMeridiem { return true }
                if trailEmpty, partnerIndex + 2 < raw.count {
                    let after = norm(raw[partnerIndex + 2]).replacingOccurrences(of: "\u{2019}", with: "'")
                    if meridiems.contains(after) || after == "o'clock" { return true }
                }
            }
        }
        return false
    }

    private static func spacedClockTime(
        beforeBeforeLead: String, beforeLead: String, lead: String,
        hourWord: String, minuteWord: String, nextAfterMinute: String,
        hasRangeMeridiem: Bool
    ) -> String? {
        let nsHour = hourWord as NSString
        guard let hourMatch = spacedHourRegex.firstMatch(
            in: hourWord,
            options: [],
            range: NSRange(location: 0, length: nsHour.length)
        ),
              let prefixRange = Range(hourMatch.range(at: 1), in: hourWord),
              let digitsRange = Range(hourMatch.range(at: 2), in: hourWord) else {
            return nil
        }
        let hourText = String(hourWord[digitsRange])
        guard let hour = UInt32(hourText), (1...23).contains(hour) else {
            return nil
        }
        let nsMin = minuteWord as NSString
        guard let minMatch = spacedMinuteRegex.firstMatch(
            in: minuteWord,
            options: [],
            range: NSRange(location: 0, length: nsMin.length)
        ),
              let minuteRange = Range(minMatch.range(at: 1), in: minuteWord),
              let trailRange = Range(minMatch.range(at: 3), in: minuteWord) else {
            return nil
        }
        let prefix = String(hourWord[prefixRange])
        let minute = String(minuteWord[minuteRange])
        let meridiem: String = if minMatch.range(at: 2).location != NSNotFound,
                                  let mRange = Range(minMatch.range(at: 2), in: minuteWord) {
            String(minuteWord[mRange])
        } else {
            ""
        }
        let trail = String(minuteWord[trailRange])
        let follows = trail.isEmpty
            ? norm(nextAfterMinute).replacingOccurrences(of: "\u{2019}", with: "'")
            : ""
        if amountWords.contains(follows) {
            return nil
        }
        let timed = !meridiem.isEmpty || meridiems.contains(follows) || follows == "o'clock" || (trail.isEmpty && hasRangeMeridiem)
        if !timed {
            let normLead = norm(lead)
            let directLead = leads.contains(normLead) && !amountLeads.contains(norm(beforeLead))
            let rangeLead = rangeJoiners.contains(normLead)
                && !endsSentence(beforeLead)
                && isRangeHourOrClock(beforeLead)
                && leads.contains(norm(beforeBeforeLead))
            guard directLead || rangeLead else { return nil }
        }
        return "\(prefix)\(hourText):\(minute)\(meridiem)\(trail)"
    }

    private static func anchoredThreeDigitClockTime(
        beforeBeforeLead: String, beforeLead: String, lead: String,
        word: String, next: String, following: String,
        hasRangeMeridiem: Bool, hasRangeClockPartner: Bool
    ) -> String? {
        let nsWord = word as NSString
        guard let found = threeDigitClockRegex.firstMatch(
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
        let prefix = String(word[prefixRange])
        let hourText = String(word[hourRange])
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
        let directAnchor = !meridiem.isEmpty
            || meridiems.contains(follows)
            || follows == "o'clock"
            || (trail.isEmpty && isThreeDigitTimeAnchor(next: next, following: following))
        let rangeMeridiem = trail.isEmpty && hasRangeMeridiem
        let normLead = norm(lead)
        let afterColonPartner = rangeJoiners.contains(normLead)
            && !endsSentence(beforeLead)
            && isExplicitColonClock(beforeLead)
            && leads.contains(norm(beforeBeforeLead))
        let beforeClockPartner = trail.isEmpty
            && leads.contains(normLead)
            && !amountLeads.contains(norm(beforeLead))
            && hasRangeClockPartner
        guard directAnchor || rangeMeridiem || afterColonPartner || beforeClockPartner else {
            return nil
        }
        return "\(prefix)\(hourText):\(minute)\(meridiem)\(trail)"
    }

    private static func previousContext(before at: Int, in words: [String]) -> (lead: String, beforeLead: String, beforeBeforeLead: String) {
        var found: [String] = []
        var idx = at - 1
        while idx >= 0 && found.count < 3 {
            let w = words[idx]
            if !w.isEmpty {
                if endsSentence(w) { break }
                found.append(w)
            }
            idx -= 1
        }
        let lead = found.count >= 1 ? found[0] : ""
        let beforeLead = found.count >= 2 ? found[1] : ""
        let beforeBeforeLead = found.count >= 3 ? found[2] : ""
        return (lead, beforeLead, beforeBeforeLead)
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
        var at = 0
        while at < words.count {
            guard !spans[at].protected else {
                at += 1
                continue
            }
            let (lead, beforeLead, beforeBeforeLead) = previousContext(before: at, in: words)
            let next = at + 1 < raw.count ? raw[at + 1] : ""
            let following = at + 2 < raw.count ? raw[at + 2] : ""

            // Space-separated digit clock pair: "at 2 30", "from 2 30 to 4 30", "7 15 pm".
            if at + 1 < raw.count,
               !spans[at + 1].protected,
               !text[spans[at].range.upperBound..<spans[at + 1].range.lowerBound].contains(where: \.isNewline) {
                let afterMinute = at + 2 < raw.count ? raw[at + 2] : ""
                let rangeMeridiem = hasRangeMeridiemPartner(startingAt: at + 2, raw: raw, spans: spans, text: text)
                if let written = spacedClockTime(
                    beforeBeforeLead: beforeBeforeLead,
                    beforeLead: beforeLead,
                    lead: lead,
                    hourWord: raw[at],
                    minuteWord: raw[at + 1],
                    nextAfterMinute: afterMinute,
                    hasRangeMeridiem: rangeMeridiem
                ) {
                    words[at] = written
                    words[at + 1] = ""
                    at += 2
                    continue
                }
            }

            let military: String? = hasTimeContext(
                before: beforeLead,
                lead: lead,
                next: next,
                following: following
            ) ? militaryTime(raw[at], anchored: isTimeAnchor(next: next, following: following)) : nil
            let rangeMeridiem = hasRangeMeridiemPartner(startingAt: at + 1, raw: raw, spans: spans, text: text)
            let rangeClockPartner = at + 2 < raw.count
                && !spans[at + 1].protected
                && !spans[at + 2].protected
                && rangeJoiners.contains(norm(raw[at + 1]))
                && (isExplicitClockWithSeparator(raw[at + 2])
                    || isGluedQuarterHourRange(lead: lead, at: at, raw: raw))
            if let written = military
                ?? clockTime(
                    beforeBeforeLead: beforeBeforeLead,
                    beforeLead: beforeLead,
                    lead: lead,
                    word: raw[at],
                    next: next
                )
                ?? anchoredThreeDigitClockTime(
                    beforeBeforeLead: beforeBeforeLead,
                    beforeLead: beforeLead,
                    lead: lead,
                    word: raw[at],
                    next: next,
                    following: following,
                    hasRangeMeridiem: rangeMeridiem,
                    hasRangeClockPartner: rangeClockPartner
                ) {
                words[at] = written
            }
            at += 1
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
