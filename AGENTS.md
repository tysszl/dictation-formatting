# DictationFormatting

Shared, zero-dependency, MIT-licensed Swift package for deterministic offline dictation formatting, pinned by exact tag in downstream dictation apps (`maela-ios`, `VoiceInk`).

## Aim

Compound offline formatting improvements across macOS (`VoiceInk`) and iOS (`maela-ios`) from one canonical package: fix a dictation formatting gap once behind a sub-second `swift test` loop, tag a release, and bump the pin in every consuming app. Both apps call the same staged facade (`prepareForAI`, `completeOffline`, `finalize`, or one-shot `formatOffline`) covering clock times, spoken numbers, numeric slashes, stutters, compound vocabulary spellings, spoken punctuation/lists, lowercase, and trailing period, plus `ContextSplice.apply` at insert/paste time for cursor-aware boundary spacing, mid-sentence period suppression, and conservative leading-word lowercasing. See `~/claude-projects/speech-core/docs/deterministic-cleanup.md` for the full cross-app deterministic cleanup pipeline and the north-star goal of cumulatively replacing AI cleanup for everything except full rewrites.

## Rules

- **Public & MIT only:** never add GPL-derived code (VoiceInk, FluidVoice, etc.) or personal names, emails, transcripts, or private vocabulary terms in code, comments, or tests.
- **Zero external dependencies:** `Foundation` and `os` only; must build cleanly on both macOS 14+ and iOS 17+ with Swift 6.
- **Parsimonious rules:** prefer generalizable structural rules over one-off phrase patches, and add both positive and false-positive guard tests for every change.
- **Shipping:** run `swift test`, commit, tag `vX.Y.Z`, push commits and tags (`git push origin main --tags`), then bump the exact tag pin in each consuming app's own repo.
