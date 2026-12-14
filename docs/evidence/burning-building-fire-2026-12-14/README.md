# The burning building of day 3, its fire and smoke drawn anew

Evidence for the inbox note #2272, where the player asked, after handing over photos and a clip of a real fire: "also
show me the update fire graphics", "or present a plan on how we're going to improve it". While this was drawn they added:
"I'm thinking for a building fire it only makes sense for the fire to come out of the windows and potentially have some
stuff on the roof, too". Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Flames that come out of the windows alone, black smoke that rolls off over the roof, and a wall with soot on
it read as a burning building at the size on screen, where today's fire is a row of flames standing before a wall. There
are two ways to make them, A and B, and both fit the game's windows, its redraw and its atlas.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only. The cost is counted from the pictures and not measured on a phone. That it reads is the builder's own
judgment, and the player's to make.

## The two ways

- **A, drawn by a script.** Every picture is an SVG with a dark line round a few flat colors, as the game's own drawings
  are. A flame is a few curling tongues that climb, tear off and sink back. The smoke is lumps that follow each other up.
- **B, Blender's own fire.** Its smoke and fire simulation burns a window under a wall, and the result is brought down to
  the game's pixels, its three flame colors and its dark line.

**The pick is B.** Its flames are ragged, break into scraps and are never the same height, as in the clip, and its smoke
lets the roof show through. A is nearer to the line of today's drawings, and its smoke reads as rolling at first glance,
but its flames are smooth as candles are, the puff over each is a ball, and its smoke hides nearly the whole roof. Both
use the same canvases and the same points, so A's smoke can stand over B's flames; that mix is not shown.

## What was taken from the real fire

From `docs/reference/building-fire-flames-01.jpg`, `building-fire-flames-02.mp4` and `building-fire-smoke-01.jpg`: the
flame is deep orange with yellow in small spots; it leans with the wind, and pieces of it break off and burn above it;
black smoke sits on it and hides its tip; farther up the smoke is gray, then pale; what is round the opening is charred.

## What is drawn

- **Flames**: two big ones and a small one, each a loop of eight pictures at ten a second. Neighbors start at
  different pictures, so no two windows side by side match. Some windows have no flame: they are alight inside and charred.
- **The window**: `window_burnt.svg`, which the front has from the next day on, with the room behind it alight and more
  soot over it. So the window the player sees burn is the one found burnt, whatever its style was before.
- **Smoke**: a column for about every two and a half tiles of front, each out of step with the next. Its eight pictures
  last two flame pictures each.
- **Nothing burns at the foot of the wall or along the roof's edge.** A big flame of the top floor does reach up over the edge.
- **Left out of these unless the picture says so**: fire on the roof, light on the wall, light on the sidewalk, sparks.

## What is in the folder

Everything is in the game's own pixels, at the size on screen or enlarged in hard ones. The exceptions are in `loops.png`:
the photo, and the two rows of smoke, which are one and a half times the size of the art.

- `screen-today.png`, `screen-a.png`, `screen-b.png`: all the camera shows at once, with her on the sidewalk before the fire and the
  modelled truck at the curb. The front is as wide as a block, eight tiles, and three high.
- `large.png`: the east end of that front, four times enlarged.
- `clip-today.webp`, `clip-a.webp`, `clip-b.webp`: the same at the size on screen, moving. `clip-b-light-and-roof.webp`: B with the
  light on the wall and the fire on the roof.
- `narrow.png`: a front three tiles wide and two high, on a lot four tiles deep with an alley behind it.
- `roof.png`, `light.png`: the parts that can be left out, without and with.
- `across-the-street.png`: what is seen of the fire from the far sidewalk.
- `loops.png`: the pictures of a big flame, the small one and the smoke in rows, with the real fire.
- `pictures-a.png`, `pictures-b.png`: all pictures of each way, one for one, with nothing behind them. From the top: the two big flames, the
  small one, the smoke, the fire on the roof.
- `drawn.py`: way A, and the parts both ways use. `simulate.py`, `pixels.py`: way B. `compose.py`: the sheets and clips.
  `numbers.json`: what was counted.

Footprint: 21 files, 3.8 MB.

## What windows alone cost: the far sidewalk

**From the far sidewalk no flame is seen.** The view reaches 180 pixels up from her. Standing there she has at most 50
pixels of the wall in sight, which is the ground floor, and a front of two floors or more has no windows there. Today's
flames stand on the ground, so their feet are seen (`across-the-street.png`).

The truck is called when the sidewalk before the fire comes into view, not the flames, so from there it would come to
a wall with nothing burning. Three answers, none of them built:

- leave it: the fire is met on its own sidewalk, and the truck is the danger;
- light on the sidewalk along the front, drawn in `across-the-street.png`: it says that something burns above, but it is an
  area on the ground, and the game says danger with no areas on the ground;
- let the ground floor burn where it has windows, which only shops have.

The builder would leave it, and turn to the light if the fire is missed in play.

## The parts that can be left out

- **Fire on the roof** (`roof.png`): one burning hole in the roof with its own smoke, which takes the place of the
  column that would stand before it. In B it reads. In A it is lost in the lumps. The pick is with, at one place. Two
  places crowded the smoke, and the second was out of view from the sidewalk.
