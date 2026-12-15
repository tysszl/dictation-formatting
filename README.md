# DictationFormatting

Zero-dependency, deterministic Swift formatting for offline speech-to-text transcripts (`Foundation` only, iOS 17+ / macOS 14+, MIT).

## What it provides

- `ClockFormatting`: fixes ASR dot-separated times (`at 3.30` -> `at 3:30`, `7.15 a.m.` -> `7:15 a.m.`, `from 2 to 4.30` -> `from 2 to 4:30`), 24-hour times (`at 1430` -> `at 14:30`), split ranges (`from 09 to 08, 30`), and numeric spoken slashes (`115 slash 75` -> `115/75`), while guarding decimals, rates, years, URLs, and code spans.
- `SpokenNumbers`: converts spelled-out English numbers, dates, currency, digit runs, anchored 3-digit shorthand (`one fifty dollars` -> `$150`, `one fifteen slash seventy five` -> `115 slash 75`), hyphenated years (`twenty-thirty` -> `2030`), clock times (`seven fifteen pm` -> `7:15 pm`, `at three thirty` -> `at 3:30`, `at two o five` -> `at 2:05`), and non-GBP `£` weight hallucinations (`£30` -> `30 pounds`).
- `StutterTrimmer`: removes exact 1- and 2-word stutters while preserving grammatical doubles and emphasis.
- `VocabularySpelling`: repairs split/mis-cased compound vocabulary terms (`we chat` -> `WeChat`, `apo b` -> `ApoB`).
- `SpokenPunctuation` & `SpokenLists`: converts spoken punctuation cues, line breaks, and optional numbered/bulleted lists.
- `Lowercase`, `TrailingPeriod`, `TermCasing`, `RegexCache`: instant style rules that preserve acronyms and custom vocabulary casing.
- `ContextSplice`: fits finished text to the cursor at insert time (`I think ` + `The plan works.` + ` but not yet` -> `the plan works`), using whichever side of the cursor the host exposes: spaces, trailing period, and the leading capital of common words (names and unknown words keep theirs).
- `DictationFormatting`: staged (`prepareForAI`, `completeOffline`, `finalize`) and one-shot (`formatOffline`) helpers for single-call or custom-hook integration.

## Usage

```swift
dependencies: [
    .package(url: "https://github.com/tysszl/dictation-formatting.git", exact: "0.2.2"),
]
```

```swift
import DictationFormatting

let text = DictationFormatting.formatOffline(
    "The the meeting is at three thirty tomorrow",
    vocabularyTerms: ["WeChat"],
    lowercase: false,
    dropTrailingPeriod: false
)
```

## License

MIT. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
