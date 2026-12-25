# The burst water main in a hole it washed out

For the queue entry plaid-swan. The player: "Let's start from the pipe excavation model and put a break in the pipe." · "Let's water come out
from there." · "Pool a little bit in the hole (the water won't fill up the hole fully. It will wash out the hole instead) the walls will wash
out a bit and the asphalt will cave in." (inbox #2800 in brisk-alpaca). Then: "the hole probably wouldn't stretch the while street like in the
excavation and instead of construction equipment there would only be a safety barrier" (inbox #2803 in brisk-alpaca). It is the game's burst
water main (the record plaid-swan).

**Claim.** `across-upper.webp` and `up.webp` are the model in the running game, on a street running across and on one running up, with her and the
stroller at their real size before the barrier; `across-upper-close.webp` and `up-close.webp` are the same twice as large, in hard pixels. The
old main has come apart where two of its lengths meet, the water shoots out of that gap and falls back into the hole, and a little of it stands
on the bottom and runs off along the main. The street round the hole is dry and clean, and a row of barricades on either side shuts it from house
wall to house wall. The hole, the pipe and the barricades are still pictures; the water alone moves.

**Its pace.** Nothing is sped up. A clip is one round of the water, 48 pictures of 50 ms, 2.4 seconds. The water falls as gravity has it at 25 px to a
meter: it leaves the joint at 3.4 to 4.1 meters a second, rises up to half a meter, falls up to 0.9 and is 0.4 to 0.8 seconds in the air. In the
rendered pictures the gush moves down the screen by 1 to 3 px a picture, no faster than that gives (4.5 at the most). The last picture and the first
differ no more than any two that follow each other (4.35 in a range of 4.13 to 4.82 across, 4.93 in 4.26 to 5.49 up).

**Limits.** The pictures are laid into the game by a probe, which puts her down too: she stands still, and the barricades do not stop her. The day's
people, cars, events and the street trees, still drawn the old way, are taken off. A computer's window of 1280 by 720, not a phone. The barricades
cast no shadow. Of the pedestrian streets there are stills alone.

**As the game itself draws it**, by day in its own plan's places: `in-the-game.webp`, one moment on each of the four kinds of street, in the game's own
pixels. **She is stopped by the barricades** in `pressed-against-the-barricades.webp`: in the running game she walked into the row by her own keys until it
held her, on each kind of street from both sides, upper row with a road, lower row paved; twice as large, in hard pixels. What stands further away
than her feet lies behind the stroller, and what stands nearer lies before it: on the upper sidewalk the row goes on below it, and on the lower one
the trestle 4 px nearer than she is lies over it, as at the closed road. `pressed.py` laid the sheet. `colors.py` made the game's pictures out of the rendered ones (`art/illustrated/burst-water-main/`): the water in 255 colors a street, 99 of 100
pixels within 6 of 255 of their full color, and the small picture for the thought bubble. `tools/render-models.sh burst-water-main` does both.

**Stills.** `third-still-street-across.webp`, `still-street-up.webp` and `still-pedestrian-streets.webp` (across and up, with no road and no curb) are one
moment each on a street painted flat in its colors.
`first-still-street-across.webp` and `second-still-street-across.webp` are what the player answered on the way: "Why is the street wet?" · "Why is the
fountain coming from somewhere not the pipe? Breaks would happen where two segments meet" · "What is an that random dirt on the street?" of the first,
and "You don't need the crack in the pipe. The misaligned segments already fully convey the message" of the second (inbox #2805 in grassy-pelican).

- `washout.py` has what stands still, `spill.py` the water at each moment of a loop, `render.py` makes the pictures, `shots.gd` lays them into the
  running game and `clips.py` makes the clips.
- `pieces.py`, `street.py` and `works.py` are the closed road's files of these names, unchanged: its barricades, its pieces of road.
- News photographs of streets washed out in San Francisco and Philadelphia were looked at and not kept: plates of asphalt with their paint
  still on them tilt into a dark hole.

Made on 702ef2834f95b63f6ce7faac1586bbf128914e07, from the root of the repository, with Blender 5.2 as `blender`:

```bash
here=docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR --card --samples 8 --only washout_across washout_up
cp $here/shots.gd tests/probes/
SHOTS=CAPTURES PICTURES=DIR CLIP=48 ONLY=across-upper godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd  # and up
uv run $here/clips.py --shots CAPTURES --out $here --only across-upper up
uv run $here/colors.py --pictures DIR --out art/illustrated/burst-water-main  # with washout_paved_across and washout_paved_up rendered too
SHOTS=CAPTURES PRESSED=1 ON_SEED=4242 ONLY=across-upper godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_the_burst_water_main_in_the_game.gd  # on 771fd7afed298995d5bbd4e2dd0d83243f381cbe; and across-lower up up-from-above, the same four with paved- before them on ON_SEED=2
uv run $here/pressed.py --shots CAPTURES --out $here/pressed-against-the-barricades.webp
SHOTS=CAPTURES ON_SEED=4242 godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_the_burst_water_main_in_the_game.gd  # and ON_SEED=2 for the paved ones
```
