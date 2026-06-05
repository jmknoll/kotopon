# PRD — Adaptive Japanese Phrasebook

## Product vision

A native iOS app that helps users learn Japanese through repeated, contextual use rather than structured lessons. Every query returns a translation with a word-by-word breakdown and an explanation that assumes what the user already knows — because the app maintains a growing record of concepts they've encountered and injects that record into every LLM prompt. The more the user uses the app, the more precise and useful the explanations become.

The app is opinionated about what it is: a phrasebook that adapts, not a course, not a flashcard deck, not a grammar reference.

---

## User stories

**Core loop**

- As a learner, I can type an English phrase and receive a Japanese translation with a pronunciation guide and word-by-word breakdown, so I can use the phrase immediately.
- As a learner, I receive an explanation that references grammar concepts I've already seen, so I'm not re-explained things I know.
- As a learner, new grammar or vocabulary concepts are flagged explicitly, so I know what's genuinely unfamiliar.
- As a learner, the explanation grows more concise and technical over time as my concept set grows, so it stays useful rather than patronizing.

**History and transparency**

- As a learner, I can scroll through my past queries and re-read any response, so I can review earlier material.
- As a learner, I can view the full list of concepts the app has accumulated about me, so I understand how the system models my knowledge.

**Setup and configuration**

- As a user, I can enter my Gemini API key in a Settings screen, so the app can make LLM calls on my behalf.
- As a user, I can update or clear my API key at any time.
- As a user, my API key is stored securely and never transmitted anywhere except directly to the Gemini API.

---

## Functional requirements

### Query and response

- The app accepts a free-form English phrase as input.
- The app calls the Gemini API with a structured prompt that includes the query and the user's current concept set.
- The response includes: one or more Japanese translations, a word-by-word breakdown (kanji + hiragana/katakana + romaji for ease of reading), and a natural-language explanation.
- The explanation is calibrated to the user's concept set: referencing known concepts, flagging new ones, and adjusting depth accordingly.
- Loading and error states are handled gracefully and shown to the user.

### Concept store

- After each query, new concepts identified by the LLM are extracted from the structured response.
- New concepts are appended to the local concept store; existing concepts (matched by label) have their `lastSeen` and `encounterCount` updated.
- The full concept set is injected into the prompt for every query.

### Persistence

- All phrase entries and concepts are stored locally using SwiftData.
- No data leaves the device except outbound Gemini API calls.
- Data persists across app restarts.

### API key management

- The user enters a Gemini API key in Settings.
- The key is stored in Keychain.
- The key can be updated or cleared from Settings.
- If no key is present, the query screen shows a prompt directing the user to Settings.

### History

- A list of past queries is available, sorted by recency.
- Tapping a past query re-displays its full result.

### Concepts view

- A screen displays all accumulated concepts (label, first seen, encounter count).
- This is a read-only transparency view in Phase 0.

---

## Non-functional requirements

- **Platform:** iOS 17+, iPhone only in Phase 0.
- **Performance:** LLM call latency is network-bound and outside our control; the UI must show a loading indicator and remain responsive.
- **Privacy:** No analytics, no crash reporting, no network traffic except Gemini API calls. The API key never appears in logs.
- **Offline behavior:** If no network is available, the query fails gracefully with an error message. Browsing history and the concept view work offline.
- **No third-party dependencies** in Phase 0. SwiftUI, SwiftData, URLSession, and Keychain only.
- **App Store ready** at the end of Phase 0.

---

## Phase 0 — Development plan

Each step is small enough to commit and verify before moving on. Do not skip steps or merge them together without a deliberate reason.

### Step 1 — Xcode project skeleton ✅

Create the Xcode project with SwiftUI and SwiftData enabled. Confirm the app builds and launches to a blank screen on simulator. Commit.

### Step 2 — Data model ✅

