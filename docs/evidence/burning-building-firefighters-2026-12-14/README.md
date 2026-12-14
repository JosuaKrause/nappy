# Firefighters at the burning building, modelled in Blender, with a hose from the truck

Evidence for the firefighters the player asked for. To the offer "A few of them, plus a hose from the truck to the building,
would bring the scene to life. Would you like that as a next step?" the player answered in the inbox note #2272: "yes, we can
add the fire fighters as well". The game has no firefighter and no hose today. Nothing here is in the game, in `art/` or on an
atlas page.

**Claim.** One model gives a firefighter who stands, walks, holds the hose and carries a tool, at the size the game draws a
person, and who differs from the three men who chase her in every direction. Four of them, a hose and a stream of water fit
between the parked fire truck and the burning front, and leave more of the sidewalk free along the front than she needs.
**Limits.** The scene is put together from the art as the game's code stands it, and not captured from a run. Daylight only,
and the men have the oval shadow and no long one. The fire is way B of `docs/evidence/burning-building-fire-2026-12-14/`, with the
roof alight and the light on the wall, which the player has not chosen yet; `scene-todays-fire.png` has today's. The truck is the
model with the railed ladder. One run of `compose.py` puts another truck or fire in. That he reads as a firefighter at a glance
is the builder's own judgment, and the player's to make.

## What is in the folder

