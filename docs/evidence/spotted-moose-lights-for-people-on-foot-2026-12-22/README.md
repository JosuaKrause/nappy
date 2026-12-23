# The lights for people on foot at the main road's crossings

**Claim.** The figure is green while the walk over the main road is open, red otherwise, and unlit in the blackout; it turns
red with the side street's green, while the main road's cars still stand. Four stand at a crossing beside its four traffic lights.

**Limits.** One seed and one crossing. She is kept from losing the day in the clip and in the first and last still
(`--invincible`), and the clip is walked by a script that sets out on the green.

| File | What it shows |
|---|---|
| `waiting-and-walking-over.webp` | 11.6 s at the game's size: she waits at red, sets out on green, and the figure turns red behind her while the main road's cars still stand, then they go |
| `day-dusk-blackout.png` | The same crossing twice as large: by day with the walk open, at dusk with it shut, and in the blackout |

**How.** `tools/record.sh --out walk.mp4 -- --seed 4242 --spawn signal --invincible --no-telemetry --walk 1.1w16.3p2.1w20p --after 25.8`,
600 by 390 px of the frame from second 14 at 12 frames a second. The stills are `tools/shot.sh <png> <seconds> --seed 4242 --spawn signal
--no-save --no-telemetry --walk 1.1w40p`, 500 by 285 px of the frame doubled: 18.6 s with `--invincible`, 6.5 s with `--day-length 7.5`,
18.6 s with `--invincible --blackout`. The numbers are the record's (`docs/decisions/2026-12-19-spotted-moose-tiny-goose.md`).

Captured from the game's code at 312e00048036372ddf53617b1021ed1da496a4c0, which the pull request's head on this branch carries.

- Footprint: 3 files: this README, the clip and the still.