Define `PhraseEntry` and `Concept` as SwiftData model types. No persistence wiring yet — just the model definitions and any value types they depend on (e.g., `BreakdownItem`).

> **Resolved at Step 2:** Free-form LLM output is acceptable for Phase 0. Deduplication is by exact string match on `label`. Controlled surface form is deferred to a future phase.

### Step 3 — SwiftData persistence layer ✅

Wire SwiftData into the app: `ModelContainer` setup, insert/fetch/delete operations for both model types. Write a simple smoke test (in-memory store) confirming round-trip persistence.

### Step 4 — Keychain wrapper ✅

Implement a `KeychainWrapper` type with save, load, and delete operations for a string value under a fixed key. No UI yet. Cover the wrapper with unit tests.

### Step 5 — Settings screen ✅

Build the Settings screen: a text field for the API key, a save button, a clear button, and feedback for success/failure. Wire to `KeychainWrapper`. On app launch, check whether a key is present and surface a prompt if not.

### Step 6 — Gemini API client ✅

Implement `GeminiClient`: takes a prompt string and a JSON schema, makes a POST to the Gemini API, and returns a decoded `Decodable` value. Handle HTTP errors, decoding errors, and network errors distinctly. No concept store or prompt assembly yet — test with a hardcoded prompt.

> **Resolved at Step 6:** Model is `gemini-2.0-flash`. Structured output is implemented via `generationConfig.responseMimeType = "application/json"` and `responseSchema`. Five distinct error cases: `missingAPIKey`, `networkError`, `httpError`, `emptyResponse`, `decodingError`.

### Step 7 — Concept store ✅

Implement `ConceptStore`: fetch all concepts from SwiftData, append new concepts, and deduplicate by label. Deduplication in Phase 0 is exact string match. Cover with unit tests using an in-memory store.

### Step 8 — Prompt assembly ✅

Implement `PromptAssembler`: takes an English query string and an array of concept labels, produces a system prompt and user message ready for `GeminiClient`. The system prompt must instruct the LLM to:

- Return a JSON object matching a defined schema.
- Reference known concepts by label when relevant.
- Flag genuinely new concepts explicitly.
- Calibrate explanation depth to the apparent level implied by the concept set (empty set = total beginner; large, varied set = intermediate+).

Define the JSON response schema here. At minimum: `translations` (array of strings), `breakdown` (array of token objects), `explanation` (string), `newConcepts` (array of strings).

> **Resolved at Step 8:** Concept injection is capped at 50 labels (`PromptAssembler.conceptLimit`). Caller passes labels sorted by recency; assembler takes the first 50. Beyond this the prompt grows without meaningfully improving explanation quality.

> **Resolved at Step 8:** JSON schema defined in `PromptAssembler.responseSchema` and matches `TranslationResponse`. Fields: `translations` (array of strings), `breakdown` (array of `{token, reading, romaji, gloss}`), `explanation` (string), `newConcepts` (array of strings).

> **Resolved at Step 9:** `PromptAssembler.assemble(query:concepts:)` is wired into `QueryView.submit()`. Concept labels are fetched via `ConceptStore.allLabels()` and passed to the assembler; `system`, `user`, and `schema` are forwarded to `GeminiClient.generate`.

> **TODO (Step 11):** After a successful query, extract `TranslationResponse.newConcepts` and write them to the concept store via `ConceptStore.upsert(labels:)`.

### Step 9 — Query screen ✅

Build the query screen: a text input, a submit button, a loading indicator, and an error state. Wire to `PromptAssembler` and `GeminiClient`. Display raw response text initially — full result rendering comes in Step 10.

### Step 10 — Result display ✅

Build the result view: translation(s), word-by-word breakdown, and explanation. Each breakdown item shows the Japanese token, its reading, and its English gloss.

