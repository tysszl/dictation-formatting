import Foundation
import Testing
@testable import DictationFormatting

// Ported from Hex (github.com/anomalyco/hex, ios/HEXMobileTests/TranscriptCleanupTests.swift at
// 5f009c9), MIT License, Copyright (c) 2026 Christopher Langton, plus time-preposition
// clock cases.
@Suite struct SpokenNumbersTests {
    @Test func spokenNumbersBecomeDigits() {
        for (heard, written) in [
            ("Between five and ten minutes.", "Between 5 and 10 minutes."),
            ("Two or three days.", "2 or 3 days."),
            ("One to two hours.", "1 to 2 hours."),
            ("Meet at seven fifteen pm.", "Meet at 7:15 pm."),
            ("Seven oh five am.", "7:05 am."),
            ("At five o'clock.", "At 5 o'clock."),
            ("It's one mile away.", "It's 1 mile away."),
            ("It costs one dollar.", "It costs $1."),
            ("Five million dollars.", "$5 million."),
            ("Two thousand and five.", "2005."),
            ("May second.", "May 2nd."),
            ("On the first of may.", "On the 1st of may."),
            ("On September thirtieth.", "On September 30th."),
            ("Five point five dollars.", "$5.50."),
            ("Call five five five, one two three, four five six seven.", "Call 555-123-4567."),
            ("Built in nineteen oh five.", "Built in 1905."),
            ("It's minus one.", "It's -1."),
            ("Twenty-five people.", "25 people."),
            ("Two hundred people.", "200 people."),
            ("Three point five million.", "3.5 million."),
            ("Twenty one guns.", "21 guns."),
            ("Six feet.", "6 feet."),
            ("A hundred and fifty people came.", "150 people came."),
            ("About a hundred and twenty.", "About 120."),
            ("It was a hundred and five degrees.", "It was 105 degrees."),
            ("I gave a hundred and ten percent.", "I gave 110%."),
            ("A thousand and one nights.", "1001 nights."),
            ("One point twenty one gigawatts.", "1.21 gigawatts."),
            ("Ten to fifteen percent.", "10 to 15%."),
            ("Five to ten percent.", "5 to 10%."),
            ("Fifty one percent.", "51%."),
            ("One in ten people.", "1 in 10 people."),
            ("Eight out of ten cats.", "8 out of 10 cats."),
            ("Nine times out of ten.", "9 times out of 10."),
            ("From zero to one hundred.", "From 0 to 100."),
            ("She is five foot six.", "She is 5 foot 6."),
            ("The code is oh four seven two.", "The code is 0472."),
            ("My zip is nine oh two one oh.", "My zip is 90210."),
            ("Area fifty one.", "Area 51."),
            ("Apollo thirteen.", "Apollo 13."),
            ("I shop at Forever Twenty One.", "I shop at Forever 21."),
            ("iPhone seventeen pro.", "iPhone 17 pro."),
            ("Windows eleven.", "Windows 11."),
            ("Twenty people came.", "20 people came."),
            // Time-preposition spoken clock times & ranges (preposition extension).
            ("Let's meet at three thirty.", "Let's meet at 3:30."),
            ("Let's meet at three thirty tomorrow.", "Let's meet at 3:30 tomorrow."),
            ("The train leaves at seven fifteen.", "The train leaves at 7:15."),
            ("We got there at two oh five.", "We got there at 2:05."),
            ("We got there at two o five.", "We got there at 2:05."),
            ("Call me by ten forty five.", "Call me by 10:45."),
            ("Around twelve thirty works.", "Around 12:30 works."),
            ("I'm free from two to four thirty.", "I'm free from 2 to 4:30."),
            ("I'm free from two thirty to four thirty.", "I'm free from 2:30 to 4:30."),
            ("Can we meet between two thirty and four thirty?", "Can we meet between 2:30 and 4:30?"),
            // Hyphenated years & shorthand hundreds anchored by currency/units/ratios.
            ("That kicks in by twenty-thirty.", "That kicks in by 2030."),
            ("Planned for twenty-twenty-six.", "Planned for 2026."),
            ("Built in nineteen o five.", "Built in 1905."),
            ("I need about one fifty dollars.", "I need about $150."),
            ("I need about a hundred and fifty dollars.", "I need about $150."),
            ("Blood pressure one fifteen slash seventy five.", "Blood pressure 115 slash 75."),
            ("My blood pressure is one twenty over eighty.", "My blood pressure is 120 over 80."),
            ("The oven is at three fifty degrees.", "The oven is at 350 degrees."),
            ("I weigh one eighty pounds.", "I weigh 180 pounds."),
        ] {
            #expect(SpokenNumbers.digits(in: heard, language: "en-US") == written, "\(heard)")
        }
    }

