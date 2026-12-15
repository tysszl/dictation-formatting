import Testing
@testable import DictationFormatting

@Suite struct ContextSpliceTests {
    private func splice(_ text: String, _ before: String?, _ after: String?, terms: [String] = []) -> String {
        ContextSplice.apply(text, before: before, after: after, vocabularyTerms: terms)
    }

    // MARK: Whole splices

    @Test func insertsIntoTheMiddleOfASentence() {
        #expect(splice("The blue one.", "I bought", "yesterday.") == " the blue one ")
        #expect(splice("The blue one.", "I bought ", " yesterday.") == "the blue one")
        #expect(splice("With Sarah.", "Lunch", ", then home.") == " with Sarah")
    }

    @Test func replacesSelectedText() {
        // "Send [it] today." and a selection that took its spaces along.
        #expect(splice("The report.", "Send ", " today.") == "the report")
        #expect(splice("The report.", "Send", "today.") == " the report ")
        // A whole selected sentence between two others stays a sentence.
        #expect(splice("The plan works.", "It is late. ", " We should go.") == "The plan works.")
        // The whole field was selected.
        #expect(splice("The plan works.", "", "") == "The plan works.")
    }

    @Test func unknownContextChangesNothing() {
        #expect(splice("The plan works.", nil, nil) == "The plan works.")
        #expect(splice("", "word", "word") == "")
    }

    @Test func eachSideWorksAlone() {
        #expect(splice("The plan works.", "I think", nil) == " the plan works.")
        #expect(splice("The plan works.", nil, "and it") == "The plan works ")
    }

    @Test func insertsIntoAParenthesisInASentence() {
        #expect(splice("A warm one.", "Bring a jacket (", ") just in case.") == "a warm one")
        #expect(splice("Right now.", "We should head out", ".") == " right now")
        #expect(splice("A warm one.", "Bring a jacket. (", ")") == "A warm one.")
        #expect(splice("Sarah's old one.", "Bring a jacket (", ") just in case.") == "Sarah's old one")
    }

    // MARK: Leading space

    @Test func spaceAfterText() {
        #expect(splice("How are you", "Hello there.", nil) == " How are you")
        #expect(splice("you", "thank", nil) == " you")
    }

    @Test(arguments: [nil, "", "Hi. ", "Hi\n", "Hi.\t", "(", "see (", "see [", "see “", "see ‘", "see \"", "\"", "and/", "well-", "well—"] as [String?])
    func noLeadingSpaceWithoutTextAtTheCursor(before: String?) {
        #expect(splice("hello", before, nil) == "hello")
    }

    @Test func spaceAfterClosingStraightQuote() {
        #expect(splice("and left", "he said \"hi\"", nil) == " and left")
    }

    @Test(arguments: [".", ", then", "; and", ": x", "!", "?", "…", ")", "]", "'s", "’s", "\" he said", "” he said", " then", "\nthen"])
    func noLeadingSpaceBeforeAttachingText(text: String) {
        #expect(splice(text, "word", nil) == text)
    }

    // MARK: Trailing space

    @Test(arguments: ["word", "Word", "5 pm", "(see", "[1]", "“so", "‘so", "\"so"])
    func spaceBeforeAWordOrOpening(after: String) {
        #expect(splice("hello", nil, after) == "hello ")
    }

    @Test(arguments: [nil, "", " word", "\nword", ", so", ".", "?", ")", "'s", "’s", "”", "\"", "\" he said", "\", he said"] as [String?])
    func noTrailingSpaceOtherwise(after: String?) {
        #expect(splice("hello", nil, after) == "hello")
    }

    @Test(arguments: ["hello ", "hello\n", "see (", "see [", "see “", "see ‘", "see \"", "\"", "and/", "well-", "well—"])
    func noTrailingSpaceAfterOpeningText(text: String) {
        #expect(splice(text, nil, "word") == text)
    }

    @Test func aClosingStraightQuoteGetsASpace() {
        #expect(splice("he said \"hi\"", nil, "and left") == "he said \"hi\" ")
    }

    // MARK: Trailing period

