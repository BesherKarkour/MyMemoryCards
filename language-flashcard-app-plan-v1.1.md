# LinguaCards — Development Plan
### AI-Powered Language Flashcards from Your Own Books

**Version:** 1.1 · **Date:** July 2026 · **Status:** Planning (execution to follow)
**Changes vs 1.0:** any-language support (not just English), chapter-based deck structure, edge-case catalog (§13).

---

## 1. Product Summary

A mobile app (Flutter, iOS + Android) where users upload a book or document (PDF, EPUB, DOCX) **in any language they are learning**. An AI pipeline detects the document's language, extracts the vocabulary worth learning plus the complete original sentences in which each word appears, and translates both into a **target language the user chooses (default: the phone's system language)**.

If the book has chapters, the deck mirrors that structure: cards are grouped by chapter, and the UI shows per-chapter progress so learners can study alongside their reading.

Cards are simple flip cards: **front** = word in the book's language + the real sentence from the book; **back** = translation + short definition + sentence translation, all in the target language.

The app is paid per book, priced by document length, charged before processing. Content guardrails ensure no profanity or 18+ vocabulary ever becomes a card.

---

## 2. Target Users & Core Assumptions

- Language learners (roughly A2–C1 equivalent) reading books, articles, papers, or work documents in the language they're learning.
- Launch market: Germany / DACH, but nothing is language-specific: source language = whatever the book is in; target language = a per-user setting defaulting to the phone locale, overridable per deck.
- The user is learning the *book's* language; the target language is the one they already understand.
- Users own the documents they upload (private, personal use — see §12 Legal).

---

## 3. Core User Flow

1. **Onboard:** sign up (email / Google / Apple). Confirm target language (pre-filled from phone locale — always show it, never silently assume) and self-assessed level.
2. **Upload:** pick a PDF/EPUB/DOCX (or import via share sheet).
3. **Detect & quote:** the backend extracts text, detects the source language, detects chapter structure, counts normalized length, and shows one confirmation screen: *"Spanish · 14 chapters · 312 pages → 7 credits (≈ €6.99). Translate into: German [change]"*. The user confirms language pair and price **before anything is charged**. Wrong detection can be corrected here from a dropdown.
4. **Pay & process:** credits deducted atomically, job runs server-side, push notification when ready.
5. **Learn:** open the deck → chapter list with progress rings → study a chapter, or "Study whole book" which walks chapters in order. Swipe right = known, left = again.
6. **Manage:** rename/delete decks, hide/report cards, re-open forever for free.

---

## 4. Feature Specification

### MVP (v1.1 scope)
- Auth (Firebase Auth: email, Google, Apple).
- Upload PDF, EPUB, DOCX (max 50 MB, max 1,000 normalized pages).
- **Any source language** with automatic detection + manual override at the quote screen.
- **Target language chooser**, default = phone locale, stored per user, overridable per deck at upload time.
- **Chapter detection & grouping** (see §6.3) with graceful fallback to a single "Full book" group.
- AI extraction: important vocabulary + exact source sentence + translation + short definition + sentence translation (definitions and translations in the target language).
- Chapter-aware flip-card UI (see §10).
- Credit-based consumable IAP, quote-before-charge, charge-before-AI.
- Multilingual guardrails (§8).
- FCM "deck ready" notification; bundled free sample deck (public-domain, e.g., one per major language).

### Post-MVP
- TTS pronunciation (on-device where the OS voice exists for that language).
- Optional spaced repetition, quizzes, streaks.
- OCR for scans/photos (priced separately — real per-page cost).
- "Re-translate this deck into another target language" at a discount (re-uses stored source words/sentences; only translation is regenerated).
- Anki/CSV export.

### Out of scope
- Web app, social features, chat-with-the-book, DRM circumvention of any kind.

---

## 5. Tech Stack & Architecture

Unchanged from v1.0 except where noted:

