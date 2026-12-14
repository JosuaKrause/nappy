# The burning building of day 3, its fire and smoke drawn anew

Evidence for the inbox note #2272, where the player asked, after handing over photos and a clip of a real fire: "also
show me the update fire graphics", "or present a plan on how we're going to improve it", and: "I'm thinking for a building
fire it only makes sense for the fire to come out of the windows and potentially have some stuff on the roof, too". A first
pass showed two ways, A and B. The player's answer to it (#2283): "the fire looks good. only thing is the glow on the
wall has a hard edge at the tile boundary", "maybe let it fade out faster", "also one flame type is not moving at all?",
and on the cost: "as long as it still looks that good I'm fine with it", "can we premerge some things?". The second pass
answers these. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The second pass has a light with no step at a tile or a floor, fire that moves in every window, and layers put
together beforehand that look as they do apart. A front eight tiles wide and three high is 25 pictures where it was 55, the
widest front there is 78 where it was 211.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only. The cost is counted from the pictures and not measured on a phone. That it reads is the builder's own
judgment, and the player's to make.

## The proposal

`clip-2.webp`, `screen-2.png`. It is way B, Blender's own fire brought down to the game's pixels, with:

- **The windows.** Each window is one loop of eight pictures at ten a second: its light on the wall, its burnt frame, the fire
  in the room, and the flame. There are four kinds, two big flames, a small one, and a window that only burns inside. Eight
  windows side by side start at eight different pictures. In the last column there is no big flame, so that none leans
  past the wall.
- **The light.** A small pool round each window that is gone a third of a tile from it (`light-2.png`, 2). It goes up and
  down with the fire in the same picture.
- **The smoke.** A strip five tiles wide that goes on into itself. Its pictures last two of the flames'.
- **The roof.** One burning hole with a smoke of its own, for which the strip leaves room.
- **Nothing burns at the foot of the wall or along the roof's edge.**

**Drawn for the player to see, and not asked for**: the entrance burns too (`entrance.png`). The glass is out of the door,
the fire is seen inside, and smoke comes out over it. Where the ground floor is shops, they burn behind their broken
glass. Nothing burns on the sidewalk.

## The light on the wall

The first pass laid one picture on each tile and floor. Neighbors flickered apart, which made a step at each tile, and two floors'
pictures overlapped, which made a bright stripe. `seam-check.png` shows it with the differences drawn out: before, and the
two lights that replace it.

- **Narrow, the pick**: the pool lies inside its window's own tile, so no two overlap, and it can be part of the window's
  picture. The brick between the windows stays as it is.
- **Wide**: reaches the next window. It has no seam either, but it makes the wall between the windows one warm band, and as
  it overlaps it has to be drawn by itself, one picture more for each window.

**By number**, on a wall of one flat color, in every picture of the clip, the largest step between two pixels beside each
other, in 255ths:

| | At a tile's edge | Inside a tile | At a floor's edge | Inside a floor |
|---|---|---|---|---|
| First pass | 36 | 14 | 18 | 45 |
| Narrow | 0 | 12 | 6 | 12 |
| Wide | 4 | 8 | 7 | 7 |

`whole.py` stops when a light fails this, and when the first pass's does not.

**The same fault in the soot and the smoke**: the soot over a window ended in straight lines level with the opening, and
the smoke's foot in a line along the wall. Both fade out now. Where two pieces of the smoke meet, the step is 24, and 34 inside a
piece.

**That everything moves** is checked the same way: from each picture of the clip to the next at least 30 pixels of every
window change, in its opening of 12 by 16. With the flames taken away, the fire inside alone changes 56 or more, and
in the door 41. The fire on
the roof changes at each picture too, and the smoke at every second.

## What it costs

Counted by `whole.py`, not measured on a device. `apart` draws each layer by itself, `merged` is the proposal; both have a flame
from every window, the roof's fire and the ground floor alight. Areas are in screens, 1 being all the camera shows, with the whole
fire in view.

| Front | | Pictures drawn | Their areas added up | Area covered |
|---|---|---|---|---|
| 3 tiles wide, 2 high | today | 8 | 0.06 | 0.04 |
| | apart | 14 | 0.19 | 0.11 |
| | merged | 5 | 0.07 | 0.06 |
| 8 wide, 3 high | today | 21 | 0.16 | 0.12 |
| | apart | 55 | 0.64 | 0.25 |
| | merged | 25 | 0.32 | 0.21 |
| 22 wide, 4 high | today | 57 | 0.42 | 0.32 |
| | apart | 211 | 2.24 | 0.71 |
| | merged | 78 | 1.07 | 0.66 |

A front of 22 tiles is a big building over two blocks, of which a city has one or two. The camera shows 20 tiles of it.
Fronts of other sizes, and one of shops, are in `numbers-2.json`.

- **On the atlas page**: 1,396 KiB merged, 1,104 apart, and 16 for today's three pictures. The bake lays a picture on its page
  with its whole canvas; the merged ones are cut to what their loop needs. The page they would join is 1290 by 792 pixels,
  3.9 MiB, so it grows by a third.
