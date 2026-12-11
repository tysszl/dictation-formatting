import Testing
@testable import DictationFormatting

@Suite struct TrailingPeriodTests {
    @Test(arguments: [
        ("On my way.", "On my way"), ("ok.", "ok"), ("See you at 5.", "See you at 5"), ("So am I.", "So am I"), ("I said no.", "I said no"),
        ("Go to example.com.", "Go to example.com"), ("It was $3.50 cheaper, thanks.", "It was $3.50 cheaper, thanks"),
        ("That is the best.", "That is the best"), ("He said \"hi\".", "He said \"hi\""),
    ])
    func oneSentenceLosesItsPeriod(text: String, expected: String) { #expect(TrailingPeriod.strip(text) == expected) }

    @Test(arguments: [
        "On my way. See you.", "Really? Yes.", "Great! Thanks.", "He said \"go.\" I went.", "Hi\nthere.", "Wait… ok.", "Well... ok.",
    ])
    func severalSentencesKeepTheirs(text: String) { #expect(TrailingPeriod.strip(text) == text) }

    @Test(arguments: [
        "Ready?", "Ready!", "Well…", "Well...", "Well..", "What?.", "No period", "", ".", " .",
    ])
    func otherEndingsStay(text: String) { #expect(TrailingPeriod.strip(text) == text) }

    @Test(arguments: [
        "Ask the Dr.", "Mr.", "Mrs.", "Ms.", "Sammy Davis Jr.", "Ken Griffey Sr.", "Ask the Prof.", "On Main St.", "us vs.", "Eggs, milk, etc.",
        "for example, e.g.", "that is, i.e.", "At 5 p.m.", "At 9 a.m.", "In the U.S.", "in the u.s.", "Call Michael J.", "She has a Ph.D.",
        "It costs 3.5.", "Update to v2.0.1.", "1.",
    ])
    func abbreviationsAndDecimalsStay(text: String) { #expect(TrailingPeriod.strip(text) == text) }
}
