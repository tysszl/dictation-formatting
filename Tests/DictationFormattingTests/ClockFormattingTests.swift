import Foundation
import Testing
@testable import DictationFormatting

// Adapted from Hex (github.com/anomalyco/hex, ios/HEXMobileTests/CleanupV3Tests.swift at
// 5f009c9), MIT License, Copyright (c) 2026 Christopher Langton, plus range-continuation
// dot times, financial/unit decimal guards, and numeric spoken slash tests.
@Suite struct ClockFormattingTests {
    @Test func formatsDotClocksMilitaryTimesAndSplitRanges() {
        for (heard, want) in [
            ("Let's meet at 3.30 tomorrow.", "Let's meet at 3:30 tomorrow."),
            ("My flight leaves at 7.15 a.m.", "My flight leaves at 7:15 a.m."),
            ("Call me around 10.45 p.m.", "Call me around 10:45 p.m."),
            ("We got there at 2.05.", "We got there at 2:05."),
            ("Lunch at 12.30 works.", "Lunch at 12:30 works."),
            ("7.15 a.m. works for me.", "7:15 a.m. works for me."),
            ("See you at 3.30pm.", "See you at 3:30pm."),
            ("I'm free from 2 to 4.30.", "I'm free from 2 to 4:30."),
            ("I'm free from 2.30 to 4.30.", "I'm free from 2:30 to 4:30."),
            ("Between 2 and 4.30 works.", "Between 2 and 4:30 works."),
            ("Call me at 3 or 3.30.", "Call me at 3 or 3:30."),
            ("Let's meet on Thursday at 2.30.", "Let's meet on Thursday at 2:30."),
            ("from 09 to\t08,  30", "from 09:00 to\t08:30"),
            ("from 10 to 12, 15 to 17, 30 local", "from 10:00 to 12:15 to 17, 30 local"),
            ("at 0000", "at 00:00"),
            ("at 1430", "at 14:30"),
            ("before 1800?", "before 18:00?"),
            ("2030 your time", "20:30 your time"),
            ("between 0 through 23, 05 utc", "between 0:00 through 23:05 utc"),
            // Space-separated digit clock times (e.g. Fluid Speech Pro ITN).
            ("The meeting is from 2 30 to 4 30 for $150!", "The meeting is from 2:30 to 4:30 for $150!"),
            ("Let's meet at 3 30 tomorrow.", "Let's meet at 3:30 tomorrow."),
            ("We got there at 2 05.", "We got there at 2:05."),
            ("I'm free from 2 to 4 30.", "I'm free from 2 to 4:30."),
            ("Between 2 30 and 4 30 works.", "Between 2:30 and 4:30 works."),
            ("My flight leaves at 7 15 a.m.", "My flight leaves at 7:15 a.m."),
            ("7 15 pm works for me.", "7:15 pm works for me."),
            ("2 30 to 4 30 pm works.", "2:30 to 4:30 pm works."),
            // Strictly anchored 3-digit glued clock times.
            ("Meet at 230 pm.", "Meet at 2:30 pm."),
            ("Meet at 230pm.", "Meet at 2:30pm."),
            ("715 a.m. works for me.", "7:15 a.m. works for me."),
            ("Call at 430 your time.", "Call at 4:30 your time."),
            ("Meet 230 to 430 pm.", "Meet 2:30 to 4:30 pm."),
            ("The meeting is from 230 to 430 pm.", "The meeting is from 2:30 to 4:30 pm."),
            ("Free from 2:30 to 430.", "Free from 2:30 to 4:30."),
            ("Free from 230 to 4:30.", "Free from 2:30 to 4:30."),
            // Ascending bare 3-digit quarter-hour ranges and times followed by "in ...".
            ("The meeting is from 230 to 430.", "The meeting is from 2:30 to 4:30."),
            ("The meeting is from 230 to 430 for $150!", "The meeting is from 2:30 to 4:30 for $150!"),
            ("Between 230 and 430 works.", "Between 2:30 and 4:30 works."),
            ("I'm free from 230 until 315, then busy.", "I'm free from 2:30 until 3:15, then busy."),
            ("Let's meet at 3.30 in the afternoon.", "Let's meet at 3:30 in the afternoon."),
            ("Class from 5.45 to 6.45 in Denver.", "Class from 5:45 to 6:45 in Denver."),
            ("Class from 545 to 645 in Denver.", "Class from 5:45 to 6:45 in Denver."),
        ] {
            #expect(ClockFormatting.apply(heard) == want, "\(heard)")
            // Idempotent when run twice.
            #expect(ClockFormatting.apply(want) == want, "idempotent: \(want)")
        }
    }

    @Test func leavesRealDecimalsRatesYearsAndProtectedSpansUntouched() {
        for kept in [
            "in 2026",
            "by 2030",
            "since 1800",
            "port 1800",
            "at 1800 ms",
            "trading at 2.30 today",
            "Upgrade to version 2.30 today",
            "from 18 to 20, 30 people",
            "that's at 2.75",
            "is at 2.5",
            "that's at 4.83",
            "a mortgage at 4.25",
            "locked at 3.50",
            "rate at 4.25",
            "at 4.25%",
            "at 4.25 percent",
            "at $3.50",
            "at 2.50 million",
            "at 3.25 degrees",
            "at 1.50 GB",
            "up to 4.30",
            "Check `at 2.30` in code.",
            "Visit https://example.com/at/2.30 today.",
            // Unanchored 3-digit numbers and space-separated non-time digits stay untouched.
            "from 250 to 450",
            "from 200 to 400",
            "dropped from 230 to 215",
            "from 230 to 245 pounds",
            "from 230 to 245 calories",
            "between 130 and 145 bpm",
            "priced from 230 to 245",
            "Keep my heart rate between 130 and 145.",
            "at 330",
            "at 230 or 430",
            "from 230 to 4",
            "around 350",
            "at 350 degrees",
            "worked 230 hours",
            "at 2 30 dollars",
            "at 2 30 million",
            "rate at 2 30",
            "version 2 30",
            "at 2\n30",
            "I need 2 30 packs.",
        ] {
            #expect(ClockFormatting.apply(kept) == kept, "\(kept)")
        }
    }

    @Test func formatsNumericSpokenSlashAndLeavesProseAlone() {
        for (heard, want) in [
            ("Blood pressure 115 slash 75.", "Blood pressure 115/75."),
            ("Blood pressure 115 forward slash 75.", "Blood pressure 115/75."),
            ("Open 24 slash 7.", "Open 24/7."),
            ("Date is 12 slash 10 slash 26.", "Date is 12/10/26."),
            ("1 slash 2 cup", "1/2 cup"),
        ] {
            #expect(ClockFormatting.apply(heard) == want, "\(heard)")
        }

        for kept in [
            "They want to slash prices.",
            "A slash in the budget.",
            "Use `115 slash 75` literally.",
            "https://example.com/115 slash 75",
        ] {
            #expect(ClockFormatting.apply(kept) == kept, "\(kept)")
        }
    }
}