    @Test func spokenNumbersLeaveAmbiguousAndProseUntouched() {
        for heard in [
            "One of them is broken.",
            "No one came to the meeting.",
            "That's the one I wanted.",
            "For once, it worked.",
            "To be honest, I won the game.",
            "I want to go too.",
            "Give me a second.",
            "We'll go through them one by one.",
            "We need one more chair.",
            "Use half a cup of sugar.",
            "Two thirds of the team agreed.",
            "I'll be there in one and a half hours.",
            "She finished first in the race.",
            "This is the third time I've asked.",
            "The app is four ninety nine a month.",
            "Lunch was twelve fifty.",
            "Priced at three fifty.",
            "Mortgage rate at four twenty five.",
            "Give me twenty-thirty minutes.",
            "The score was three to one.",
            "Kids aged eight to twelve can join.",
            "I ate breakfast at eight.",
            "We shipped build one thirty this morning.",
            "I work nine to five.",
            "The five point plan.",
            "Back in the nineteen nineties.",
            "Just my two cents.",
            "Ten to five.",
            "One or two people came.",
            "We sold 2,400 units.",
            "The app is $4.99 a month.",
            "Meet at 7:15.",
            "He lives on the twenty first floor.",
            "Have you tried GPT five yet?",
            "The deadline is march third.",
            "Two plus two equals four.",
            "Five, six, seven.",
            "Five five.",
            "It's a two-way street.",
            "Take a ten-minute break.",
            "Quarter past two.",
            "Twenty past six.",
            "Two of us went.",
            "Those two are fine.",
            "Two dozen eggs.",
            "A hundred people.",
            "I love Twenty One Pilots.",
            "Use Eleven Labs for the voice.",
            "Ten Thousand Villages has nice gifts.",
            "I watched Fifty Shades of Grey.",
            "We saw Twelve Angry Men.",
            "I watch Sixty Minutes.",
            "Let's get Five Guys for lunch.",
            "We went to Six Flags.",
            "Ten minus five is five.",
            "Ten times two is twenty.",
            "Ten minus five.",
            "At one point two people left.",
            "Oh one more thing.",
            "A hundred percent.",
            "It cost a hundred dollars.",
            "It's a couple hundred bucks.",
            "A few thousand people came.",
            "A million reasons.",
            "Half a million people.",
            "Two to three hundred people.",
            "One or two hundred people.",
        ] {
            #expect(SpokenNumbers.digits(in: heard, language: "en-US") == heard, "\(heard)")
        }
    }

    @Test func protectedTermsAndNonEnglishStayUntouched() {
        for (heard, term) in [
            ("let's get five guys for lunch", "Five Guys"),
            ("We love twenty one pilots.", "Twenty One Pilots"),
            ("I got a gift at ten thousand villages.", "Ten Thousand Villages"),
            ("I listen to nine inch nails.", "Nine Inch Nails"),
        ] {
            #expect(SpokenNumbers.digits(in: heard, language: "en-US", protectedTerms: [term]) == heard, "\(term)")
        }
        #expect(
            SpokenNumbers.digits(in: "Five guys ordered twenty five burgers.", language: "en-US", protectedTerms: ["Five Guys"])
                == "Five guys ordered 25 burgers."
        )
        #expect(SpokenNumbers.digits(in: "Cinco punto cinco.", language: "es-ES") == "Cinco punto cinco.")
        #expect(SpokenNumbers.digits(in: "The ratio is five point five.", language: "fr-FR") == "The ratio is five point five.")
    }

    @Test func engineWrittenPoundAmountsRewriteByLocaleAndWeightContext() {
        let us = Locale(identifier: "en_US")
        let gb = Locale(identifier: "en_GB")

        for (heard, written) in [
            ("This year I lost £30", "This year I lost 30 pounds"),
            ("It cost £30.", "It cost 30 pounds."),
            ("I lost £1.", "I lost 1 pound."),
            ("It weighs £2.50.", "It weighs 2.50 pounds."),
            ("The crate is £1,200.", "The crate is 1,200 pounds."),
            ("It weighs £30 million.", "It weighs 30 million pounds."),
            ("I lost £30 and five ounces.", "I lost 30 pounds and 5 ounces."),
            ("Down (£30) already.", "Down (30 pounds) already."),
            ("Change of -£30.", "Change of -30 pounds."),
            ("I lost £30 pounds.", "I lost 30 pounds."),
        ] {
            #expect(SpokenNumbers.digits(in: heard, language: "en-US", locale: us) == written, "\(heard)")
        }

        // With rewritePounds: false, explicit £ produced by DictationQuantityFormatter stays untouched.
        #expect(SpokenNumbers.digits(in: "It cost £30.", language: "en-US", locale: us, rewritePounds: false) == "It cost £30.")

        // GBP keeps non-weight currency and rewrites only after weight words.
        #expect(SpokenNumbers.digits(in: "It cost £30.", language: "en-GB", locale: gb) == "It cost £30.")
        #expect(SpokenNumbers.digits(in: "This year I lost £30.", language: "en-GB", locale: gb) == "This year I lost 30 pounds.")
        #expect(SpokenNumbers.digits(in: "I lost just over £30.", language: "en-GB", locale: gb) == "I lost just over 30 pounds.")
        #expect(SpokenNumbers.digits(in: "I lost £20 to £30.", language: "en-GB", locale: gb) == "I lost 20 pounds to 30 pounds.")
        #expect(
            SpokenNumbers.digits(in: "This year I lost £30.", language: "en-US", protectedTerms: ["£30"], locale: us)
                == "This year I lost £30."
        )
    }
}
