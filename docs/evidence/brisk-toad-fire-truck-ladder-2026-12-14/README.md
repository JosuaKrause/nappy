# brisk-toad: the modelled fire truck's long ladder with its railings

Evidence for the fire truck in the queue entry brisk-toad. The player's answer to the modelled truck, in the inbox note
#2266: "the firetruck ladder has no railings. otherwise lgtm". Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The long ladder on the truck's roof has the two tall lattice sides of the toy in the player's photos, they read
as a lattice at the size on screen, and nothing else about the truck differs to the eye.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only. That the lattice reads is the builder's own judgment, and the player's to make.

**The model is in another folder**, `docs/evidence/brisk-toad-fire-truck-real-2026-12-14/`, improved after photos of real trucks. The
pictures here show the truck before that. What made them is `fire_truck.py` as it stands in this folder at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`. The folder of the first pictures,
`docs/evidence/brisk-toad-blender-fire-truck-2026-12-14/`, holds what was shown of the truck before its railings.

## What is in the folder

Every picture is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `sheet.png`: the eight directions, before and now, five times enlarged and at the size on screen. The game shows this
  truck heading east or west and no other way, so the first two columns are the ones to judge.
- `beside-the-toy.png`: east and west, before and now, under the photo of the toy from its side
  (`docs/reference/toy-fire-truck-side-02.jpg`).
- `tries.png`: the four ways the railings were built, A to D. A is the truck's.
- `parked.png`: at the curb by the fire, now and before, at the size on screen.
- `driving.webp`: heading east at its 190 pixels a second, before and now.
- `compose.py`: the sheets and the clip. `numbers.json`: what was measured.

Footprint: 8 files, 1.0 MB.

## How the railings are built

The photos of the toy are guidance and no blueprint (inbox #2242 in dappled-kestrel).

- **Each side is a rail along the foot, a rail along the top, a post at the tail and six slanted bars between**, down
  and up in turn, with air through them. The toy has more bars and an upright at some of them.
- **They stand 6.2 pixels over the ladder's bed.** From the side the near one is a line, three rows with the bars in
  them and a line.
- **The far side shows above the near one**, as on the toy, with the cab's roof and the road seen through it. Its face, the one
  toward the rungs, is a darker gray, so that the two sides do not run together.
- **The top rail comes down to the foot over the last 5 pixels before the cab's bar of lights**, as the end of the toy's ladder
  narrows, and the ladder ends 0.6 pixels sooner. So it hides nothing of the bar from behind.
- **The rungs lie where the bars meet the rails**, seven where there were eight, and are a middle gray. Light ones, or ones
  between, filled the gaps of the near side with specks.
- The ladder is half a pixel wider and lies half a pixel higher, with the turntable under it as much taller.

## What changes in the picture

- **East and west, the two ways in play: the picture is as large as before**, 60 by 39 pixels, on the same canvas of 64 by 42.
  Behind the cab the truck stands 4 pixels higher than it did, level with the cab's roof.
- **Heading south, south-east and south-west, not in play, it is 4 pixels higher**, where the ladder's tail stands up over the box:
  61 pixels for 57 heading south, on a canvas of 64 rows where it was 62, and 59 for 55 in the other two. Heading north,
  north-east and north-west it is no larger.
- **The lowest row is the same in all eight**, and the pictures of the wheels are the same in every pixel, so the truck stands
  where it stood. Nothing of the ladder is cut into the wheels, which stay still while the body rides its bob.
- **The bar of lights shows in full**: as many bright red pixels as before in six directions, and 53 for 54 heading south-east and
  south-west, where one is a shade darker.
- **From the side only the top 14 rows change**: 13 of the ladder, and the top edge of the turntable under it, which reaches up to the
  raised ladder. Below those no pixel differs by more than 3 of 255.
- The long shadow is pressed from the model, so it has the railings too. Its canvas is 74 by 54, where it was 71 by 51.

## The tries

- **B, two thirds as tall.** The near side has one row between its rails, too little for a slanted bar: it reads as a
  dotted line. More of the rungs show.
- **C, ten bars a side.** Nearer the toy. The gaps are under three pixels wide and turn to a fine pattern at the size on screen.
- **D, two ladders, one slid into the other.** The step halfway reads, but the lower ladder has the same trouble as B, and its
  rails lie between two rows.
- A lattice with every bar slanted the same way read as hatching. Bars eight pixels apart left few of them.

In the diagonals, not in play, the near side is busier than from the side: its bars run across the rows there.

## Making it again

Source revision: the first model, its `compose.py`, the scripts these run and the game's art are the ones at
`f409bfc356131a3821353d6b4da42ecbad74fcf3`; the two scripts, the model's among them, are in this folder at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`. Blender 5.2.5 LTS, with no window. From the root of a checkout of that commit, with
`$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14
FIRST=docs/evidence/brisk-toad-blender-fire-truck-2026-12-14/fire_truck.py
mkdir "$SCRATCH/first"
git archive f409bfc356131a3821353d6b4da42ecbad74fcf3 docs/evidence/brisk-toad-blender-{fire-truck,delivery-van,police-car}-2026-12-14 \
    docs/evidence/coral-hedgehog-long-shadows-2026-12-14 docs/evidence/tiny-badger-blender-car-parts-2026-12-13 \
    docs/evidence/rosy-dolphin-blender-car-2026-12-13 docs/evidence/speckled-magpie-blender-walker-2026-12-13 \
    | tar -x -C "$SCRATCH/first"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/town" art/events/flame.svg art/events/steam.svg \
    art/buildings/wall.svg art/buildings/wall_base.svg art/buildings/window_dark.svg art/buildings/window_lit.svg
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
model "$SCRATCH/first/$FIRST" -- --out "$SCRATCH/before"
model $HERE/fire_truck.py -- --out "$SCRATCH/now" --blend "$SCRATCH/fire_truck.blend"
for railing in low close two; do
    model $HERE/fire_truck.py -- --out "$SCRATCH/tries/$railing" --railing $railing --only east
done
uv run python $HERE/compose.py --before "$SCRATCH/before" --now "$SCRATCH/now" --tries "$SCRATCH/tries" \
    --town "$SCRATCH/town" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures, clip and numbers byte for byte. The `.blend` and the passes Blender
leaves in `passes/` carry a date and differ. `compose.py` reads the clip back and stops when a pixel differs from what was
drawn.

## Not tried

- The ladder raised, or reaching out beyond the nose as the toy's does.
- The truck in a run of the game, at dusk, or with a caret over it.
