import Testing
@testable import DictationFormatting

@Suite struct TermCasingTests {
    let terms = ["OpenAI", "SwiftUI", "ApoB", "Lp(a)", "WeChat", "AD", "pane", "/help"]

    @Test func lowercasedTermsGetTheirFormBack() {
        let raw = "OpenAI and SwiftUI, ApoB, Lp(a), WeChat. /help"
        let cleaned = "openai and swiftui, apob, lp(a), wechat. /help"
        #expect(TermCasing.apply(terms, to: cleaned, before: raw) == raw)
    }

    @Test func wordsTheSpeakerDidNotSayAsTermsStay() {
        let raw = "The ad ran on the pane. AD is fine."
        let cleaned = "the ad ran on the pane. ad is fine."
        #expect(TermCasing.apply(terms, to: cleaned, before: raw) == "the ad ran on the pane. AD is fine.")
    }

    @Test func textAlreadyInFormIsUnchanged() {
        let text = "OpenAI with SwiftUI."
        #expect(TermCasing.apply(terms, to: text, before: text) == text)
    }
}