- **What merging costs is memory**: 291 KiB, nearly all of it because tall windows need the four kinds of their own (243
  KiB). The entrance adds 115 and the shopfront 188.
- **How often**: today the whole fire is drawn anew on every frame the game shows. The new one changes ten times a second,
  each picture standing for three of the game's thirty steps. At 60 frames a second that is 250 pictures a second given to the
  engine for the front of eight tiles and 780 for the widest, where today it is 1,260 and 3,420.
- **What stays dearer than today is the area**, which is blended on every frame, changed or not: up to two and a half
  times today's. Smoke is most of it. It is the number to watch on a phone.

**What merging costs the look** (`merged.png`, `clip-merged.webp`, `narrow-2.png`, `widest-front.png`):

- the smoke repeats every five tiles, so on the widest front the same two columns stand side by side four times;
- the smoke comes in whole columns, so on a front of four or seven tiles the last 15 to 30 pixels at each end have none;
- the soot over a window ends at the sill of the one above, since a window's picture lies over the window above it;
- the smoke of the roof's fire is smaller than the column it replaces.

The builder takes none of these for a loss at the size on screen. Nothing had to be left apart.

## The far sidewalk

`across-the-street-2.png`. The far sidewalk is 128 to 192 pixels from the front, and the flames of the first floor stand 42
pixels over the ground.

- **Turned toward the fire** she sees flames from about two thirds of it: the camera leads her the way she faces, so the view
  reaches 212 pixels up from her.
- **Walking along it**, the view reaches 180, and flames are seen only in the 10 pixels beside the curb.

Both are drawn at 144 pixels from the front. The truck is called when the sidewalk before the fire comes into view, which can be
before any flame does. The burning entrance is a help there and not a need: it is in view all along the near half of that
sidewalk. The first pass's sheet `across-the-street.png` shows only the walk along the middle.

## Tall windows

Three buildings in ten have windows that reach lower than the burnt one, so the first pass left a clean pale sill under each
fire. They have a burning window of their own now, with the same fire in it (`tall-windows.png`). The building found burnt on the next
day has the one burnt window for all styles, so a tall window that burned is found shorter. Shuttered windows are covered by the
plain one.

## Past the end of the front

`docs/EVENTS.md` says of this fire that its flames stay inside the burning building, never on a neighbor's tile. They do; the
smoke on them does not quite. The last window's puff reaches 5 pixels past the wall, where a big flame there reached 12, and the
smoke over the roof up to 10 near its top, by the width of the front. Cutting it off would give it a straight edge. So the rule would
say flames and not smoke.

## What has to move with it

- **The box the fire says it draws in**, which decides whether it is redrawn at all, and the test for it.
- **The check that skips the redraw** while the picture is the same, as the other events have it.
- **The smoke's ends**, which fade along its lean: polygons with a color at each corner, where the rest are plain pictures.
- **The order**: the upper floors first and each floor from its east end, so that a flame lies over its neighbors.
- **The building's own window style**, which the fire has to ask for.

## How high the smoke rises, and what it covers

- **It reaches 121 pixels over the head of the wall**, not quite four tiles, and is see-through in its upper half.
- **It never reaches the street to the north** on a lot as deep as its block: that is 256 pixels from the front, and the
  highest wall and the smoke come to 249.
- **On a shallower lot it lies over the alley or the court behind** (`narrow.png`). Somebody there is seen through its
  pale end. What warns, the carets and her own marks, is drawn over the buildings on a layer of its own, but a body under the
  smoke is dimmer.
- She sees all of it only from farther north. On the sidewalk before a front of three floors, half of it or less is in view.

## The first pass: A and B

- **A, drawn by a script.** Every picture is an SVG with a dark line round a few flat colors. A flame is a few curling
  tongues that climb, tear off and sink back. The smoke is lumps that follow each other up.
- **B, Blender's own fire.** Its smoke and fire simulation burns a window under a wall, and the result is brought down to the
  game's pixels, its three flame colors and its dark line. **The player said yes to this one.**

Both cost the same: they share their canvases, 889 KiB each with the burning window, and draw the same number of pictures
(`numbers.json`). The choice was about looks alone. What was shown beside them and settled: fire on the roof, with; light on
the wall, with, made anew; light on the sidewalk and sparks, without.

## What was taken from the real fire

From `docs/reference/building-fire-flames-01.jpg`, `building-fire-flames-02.mp4` and `building-fire-smoke-01.jpg`: the
flame is deep orange with yellow in small spots; it leans with the wind, and pieces of it break off and burn above it;
black smoke sits on it and hides its tip; farther up the smoke is gray, then pale; what is round the opening is charred.

## What is in the folder

Everything is in the game's own pixels, at the size on screen or enlarged in hard ones. The exceptions are in `loops.png`:
the photo, and the two rows of smoke, which are one and a half times the size of the art.

The second pass:

