import Foundation

/// Convenience entry points for single-call and staged offline dictation formatting and
/// post-cleanup finalization. Individual stages (`StutterTrimmer`, `VocabularySpelling`,
/// `SpokenNumbers`, `ClockFormatting`, `SpokenPunctuation`, `SpokenLists`, `Lowercase`,
/// `TrailingPeriod`, `TermCasing`, `RegexCache`) are also public for custom pipelines.
/// At insert time, pass the finished text to `ContextSplice` to fit it to the cursor.
public nonisolated enum DictationFormatting {
    /// Runs the pre-AI deterministic stage:
    /// stutters (English), compound vocabulary spellings, engine-written non-GBP pound weights,
    /// and clock times / numeric slashes.
    ///
    /// Call once before AI cleanup; if AI is off, skipped, or fails, pass the result to
    /// `completeOffline` and `finalize`.
    public static func prepareForAI(
        _ text: String,
        vocabularyTerms: [String] = [],
        protectedTerms: [String]? = nil,
        language: String? = "en-US",
        locale: Locale = .current
    ) -> String {
        guard !text.isEmpty else { return text }
        let protected = protectedTerms ?? vocabularyTerms
        let trimmed = StutterTrimmer.apply(text, language: language)
        let spelled = VocabularySpelling.apply(vocabularyTerms, to: trimmed)
        let pounds = SpokenNumbers.pounds(
            in: spelled,
            language: language,
            protectedTerms: protected,
            locale: locale
        )
        return ClockFormatting.apply(pounds, language: language)
    }

    /// Runs the offline-only spoken conversion stage on text prepared by `prepareForAI`:
    /// spoken punctuation/lists, spoken numbers (without re-running pound rewriting),
    /// and a second clock/slash pass for newly digitized spans.
    public static func completeOffline(
        _ preparedText: String,
        protectedTerms: [String] = [],
        formatLists: Bool = false,
        language: String? = "en-US",
        locale: Locale = .current
    ) -> String {
        guard !preparedText.isEmpty else { return preparedText }
        let punctuated = SpokenPunctuation.apply(
            preparedText,
            formatLists: formatLists,
            language: language
        )
        let numbered = SpokenNumbers.digits(
            in: punctuated,
            language: language,
            protectedTerms: protectedTerms,
            locale: locale,
            rewritePounds: false
        )
        return ClockFormatting.apply(numbered, language: language)
    }

    /// Runs the full deterministic offline formatting pipeline (no AI):
    /// `prepareForAI` → `completeOffline` → `finalize`.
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
        let prepared = prepareForAI(
            text,
            vocabularyTerms: vocabularyTerms,
            protectedTerms: protected,
            language: language,
            locale: locale
        )
        let offline = completeOffline(
            prepared,
            protectedTerms: protected,
            formatLists: formatLists,
            language: language,
            locale: locale
        )
        return finalize(
            offline,
            lowercase: lowercase,
            dropTrailingPeriod: dropTrailingPeriod,
            vocabularyTerms: vocabularyTerms
        )
    }

    /// Restores custom vocabulary casing/spellings when `beforeAI` is supplied (to guard
    /// against LLM casing drift), then applies style switches (`Lowercase`, `Drop trailing period`).
    public static func finalize(
        _ text: String,
        beforeAI: String? = nil,
        lowercase: Bool,
        dropTrailingPeriod: Bool,
        vocabularyTerms: [String] = []
    ) -> String {
        var result = text
        if let beforeAI, !vocabularyTerms.isEmpty, !result.isEmpty {
            result = VocabularySpelling.apply(
                vocabularyTerms,
                to: TermCasing.apply(vocabularyTerms, to: result, before: beforeAI)
            )
        }
        if lowercase { result = Lowercase.apply(result, terms: vocabularyTerms) }
        if dropTrailingPeriod { result = TrailingPeriod.strip(result) }
        return result
    }
}