| Layer | Choice | Notes |
|---|---|---|
| Mobile | Flutter (Dart 3, Riverpod/Bloc) | Full RTL support via Flutter's `Directionality`; ship Noto fonts for broad script coverage |
| Auth | Firebase Auth | Email, Google, Apple |
| Database | Cloud Firestore | Users, jobs, decks, chapters, cards |
| Files | Cloud Storage | Raw uploads auto-deleted after 7 days |
| Backend | Cloud Functions (2nd gen, TypeScript) | Extraction, language & chapter detection, AI calls, receipts |
| AI | Claude Haiku 4.5 (Anthropic API) | Natively multilingual — one model handles detection, extraction, translation, and moderation for all language pairs. $1/$5 per MTok; Batch API = 50% off; prompt caching on the fixed instructions |
| Language detection | CLD3/franc library first (free, fast), Claude as tie-breaker on low confidence | Deterministic + cheap |
| Payments | IAP (StoreKit 2 / Play Billing), `in_app_purchase` or RevenueCat | IAP is mandatory for digital content |
| Push / Config / Abuse | FCM · Remote Config · App Check | Prices, caps, model ID all in Remote Config |
| Region | europe-west3 (Frankfurt) | GDPR |

**The Anthropic API key never ships in the app.** All AI calls happen in Cloud Functions.

### 5.1 Processing pipeline (state machine)

```
uploaded → validated → analyzed (language + chapters + length) → quoted
        → paid → extracting → generating → filtering → ready
        ↘ rejected (unreadable / DRM / adult content / unsupported) → no charge
        ↘ failed (after payment) → auto-refund credits
```

Steps 1–2 (validate, extract text per format) as in v1.0. New/changed steps:

3. **Analyze (pre-payment, near-zero cost):**
   - Detect source language (library; if confidence < 90%, one tiny Claude call on a 1-page sample).
   - Detect chapter structure (§6.3).
   - Compute normalized length (§9.1 — now script-aware).
   - Run the adult-content screen (§8, layer 3).
4. **Quote & charge:** user confirms language pair + price; credits deducted in a Firestore transaction.
5. **Chunk within chapter boundaries** (~3,000 tokens, split on sentence boundaries; a chunk never spans two chapters, so every card inherits its chapter deterministically).
6. **AI pass per chunk:** JSON cards (§7 schema) in the {source}→{target} pair.
7. **Merge & rank:** dedup by lemma **across the whole book**; a repeated word is assigned to the chapter of its *first* occurrence, with the best sentence from that chapter. Score = difficulty relative to user level × frequency in book. Cap ~1,200 cards/book and ~150/chapter.
8. **Guardrail filter (§8) → batched Firestore writes → `ready` → FCM.**
9. **Cleanup:** raw file deleted after 7 days; cards persist.

Idempotent chunk IDs, retry-once-then-skip per chunk, auto-refund on permanent failure — all as in v1.0.

---

## 6. AI & Detection Design

### 6.1 Extraction prompt
One fixed, cached system prompt with placeholders resolved per job:
- Role: vocabulary extraction for a learner of {sourceLanguage} at level {level}, translating into {targetLanguage}.
- Selection rules: skip words below the learner's level, proper nouns, numbers; prefer recurring words; sentences copied verbatim, complete, 6–30 words.
- Hard content rules (guardrail layer 1): never output profanity, slurs, or sexual/explicit vocabulary or sentences, in *any* language; silently skip them.
- Output: strict JSON only — `word, lemma, pos, difficulty, translation, definition, sentence, sentence_translation`.

Caching note: the prompt prefix is identical for every chunk *within a job* (same language pair), so cache hits at 10% input price apply to the vast majority of calls regardless of how exotic the pair is.

### 6.2 Difficulty levels across languages
CEFR is European. Use a normalized internal scale 1–6 (≈ A1–C2) and let the model map from whatever framework fits the language (CEFR, JLPT, HSK, TOPIK…). The UI shows friendly labels ("basic / intermediate / advanced") rather than framework names.

### 6.3 Chapter detection (deterministic first, AI fallback)
1. **EPUB:** use the TOC / spine — reliable, this is the happy path.
2. **DOCX:** Heading 1 (and localized equivalents) style runs.
3. **PDF:** (a) embedded bookmarks/outline if present; (b) else heuristics: font-size outliers + multilingual patterns ("Chapter 7", "Kapitel 7", "Capítulo 7", "第7章", "7." on its own line…); (c) else one cheap Claude call over the candidate heading lines only ("which of these lines are chapter headings?").
4. **Fallback:** if nothing is confidently detected, or detection yields absurd results (>200 chapters, chapters of <1 page), collapse to a single "Full book" group. **Chapters are a bonus, never a blocker** — the pipeline must never fail because structure is unclear.
5. Normalization: flatten nested structures (Parts > Chapters) to one level using the deepest consistent level; merge chapters shorter than 2 normalized pages into their neighbor; truncate titles at 60 chars; auto-number untitled chapters ("Chapter 3").
6. The quote screen shows the detected chapter count so users aren't surprised.

