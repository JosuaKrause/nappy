# The market stall and the restaurant's tables, sized to the sidewalk

For the queue entry sandy-penguin and the player's word that what shuts a sidewalk in the tutorial does not read as shutting it, and is
to be modelled and sized to it (inbox #2736). Nothing in the game changes here.

**Claim.** The rows `market_stall` and `cafe_tables` as real things at 25 pixels a metre that reach from the house wall to the curb,
with one pixel left at each, on all four sidewalks a street has.
**Limits.** The streets are the running game's, day 1 in daylight, with these pictures laid in by a probe at the ground they cover;
the game does not draw them by itself, and their bodies are still the old ones. The crowd is taken off the street.

| Picture | What it shows |
|---|---|
| `stall-on-the-sidewalks-4.png`, `tables-on-the-sidewalks-2.png` | Today above and new below, at the game's own size: the upper and the lower sidewalk of a street running across, the left and the right one of a street running up |
| `stall-close-4.png` | The stall in the same four places, three times as large |
| `tables-close-2.png` | The tables on the upper sidewalk and on the right one, three times as large |
| `tables-moving.webp`, `stall-moving-4.webp` | The guests, the waiter and the seller on the upper sidewalk, a picture every 50 ms, at the game's own size |
| `tables-moving-close.webp`, `stall-moving-close-4.webp` | The same, twice as large |

`game/` has for each model the picture with everybody at rest, `_empty` with nobody there, `_shadow`, and a `.json` with the canvases,
the ground point (the middle of the front edge of the ground) and the ground covered in pixels of the map.

## What each is, and where it stands

| Model | Ground, wide and deep on the map | For |
|---|---|---|
| `stall_west`, `stall_east` | 106 by 70.1 | both sidewalks of a street running across, the counter facing left or right; the open ground of a square |
| `stall_south`, `stall_north` | 78 by 34.1 | both sidewalks of a street running up, the counter facing down or up; the open ground of a square |
| `tables_upper`, `tables_lower` | 158 by 70.1 | the sidewalk of a street running across, the fence along the curb: the sidewalk alone |
| `tables_left`, `tables_right` | 78 by 88.7 | the sidewalk of a street running up, the fence along the curb: the sidewalk alone |

- **The stall:** a counter with one row of crates, three kinds of goods in it, two crates at its foot, a small green awning, the seller
  behind, who looks along the sidewalk toward whoever comes, a sign board with a red dot and no letters, a few empty crates, and a table
  from the wall to the curb behind him, which shuts it there. On a street running across it is seen from its side and is twice as long: the
  counter goes from the wall to the curb too, the awning is a roof of two slopes on four posts, and a hand cart stands after the table.
  The front faces the nearer junction, and from the other way she meets the closed back; the pictures show the front on the upper and the
  left sidewalk and the back on the other two.
- **The tables:** a hedge in boxes from the wall to the curb at both ends, an iron fence along the curb, tables with cloths, plates and
  glasses, guests, a waiter with a tray at his stand, and a slate with lines of chalk that are no letters. Its wall side has no fence, as
  the restaurant is there, so it does not stand in the open.

## How they move

A round is eight seconds, and everybody has a place of their own in it, so no two tables move in step. Feet and chairs stay where they
are; arms, trunks and heads go from one pose to the next in pictures 100 ms apart. Somebody tells with their hands and the other nods,
two drink, one eats and looks up, the waiter looks to both sides and bows a little. A glass is taken from where it stands and
goes back there, and the fork stays in the hand. The seller takes two pieces of fruit out of the crate under his hand and bags them. The shadows are
those of everybody at rest and do not move.

The pictures of the steps are not kept here: `places.py --steps` makes them, one for each step of each person, cut to the part
round that person, with the order in the `.json`. Only the two of the clips were made; the other four take the same poses.

## Tried and left

- A stall that showed its goods to the viewer, three tiers of them, with towers of crates at both sides under a large striped awning. The
  player found it a bit too much, and the seller is to look along the sidewalk and not at the wall or the street (inbox #2752).
- The stall of a street running up turned to its side: the awning was a flat patch without posts, the table behind a plank on end, the sign
  board a black tangle, and nothing had room. The side is a model of its own.
- A cloth over the table behind the seller: from its end it read as an upright white board. Its top is bare boards now.
- A hat for the seller: seen from above, its brim hid his face.
- A glass that is in the hand while somebody drinks and else is drawn on the table with everything laid: it was there twice.

## What looks weak

- On a street running up, who sits behind the front hedge is seen from behind and is mostly a head of hair.
- Of who eats, the fork is one or two pixels.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside it. Made on main at
a320a2a293bd5c65115185eeb01672963c6ae4d1. The people, the bench's seat, the camera, the light and the colors come
from the scripts of four other records, which `scene.py` and `people.py` name and load.

```bash
here=docs/evidence/sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/places.py -- --out DIR/pictures
cp $here/in_the_street.gd tests/probes/
# KIND=new once, then KIND=today with THINGS=stall and with THINGS=tables
KIND=new PICTURES=DIR/pictures SHOTS=DIR/shots godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/in_the_street.gd
uv run --with pillow --with numpy python $here/show.py sheets --shots DIR/shots --out DIR
```

The clips, half an hour for the steps:

```bash
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/places.py -- --out DIR/steps \
    --only stall_west tables_upper --steps
uv run --with pillow --with numpy python $here/show.py rounds --pictures DIR/steps
KIND=new CLIP=8 PLACES=upper PICTURES=DIR/steps SHOTS=DIR/clip godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/in_the_street.gd
uv run --with pillow --with numpy python $here/show.py clip --shots DIR/clip --out DIR
```
