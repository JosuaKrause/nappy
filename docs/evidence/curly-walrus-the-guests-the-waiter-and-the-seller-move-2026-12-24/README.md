# The restaurant's guests and waiter and the market stall's seller move, in the running game

For the queue entry curly-walrus: the player approved the restaurant's motion in a clip of its models ("restaurant looks
good", inbox #2752 in calm-gecko), and this is the same motion as the game draws it.

**Claim.** The game shows the approved motion: everybody's pictures, laid on the empty place by the place's clock, are the whole
render of the same moment.
**Limits.** The clips are of one street running across and one running up, with the day's crowd and its other events taken
off, and none shows the right sidewalk; which of the four sidewalks shows which people is in `src/events/data/sidewalk_people.gd`. The seller's motion is not
answered by the player.

| File | What it shows |
|---|---|
| `restaurant-street-across.webp`, `restaurant-street-up.webp` | One round of eight seconds in daylight, a picture every 50 ms, at the game's own size, on the upper and on the left sidewalk |
| `restaurant-street-across-lower.webp` | The same on the lower sidewalk, where the building's roof hides the far strip of the place |
| `stall-street-across.webp`, `stall-street-up.webp` | The same of the stall |
| `restaurant-at-dusk.webp`, `stall-at-dusk.webp` | The same with a twentieth of the day's light left |
| `moves.py` | Renders everybody alone in the empty place and keeps what each step changes there: the game's pictures |
| `whole.py`, `check.py` | Render the places whole at six moments of the round, and hold the laid pictures against them |
| `clips.py` | Cuts the clips out of the captures |

**Held against the whole renders** (`check.py`, a pixel counted from 16 of 255 on, eight places at six moments): the stalls
differ in none or one pixel; the restaurant in 16 to 39 on the upper, the left and the right sidewalk, along lines where two
people touch; on the lower one in 108 to 118, the half-covered pixels of outlines that lie on the fence there and on
bare ground on the upper sidewalk, whose people it shares.

**How many.** 682 pictures on a page of 549 by 970 px, 2.1 MB in memory. The same steps as pictures of the whole place would be
484 pictures and about 28 MB.

## Make it again

`restaurant-street-up.webp`, `restaurant-street-across-lower.webp`, `stall-street-up.webp` and `stall-at-dusk.webp` were
made on commit 0ccb0275d59ac734b245126ae3bed7c447a4d472 (`refs/pull/2784/head`); everything else here on
c2f19b95b5b15d2e19d957ebab76f7378a68d8f7. From the root of the repository, with Blender 5.2:

```bash
tools/render-models.sh sidewalk-people        # moves.py, installed and baked; with --check, compared
here=docs/evidence/curly-walrus-the-guests-the-waiter-and-the-seller-move-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/moves.py -- --out DIR/moves
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/whole.py -- --out DIR/whole
uv run --with pillow --with numpy python $here/check.py --moves DIR/moves --whole DIR/whole \
    --empty docs/evidence/sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23/game
SHOTS=DIR/day ROW=cafe_tables ONLY=upper CLIP=160 godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_sidewalk.gd
uv run --with pillow python $here/clips.py --day DIR/day --dusk DIR/dusk --out DIR
```

The other captures: `ONLY=left`, `ONLY=lower`, `ROW=market_stall`, and `DAYLIGHT=0.05` into `DIR/dusk` for `cafe_tables` on `upper` and
`market_stall` on `left`. City seed 4242, day 1.