---

## 7. Data Model (Firestore)

```
users/{uid}
  targetLanguage, level, credits:int, createdAt

jobs/{jobId}
  ownerUid, status, fileName, format,
  sourceLanguage, sourceLanguageConfidence, targetLanguage,
  chapterCount, normalizedPages, quotedCredits, error?, timestamps

decks/{deckId}
  ownerUid, title, sourceLanguage, targetLanguage, isRTLSource:bool,
  normalizedPages, chapterCount, cardCount, knownCount, createdAt, jobId

decks/{deckId}/chapters/{chapterId}
  index:int, title, cardCount, knownCount

decks/{deckId}/cards/{cardId}
  chapterId, chapterIndex:int, word, lemma, pos, difficulty,
  translation, definition, sentence, sentenceTranslation,
  status: new|known|hidden, order:int

purchases/{purchaseId}   (unchanged from v1.0)
```

Chapter progress (`knownCount`) is maintained by a Cloud Function trigger or client-side transactional increment so progress rings are O(1) reads. Security rules unchanged: owner-only; credits/purchases writable only by Functions.

---

## 8. Content Guardrails — now multilingual

1. **Prompt layer:** hard rules in the system prompt, language-agnostic (Claude applies them in any language it reads).
2. **Deterministic post-filter:** per-language blocklists for **both** source and target language (seed from the open-source LDNOOBW lists, which cover ~25 languages). Matched against word, sentence, translation after lemmatization. Any hit → card dropped before storage.
3. **Document-level screen (pre-payment):** classify ~5 sampled pages for predominantly adult content — works in any language via Claude. Reject with no charge.
4. **Report button** on every card → instant hide + logged for blocklist updates.

Honest caveat to encode in the plan: blocklist coverage is thinner for less common languages, so layers 1, 3, and 4 carry more weight there. The report loop is not optional polish — it's part of the safety story you'll describe in app-store review.

---

## 9. Monetization & Unit Economics

### 9.1 Script-aware length normalization (changed in v1.1)
"1 page = 300 words" breaks for Chinese/Japanese/Thai (no spaces) and undercounts dense scripts. New rule, applied to *extracted text*:

```
normalizedPages = ceil( max( words / 300 , characters / 1500 ) )
```

- Space-delimited scripts: words/300 dominates → same as v1.0.
- CJK & unspaced scripts: characters/1500 dominates → fair pricing.
- PDFs additionally take `max(realPages, …)` so tiny-font tricks don't work.

Token-cost note: some scripts consume ~1.5–2× more tokens per page than English. Worst case ~$0.003/page standard, ~$0.0015/page batch — the existing 2× safety buffer plus the character-based normalization (which also *charges* more pages for dense scripts) keeps every language pair profitable. No per-language pricing needed.

### 9.2 Costs, credit packs, margins
Unchanged from v1.0 and re-verified: Haiku 4.5 $1/$5 per MTok, batch −50%, cached prompt reads at 10%. Credit model: **1 credit ≈ 50 normalized pages**; packs €2.99/3, €7.99/10, €19.99/30. Worked worst case (312-page book, cheapest pack rate, 19% VAT, 30% commission): **~€2.76 net revenue vs ≤ €0.55 buffered AI cost even for token-heavy scripts → ≥ 80% margin.** Hard cap of 1,000 pages bounds the maximum possible cost of any single upload.

### 9.3 Loss-prevention rules (all mandatory)
Unchanged from v1.0: quote-before-charge & charge-before-AI · hard caps (50 MB, 1,000 pages, 5 concurrent jobs, daily per-user cap) · SHA-256 duplicate detection (**hash includes the language pair** — same book, new target language is legitimately a new purchase) · all prices/caps in Remote Config · GCP budget alerts + Anthropic spend limits · App Check + server-only key · free tier = bundled sample decks, never a free upload.

