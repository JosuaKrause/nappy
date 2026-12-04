# breezy-yak — Three minty-quail records had nits; each is fixed · 2026-12-04

The entry (filed 2026-11-23 from the minty-quail planner's list, not from the player's words) named
nits in three records under `docs/decisions/`. Each was re-checked against the tree before it was fixed.

## What was built

- **`2026-10-18-minty-quail-speckled-hare.md` and `2026-10-18-minty-quail-jolly-ibis.md`** ended without a
  final newline (confirmed from the last bytes of each file). Each ends with one.
- **`2026-10-18-minty-quail-merry-osprey.md`** had a 155-column line 14, where its neighbours keep to about
  120. The entry noted that a reported trailing space was not there. The line is rewrapped after the sentence
  that ends in `transition()`; no word changed.

## Open to the player's overturn

The rewrap point is the plainest: the line breaks where the sentence's code span ends, so the two lines
stay within the width the paragraph keeps. Only record text changed; no playtest file was touched.
