# The lights for people on foot at the main road's crossings

**Claim.** The figure is green while the walk over the main road is open and red otherwise, turning red with the side street's
green while the main road's cars still stand, and the lit lamp's glow makes it readable from the side. With the power out
no light of the street is red, amber or green. Four stand at a crossing beside its four traffic lights.

**Limits.** One seed and one crossing. She is kept from losing the day in the clip and in the day and last-night stills
(`--invincible`), and the clip is walked by a script that sets out on the green. The last night is day 14 with `--blackout`
standing in for the sabotage, at dusk.

| File | What it shows |
|---|---|
| `waiting-and-walking-over-glow.webp` | 11.6 s at the game's size: she waits at red, sets out on green, and the figure turns red behind her while the main road's cars still stand, then they go |
| `day-dusk-last-night-game-size.png` | One crossing at the game's size: by day with the walk open, at dusk with it shut, and in the last night |
| `day-dusk-last-night-three-times.png` | A light for people on foot and a traffic light of that crossing, three times as large, in the same three |
| `last-night-before-and-now.png` | The last night's blackout at the game's size, with the traffic lights, the lights for people on foot and a street lamp: before (above) and now (below) |
| `last-night-lights-three-times.png` | The same lights three times as large, before (left) and now (right): two lights for people on foot, two traffic lights, a street lamp |
| `walk_glow.py` | Cuts the glows from the installed pictures |

**How.** Captured from the game's code at c9c07b14f1ac07058b3678d8748807b5b7cf69df (`refs/pull/2692/head` carries it). The
"before" pictures are the same command at 06e4e8ae18df01e2126852bdf092f48359b9c274.

- The clip: `tools/record.sh --out walk.mp4 -- --seed 4242 --spawn signal --invincible --no-telemetry --walk
  1.1w16.3p2.1w20p --after 25.8`, 600 by 390 px of the frame from (260, 130), from second 14, 12 frames a second.
- Day and dusk: `tools/shot.sh <png> <seconds> --seed 4242 --spawn signal --player-view --no-save --no-telemetry --walk
  1.1w40p`, 18.6 s with `--invincible`, 6.5 s with `--day-length 7.5`.
- The last night: `tools/shot.sh <png> 6.5 --seed 4242 --day 14 --blackout --spawn signal --player-view --no-save
  --no-telemetry --invincible --day-length 7.5 --walk 0.2e40p`.

The stills are cut from those frames and enlarged with hard pixels; nothing else is done to them.

- Footprint: 7 files: this README, the clip, four stills and the script.
