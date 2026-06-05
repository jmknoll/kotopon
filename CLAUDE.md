# CLAUDE.md — Adaptive Japanese Phrasebook

Read this file at the start of every session. It captures architecture decisions, conventions, and scope boundaries so you don't have to re-derive them from the code.

## Architecture

| Layer        | Technology                                  |
| ------------ | ------------------------------------------- |
| UI           | SwiftUI                                     |
| Persistence  | SwiftData                                   |
| Secrets      | Keychain (via a thin wrapper)               |
| LLM provider | Gemini (text generation, structured output) |
| Networking   | URLSession (no third-party HTTP libraries)  |
| Platform     | iOS only, no backend                        |

## Project structure

```
AdaptivePhrasebook/
  Models/         — SwiftData model types (PhraseEntry, Concept, BreakdownItem)
  Views/          — SwiftUI screens and components
  Services/       — GeminiClient, GeminiSchema, KeychainWrapper, APIKeyStore
```

`project.yml` (XcodeGen) is the source of truth for the Xcode project. The generated `AdaptivePhrasebook.xcodeproj` is checked in but should not be edited by hand.

---

## Build and tooling

**Regenerate the Xcode project** (required after adding or removing any source file):

```
xcodegen generate
```

Do not build for simulator, that will be done manually through xcode

**Run tests:**

```
xcodebuild \
  -project AdaptivePhrasebook.xcodeproj \
  -scheme AdaptivePhrasebook \
  -destination 'platform=iOS Simulator,id=5BF552BA-4335-4662-BE93-4B16512EF511' \
  test
```

## Conventions

- SwiftUI previews for all views.
- No force-unwraps in production paths; use `guard let` or `if let`.
- Async/await for all networking; no Combine in the networking layer.
- Errors surfaced to the UI via a simple `ViewState` enum (`idle`, `loading`, `success`, `error(String)`).
- Keychain access through a single `KeychainWrapper` type — no other code touches Keychain directly.
- All LLM responses parsed through a single `ResponseParser` type.

## Workflow

While working on this project, continually update the PRD with completed tasks, resolved questions, and new questions to be decided.

## Gotchase

Gotchas discovered in development should be added here by the LLM:
