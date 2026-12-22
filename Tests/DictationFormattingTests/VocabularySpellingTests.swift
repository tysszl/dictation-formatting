import Testing
@testable import DictationFormatting

@Suite struct VocabularySpellingTests {
    private let terms = ["WeChat", "ApoB", "GPT4", "HTTP-2", "SwiftUI", "LabCorp", "iPhone", "iPhone 17", "X-ray", "Plan B",
                         "Grand Canyon", "O'Reilly Media", "kettle-bell"]

    private func spelled(_ text: String) -> String { VocabularySpelling.apply(terms, to: text) }

    @Test(arguments: [
        ("should I use we chat", "should I use WeChat"),
        ("my Apo B was high", "my ApoB was high"),
        ("my apo b, then", "my ApoB, then"),
        ("the GPT 4 model", "the GPT4 model"),
        ("the HTTP 2 protocol", "the HTTP-2 protocol"),
        ("swift ui and lab corp", "SwiftUI and LabCorp"),
        ("wechat WECHAT We-Chat", "WeChat WeChat WeChat"),
    ])
    func compoundTerms(text: String, expected: String) { #expect(spelled(text) == expected) }

    @Test(arguments: [
        ("wechat's app", "WeChat's app"),
        ("we chat’s app", "WeChat’s app"),
        ("apo b's range", "ApoB's range"),
        ("plan b's cost", "Plan B's cost"),
    ])
    func possessives(text: String, expected: String) { #expect(spelled(text) == expected) }

    @Test(arguments: [
        ("an x ray and plan b", "an X-ray and Plan B"),
        ("the grand canyon trip", "the Grand Canyon trip"),
        ("my iphone 17 broke", "my iPhone 17 broke"),
        ("o'reilly media books", "O'Reilly Media books"),
    ])
    func hyphenatedAndMultiWordTerms(text: String, expected: String) { #expect(spelled(text) == expected) }

    @Test func caseIsTheTermsExceptALowercaseTermStartingASentence() {
        #expect(spelled("Iphone first. IPHONE next.") == "iPhone first. iPhone next.")
        #expect(spelled("Kettle bell swings, then kettle bell rows.") == "Kettle-bell swings, then kettle-bell rows.")
    }

    @Test(arguments: [
        "I phone my mom", "I took GPT 4.5 times", "GPT 4-5 a day", "we, chat", "we. Chat later", "We\nchat", "the grand piano",
        "a plan, B side", "Hello there, how are you?", "",
    ])
    func otherWordsStay(text: String) { #expect(spelled(text) == text) }

    @Test(arguments: [
        "Mail info@grandcanyon.com please.", "See https://www.grandcanyon.com/map today.", "Open labcorp.com and log in.",
        "Run `swiftui-preview` now.",
    ])
    func linksAddressesAndCodeStay(text: String) { #expect(spelled(text) == text) }

    @Test func wordsBesideALinkAreStillSpelled() {
        #expect(spelled("we chat about https://labcorp.com. swift ui.") == "WeChat about https://labcorp.com. SwiftUI.")
    }

    @Test func plainWordsNeverChangeCapitals() {
        let text = "It will help us run the ad in that pane. Shell works."
        #expect(VocabularySpelling.apply(["IT", "Will", "US", "AD", "Pane", "shell"], to: text) == text)
    }

    @Test func termsThatStartOrEndWithAMarkAreLeftAlone() {
        let text = "Open /help and help tabs, a net, Yahoo! and Lp(a)."
        #expect(VocabularySpelling.apply(["/help", ".NET", "Yahoo!", "Lp(a)"], to: text) == text)
    }

    @Test func applyingTwiceChangesNothingMore() {
        let once = spelled("we chat, apo b, GPT 4, x ray, kettle bell, iphone 17's case")
        #expect(spelled(once) == once)
    }

    @Test func emptyTermsAndKeys() {
        #expect(VocabularySpelling.apply([], to: "we chat") == "we chat")
        #expect(VocabularySpelling.apply(["", "  ", "-"], to: "we chat") == "we chat")
        #expect(VocabularySpelling.apply([" WeChat "], to: "we chat") == "WeChat")
        #expect(VocabularySpelling.normalizedKey("HTTP-2") == "http2")
    }
}
