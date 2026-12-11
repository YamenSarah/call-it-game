---
name: case-authoring
description: Write, check and schedule Call It clinical cases in shared/cases - the JSON format, what each field must contain, answer synonyms, the review status flow, and how to validate. Use when adding or editing a case or changing the case schema.
---

# Writing a case

Cases are JSON files in `shared/cases/<slug>.json`, validated by `caseSchema` in
`server/src/cases/caseSchema.ts`. `shared/cases/demo-chest-pain.json` is the reference example.

## Fields

- `id` (the slug, matches the file name), `version` (bump on every clinical edit).
- `specialty`, `difficulty` (`horse` for common, `zebra` for rare; undated zebras are served only on Fridays as Zebra Friday, with 3 tokens), `patient` (`age`, `sex`).
- `patientLook` (optional): the bedside sprite (see `docs/art.md`); it must match `patient.sex`.
  Women: `older_woman`, `older_woman_glasses`, `young_woman`, `woman_bob`, `woman_curly`,
  `woman_hijab`, `woman_ponytail`. Men: `older_man`, `older_man_bald`, `man_dark_hair`,
  `man_beard`, `man_glasses`, `young_man_curly`. Spread them across the bank so the same face
  doesn't show up day after day. Sent to the app as `patient`.
- `symptoms` (optional, up to 3): bubble icons over the patient, from `symptomIcons` in the
  schema. Show the presenting complaint only, never the answer or a finding from a card.
- `chiefComplaint`: one line with age, sex, symptom and timing. `vitals`: label to value.
- `tokens`: cards the player may flip (default 5).
- `cards`: exactly five, one each of `history`, `exam`, `labs`, `imaging`, `test`. Each has a short
  `label` (24 characters at most), the `finding` the player reads, and a `keyClue`, words that
  must appear exactly in the finding (the schema checks this).
- `decidingChecks`: the card types (one or more) that settle the diagnosis: each one, on its own,
  rules out the differentials that the chief complaint, vitals and other cards still leave open.
  Ask "which result would a clinician wait for before committing?" A right call made before any
  of them is flipped is a "Lucky guess" and scores a quarter, so this is clinical content: list the
  card that actually discriminates (the joint aspirate that rules out septic arthritis, not the
  uric acid), add a second only when either card settles it alone, and flag doubtful picks for
  the reviewer. Spread them across card types over the bank, or players learn to always flip
  `test`.
- Pick mode instead of `cards` and `decidingChecks`: a `workup` object (see below).
- `answers.accepted`: every answer that counts as correct, with common abbreviations and
  synonyms. `answers.nearMiss`: close but not specific enough (for example "ACS" for an inferior
  STEMI); a near miss costs less than a wrong call.
- `diagnosis`: the canonical answer shown in the debrief. `pearl`: one or two teaching sentences.
- `author`, `reviewers` (physicians who signed it), `sources` (at least one reference).
- `scheduledFor`: optional day the case runs, see Scheduling.

Answers are matched after normalisation (lower case, accents, punctuation and extra spaces
removed, British "ae"/"oe" read as "e"), so list real variants, not capitalisation or
haem/hem spelling variants.

## Pick mode (`workup`)

A pick-mode case has no `cards` or top-level `decidingChecks`. The player orders items from the
shared catalog `shared/workup/catalog.json` (one fixed menu for every case: never add an item
for one case, since the menu would point at it) and each costs minutes from the case's budget
(the catalog's `budgetMinutes`, 60; Zebra Friday 40). The score subtracts one point a minute.

- `workup.results`: item id -> this patient's result. Anything not listed returns the catalog's
  `normal` text (by sex where it has two), so **write every item that would not be normal for
  this patient**, including ones the case doesn't need (a DKA patient's urine dipstick, a febrile
  patient's general look). Items marked `required` in the catalog (`history.onset`) must always be
  written. Read the full result sheet in the preview before sending a case for review.
- `workup.helpful`: items a clinician would order here; the debrief lists the rest as "Not
  needed". Must include every deciding check.
- `workup.decidingChecks`: item ids, any one of which settles the diagnosis. A right call before
  any is ordered is a Lucky guess.
- `workup.differentials`: `{ name, ruledOutBy: [item ids] }`, two to four. The debrief names
  the ones the player's orders didn't rule out.
- `workup.budget` (optional): minutes, when a case needs more or fewer than 60.

The catalog's normal values need physician review too; flag any change to them in the PR.

## The diagnosis list

`shared/diagnoses/diagnoses.json` is the vocabulary behind the call box's autocomplete: one
fixed list (`name` plus exact-synonym `aliases`) served to every player at `GET /api/diagnoses`.
Never filter or order it by case, and never add a field that marks case answers. Rules:

- Every case's `diagnosis` must be a name or alias in the list (a test checks), so players can
  pick it. When it is missing, add the general entry too (adding only zebras would point at them).
- An answer that a case doesn't list is also judged through the list: if it names an entry, the
  entry's other names are tried against `accepted`, then `nearMiss`. So aliases must be exact
  synonyms at the same specificity. "MI" is an alias of "Myocardial infarction", never of
  "Inferior STEMI". Tests fail if an alias would turn a listed near miss into a correct answer.
- Every verdict the list adds to a case is pinned in
  `server/src/diagnoses/__snapshots__/synonymVerdicts.json`. If an edit to the list or a case
  changes it, update it (`npx vitest run -u` in `server/`) and list the changed lines in the PR
  for the physician reviewer, because they change how a case scores.
- A name or alias may appear in one entry only.

## Status flow

`draft` -> `in_review` -> `approved` -> `scheduled` -> `live`, with `flagged` (a player report or
reviewer concern pulls it) and `retired`. Only `approved`, `scheduled` and `live` cases are
served. **An agent may write `draft` or `in_review` cases only.** A physician reviewer (Yamen's
wife for the first batch) moves a case to `approved` and is added to `reviewers`.

## Scheduling

`scheduledFor` (YYYY-MM-DD) pins a case to a day; a `scheduled` case must have one, and two
served cases can't share a day. On a day with nothing scheduled the server rotates through the
served cases that have no date. After a reviewer approves cases, schedule them onto the next
free days:

```bash
cd server && npm run cases:schedule -- 2026-12-10          # preview
cd server && npm run cases:schedule -- 2026-12-10 --write  # sets status and scheduledFor
```

Only schedule cases a physician approved; the command skips everything else.

## Previewing a case

Staging runs with `CASE_PREVIEW=on`: https://call-it-staging.up.railway.app/preview lists every
case in review or served, and each links to `/?case=<id>`, which plays that case in a fresh,
unsaved play. Use it to check a new case end to end and send the reviewer a link.

## Clinical content

Cases must be clinically accurate and internally consistent: vitals, findings and the diagnosis
must agree, and each card should move the player toward or away from the right answer. Don't
copy cases from published question banks. Mark anything you are unsure of in the PR description
for the reviewer.

## Check

```bash
cd server && npx vitest run src/cases/
```

The shared-case test also checks that the file name matches `id`, no answer is both accepted and
a near miss, and `diagnosis` is one of the accepted answers.

Cases written by an agent go to a physician with a review sheet (one row per case: the cards,
the answers, the pearl, and questions for the reviewer). Link the sheet in the PR.
