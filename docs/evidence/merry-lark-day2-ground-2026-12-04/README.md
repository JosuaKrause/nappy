# The second day's tutorial ground on seed 1 — day 1 and day 2 (record merry-lark)

**Claim:** in a generated city the second tutorial park stands two blocks along the row from day 1's
park, past the first walk's four lesson streets, and day 2 plays as an ordinary act-I day on that
ground. Seed 1 has the east-south shape: the home is block (5,5), day 1's park is block (6,9) and
the second park is block (8,9).

**Limits:** stills from one build and one seed, taken under `--invincible` (so the clock and the
meters stand still), and they show placement only. The two crops are taken from `--overview`,
which frames the whole city, so they show the ground at a much smaller scale than play does. They
are cut to the home and both parks and enlarged three times with nearest-neighbor scaling, so no
pixel is invented. Nothing here shows a day-2 lesson: no lesson is handed to day 2 in this change.

**Source:** the branch `feature-day2-tutorial-ground` at ce8a895ad. The build string reads
"dirty" because two probes not yet committed were in the tree when the stills were taken; neither
is loaded by the game.

| File | Command (`tools/shot.sh`, then) | What it shows |
|---|---|---|
| `day1-start.png` | `<out> 12 --seed 1 --day 1 --zoom 0.5 --player-view --invincible` | day 1, her at the doorstep, at twice the usual view |
| `day2-start.png` | `<out> 3 --seed 1 --day 2 --zoom 0.5 --player-view --invincible` | day 2, the same doorstep and streets |
| `day1-overview-crop.png` | `<out> 12 --seed 1 --day 1 --overview --player-view --invincible`, then `ffmpeg -vf "crop=300:340:585:305,scale=900:1020:flags=neighbor"` | day 1: the home near the top left, the lesson streets south along the next column, both laid parks (the green blocks with a playground) along the bottom row |
| `day2-overview-crop.png` | the same on `--day 2`, `4` seconds | day 2 on the same ground: a car crash's roadblock (the orange barriers) stands on one of the remembered streets, since day 2 is still an ordinary day here |
| `day2-remembered-street.png` | `<out> 24 --seed 1 --day 2 --zoom 0.5 --player-view --invincible --walk 0.9s7.3e14.6s` | day 2, her walked down the first walk's column, stopped at that roadblock |

**Not kept:** two walks that were meant to stand her at the first park's junction and at the second
park. On seed 1's day 2 the crash closes the column she walks, and a walk on the sidewalk wedged
against a cafe's tables, so neither reached the park; the stills above show the parks from the
overview. The full-size overviews are left out as well, since the crops hold everything in them
that matters here.
