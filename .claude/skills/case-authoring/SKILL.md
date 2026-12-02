---
name: case-authoring
description: Write, check and schedule Call It clinical cases in shared/cases - the JSON format, what each field must contain, answer synonyms, the review status flow, and how to validate. Use when adding or editing a case or changing the case schema.
---

# Writing a case

Cases are JSON files in `shared/cases/<slug>.json`, validated by `caseSchema` in
`server/src/cases/caseSchema.ts`. `shared/cases/demo-chest-pain.json` is the reference example.

## Fields

- `id` (the slug, matches the file name), `version` (bump on every clinical edit).
- `specialty`, `difficulty` (`horse` for common, `zebra` for rare), `patient` (`age`, `sex`).
- `chiefComplaint`: one line with age, sex, symptom and timing. `vitals`: label to value.
- `tokens`: cards the player may flip (default 5).
- `cards`: exactly five, one each of `history`, `exam`, `labs`, `imaging`, `test`. Each has a short
  `label` (24 characters at most), the `finding` the player reads, and a `keyClue`, words that
  must appear exactly in the finding (the schema checks this).
- `answers.accepted`: every answer that counts as correct, with common abbreviations and
  synonyms. `answers.nearMiss`: close but not specific enough (for example "ACS" for an inferior
  STEMI); a near miss costs less than a wrong call.
- `diagnosis`: the canonical answer shown in the debrief. `pearl`: one or two teaching sentences.
- `author`, `reviewers` (physicians who signed it), `sources` (at least one reference).

Answers are matched after normalisation (lower case, punctuation and extra spaces removed), so
list real variants, not capitalisation variants.

## Status flow

`draft` -> `in_review` -> `approved` -> `scheduled` -> `live`, with `flagged` (a player report or
reviewer concern pulls it) and `retired`. Only `approved`, `scheduled` and `live` cases are
served. **An agent may write `draft` or `in_review` cases only.** A physician reviewer (Yamen's
wife for the first batch) moves a case to `approved` and is added to `reviewers`.

## Clinical content

Cases must be clinically accurate and internally consistent: vitals, findings and the diagnosis
must agree, and each card should move the player toward or away from the right answer. Don't
copy cases from published question banks. Mark anything you are unsure of in the PR description
for the reviewer.

## Check

```bash
cd server && npx vitest run src/cases/sharedCases.test.ts
```