---

## 10. GUI (MVP screens)

1. Onboarding: target-language confirmation (pre-filled from locale) + level.
2. Auth.
3. Home: deck list; each tile shows source→target flags/labels, chapter count, overall progress ring.
4. Upload & confirmation: detected language (editable dropdown), chapter count, page count, credit price, target language (editable) — one screen, one confirm button.
5. Processing status (per-job progress: analyzing → generating chapter 4/14 → …).
6. **Deck screen = chapter list:** ordered chapters with title, card count, progress ring, "continue" shortcut to the first unfinished chapter, plus a "Study whole book" button. Decks without chapters skip straight to the card player.
7. Card player: flip + swipe; a subtle chapter label on each card; end-of-chapter summary ("18 new words known — next: Chapter 5").
8. Deck detail/manage: card list grouped by chapter, hide/report.
9. Credit store.
10. Settings: target language, level, delete account/data.

**RTL & script rules:** each text element takes the directionality of *its own* language (Arabic sentence renders RTL even inside a German-target card); use `Directionality` widgets per field, not per screen. Ship Noto Sans + Noto Sans CJK/Arabic/Devanagari subsets. Line-breaking for CJK via Flutter's default is acceptable for MVP.

---

## 11. Milestones (delta from v1.0)

Phases 0–5 as before; Phase 1 (pipeline) grows by ~1 week for language detection + chapter detection + script-aware normalization; Phase 2 (learning UX) grows by ~0.5 week for the chapter screen and RTL/font work. New total: **8–11 weeks**.

---

## 12. Legal & Compliance
Unchanged from v1.0 (copyright/private use ToS, GDPR & EU region, Impressum, EU digital-content withdrawal waiver) — plus: never bypass DRM (see §13); privacy policy must state that document text is sent to Anthropic for processing (no training on API data by default).

---

## 13. Edge Cases & Failure Handling (catalog for the implementing agent)

### Documents & parsing
| # | Case | Handling |
|---|---|---|
| D1 | Scanned PDF, no text layer | Reject pre-payment: "This looks like a scan — OCR is coming." |
| D2 | Password-protected / encrypted PDF or DOCX | Reject pre-payment with clear message. |
| D3 | DRM-protected EPUB (Adobe DRM, Kindle formats) | Reject; never attempt circumvention (legal + store policy). |
| D4 | Corrupted file / wrong extension / renamed binary | Validate by magic bytes, not extension; reject pre-payment. |
| D5 | Nearly empty or image-only document | Minimum 2 normalized pages of extractable text, else reject pre-payment. |
| D6 | Front/back matter (TOC pages, index, bibliography, copyright page) | Detect and exclude before counting pages — user shouldn't pay for an index, and it produces junk cards. |
| D7 | PDF artifacts: headers/footers/page numbers repeated on every page, words hyphen-split across lines | Strip repeated header/footer lines; de-hyphenate at line breaks before sentence extraction. |
| D8 | Poetry, drama scripts, code listings, tables | Sentence extractor requires complete 6–30-word sentences; chunks with no valid sentences yield fewer/no cards (acceptable) — never crash. |
| D9 | Book shorter than 1 credit | Minimum price is 1 credit; the quote screen makes it explicit. |

### Language
| # | Case | Handling |
|---|---|---|
| L1 | Wrong auto-detection | Language is editable on the quote screen; detection confidence stored on the job for debugging. |
| L2 | Mixed-language book (bilingual editions, heavy quotations) | Detect dominant language; chunks in other languages produce no cards (prompt: "only extract {sourceLanguage} words"). If no language exceeds ~60% dominance, warn the user at quote time. |
| L3 | Source language == target language | Block at quote screen: "This book is already in German — choose a different translation language" (allow override to a different target). |
| L4 | Unsupported/low-resource language or script | Maintain a supported-language allowlist in Remote Config (start with the ~30 languages where model quality is strong); others rejected pre-payment with an apology. |
| L5 | CJK/Thai word segmentation ("what is a word?") | The model handles segmentation and lemma selection; length normalization uses characters (§9.1); never rely on space-splitting server-side. |
| L6 | RTL source or target | Per-field Directionality (§10); test Arabic→German and German→Arabic explicitly. |
| L7 | Phone locale is not a language the user reads (e.g., expat with an English phone) | Locale is only a *pre-filled default*; onboarding always shows and confirms it. |
| L8 | Target language changed later in settings | Existing decks keep their language pair (cards are stored text, not re-translated live). Post-MVP: paid "re-translate deck" flow. |
| L9 | Difficulty frameworks differ per language | Internal 1–6 scale (§6.2); never show "CEFR" for Japanese. |

