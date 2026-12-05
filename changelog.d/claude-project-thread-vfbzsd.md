### Added

- **Eight more bedside patients (13 in all).** New PixelLab patient sprites with more variety in
  age, skin tone and hair: `man_beard`, `man_glasses`, `older_man_bald`, `older_woman_glasses`,
  `woman_curly`, `woman_hijab`, `woman_ponytail` and `young_man_curly`. Six existing cases switch
  to them so the bank no longer repeats the same five faces, and cases without a named look now
  pick from the larger set by age and sex.
- **Case batch 2: 16 new cases in review.** Gout, kidney stone, scombroid poisoning, carbon
  monoxide, Bell's palsy, BPPV, Lyme disease, mono, shingles, scurvy, methemoglobinemia,
  exertional rhabdomyolysis, cat-scratch disease, Graves' disease, acute angle-closure glaucoma
  and peritonsillar abscess, from the batch 2 draft. All are `in_review` until a physician signs
  them off. "Scombroid poisoning" and "Cat-scratch disease" join the diagnosis list.
- **Case preview on staging.** With `CASE_PREVIEW=on` (staging only), `/preview` lists every case
  in review or served with its patient, and `/?case=<id>` plays that case in a fresh play that is
  not saved and never touches stats or streaks (`GET /api/preview/cases`,
  `GET /api/preview/cases/:id`, `POST /api/preview/plays/:playId/call`). Production never mounts
  it, so unreviewed cases stay off the daily case.
