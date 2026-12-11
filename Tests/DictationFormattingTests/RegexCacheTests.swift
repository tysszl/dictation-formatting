import Foundation
import Testing
@testable import DictationFormatting

@Suite struct RegexCacheTests {
    @Test func compilesEachPatternOnce() {
        let first = RegexCache.expression("(?<![\\p{L}])openai", options: [.caseInsensitive])
        let second = RegexCache.expression("(?<![\\p{L}])openai", options: [.caseInsensitive])
        #expect(first != nil)
        #expect(first === second)
    }

    @Test func optionsAreAPartOfTheKey() {
        let insensitive = RegexCache.expression("OpenAI", options: [.caseInsensitive])
        let sensitive = RegexCache.expression("OpenAI")
        #expect(insensitive !== sensitive)
        #expect(sensitive?.numberOfMatches(in: "openai", range: NSRange(location: 0, length: 6)) == 0)
    }

    @Test func badPatternIsNil() {
        #expect(RegexCache.expression("(") == nil)
    }
}

@Suite struct DictationFormattingTests {
    @Test func formatOfflineRunsFullDeterministicPipeline() {
        let us = Locale(identifier: "en_US")
        let vocab = ["WeChat", "ApoB", "Five Guys"]
        #expect(
            DictationFormatting.formatOffline(
                "The the we chat meeting is from two thirty to four thirty.",
                vocabularyTerms: vocab,
                locale: us
            ) == "The WeChat meeting is from 2:30 to 4:30."
        )
        #expect(
            DictationFormatting.formatOffline(
                "Blood pressure one fifteen slash seventy five.",
                lowercase: true,
                dropTrailingPeriod: true,
                locale: us
            ) == "blood pressure 115/75"
        )
        #expect(
            DictationFormatting.formatOffline(
                "I lost £30 and got five guys for a hundred and fifty dollars.",
                vocabularyTerms: vocab,
                locale: us
            ) == "I lost 30 pounds and got Five Guys for $150."
        )
        #expect(
            DictationFormatting.formatOffline(
                "Let's meet at 3.30 tomorrow exclamation mark.",
                lowercase: true,
                dropTrailingPeriod: true,
                locale: us
            ) == "let's meet at 3:30 tomorrow!"
        )
    }

    @Test func finalizeAppliesLowercaseAndTrailingPeriod() {
        #expect(
            DictationFormatting.finalize("On my way with OpenAI.", lowercase: true, dropTrailingPeriod: true, vocabularyTerms: ["OpenAI"])
                == "on my way with OpenAI"
        )
        #expect(
            DictationFormatting.finalize("See you at 7:15 a.m.", lowercase: true, dropTrailingPeriod: true, vocabularyTerms: [])
                == "see you at 7:15 a.m."
        )
    }
}
