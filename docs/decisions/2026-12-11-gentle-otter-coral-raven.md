# gentle-otter — The poster density floors become a measurement and the test holds the walls' rules · 2026-12-13

**Asked** (inbox #2130 in calm-magpie): a check that measures across generated cities is not a test but a measurement, and a seed whose floor is crossed by one seed's noise is a measurement the suite should not hold.

**Built.** `tests/test_posters.gd`'s density floors (a share of the walk with a sheet in view, the fewest sheets a route passes, on the first and last poster day, over two generated cities) left the suite. The measurement is `tests/probes/merry_elk_poster_density.gd`, which already read the walls over eight cities for the posters' first balance; it now reads the two cities the floors stood on as well, prints each city's own figures (`MERRY_ELK_SEED` lines: view share, fewest sheets on a route, sheets on the walls, share showing an older sheet beneath) and says in its header which changes make them stale. Its figures are in `docs/evidence/gentle-otter-poster-density-2026-12-13/`.

The suite holds the rules the floors stood in for, on drawn walls: a `FakeStreetMap` with nothing but east-west streets, fake fronts that answer only their blank cells, and a real `PosterWalls` over them (`_DrawnWalls` in the suite):

- **where a sheet may stand**: only the sidewalk lane against a lot that faces an east-west street; a lot facing the south sidewalk, the sidewalk's inner lane, a park or a junction is no front, and no dawn pastes there;
- **how many cells a working takes**: the whole wall for the uniform sheet, two to four cells in acts II and III, at least half the wall in act IV, one kind to a wall in one run of cells, no kind before its day, checked on every wall of the drawn street for three run seeds on the first morning of acts II, III and IV;
- the day-by-day fill (nothing before day 4, each day holds yesterday's, a retried day pastes the same dawn), no sheet showing an older one of its own kind beneath, and a burnt wall taking nothing with the walls before it unmoved.

The generator guarantee that every front of a generated city is in front of a blank wall off her block stays on the two generated cities, as its own case.

**Checked to fail.** Breaking `PosterWalls._sheets_for()` (the uniform sheet one cell short) fails the working case; dropping the lot-above condition of `PosterWalls._is_a_front()` fails the fronts case. Both were reverted.

**Dropped from the suite as measurements:** "the walls hold at least twice day 4's by the end" (the probe's pooled `city` column prints it) and "most sheets show no older one beneath" (the probe prints the share; an exact rule, never an older sheet of the same kind, replaces it).

**Found, and the comment corrected.** `PosterWalls._paste_the_dawn()`'s comment said a burning block never moves another wall's roll. A burnt wall that the roll picks skips the draws its working consumes (its count, its start, each sheet's offset and side), so every wall asked after it draws from a moved stream and a burnt block changes how later walls are pasted that dawn. The behaviour is right and the comment now says so: a retry and a save paste the same dawn because the burnt set is the same. The test holds the walls asked before the burnt one.

**`OVERPASTE_SHARE` is measured by the probe only.** The share of sheets that show an older one beneath (`PosterWalls.OVERPASTE_SHARE`, a quarter of the pastings over an older sheet of another kind) has no test of its value any more; the probe's `with one beneath` column is where it is read, and the suite holds only that an older sheet of the same kind never shows.

**Measured, against the old floors** (evidence README): the last day's view floor of 78% is under the 74.5%, 75.3% and 75.6% of three of the eight cities it was first read over, and held on the two it stood on; the first day's route floor of two sheets is above city 4242's fewest, one.

**Rejected.** A tool under `tools/` for the measurement: the probe already existed, reads the same cities through the same fixture (`tests/fixtures/poster_view.gd`, shared with another probe) and runs by name, which is what the player's "it is a measurement" asks. Fronts on a generated city's real buildings for the rules: the rules read only the blank cells and the lot above, which a drawn wall states exactly, with no seed to find.
