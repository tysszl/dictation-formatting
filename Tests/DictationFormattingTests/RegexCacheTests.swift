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

    @Test func stagedPipelineMatchesFormatOfflineAndProtectsReplacementTargets() {
        let us = Locale(identifier: "en_US")
        let vocab = ["WeChat", "ApoB"]
        let protected = vocab + ["Five Guys", "£30"]
        let input = "The the we chat order at 3.30 from five guys was £30 for one fifty dollars exclamation mark."

        let prepared = DictationFormatting.prepareForAI(
            input,
            vocabularyTerms: vocab,
            protectedTerms: protected,
            language: "en-US",
            locale: us
        )
        #expect(prepared == "The WeChat order at 3:30 from five guys was £30 for one fifty dollars exclamation mark.")

        let offline = DictationFormatting.completeOffline(
            prepared,
            protectedTerms: protected,
            formatLists: false,
            language: "en-US",
            locale: us
        )
        let staged = DictationFormatting.finalize(
            offline,
            lowercase: true,
            dropTrailingPeriod: true,
            vocabularyTerms: vocab
        )
        let oneShot = DictationFormatting.formatOffline(
            input,
            vocabularyTerms: vocab,
            protectedTerms: protected,
            lowercase: true,
            dropTrailingPeriod: true,
            language: "en-US",
            locale: us
        )
        #expect(staged == oneShot)
        #expect(staged == "the WeChat order at 3:30 from five guys was £30 for $150!")
    }

    @Test func finalizeBeforeAIRestoresTermCasingAndCompoundSpelling() {
        let vocab = ["OpenAI", "WeChat", "Will"]
        #expect(
            DictationFormatting.finalize(
                "Ask openai and we chat if will can join.",
                beforeAI: "Ask OpenAI and WeChat if will can join.",
                lowercase: false,
                dropTrailingPeriod: false,
                vocabularyTerms: vocab
            ) == "Ask OpenAI and WeChat if will can join."
        )
        #expect(
            DictationFormatting.finalize(
                "Ask openai if will can join.",
                beforeAI: "Ask OpenAI if Will can join.",
                lowercase: false,
                dropTrailingPeriod: true,
                vocabularyTerms: vocab
            ) == "Ask OpenAI if Will can join"
        )
    }

    @Test func nonEnglishLanguagesKeepNativeRepeatsAndPunctuation() {
        let us = Locale(identifier: "en_US")
        #expect(
            DictationFormatting.formatOffline("Nous nous sommes vus.", language: "fr", locale: us)
                == "Nous nous sommes vus."
        )
        #expect(
            DictationFormatting.formatOffline(
                "Hola nueva línea cómo estás signo de interrogación",
                language: "es",
                locale: us
            ) == "Hola\ncómo estás?"
        )
        #expect(
            DictationFormatting.formatOffline(
                "Rendez-vous at 3.30 point",
                language: "fr",
                locale: us
            ) == "Rendez-vous at 3.30."
        )
    }
}