- **Light on the wall** (`light.png`, 2): a warm band on the brick round the burning floors, in three strengths that
  take turns. It binds the flames to the wall and does not read as an area she could stand in. The pick is with.
- **Light on the sidewalk** (3): it can be taken for ground that costs her something. The pick is without.
- **Sparks** (4): one to three pixels at a time, lost among the scraps of flame. The pick is without.

## How high the smoke rises, and what it covers

- **It reaches 122 pixels over the head of the wall**, not quite four tiles, and is see-through in its upper half.
- **It never reaches the street to the north** on a lot as deep as its block: that is 256 pixels from the front, and the
  highest wall and the smoke come to 250.
- **On a shallower lot it lies over the alley or the court behind** (`narrow.png`). Somebody there is seen through its
  pale end, less clearly in A. What warns, the carets and her own marks, is drawn over the buildings on a layer of its own,
  but a body under the smoke is dimmer.
- **It leans east by at most 22 pixels past the end of the front** in A and 7 in B.
- She sees all of it only from farther north. On the sidewalk before a front of three floors, half of it or less is in view.

## What it would cost in the game

Counted by `compose.py` and not measured on a device. A front is eight tiles wide at most, as wide as a block.

- **In the atlas**: 33 pictures, 577 KiB as pixels for B and 716 KiB for A, trimmed as the packer trims them. The smoke is 407 and 553
  of that. The roof adds 9 pictures and 85 KiB, the light on the wall 3 and 14. Today's three pictures take 11. The page they
  would join is 1290 by 792 pixels, 3.9 MiB, so B with both adds about a sixth to it.
- **Pictures drawn for a front of eight tiles**: 19 with one floor of windows, 35 with two, 51 with three. Today it is 21 whatever the
  height. All are on one page. The light on the wall adds one for each window.
- **How often**: today the whole fire is drawn anew on every frame the game shows. The new one changes ten times a second,
  each picture standing for three of the game's thirty steps, all flames on the same step. So it can use the check the
  other events have, which skips the redraw while the picture is the same. At 60 frames a second that is 350 pictures
  a second given to the engine for the front of two window floors, where today it is 1,260.
- **What gets dearer is the area**: the pictures lie over 33 percent of the screen for B and 39 for A, where today's
  lie over 14. That is blended on every frame, changed or not, and the smoke is most of it. It is the number to watch
  on a phone. Columns of smoke farther apart are the first thing to give up.
- **What has to move with it**: the box the fire says it draws in, which decides whether it is redrawn at all, and the
  test for it.

## Making it again

Source revision: the game's art, the models and the scripts these run are the ones at
`152e8cf8e6f6c5b94ce3dac9ce513337c93b6c74`. The four scripts are the ones beside this file. Blender 5.2.5 LTS, with no
window; nothing is installed into it. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/burning-building-fire-2026-12-14
TRUCK=docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14/fire_truck.py
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
model $TRUCK -- --out "$SCRATCH/truck" --only west
for scene in big small roof smoke; do model $HERE/simulate.py -- --scene $scene --out "$SCRATCH/seen"; done
uv run --with numpy==2.3.5 python $HERE/pixels.py --seen "$SCRATCH/seen" --out "$SCRATCH/simulated"
uv run python $HERE/drawn.py --out "$SCRATCH/svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/drawn" "$SCRATCH"/svg/*.svg
tools/svg-preview.sh --scale 1 --out "$SCRATCH/town" art/events/flame.svg art/events/steam*.svg art/buildings/*.svg
uv run python $HERE/compose.py --town "$SCRATCH/town" --drawn "$SCRATCH/drawn" --simulated "$SCRATCH/simulated" \
    --truck "$SCRATCH/truck" --photo docs/reference/building-fire-flames-01.jpg --out "$SCRATCH/pictures"
```

All of it run twice into empty folders gave the same pictures, clips and numbers byte for byte. The simulation takes about
a minute and a half for each of its four scenes on a busy machine.

**How B's loops close**: a simulated fire never comes back to where it was, so each picture is mixed with the one a
loop earlier, in how much flame and smoke there is and before it has colors. The step from the last picture to the first
is no larger than the steps inside the loop for the flames, and within 2 percent of them for the smoke (`numbers.json`).

**Today's clip** runs at 14 pictures a second to stay small, where the game moves it on every step.

## Tried and left

- **B's smoke with a wind in the simulation**: the wind builds up and draws the column out into a smear. The column is
  leaned afterwards.
- **B's smoke from a steady source**: a smooth plume. It comes in gusts now, and each rolls up into a lump.
- **B's window filled with fire from sill to lintel**: a solid block of orange. Only a strip over the sill burns now.
- **A's smoke from small round puffs**: a bunch of grapes.
- **The light on the wall as a glow round each window**: rings, which the game does not draw.

## Not tried

- The fire in a run of the game, at dusk, on a phone, or with a caret near it.
- Shops alight on the ground floor, a fire escape before the flames, a front partly covered by another building, the
  power station.
- The stairwell fire of the last night, which draws the same flame picture as today's street fire and would stay as it is.
