import Foundation

/// Convenience entry points for single-call offline dictation formatting and post-cleanup
/// style finalization. Individual stages (`StutterTrimmer`, `VocabularySpelling`,
/// `SpokenNumbers`, `ClockFormatting`, `SpokenPunctuation`, `SpokenLists`, `Lowercase`,
/// `TrailingPeriod`, `TermCasing`, `RegexCache`) are also public for custom pipelines.
public nonisolated enum DictationFormatting {
    /// Runs the full deterministic offline formatting pipeline (no AI):
    /// stutters, compound vocabulary spellings, engine-written non-GBP pound weights,
    /// clock times and numeric slashes, spoken punctuation/lists, spoken numbers,
    /// a second clock/slash pass for newly digitized spans, and final style switches.
    public static func formatOffline(
        _ text: String,
        vocabularyTerms: [String] = [],
        protectedTerms: [String]? = nil,
        formatLists: Bool = false,
        lowercase: Bool = false,
        dropTrailingPeriod: Bool = false,
        language: String? = "en-US",
        locale: Locale = .current
    ) -> String {
        guard !text.isEmpty else { return text }
        let protected = protectedTerms ?? vocabularyTerms
        let spelled = VocabularySpelling.apply(vocabularyTerms, to: StutterTrimmer.apply(text))
        let pounds = SpokenNumbers.pounds(in: spelled, language: language, protectedTerms: protected, locale: locale)
        let clocked = ClockFormatting.apply(pounds)
        let punctuated = SpokenPunctuation.apply(clocked, formatLists: formatLists)
        let numbered = SpokenNumbers.digits(
            in: punctuated,
            language: language,
            protectedTerms: protected,
            locale: locale,
            rewritePounds: false
        )
        let normalized = ClockFormatting.apply(numbered)
        return finalize(
            normalized,
            lowercase: lowercase,
            dropTrailingPeriod: dropTrailingPeriod,
            vocabularyTerms: vocabularyTerms
        )
    }

    /// Applies style switches (`Lowercase`, `Drop trailing period`) after offline formatting or AI cleanup.
    public static func finalize(
        _ text: String,
        lowercase: Bool,
        dropTrailingPeriod: Bool,
        vocabularyTerms: [String] = []
    ) -> String {
        var result = text
        if lowercase { result = Lowercase.apply(result, terms: vocabularyTerms) }
        if dropTrailingPeriod { result = TrailingPeriod.strip(result) }
        return result
    }
}