    @Test(arguments: [
        " and left", "  and left", ", then", "; then", ": then", " — then", " – then", " - then", "-ish", ".", "?", "!",
        ") and left", "” and left", "\" she said", "\", she said", ").", " (the old one) too",
    ])
    func periodGoesWhenTheSentenceContinues(after: String) {
        #expect(splice("On my way.", nil, after) == "On my way")
    }

    @Test(arguments: [
        nil, "", " ", "\n", "\nand left", " \nand left", "\n- item", " We left.", " I left.", " 5 left.", ")", "”", ") We left.", "” We left.", " 🎉",
    ] as [String?])
    func periodStaysOtherwise(after: String?) {
        #expect(splice("On my way.", nil, after) == "On my way.")
    }

    @Test func onlyTheLastOfSeveralSentencesContinues() {
        #expect(splice("I got home. Then I slept.", nil, " and woke up") == "I got home. Then I slept")
        #expect(splice("I got home. Then I slept.", nil, " We woke up.") == "I got home. Then I slept.")
        #expect(splice("I got home. Then I slept.", nil, "\n") == "I got home. Then I slept.")
    }

    @Test(arguments: [
        "Ready?", "Ready!", "Well…", "Well...", "Eggs, milk, etc.", "Ask the Dr.", "At 5 p.m.", "Call Michael J.",
        "Update to v2.0.1.", "It costs 3.5.", "I slept. At 5 p.m.", "Hi\nthere.", ".",
    ])
    func otherEndingsStayBeforeAContinuation(text: String) {
        #expect(splice(text, nil, " and left") == text)
    }

    @Test func theHostsPeriodReplacesTheInserts() {
        // "etc" + "." still reads "etc." in the field.
        #expect(splice("Eggs, milk, etc.", nil, ".") == "Eggs, milk, etc")
        #expect(splice("At 5 p.m.", nil, ". Then") == "At 5 p.m")
        #expect(splice("Hi\nthere.", nil, ".") == "Hi\nthere")
        for text in ["Well...", "Well…", "Ready?", ".", "ok"] { #expect(splice(text, nil, ".") == text) }
    }

    // MARK: Leading capital

    @Test(arguments: [
        ("The plan", "the plan"), ("A dog", "a dog"), ("And then", "and then"), ("It's fine", "it's fine"), ("It’s fine", "it’s fine"),
        ("Don't go", "don't go"), ("Won’t go", "won’t go"), ("They're here", "they're here"), ("Maybe, if so", "maybe, if so"),
        ("Tomorrow.", "tomorrow."), ("So I left", "so I left"), ("The API", "the API"),
    ])
    func commonWordsGoLowercaseMidSentence(text: String, expected: String) {
        #expect(splice(text, "we said ", nil) == expected)
    }

    @Test(arguments: [
        "I think", "I'm in", "I’ll go", "I've been", "I'd go", "API keys", "CO2 levels", "PDFs too", "IT support", "US sales",
        "iPhone cases", "macOS apps", "GitHub issues", "Sarah left", "Sarah's car", "Paris", "Monday works", "Will called",
        "May works", "Mark called", "A", "A.", "A+ work", "In-N-Out", "On.com", "THE END", "\"The end\"", "5 of us",
    ])
    func namesAndUnknownWordsKeepTheirCase(text: String) {
        #expect(splice(text, "we said ", nil) == text)
    }

    @Test(arguments: [
        "Right now", "Earlier today", "Better than that", "Sure thing", "Nearby if possible", "Outside the house", "Inside",
        "Around noon", "Straight home", "Good.", "Me too", "Go home", "Send it", "Working on it", "Called them", "New ones",
        "First thing", "First, Sarah", "Then Sarah", "With Sarah", "The Monday call", "Call Sarah", "Good I think", "Fine I'm in",
        "A Tuesday call", "A 5 pm call", "Follow-up calls", "Well-known ones", "And/or both", "Who's there", "Let's go", "Shouldn’t we",
    ])
    func ordinaryWordsOfEveryKindGoLowercase(text: String) {
        #expect(splice(text, "we said ", nil) == text.prefix(1).lowercased() + text.dropFirst())
    }

    @Test(arguments: [
        "Quickly", "Directly", "Gently", "Curiously", "Effectively", "Hopefully", "Effortlessly", "Surprisingly", "Automatically",
        "Approximately", "Consistently", "Instantly", "Repeatedly", "Presumably", "Incredibly",
    ])
    func adverbsGoLowercase(word: String) {
        #expect(splice(word + " so", "we said ", nil) == word.lowercased() + " so")
    }

    @Test(arguments: [
        "Emily", "Kelly", "Sally", "Lily", "Billy", "Holly", "Molly", "Reilly", "Wally", "Ally", "Polly", "Kimberly", "Beverly", "Carly",
        "Connally", "Brently", "Lively", "Italy", "Sicily", "July", "Grace", "Hope", "Rose", "Dawn", "Bill", "Frank", "Grant", "Chase",
        "Drew", "Rob", "Sue", "Art", "Dean", "Miles", "Young", "Long", "Green", "Brown", "Black", "White", "West", "King",
    ])
    func namesThatLookLikeWordsKeepTheirCapital(name: String) {
        #expect(splice(name + " said so", "we said ", nil) == name + " said so")
        #expect(splice(name + ".", "we saw (", ") there") == name)
    }

    @Test(arguments: [
        "Monday", "Friday", "January", "March", "April", "May", "August", "December", "Christmas", "Paris", "Reading", "Nice", "Turkey",
        "English", "Apple", "Amazon", "Target", "Slack", "Zoom", "Swift", "Notion", "Teams", "Signal", "Maps", "Safari", "Excel", "Word",
        "Anne-Marie", "Coca-Cola", "Mom", "Dad", "God",
    ])
    func placesDatesAndProductsKeepTheirCapital(name: String) {
        #expect(splice(name + " is fine", "we said ", nil) == name + " is fine")
    }

    @Test(arguments: [
        "New York", "First Street", "Best Buy", "Great Britain", "Red Sox", "Old Navy", "Whole Foods", "Good Friday", "Big Sur", "Open AI",
        "Little Italy", "Real Madrid", "Five Guys", "Cold War", "High Point",
    ])
    func describingWordsThatStartANameKeepTheirCapital(name: String) {
        #expect(splice(name + " is fine", "we said ", nil) == name + " is fine")
    }

    @Test func vocabularyTermsKeepTheirCase() {
        #expect(splice("The Daily is on", "I heard ", nil, terms: ["The Daily"]) == "The Daily is on")
        #expect(splice("The Dailys are on", "I heard ", nil, terms: ["The Daily"]) == "the Dailys are on")
        #expect(splice("Next is slow", "I think ", nil, terms: [" Next "]) == "Next is slow")
        // A term saved in lowercase is lowercase mid-sentence.
        #expect(splice("Kubectl is slow", "I think ", nil, terms: ["kubectl"]) == "kubectl is slow")
        #expect(splice("Kubectl is slow", "Done. ", nil, terms: ["kubectl"]) == "Kubectl is slow")
    }

    @Test(arguments: ["we said ", "we said, ", "we; ", "it is — ", "R&D & ", "about 50% ", "room 5 ", "the (old) ", "the \"old\" ", "the “old” ", "Done. we said ", "- milk and ", "1) milk and ",
        "a jacket (", "a jacket [", "a jacket ( ", "a jacket ((", "a jacket (the ", "the \"old\" (", "- a jacket (", "Done. a jacket (", "a jacket —", "a jacket - ", "red/", "he said \"we "])
    func midSentenceBefore(before: String) {
        #expect(splice("The plan", before, nil) == "the plan")
    }

    @Test(arguments: [
        nil, "", " ", "Done. ", "Done! ", "Done? ", "Done… ", "Note: ", "he said \"go.\" ", "he left (late.) ", "we said\n", "we said\n  ",
        "- ", "* ", "• ", "1. ", "2) ", "(3) ", "a) ", "- [ ] ", "- [x] ", "> ", "## ", "we said\n- ", "he said \"", "he said “", "nice 🎉 ",
        "(", " (", "[", "Done. (", "Done! [", "Done? (", "Done.) (", "Note: (", "we said\n(", "- (", "1. (", "2) (", "- [ ] (", "> (", "he said (\"", "he said “(", "he said ‘",
        "Done. — ", "Done. - ", "https://",
    ] as [String?])
    func sentenceOrLineStartBefore(before: String?) {
        #expect(splice("The plan", before, nil).hasSuffix("The plan"))
    }
}
