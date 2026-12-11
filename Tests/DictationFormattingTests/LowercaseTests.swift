import Foundation
import Testing
@testable import DictationFormatting

@Suite struct LowercaseTests {
    @Test func lowercasesSentenceStartsAndI() {
        #expect(Lowercase.apply("Hey Jeff, I'm sure. I'll check on Friday.", terms: []) == "hey jeff, i'm sure. i'll check on friday.")
    }

    @Test func keepsAcronyms() {
        #expect(Lowercase.apply("The API and CO2 data, COVID-19, the U.S. and two PDFs.", terms: [])
            == "the API and CO2 data, COVID-19, the U.S. and two PDFs.")
        #expect(Lowercase.apply("Send the PDF's link.", terms: []) == "send the PDF's link.")
    }

    @Test func chatAbbreviationsGoLowercase() {
        #expect(Lowercase.apply("LOL, OK. Meet at 5 PM. LMK if that works.", terms: []) == "lol, ok. meet at 5 pm. lmk if that works.")
    }

    @Test func vocabularyTermsKeepTheirSpelling() {
        let terms = ["OpenAI", "Cloud Sync", "ApoB", "iPhone"]
        #expect(Lowercase.apply("Ask OpenAI about Cloud Sync and ApoB on my iPhone.", terms: terms)
            == "ask OpenAI about Cloud Sync and ApoB on my iPhone.")
    }

    @Test func aLowercaseTermLowercasesAnAcronym() {
        #expect(Lowercase.apply("Stop at CVS.", terms: ["cvs"]) == "stop at cvs.")
    }

    @Test func oneLetterWithDigitsGoesLowercase() {
        #expect(Lowercase.apply("Take B12 in Q4.", terms: []) == "take b12 in q4.")
    }
}
