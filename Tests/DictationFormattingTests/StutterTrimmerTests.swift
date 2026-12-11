import Testing
@testable import DictationFormatting

struct StutterTrimmerTests {
    @Test(arguments: [
        ("a recap recap of it", "a recap of it"),
        ("the the plan", "the plan"),
        ("the the the plan", "the plan"),
        ("I went to, to the store", "I went to the store"),
        ("We we should go", "We should go"),
        ("Done. The the plan works.", "Done. The plan works."),
        ("I I think", "I think"),
        ("I'm, I'm late", "I'm late"),
        ("It’s it’s fine", "It’s fine"),
        ("a a lot", "a lot"),
        ("send the report report.", "send the report."),
        ("\"the the plan\"", "\"the plan\""),
    ])
    func oneWord(text: String, expected: String) { #expect(StutterTrimmer.apply(text) == expected) }

    @Test(arguments: [
        ("it is in the in the car", "it is in the car"),
        ("in the in the in the car", "in the car"),
        ("I want, I want to go", "I want to go"),
        ("In the in the car", "In the car"),
        ("and the and the dog", "and the dog"),
        ("I think I think so", "I think so"),
        ("we should we should.", "we should."),
    ])
    func twoWords(text: String, expected: String) { #expect(StutterTrimmer.apply(text) == expected) }

    @Test(arguments: [
        "Sol. Sol is the brand", "the plan? Plan on it", "stop it! it hurts", "the plan; plan on it", "the plan: plan on it",
        "the plan\nplan on it", "the plan — plan on it", "the plan – plan on it", "the plan \"plan\" here", "the plan (plan) here",
        "the plan 'plan' here", "I want. I want it", "in the; in the car", "the plan,, plan", "the plan... plan",
    ])
    func boundariesStay(text: String) { #expect(StutterTrimmer.apply(text) == text) }

    @Test(arguments: [
        "10 10", "five five", "call five five five, one two one two", "twenty five twenty five", "B12 B12", "five dollars five dollars",
    ])
    func numbersStay(text: String) { #expect(StutterTrimmer.apply(text) == text) }

    @Test(arguments: [
        "I know that that works", "she had had enough", "what I was looking for for a while", "it kicks in in 2027", "what it is is hard",
        "what it was was luck", "those who can can", "log on on Monday", "move out out west", "very very good", "really, really good",
        "so so", "much much better", "many many times", "no no", "no, no, no", "yes yes", "bye bye", "night night", "ha ha ha ha",
        "blah blah blah", "knock knock", "chop chop", "boom boom", "oh oh", "do do it", "up up and away", "down down", "gave it it all",
    ])
    func protectedWordsStay(text: String) { #expect(StutterTrimmer.apply(text) == text) }

    @Test(arguments: [
        "I told you you could", "I gave her her keys", "after this this will change", "what they are are models", "the ones who will will",
        "there there", "a win win", "I'm not not going", "wait, wait", "a long long time", "Will will be there",
        "over and over and nobody came", "over and over and over", "and more and more people", "day by day by day", "hand in hand in the park",
        "back to back to back", "went to back to back meetings", "translated word for word for me", "if you know you know",
        "thank you thank you", "come on, come on", "Duran Duran played", "New York New York", "ask Mark mark it", "vitamin A a day",
    ])
    func otherRealEnglishStays(text: String) { #expect(StutterTrimmer.apply(text) == text) }

    @Test(arguments: [
        "add it to to-do lists", "the co-op op", "see the the.com site", "dash dash help", "a line new line new line b",
        "fire emoji fire emoji", "theme the", "then the", "", " ", "word", "Nothing repeats here, at all.",
    ])
    func compoundsCommandsAndPlainTextStay(text: String) { #expect(StutterTrimmer.apply(text) == text) }
}
