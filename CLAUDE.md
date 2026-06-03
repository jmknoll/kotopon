# CLAUDE.md — Adaptive Japanese Phrasebook

Read this file at the start of every session. It captures architecture decisions, conventions, and scope boundaries so you don't have to re-derive them from the code.

---

## What this app is

A native iOS phrasebook that learns what the user already knows. The user submits English phrases; the app returns Japanese translations with breakdowns and explanations tuned to the user's accumulated concept history. State accumulates in a local SwiftData database; every LLM call is stateless.

---

## The adaptive loop

This is the central idea. Every query follows these steps:

1. User submits an English phrase.
2. App reads the full concept set from SwiftData.
3. App builds a prompt: query + concept set + system instructions.
4. App calls the Gemini API and receives a structured JSON response.
5. App renders translation(s), word-by-word breakdown, and explanation.
6. App extracts new concepts from the response and writes them to the concept store (deduplicating against existing entries).
7. Next query gets the updated concept set.

The LLM is responsible for all linguistic reasoning. The app is responsible for maintaining the concept set and injecting it faithfully into each prompt.

---

## Architecture

| Layer | Technology |
|---|---|
| UI | SwiftUI |
| Persistence | SwiftData |
| Secrets | Keychain (via a thin wrapper) |
| LLM provider | Gemini (text generation, structured output) |
| Networking | URLSession (no third-party HTTP libraries) |
| Platform | iOS only, no backend |

**No backend.** Everything runs on-device. The only network traffic is outbound calls to the Gemini API.

**BYO API key.** The user provides their own Gemini API key in the Settings screen. It is stored in Keychain, never in UserDefaults or on disk in plaintext.

**One LLM call per query.** Phase 0 makes exactly one call per user submission. Background enrichment calls are a Phase 1 concern.

**Structured output.** Gemini is called with a JSON schema so that translation fields and extracted concepts come back in a predictable shape. Do not parse free-form text.

**English → Japanese only.** No reverse direction, no other language pairs.

---

## Data model (SwiftData)

### `PhraseEntry`
Represents one complete query/response pair.

| Field | Type | Notes |
|---|---|---|
| `query` | String | User's English input |
| `timestamp` | Date | When the query was submitted |
| `translations` | [String] | One or more Japanese translations |
| `breakdown` | [BreakdownItem] | Word-by-word decomposition |
| `explanation` | String | LLM's adaptive explanation |
| `rawResponse` | String? | Full JSON response for debugging |

### `Concept`
One unit of knowledge the user has encountered.

| Field | Type | Notes |
|---|---|---|
| `label` | String | Free-form string from the LLM |
| `firstSeen` | Date | |
| `lastSeen` | Date | Updated on each encounter |
| `encounterCount` | Int | Incremented on each encounter |

Concept labels are free-form strings produced by the LLM — not entries from a controlled taxonomy. Deduplication is by exact label match in Phase 0.

---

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

**Build for simulator:**

```
xcodebuild \
  -project AdaptivePhrasebook.xcodeproj \
  -scheme AdaptivePhrasebook \
  -destination 'platform=iOS Simulator,id=5BF552BA-4335-4662-BE93-4B16512EF511' \
  build
```

The simulator ID above is an iPhone SE (3rd generation) running iOS 17.0.1 — the oldest available iOS 17 target on this machine. If that simulator is gone, find a replacement with:

```
xcodebuild -showdestinations -scheme AdaptivePhrasebook 2>&1 | grep "OS:17"
```

**Run tests:**

```
xcodebuild \
  -project AdaptivePhrasebook.xcodeproj \
  -scheme AdaptivePhrasebook \
  -destination 'platform=iOS Simulator,id=5BF552BA-4335-4662-BE93-4B16512EF511' \
  test
```

---

## Prompt assembly

The system prompt instructs the LLM to:
- Return a structured JSON object matching the defined schema.
- Calibrate explanation depth to the level implied by the concept set.
- Reference prior concepts by label when relevant.
- Flag concepts that are genuinely new to the user.
- Avoid re-explaining concepts the user already knows unless they are directly relevant.

The user message is the English query. The concept set is injected into the prompt as a list of labels (not full concept objects — keep the prompt lean).

---

## Conventions

- SwiftUI previews for all views.
- No force-unwraps in production paths; use `guard let` or `if let`.
- Async/await for all networking; no Combine in the networking layer.
- Errors surfaced to the UI via a simple `ViewState` enum (`idle`, `loading`, `success`, `error(String)`).
- No third-party dependencies in Phase 0.
- Keychain access through a single `KeychainWrapper` type — no other code touches Keychain directly.
- All LLM responses parsed through a single `ResponseParser` type.

---

## Scope by phase

### Phase 0 (current)
Build and ship the core loop to the App Store. Steps are enumerated in `PRD.md`. No features beyond what is listed there.

### Phase 1 (future)
Post-response background call to extract relationships between newly-encountered and existing concepts, building a concept graph.

### Phase 2 (future)
Use the concept graph during retrieval — walk relationships to surface relevant concepts per query rather than injecting the full list.

### Phase 3 (future)
Consolidation, review scheduling, explicit level inference as a separate artifact, multi-turn refinement.

**Do not build Phase 1+ features during Phase 0 work.** Keep the scope boundary firm.

---

## Open design questions

These are deferred to the relevant development step rather than decided upfront. See `PRD.md` for the full list.

- Furigana rendering: attributed string, ruby annotation, or a paired-display component?
- Concept label format: should the LLM produce a controlled surface form, or is free-form acceptable?
- Maximum concept set size injected into a single prompt.
- JSON schema version / evolution strategy.
