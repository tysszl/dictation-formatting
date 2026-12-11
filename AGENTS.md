# DictationFormatting

Shared, zero-dependency, MIT-licensed Swift package for deterministic offline dictation formatting, pinned by exact tag in downstream dictation apps (`maela-ios`, `VoiceInk`).

## Aim

Keep offline transcript formatting (clock times, spoken numbers, numeric slashes, stutters, compound vocabulary spellings, spoken punctuation/lists, lowercase, trailing period) in one canonical package with a sub-second `swift test` loop so changes land once and stay in parity across macOS and iOS.

## Rules

- **Public & MIT only:** never add GPL-derived code (VoiceInk, FluidVoice, etc.) or personal names, emails, transcripts, or private vocabulary terms in code, comments, or tests.
- **Zero external dependencies:** `Foundation` and `os` only; must build cleanly on both macOS 14+ and iOS 17+ with Swift 6.
- **Parsimonious rules:** prefer generalizable structural rules over one-off phrase patches, and add both positive and false-positive guard tests for every change.
- **Shipping:** run `swift test`, commit, tag `vX.Y.Z`, push commits and tags (`git push origin main --tags`), then bump the exact tag pin in each consuming app's own repo.
