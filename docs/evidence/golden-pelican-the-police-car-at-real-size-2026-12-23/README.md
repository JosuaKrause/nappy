# The police car at real size

For step J of the queue entry golden-pelican. **Claim.** The patrol car at its real size, recorded from the running game on
day 8: it drives in the right-hand lane, stops for her as she stands on the sidewalk, its lamps come on in one run and
fade, the door on her side opens, one man gets out, the door shuts, he raises his hand and then runs at her.
**Limits.** The scenes are staged: no crowd, no other event. The door is drawn by a patch for the recording alone; the
game opens none yet.

| File | What it is |
|---|---|
| `patrol-car-across-even.webp` | On a street running across, at the game's size |
| `patrol-car-up-even.webp` | On a street going up, the same |
| `patrol-car-close-across.webp`, `patrol-car-close-up-the-screen.webp` | The stop, the door and the man of the same two recordings, twice as large |
| `patrol-car-at-dusk.webp` | The street running across at dusk: the same scene with `var fraction := 0.12` in `City.set_daylight()` for the recording |
| `patrol-car-past-her-at-the-curb.webp` | Day 5: she stands at the very edge of the curb at a crosswalk; the car waits for her, then keeps over inside its lane and goes by slowly |
| `across.json`, `up.json`, `curb.json` | Their scenes, played with `--recipe FILE --recipe-mode scripted --no-save --no-telemetry` under `--write-movie` at 60 pictures a second |
| `for-the-recording.patch` | On top of the game's code, for a recording alone: the door and the man held back 0.2 seconds for it; and hidden, the meters, the pause button, the developer's text, and the garbage sacks and litter, which are still old pictures |
| `cut.py` | What cut the clips, every picture 50 ms: `--from 141 --to 612 --box 0 0 1280 560` across and at dusk, `--to 330 --box 0 0 1280 720` up, and close `--from 420 --to 612 --box 260 200 740 540 --times 2` across, `--from 150 --to 330 --box 400 230 720 720 --times 2` up; at the curb `--from 340 --to 770 --box 280 300 1080 620` |
| `collect_police.py` | What laid the installed pictures out under the game's names, from `lilac-lemur-flashing-lights-2026-12-22/models/1.90/police_car/` and the doors of `brisk-toad-the-doors-open-2026-12-22/patches.zip` |

The game is at 7ddc59702b830c41a95af5c18ad03f573fb5261b, and for the clip at the curb at 5f545e68becee3666411df4ec68d7cdbeeb83f2e,
which is what the patch lies on.
