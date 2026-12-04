# curly-kestrel — Stale doc comments and a missing final newline · 2026-12-04

Three small fixes found in the reviews of pull requests 1853 and 1855; none changes behavior.

- `tests/crowd_rig.gd`: the wall case's doc said a half-wall box "read 1.6 times" an ordinary street; the measure reads 1.72 to 2.04, so the doc says 1.7 to 2.0 times where the 1.5-bound check's own measure is quoted. The opening paragraph keeps the old per-screen 1.6x of the record M46-the-crowd-is-not-the-game.
- `tests/probes/golden_sparrow_streets_point.gd`: the header's leftover half-sentence from the old 8-tile definition of "in sight" is gone (a seal body is in sight when it stands inside the view the camera shows), and the third camera reading, which sits one tile behind the box's centre, is labelled "from a tile behind the box" instead of "from the far sidewalk", in the header, the table's keys and the loop.
- `docs/evidence/golden-sparrow-the-bend-2026-11-29/README.md` ends with a newline.

Picks, open to the player's overturn: the label's new wording ("from a tile behind the box") is the plainest one that says where the camera stands; the probe's printed `STREETS_POINT` line names the new label.