> **Resolved at Step 10:** Furigana rendering uses option (c) — a custom `BreakdownTokenView` component. Each card shows the Japanese token, hiragana/katakana reading, romaji, and English gloss stacked vertically in a horizontally-scrolling row. SwiftUI `AttributedString` ruby annotations are not cleanly supported on iOS 17.

### Step 11 — Response parsing and concept persistence ✅

Implement `ResponseParser`: decode the structured JSON response into the app's model types. After a successful query, extract `newConcepts` from the response and write them to the concept store via `ConceptStore`. Wire the full pipeline: query → prompt → API call → parse → persist → display.

> **Resolved at Step 11:** `ResponseParser.phraseEntry(from:query:)` maps `TranslationResponse` → `PhraseEntry` (bridging `BreakdownToken` → `BreakdownItem`). After each successful query, `QueryView` inserts the entry into SwiftData and calls `ConceptStore.upsert(labels:)` with `response.newConcepts`. Persistence errors propagate through the existing `do/catch` and surface in the error state.

### Step 12 — History list ✅

Build the history screen: a list of past `PhraseEntry` records sorted by recency. Tapping an entry navigates to a read-only result view. Add navigation from the query screen.

> **Resolved at Step 12:** `ResultView` was updated to accept `PhraseEntry` directly (replacing `TranslationResponse`), so the same view serves both live results and history detail. `QueryView` success state now holds `PhraseEntry`. `HistoryView` uses `@Query` sorted by `timestamp` descending; each row shows query, primary translation, and relative time. `ContentView` restructured to a `TabView` (Translate + History tabs, each with its own `NavigationStack`) to prepare for the Concepts tab in Step 13.

### Step 13 — Concepts view ✅

Build the concepts screen: a list of all `Concept` records showing label, first-seen date, and encounter count. Read-only. Add it to the app's navigation.

> **Resolved at Step 13:** `ConceptsView` uses `@Query` sorted alphabetically by label. Each row shows the label, first-seen date (abbreviated), and encounter count. Added as a third tab ("Concepts", brain icon) in `ContentView`.

### Step 14 — Polish, testing, and App Store preparation

- App icon and launch screen.
- Empty states for history and concepts views.
- Accessibility audit (Dynamic Type, VoiceOver labels on interactive elements).
- Review all error messages for clarity.

---

## Future phases (high level — do not implement during Phase 0)

### Phase 1 — Concept graph

After each query, a background LLM call analyzes the newly-encountered concepts and their relationships to existing ones. Relationships (e.g., "te-form is a conjugation of the plain form") are stored as edges in a local graph structure alongside the concept nodes.

### Phase 2 — Graph-assisted retrieval

Instead of injecting the full concept list into every prompt, the app walks the concept graph to surface the most relevant subset for a given query. This keeps prompt size bounded as the concept set grows and improves explanation relevance.

### Phase 3 — Consolidation and review

Explicit level inference as a persistent artifact (separate from the raw concept list). Spaced-repetition review scheduling. Multi-turn refinement within a query session. Possible consolidation of redundant or near-duplicate concepts.

---

## Open design questions index

Questions resolved in-line at the step where they were decided.

| Question                                                    | Resolved at | Decision                                                                                 |
| ----------------------------------------------------------- | ----------- | ---------------------------------------------------------------------------------------- |
| Concept label format: free-form vs. controlled surface form | Step 2      | Free-form; deduplication by exact string match                                           |
| Gemini model selection and structured-output confirmation   | Step 6      | `gemini-2.0-flash`; JSON mode via `responseMimeType` + `responseSchema`                  |
| Maximum concept set size injected into a prompt             | Step 8      | 50 (`PromptAssembler.maxConceptsInjected`); most recently first-seen                     |
| JSON response schema (field names and types)                | Step 8      | `translations`, `breakdown` (`token/reading/romaji/gloss`), `explanation`, `newConcepts` |
| Furigana rendering approach                                 | Step 10     | Custom `BreakdownTokenView` (option c); stacked token/reading/romaji/gloss cards         |
