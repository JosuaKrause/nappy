# route-ends-at-park-a, opening shot line before and after

**Claim:** the opening shot's line, `OpeningShot.line_for()` on seed 4242, no longer runs the street
along the park: before, park centre to the park's far corner junction, then north along the park's whole
side; after, park centre to the junction on the park's near corner, then the lesson streets home.

**Limits:** geometry printed from the code; no window, so no burst of the camera moving (the shot plays
only from a title start, which the dev flags skip). An overview still shows no difference by design
(the day's tree is unchanged in part A), so none is kept.

**Source:** before = main 3845bbb04, after = this branch. A throwaway suite (not committed) generates
seed 4242, reads `TutorialRoute.on()` and prints `OpeningShot.line_for()`; run with
`tools/test.sh test_zz_line.gd` in each checkout. `opening-shot-line.txt` is its output, kept whole.
