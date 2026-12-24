# The burst water main, in the running game

For step 4 of the queue entry curly-walrus: water main B of
[the pictures the player answered](../curly-walrus-the-burst-water-main-2026-12-23/README.md), as the game itself puts it down and draws it.

**Claim.** On each of the four kinds of street the game draws the loop of 24 pictures of 50 ms, by day and at dusk, from house to house, where the day's own
plan stands it.
**Limits.** The street trees, the people, the cars and the day's other events are taken off for the captures, so that nothing still drawn the old way stands beside
it; she is put down by the probe. The river stands still in the clip beside the shore. A computer's window at 1280 by 720, not a phone.

| Picture | What it shows |
|---|---|
| `across-upper.webp`, `across-lower.webp` | A street running across, she is on the upper and on the lower sidewalk |
| `up.webp`, `up-from-above.webp` | A street running up, she comes from below and from above |
| `paved-across-upper.webp`, `paved-across-lower.webp` | The pedestrian street along the shore, beside the houses and beside the railing |
| `paved-up.webp`, `paved-up-from-above.webp` | A pedestrian street running up, from below and from above |
| `dusk.webp` | The four kinds of street at dusk |
| `clouds.webp` | The thought bubble of a press against each thing that shuts a whole street, twice as large as on the screen |
| `by-number-beside-full-colors.webp` | One picture of the loop as the game shows it, by number, on the left, and in all its colors in the same place on the right; by day above, at dusk below |

**How the game's pictures were made.** `colors.py` painted the pictures of the other folder with 255 colors a loop, for a page of numbers in place of colors
(`docs/VISUALS.md`, "Colors by number"); it prints how far each loop moved from its full colors: 1.6 to 1.9 of 255 in the middle, 99 pixels of 100 within 11, the worst
79. `tools/render-models.sh burst-water-main` renders the model again and runs it.

**The small picture for the thought bubble**, `art/illustrated/burst-water-main/icon.png`, is cut by `uv run python icon.py ../../../art/illustrated/burst-water-main`.
`clouds.webp` is `SHEET_ONLY_TITLE=shut: tools/test.sh probes/olive_yak_thought_sheet.gd`, its top part enlarged in hard pixels.

**How the clips were made**, on the code of ee2ed0fd1804df7e45c2fa131e76073fbb61a5b5:

```bash
SHOTS=DIR CLIP=24 ON_SEED=4242 NTH=3 ONLY=across-upper godot --path . --resolution 1280x720 --fixed-fps 60 \
        res://tests/tests.tscn -- probes/curly_walrus_the_burst_water_main_in_the_game.gd  # and across-lower; NTH=5 for the two up; ON_SEED=2 for the paved ones, NTH=2 across, NTH=0 up
DAYLIGHT=0.05 LIGHT=-dusk ...  # the same for dusk
PICTURES=FOLDER ...  # the full colors laid in the place of the numbers, from the pictures of the other folder
uv run clips.py --shots DIR --out .
```