Every picture but the last row of `standing.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `scene.png`, `scene.webp`: the fire, the truck at the curb, four men at work, and her passing along the front. To keep the clip
  small its fire changes every 300 ms, where its own pictures last 100, and the far side of the street is empty.
- `scene-todays-fire.png`: the same with the fire the game draws today.
- `ax-or-hook.png`: the man with the ax over the man with the long hook, walking and standing, large and at the size on screen.
  `scene-hook.png`: the scene with the hook, where every other picture of it has the ax.
- `way.png`: the same ground with the way that is free for her and the ground each man takes.
- `standing.png`: the eight directions. The last row is the model's render, finer than anything the game draws, and says so.
- `walk.png`, `walk-straight.webp`, `walk-diagonal.webp`: the walk in the eight directions.
- `poses.png`: the two men at the hose, and the man with the ax and with the long hook, walking and standing.
- `apart.png`: beside the policeman, the guard and the robber, the modelled ones and today's drawings.
- `frames.png`: all 113 pictures at the game's size.
- `firefighter.py`: the model, his poses, and the hose on the ground. `firefighters.blend`: four of him in a row, in coarser
  grids than the pictures are rendered from, to keep the file small. `water.py`: the stream. `layout.json`: where each man
  stands, how the hose lies and which window the water reaches. `compose.py`: the sheets, the scene and the clips.
- `renders.json`: each picture's canvas, the pixel he stands on and what the model's checks measured. `numbers.json`: the other
  numbers quoted below.

Footprint: 21 files, 3.9 MB.

## Where they stand, and her way

The fire is on the front of a house on day 3, with no body and no field; the fire truck comes to it and parks on the street straight
across the sidewalk. The sidewalk between the front and the curb is 64 pixels deep. In `layout.json` each man is placed
from the truck's middle:

- **The first man at the hose** stands on the curb's half of the sidewalk ahead of the truck's nose and aims up at a window
  four tiles along the front.
- **The second man** stands behind him at the curb's edge and carries the hose's weight.
- **The third** stands at the curb beside the truck and looks up at the fire.
- **The fourth** walks up and down the curb behind the truck with an ax.

**Her way is free: 38 pixels of sidewalk along the front, from end to end, and she needs 28**, twice the radius of her body
(`Tuning.PLAYER_BODY_RADIUS`, 14). Nobody stands nearer to the front than that, and the fourth man's whole walk keeps off it too.
The hose lies on the street, over the curb and between the two men on the curb's half. The water goes over her.

**The truck is the danger there and the men are none.** Once parked it has a body and the field it has today, 26 points a second
at its peak and felt out to 340 pixels, so the sidewalk beside it stays what the catalogue's row for it says, a street she is
meant to turn round rather than walk down. The men are drawn with no field, no badge and no red arrow. They add nothing to that
price, and they do not make the way look closed.

## Can he be taken for a man who runs after her

`apart.png` puts him between them. What sets him apart, at the size on screen:

- **The yellow-green bands** on the chest, the sleeves, the hem and the ankles. No one else in the game wears that color.
- **The helmet** is wider than his head all round and long behind, with yellow-green patches and a plain red shield in front.
  The policeman's cap is flat and blue, and the guard's helmet is round and green.
- **The pale bottle on his back** shows in every direction but the one that faces the viewer, clearest from behind.
- **His coat is nearly black**, where theirs are blue and green. The robber's is as dark, and has no bands.
- He never runs, and reaches for nobody.

He carries no name, no letter and no number anywhere.

## The model

- **He is the modelled policeman's man in other clothes**: the same skeleton, camera, line and walk, 44 or 45 pixels high with his
  helmet where the policeman is 42 or 43 with his cap.
- **What he wears and holds is modelled with its thickness, not painted on**: the bands stand out from the cloth, and so do the
  flap over the coat's closing, its clasps, the harness's belt and straps, the knee pads, the collar, the hood's edge and the soles
  of the boots. The bottle has a plate behind it, a strap round it, a neck and a valve. The gloves have a cuff and a thumb. The
  helmet has a raised band, ribs and a shield. The hose has couplings, and its nozzle a bow for the valve and an open mouth.
- **Two things were toned down after the pictures showed them noisy.** The clasps were bare metal, and were gray specks that came
  and went as he walked; they are dark. The patches on the helmet widened toward the brim, and their slanted edges broke into teeth;
  they have straight sides.
- **His walk is the policeman's, and slides as his does**: a standing foot slides 8 pixels in a step going east or west.
- **His face, his helmet and its patches hold still while he walks**: they are the same pixels in all eight pictures of a walk and
  move by whole ones. The script stops when one changes by more than 6 of 255; the most is 5.
- **No leg comes through the coat** in any picture; the script looks at twelve times the game's size, and stops.
- **The west is the east mirrored, and the mirrored picture is the true one.** With `--check-mirror` the script renders the
  western ones too: none differs from its eastern one mirrored in a single pixel. What he holds changes hands with it.

## The hose and the water

- **The hose is cream**, a fire hose's usual color, and stands out on the dark street as well as on the sidewalk. It is three
  pieces that meet at couplings: one lies on the street in a loop from the truck's side, one goes through the second man's
  hands, and one through the first man's to the nozzle. The joints meet within 0.6 of a pixel (`numbers.json`).
- **The piece on the ground is one picture that never changes.** The two others belong to the men's pictures, so the hose
  moves with their hands.
- **The water is a loop of six pictures**, in the blue and the dark blue line of the game's burst water main: narrow at the nozzle,
  wider on its way, and breaking white at the window.

## What it would cost in the game

With the ax, four bytes a pixel, each picture with the one clear pixel round it that an atlas page has (`numbers.json`):

| | Pictures | In memory |
|---|---|---|
| What the scene alone needs | 25 | 254 KiB |
| of these: the two men at the hose, each in one view | 8 | |
| the man with the ax walking, and standing | 9 | |
| the man who looks up | 1 | |
| the hose on the ground, and the water | 7 | 148 KiB |
| Everything here: the walk in eight directions, the hose in five, the ax and the hook | 113 | 734 KiB |

**Drawn in a frame: ten pictures more**: four men, their four shadows, the hose and the water. Beside them today's fire draws 18
flames and three plumes of smoke, and the new one about fifty pictures. A picture is changed 4 times a second for each man at the
hose, 10 times for the water and about 12 times for the one who walks; the man who looks up and the hose on the ground never
change. Nothing of it exists before the truck has parked, and it is on one street of one day.

Long shadows, as the modelled people are to have, would be about as many pictures again as the men's.

## Open to overturn

Chosen here, and not by the player:

- **Four men.** Three would do without the one who looks up.
- **A cream hose**; yellow is the other usual color, and is the bands' color.
- **An ax and not a long hook** (`ax-or-hook.png`). The ax is known at the size on screen by its red head. He carries it low at
  his side, his hand close under the head and the blade to the ground, so that it is no threat. The hook reads as a tool while he
  walks; upright beside him it can be taken for a spear, though its claw is turned away from him to show.
- **The red shield on the helmet.** It is the one thing on him that is not dark, yellow-green or pale.
- **Whether she can walk through a man.** The pictures say nothing about it. Solid, they leave her the 38 pixels.
- **The group is mirrored when the truck heads the other way**, or where the window beyond its nose is missing on a narrow front.
- **The walk in eight directions is not needed by this scene**, where a man walks only east and west. It is here for a firefighter
  who comes out of the truck, or goes back to it.

## What only the player can say

1. Does he read as a firefighter, and never as a man who runs after her, at the size on screen?
2. Do the hose and the water read, and is the stream wanted at all?
3. Is four the right number, or does the scene want fewer?

## Making it again

Source revision: the truck's model, the policeman's, the guard's and the robber's folders, the cars' and passers-by's tools and the
game's art are the ones at `152e8cf8e6f6c5b94ce3dac9ce513337c93b6c74`. The fire's scripts are the ones at
`8e56450741699eea651b13242a1ff4457466dd2a`, reachable through `refs/pull/2280/head`. The scripts of the firefighters are the ones
beside this file, and every revision of them is on `refs/pull/2286/head`. Blender 5.2.5 LTS, with no
window. From the repository root, with `$SCRATCH` a fresh folder and the fire's folder in the tree:

```sh
HERE=docs/evidence/burning-building-firefighters-2026-12-14
FIRE=docs/evidence/burning-building-fire-2026-12-14
TRUCK=docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/town" art/events/flame.svg art/events/steam*.svg art/buildings/*.svg \
    art/events/policeman_waiting_*.svg art/checkpoints/guard_standing_*.svg art/events/robber_waiting_*.svg
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
model $TRUCK/fire_truck.py -- --out "$SCRATCH/truck"
for scene in big small roof smoke; do model $FIRE/simulate.py -- --scene $scene --out "$SCRATCH/seen"; done
uv run --with numpy==2.3.5 python $FIRE/pixels.py --seen "$SCRATCH/seen" --out "$SCRATCH/simulated"
uv run python $FIRE/drawn.py --out "$SCRATCH/svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/drawn" "$SCRATCH"/svg/*.svg
model $HERE/firefighter.py -- --out "$SCRATCH/renders" --check-mirror --blend "$SCRATCH/firefighters.blend"
uv run python $HERE/water.py --renders "$SCRATCH/renders"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --truck "$SCRATCH/truck" --town "$SCRATCH/town" \
    --fire B="$SCRATCH/simulated" --fire-shared "$SCRATCH/drawn" --fire-script $FIRE/compose.py --out "$SCRATCH/pictures"
```

**Another truck or another fire changes the last line alone**: `--truck` takes the folder any `fire_truck.py` wrote, and `--fire` a
fire's pictures with the script that places them. Without `--fire` the fire is today's. `--only-the-scene` leaves the sheets out.

Two runs into empty folders wrote the same pictures, clips and numbers byte for byte; the `.blend` is written with a date and may
differ. `renders.json` is the `report.json` that `firefighter.py` writes. `compose.py` reads each clip back and stops when a pixel
differs from what was drawn, and when a joint of the hose is more than 1.6 pixels open.

## Not tried

- The men in a run of the game, at dusk, or getting out of the truck.
- A man on the truck's ladder, or the ladder raised to a window.
