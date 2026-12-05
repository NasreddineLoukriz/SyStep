# Product Roadmap

## Product direction

SyStep is an evening companion, not a productivity tool. It helps people notice
small acts of care, patience, connection, and self-respect without scores,
streaks, levels, or shame-driven reminders.

Privacy supports honest reflection. It is a layered, transparent boundary, not
a claim that every sensitive value can always be detected.

## Release baseline — v1.0.0

The Kiroween submission is frozen at `v1.0.0`.

It provides:

- A responsive Arabic/English evening reflection experience.
- A brief companion response: one warm observation, one realistic effect, and
  at most one optional question.
- Transparent cloud handoff: the user can inspect the transformed text sent to
  Gemini.
- Privacy Shield session inspection.
- Local encrypted vault storage, optional blind-server synchronization, and an
  optional native Decima PII enhancement.
- Public source, evidence index, release artifacts, and a GitHub Pages demo.

Future product work belongs on a post-submission branch and must not rewrite the
hackathon baseline.

## Phase 1 — Real gentle patterns

### Goal

Replace sample pattern cards with patterns derived from the user's own evening
reflections.

### Scope

```text
Evening reflection
→ action extraction
→ encrypted local action storage
→ recurring-action grouping
→ gentle pattern
```

### Product rules

- A pattern is an observation, never a score, streak, level, or target.
- A pattern appears only after repeated real actions, using an internal
  threshold that is not presented as a challenge to the user.
- The user can hide or delete a pattern without penalty.
- Deleting a reflection must not leave an incorrect pattern behind.

### Acceptance criteria

- Patterns has no sample data in production.
- Every visible pattern links to encrypted local action records.
- The app works fully offline for action extraction and pattern display.
- Tests cover grouping, deletion, hiding, and repeated-action thresholds.

### First post-submission spec

`real-gentle-patterns`

## Phase 2 — Privacy preview before send

### Goal

Move from transparency after sending to user control before sending.

### Flow

```text
Write
→ local guard
→ transformed preview
→ Edit / Send safely / Keep on device
→ Gemini response
```

### Acceptance criteria

- Sensitive findings can be reviewed before a network request.
- Blocked content is never sent.
- The displayed preview is the exact transformed text sent on approval.
- Privacy Shield remains an audit trail, not the only privacy control.

## Phase 3 — Credential safety

### Goal

Guarantee deterministic handling of clear credential forms before inviting
ordinary users.

### Scope

- Passwords, one-time codes, API keys, recovery phrases, and private keys.
- Arabic, English, and common mixed-language forms.
- Regression tests for every discovered leak.

### Product rule

Credential findings are kept on device and are not sent to a model. Model-based
PII detection may enhance coverage but must not be the sole credential defense.

## Phase 4 — Companion quality evaluation

### Goal

Evaluate the quality of the evening companion, not merely API availability.

### Evaluation set

- "I did nothing today."
- Ordinary days and small acts.
- Difficult and frustrated days.
- Short messages.
- Arabic, English, and mixed-language inputs.
- Sensitive inputs and crisis-adjacent inputs.

### Response criteria

- Brief and second-person.
- No diagnosis, lecture, toxic positivity, or productivity scoring.
- One concrete observation, one realistic effect, at most one optional question.
- No unnecessary repetition of sensitive content.

## Phase 5 — Gentle retention

### Goal

Give users a calm reason to return without creating pressure.

### Scope

- Optional evening reminder.
- Preferred reflection time.
- Optional weekly gentle pattern note.
- A quiet closing ritual.

### Non-goals

- No streaks.
- No badges.
- No failure language.
- No mandatory notifications.

## Phase 6 — Storage and trust

### Priorities

1. OS-backed local key protection.
2. Export all data.
3. Delete all data.
4. Privacy audit trail.
5. Optional self-hosted SyCore synchronization.

### Rule

```text
Local-first is the product baseline.
Synchronization is opt-in convenience.
```

## Phase 7 — AI key strategy

### Current model

```text
Bring your own Gemini key + local dialogue fallback.
```

### Future decision

Choose deliberately after user validation:

```text
A. BYOK only
B. Managed AI plan
C. Local model only
D. Hybrid
```

Do not add managed billing, accounts, or cloud inference infrastructure before
validating that users return to the evening reflection loop.

## Internal product signals

These metrics guide product work. They are never user-facing scores.

- Return to the next evening.
- Write at least one line.
- A real pattern emerges.
- Hide or delete a pattern.
- Use privacy preview before sending.
- Cancel after seeing a transformed preview.
- Receive a brief, useful companion response.