- `clip-2.webp`, `screen-2.png`: the proposal on a front eight tiles wide and three high, moving and as all the camera shows.
- `clip-2-shops.webp`, `clip-2-across-the-street.webp`: the same with shops, and the burning entrance from the far sidewalk.
- `light-2.png`, `seam-check.png`: the light before, none, narrow and wide, and the check for seams.
- `merged.png`, `clip-merged.webp`, `narrow-2.png`, `widest-front.png`: every layer apart, and merged.
- `entrance.png`, `across-the-street-2.png`, `tall-windows.png`: as above.
- `openings.png`: the loops of the plain window, the tall one, the door, the smoke over it and the shopfront.
- `parts.py`, `rooms.py`, `merged.py`: what it is made of. `whole.py`: the sheets, clips and checks. `numbers-2.json`: what was
  counted.

The first pass, as it was shown:

- `screen-today.png`, `screen-a.png`, `screen-b.png`, `large.png`, `narrow.png`: today, A and B.
- `clip-today.webp`, `clip-a.webp`, `clip-b.webp`, `clip-b-light-and-roof.webp`: the same, moving.
- `roof.png`, `light.png`, `across-the-street.png`: the parts that could be left out, and the far sidewalk.
- `loops.png`, `pictures-a.png`, `pictures-b.png`: the loops with the real fire beside them, and every picture one for one.
- `drawn.py`: way A, and the parts both ways use. `simulate.py`, `pixels.py`: way B. `compose.py`: the sheets and clips.
  `numbers.json`: what was counted.

Footprint: 40 files, 7.5 MB.

## Making it again

Source revision: the game's art, the models and the scripts these run are the ones at
`152e8cf8e6f6c5b94ce3dac9ce513337c93b6c74`. The eight scripts are the ones beside this file. Blender 5.2.5 LTS, with no
window; nothing is installed into it. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/burning-building-fire-2026-12-14
TRUCK=docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14/fire_truck.py
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
counted() { uv run --with numpy==2.3.5 python "$@"; }
model $TRUCK -- --out "$SCRATCH/truck" --only west
for scene in big small roof smoke; do model $HERE/simulate.py -- --scene $scene --out "$SCRATCH/seen"; done
counted $HERE/pixels.py --seen "$SCRATCH/seen" --out "$SCRATCH/simulated"
uv run python $HERE/drawn.py --out "$SCRATCH/svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/drawn" "$SCRATCH"/svg/*.svg
tools/svg-preview.sh --scale 1 --out "$SCRATCH/town" art/events/flame.svg art/events/steam*.svg art/buildings/*.svg
uv run python $HERE/compose.py --town "$SCRATCH/town" --drawn "$SCRATCH/drawn" --simulated "$SCRATCH/simulated" \
    --truck "$SCRATCH/truck" --photo docs/reference/building-fire-flames-01.jpg --out "$SCRATCH/pictures"
# The second pass.
uv run python $HERE/parts.py --out "$SCRATCH/parts-svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/parts" "$SCRATCH"/parts-svg/*.svg
counted $HERE/rooms.py --seen "$SCRATCH/seen" --parts "$SCRATCH/parts" --out "$SCRATCH/rooms"
made=(--drawn "$SCRATCH/drawn" --simulated "$SCRATCH/simulated" --parts "$SCRATCH/parts" --rooms "$SCRATCH/rooms")
counted $HERE/merged.py --seen "$SCRATCH/seen" "${made[@]}" --out "$SCRATCH/merged"
counted $HERE/whole.py "${made[@]}" --merged "$SCRATCH/merged" --town "$SCRATCH/town" --truck "$SCRATCH/truck" \
    --out "$SCRATCH/pictures"
```

All of it run from the start into an empty folder gave the same pictures, clips and numbers byte for byte, those of the first
pass included. The simulation takes about a minute and a half for each of its four scenes on a busy machine.

**How B's loops close**: a simulated fire never comes back to where it was, so each picture is mixed with the one a
loop earlier, in how much flame and smoke there is and before it has colors. The step from the last picture to the first
is no larger than the steps inside the loop for the flames, and within 2 percent of them for the smoke (`numbers.json`).

**Today's clip** runs at 14 pictures a second to stay small, where the game moves it on every step.

## Tried and left

- **Way A**, not taken. It stays in the folder as it was shown. One scrap of its first big flame, in picture 4 counted from 0, is
  cut flat at the top of its canvas, which would have to be higher.
- **The wide light**, and no light at all.
- **The smoke's ends fading over a whole tile**, cut anywhere: thin and soft beside the columns drawn apart.
- **Soot that reaches into the window above**, with a window in one picture: it darkens the foot of the flame there.
- **B's smoke with a wind in the simulation**: the wind builds up and draws the column out into a smear. The column is
  leaned afterwards.
- **B's smoke from a steady source**: a smooth plume. It comes in gusts now, and each rolls up into a lump.
- **B's window filled with fire from sill to lintel**: a solid block of orange. Only a strip over the sill burns now.
- **Fire on the roof in two places**: it crowds the smoke, and the second is out of view from the sidewalk.
- **The light on the wall in flat rings round each window**: rings, which the game does not draw.

## Not tried

- The fire in a run of the game, at dusk, on a phone, or with a caret near it.
- A fire escape before the flames, a front partly covered by another building, the industrial door.
- The stairwell fire of the last night, which draws the same flame picture as today's street fire and would stay as it is.
