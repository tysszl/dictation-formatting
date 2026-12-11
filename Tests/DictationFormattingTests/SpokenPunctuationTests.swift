// English cases adapted from Hex's SpokenPunctuationTests (MIT, Christopher Langton), plus
// common speech-model transcripts.
import XCTest
@testable import DictationFormatting

final class SpokenPunctuationTests: XCTestCase {
    private func punctuated(_ text: String) -> String { SpokenPunctuation.apply(text) }

    func testFromSpeechTranscriber() {
        XCTAssertEqual(punctuated("That is amazing exclamation point."), "That is amazing!")
        XCTAssertEqual(punctuated("I came semicolon, I saw semicolon, I conquered."), "I came; I saw; I conquered.")
        XCTAssertEqual(punctuated("It was good dash really good."), "It was good – really good.")
        XCTAssertEqual(punctuated("She said, open quote, hello, their close quote, and left."), "She said, “hello, their”, and left.")
        XCTAssertEqual(punctuated("Wait for it, ellipsis."), "Wait for it…")
        XCTAssertEqual(punctuated("Thanks so much, exclamation point CU tomorrow period."), "Thanks so much! CU tomorrow.")
        XCTAssertEqual(punctuated("I'll be there at noon, see you soon."), "I'll be there at noon, see you soon.")
    }

    func testFromFluid() {
        XCTAssertEqual(punctuated("I'll be there at noon, comma, see you soon, period"), "I'll be there at noon, see you soon.")
        XCTAssertEqual(punctuated("Are you coming tonight question mark?"), "Are you coming tonight?")
        XCTAssertEqual(punctuated("Here is the plan colon we leave at noon full stop."), "Here is the plan: we leave at noon.")
        XCTAssertEqual(punctuated("I'm seriously impressed! exclamation Mark."), "I'm seriously impressed!")
        // A blocker word before a mark the model wrote (casual dictation).
        XCTAssertEqual(punctuated("You're not the only one! exclamation mark."), "You're not the only one!")
        XCTAssertEqual(punctuated("I want that one. Question mark?"), "I want that one?")
        // After "this" or "that" at a sentence's end (casual dictation).
        XCTAssertEqual(punctuated("I love this exclamation mark."), "I love this!")
        XCTAssertEqual(punctuated("I really love this exclamation mark."), "I really love this!")
        XCTAssertEqual(punctuated("I really love this, exclamation mark."), "I really love this!")
        XCTAssertEqual(punctuated("Did you see that question mark"), "Did you see that?")
        // Still prose mid-sentence.
        XCTAssertEqual(punctuated("Put a question mark after the title."), "Put a question mark after the title.")
        XCTAssertEqual(punctuated("The exclamation mark is too much."), "The exclamation mark is too much.")
        XCTAssertEqual(punctuated("Well man, that would pretty much cover everything then. Exclamation mark."),
                       "Well man, that would pretty much cover everything then!")
        XCTAssertEqual(punctuated("Hi Sarah comma\nthanks for the update period"), "Hi Sarah,\nthanks for the update.")
    }

    func testCommands() {
        XCTAssertEqual(punctuated("Hi Sarah comma how are you question mark"), "Hi Sarah, how are you?")
        XCTAssertEqual(punctuated("I'm on my way period see you soon"), "I'm on my way. See you soon")
        XCTAssertEqual(punctuated("Note to self colon buy milk"), "Note to self: buy milk")
        XCTAssertEqual(punctuated("Meet me at 5 period"), "Meet me at 5.")
        XCTAssertEqual(punctuated("Love you smiley face"), "Love you :-)")
        XCTAssertEqual(punctuated("Thanks exclamation point exclamation point"), "Thanks!")
    }

    func testLineBreaks() {
        XCTAssertEqual(punctuated("Dear Sam, new line, thanks for the help, new paragraph see you soon."),
                       "Dear Sam\nthanks for the help\n\nsee you soon.")
        XCTAssertEqual(punctuated("Hi Sarah comma new line thanks for the update period"), "Hi Sarah,\nthanks for the update.")
        XCTAssertEqual(punctuated("First line new line second line."), "First line\nsecond line.")
    }

    func testListsAreFormattedWhenAsked() {
        XCTAssertEqual(SpokenPunctuation.apply("Groceries, bullet, eggs, bullet, milk.", formatLists: true), "Groceries:\n- Eggs\n- Milk")
        XCTAssertEqual(SpokenPunctuation.apply("First, preheat. Second, mix.", formatLists: true), "1. Preheat\n2. Mix")
        XCTAssertEqual(SpokenPunctuation.apply("Hi Sam comma new line thanks period", formatLists: true), "Hi Sam,\nthanks.")
    }

    func testListsAreNotFormatted() {
        XCTAssertEqual(punctuated("Groceries, bullet, eggs, bullet, milk."), "Groceries, bullet, eggs, bullet, milk.")
        XCTAssertEqual(punctuated("First, preheat. Second, mix."), "First, preheat. Second, mix.")
    }

    func testProseStays() {
        for text in ["For a period of time.", "The comma is wrong.", "A dash of salt.", "Exclamation mark is a word I said first.", "We bought a new line of shoes.", "Add a new paragraph about pricing.",
                     "That is amazing!", "Here is the plan: we leave at noon."] {
            XCTAssertEqual(punctuated(text), text)
        }
    }
}