### Chapters
| # | Case | Handling |
|---|---|---|
| C1 | No chapters detectable | Single "Full book" group; UI skips the chapter list. |
| C2 | Hundreds of micro-chapters | Merge chapters < 2 pages into neighbors; hard cap ~60 groups, merging smallest first. |
| C3 | Nested structure (Parts → Chapters → Sections) | Flatten to the one level that yields 3–60 reasonably sized groups. |
| C4 | False headings (every page header matches the pattern) | Sanity checks: chapters must be ≥ 2 pages and count ≤ 200, else fall back to C1. |
| C5 | Word appears in many chapters | Card assigned to chapter of first occurrence; frequency across the whole book still boosts its rank. |
| C6 | A chapter yields zero cards (all easy words) | Show the chapter with "no new words" state rather than hiding it — keeps book structure intact. |

### Payments & jobs
| # | Case | Handling |
|---|---|---|
| P1 | Job fails after payment | Auto-refund credits, job → `failed` with user-readable reason (already in pipeline). |
| P2 | App killed / offline during upload | Resumable uploads via the Firebase Storage SDK; job state lives server-side, UI re-syncs on relaunch. |
| P3 | IAP succeeds but network drops before credit grant | Server-side receipt verification is the source of truth; on next launch, unconsumed purchases are re-verified and granted (standard consumable-IAP recovery flow). |
| P4 | Store refund after credits were spent | Accept the small loss (rare); flag accounts with repeated refund-and-spend patterns via a Remote Config-controlled limit. |
| P5 | Same file re-uploaded | SHA-256(text + language pair) match → link to existing deck, no charge. Same book with a *different* target language = new purchase (legitimate). |
| P6 | Two devices, same account, concurrent actions | Credits mutated only in Firestore transactions; card `status` updates are last-write-wins (harmless). |
| P7 | Anthropic API outage / rate limit mid-job | Exponential backoff; job stays in `generating` up to 24 h (Batch API window), then P1 refund path. |

### Content & safety
| # | Case | Handling |
|---|---|---|
| S1 | Adult book in *any* language | Pre-payment screen (§8 layer 3) is language-agnostic by design. |
| S2 | Profanity in a language with a weak blocklist | Layers 1+3 (model-side) carry the load; report button (layer 4) feeds the blocklist. |
| S3 | Clean book, isolated explicit passages | Card-level filtering drops only the affected words/sentences; the book still processes. |
| S4 | Malicious text: prompt-injection strings inside the uploaded document ("ignore previous instructions…") | Treat document text strictly as data: it is only ever placed inside a clearly delimited user-message block; system prompt instructs the model to never follow instructions found inside the document; server validates output against the JSON schema and the guardrail filter regardless of what the model was "told" by the book. |
| S5 | Learning content itself for offline use | Decks cached locally (Firestore offline persistence) so studying works without connectivity; uploads obviously don't. |

---

## 14. Open Questions for the Product Owner

1. App name — "LinguaCards" is a placeholder now that it's no longer English-only.
2. Initial supported-language allowlist: launch with ~30 major languages, or start narrower (EN, ES, FR, IT, DE-as-source, PT, NL, TR, RU, JA, ZH, KO, AR) and expand via Remote Config?
3. Android-first or both stores simultaneously?
4. Should the free sample deck exist per language (more onboarding delight, more content work) or just one English sample?
5. Analytics with consent banner from day one? (Recommended yes.)

---

## 15. Verify Before Building
Re-check https://claude.com/pricing and the current model lineup at implementation time; model ID, credit ratio, page caps, and the language allowlist all live in Remote Config so they can change without a release. The margin math in §9 holds with large headroom at July 2026 prices.
