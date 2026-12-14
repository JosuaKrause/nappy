# Firefighters at the burning building, modelled in Blender, with a hose from the truck

Evidence for the firefighters the player asked for. To the offer "A few of them, plus a hose from the truck to the building,
would bring the scene to life. Would you like that as a next step?" the player answered in the inbox note #2272: "yes, we can
add the fire fighters as well". Shown them, in the inbox note #2287: "I like the firefighters. how does the transition look like
when the fire truck just arrives? is there one? do we avoid it by doing things off screen?", and of the tool one of them
carries: "let's do the axe, it's more iconic". Shown a first arrival, in which the hose rolled itself out: "the hose kind of
magically appears. have one firefighter spawn in front of the car and move the path of the hose and then go behind the first one
and only stepping back the first one has the hose end". Shown this arrival, in the inbox note #2306: "I like the firefighter
animation!" and "handing over the hose head looks good to me". The game has no firefighter and no hose today. Nothing here is in
the game, in `art/` or on an atlas page.

**Claim.** One model gives a firefighter who stands, walks, holds the hose and carries a tool, at the size the game draws a
person, and who differs from the three men who chase her in every direction. Four of them, a hose and a stream of water fit
between the parked fire truck and the burning front, and leave more of the sidewalk free along the front than she needs. They come
out from behind the truck before her eyes, one of them lays the hose by walking its way, and nobody appears in view.
**Limits.** The scene is put together from the art as the game's code stands it, and not captured from a run. Daylight only,
and the men have the oval shadow and no long one. The fire is the one the player said yes to, of
`docs/evidence/burning-building-fire-2026-12-14/`, with the entrance alight; `scene-todays-fire.png` has today's. The truck is the
model with the railed ladder. One run of `compose.py` puts another truck or fire in.

## What is in the folder

Every picture but the last row of `standing.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `scene.png`, `scene.webp`: the fire, the truck at the curb, four men at work, and her passing along the front. To keep the clip
  small its fire changes every 400 ms, where its own pictures last 100, and the far side of the street is empty.
- `scene-todays-fire.png`: the same with the fire the game draws today.
- `arrival.webp`: the truck comes, stops, and they go to work. Its fire changes every 400 ms.
  `arrival-steps.png`: ten moments of it.
- `ax-or-hook.png`: the question the player has answered, the ax over the long hook, walking and standing. No other
  picture has the hook.
- `way.png`: the same ground with the way that is free for her and the ground each man takes.
- `standing.png`: the eight directions. The last row is the model's render, finer than anything the game draws, and says so.
- `walk.png`, `walk-straight.webp`, `walk-diagonal.webp`: the walk in the eight directions.
- `poses.png`: the two men at the hose, and the man with the ax, walking and standing.
- `apart.png`: beside the policeman, the guard and the robber, the modelled ones and today's drawings.
- `frames.png`: all 128 pictures at the game's size.
- `firefighter.py`: the model, his poses, and the hose on the ground. `firefighters.blend`: four of him in a row, in coarser
  grids than the pictures are rendered from, to keep the file small. `water.py`: the stream. `layout.json`: where each man
  stands and how he gets there, how the hose lies and which window the water reaches. `compose.py`: the sheets, the scene and
  the clips.
- `renders.json`: each picture's canvas, the pixel he stands on and what the model's checks measured. `numbers.json`: the other
  numbers quoted below.

Footprint: 22 files, 5.0 MB.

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

**The near sidewalk is empty but for her in these pictures, and in the game it is not.** Two things of today's game meet the men
and the hose, and are open:

- **Passers-by** walk on both tiles of a sidewalk, and the men stand on the curb's. Without bodies they are walked through; with
  bodies the crowd is pushed into her 38 pixels. The game would need the curb's tile closed to the crowd along the scene, from
  the first man to the end of the fourth man's walk, for as long as the truck stands.
- **Cars** that meet the parked truck's nose stop 44 pixels short of it and turn round, and the turn takes 40 of those. The hose
  reaches 16 pixels beyond the nose, so a turning car can come over the outer 12 of them. The game would need the truck to count
  as 16 pixels longer at its nose while the hose lies there. The hose lies clear of the other lane: its
  edge is on the line between the two, 16 pixels from the truck's middle.

## How they arrive

The truck is called when she sees the fire and drives in at 190 pixels a second, in view (`EventSpawner._summon_the_sighted_row()`),
so the men's coming is seen too. The second man walks at 100 pixels a second, in a hurry, and the others at 80. Seconds after the
stop:

| | |
|---|---|
| 0.4 to 1.6 | the first man comes out from behind the truck and goes to his place, his hands empty |
| 0.9 to 2.0 | the second comes out behind him and goes round the truck's nose to the side that faces the viewer |
| 2.0 | he stands at the truck's side and takes the end of the hose there |
| 2.4 to 3.1 | he walks back along the truck and round its nose, and the hose lies where he has walked |
| 3.1 | he is up behind the first man, who takes the end in his hands; the second still holds the hose right behind him |
| 3.5 to 3.8 | he steps back to his place, and the hose between the two gets longer |
| 3.2 to 3.9 | the third walks to the curb beside the truck |
| 3.7 to 4.4 | the fourth walks to his place with the ax |
| 4.1 | the hose fills, flat and then round, from the truck to the men |
| 4.8 to 5.2 | the water climbs to the window |

On the sidewalk all of them keep to the curb's half. She can walk past the whole time.

**He comes round the nose, and not out of the cab.** The truck is 30 rows high and he is 44, so a door he fits through is taller
than the truck, and one that he does not fit through would show him in pieces. Round the nose he is seen whole, in the walk he
has, and the truck needs no new picture, whichever truck it is.

**The truck alone does not hide a man.** Its closed side is 30 rows of the picture high, with the street showing under it
between the wheels. Wherever he is put behind it, at least 150 of his pixels show, for a truck heading west and one heading
east. What hides him is one rule with it: **while he is behind the truck nothing of him is drawn lower than the truck's body.**
He is put down 25 pixels south of the truck's middle, drawn before the truck and cut at the bottom of its body, and then no
pixel of him shows, helmet, bottle, tool and shadow, for either heading (`numbers.json`). He walks north from there. Of the
first three the helmet comes up over the roof first. The fourth goes aslant and comes out past the truck's tail, his ax first.
The cut ends before his feet are past the truck. `compose.py` stops when a pixel of him
shows where he is put down, with whatever truck it is given.

**What that asks of the game**, as 25 pixels south of the truck's middle is the street on its other side, and the way north from
there goes through the truck:

- **He has no body until he is out**, whatever is decided about walking through a man. Cars and the crowd do not see him.
- **He is drawn before the truck**, though by height he would come after it. Everything else keeps the order by height.
- **The second man has none on the street either.** Along the truck he walks on the line between the lanes, and a car in the
  other one passes 2 pixels from his middle. Or the cars of that lane wait for him, for about a second.

**The hose is uncovered behind him.** It is one picture of the flat hose as it lies, and the game would show a growing part of it:
first down from the truck's side, then along the truck, then round its nose. Three boxes do it, each growing one way, so the
hose comes pixel by pixel and needs no pictures of its own on the way. What hangs from his hand to the ground belongs to his
pictures and ends where the laid part begins: the two are at most 1.3 pixels apart, on the whole way and while the end is handed
over, and `compose.py` stops at more than 1.6. It fills the same way, with the round hose's picture over the flat one's.

**When nobody sees it, it is skipped, and they are at work when she comes back.** Nothing of it is built. The code it would
rest on: `EventInstance.has_parked()` says the truck stands, and `VisibleView.sees_any()` whether any of the ground from the first
man to the fourth is in view at that moment. An event keeps its own age when its part of the city is put away and brought back
(`EventInstance.save()` and `restore()`); the age at which it parked is kept nowhere today and would have to be. More than six
seconds after that, or out of view at it, they are at work.

## Which fronts it fits

The window the water reaches is four tiles from the truck's middle on the side of its nose, and the fourth man walks out to 130
pixels on the other side. The truck stands across from the tile the fire was put on, and comes from either end by chance.

- **On a front as wide as a block, eight tiles, it fits one heading of the two**: the one whose nose points along the longer part of
  the front. On the last two tiles of such a front the fourth man, on the short side, would walk over the cross street.
- **On the fronts of two and four tiles beside an alley the window is always off the burning house.**

Proposed, and not drawn:

- **The side is chosen by the fire's place and not by the truck's heading**: the hose goes along the longer part of the front. Where
  that is the truck's tail, the same pictures stand mirrored and the hose runs round the tail.
- **On a narrow front the two men look back**: they stand where they stand, face north-east for north-west, and the water goes to a
  window straight across from the truck. Those pictures of the men are the same ones mirrored; the water is another loop of six.
- **The man with the ax walks on the side with room**, and where neither side has 100 pixels he stands.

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
- **His walk is the policeman's, and slides as his does**: a standing foot slides 8 pixels in a step going east or west, 14.6
  on the diagonals and 19 going north or south. The men come out from behind the truck going north and north-west or
  north-east, and the fourth then walks east and west. "Off its spot" in `renders.json` is something else, the model's own
  foot against ground that moves as fast as it does.
- **His face, his helmet and its patches hold still while he walks**: they are the same pixels in all eight pictures of a walk and
  move by whole ones. The script stops when one changes by more than 6 of 255; the most is 5.
- **No leg comes through the coat** in any picture; the script looks at twelve times the game's size, and stops.
- **The west is the east mirrored, and the mirrored picture is the true one.** With `--check-mirror` the script renders the
  western ones too: none differs from its eastern one mirrored in a single pixel. What he holds changes hands with it.

## The hose and the water

- **The hose is cream**, a fire hose's usual color, and stands out on the dark street as well as on the sidewalk. It is three
  pieces that meet at couplings: one lies on the street in a bend from the truck's side round its nose, one goes through the
  second man's hands, and one through the first man's to the nozzle. The joints meet within 0.6 of a pixel (`numbers.json`).
- **The piece on the ground is one picture that never changes** once it is full. The two others belong to the men's pictures, so
  the hose moves with their hands.
- **The water is a loop of six pictures**, in the blue and the dark blue line of the game's burst water main: narrow at the
  nozzle, wider on its way, and breaking white at the window.
- **On the screen the stream crosses her and the pram for about two thirds of a second as she passes.** In the street it is over
  her head. It cannot miss her in the picture: it starts at his hands, lower than her head is drawn, and ends at a window above
  her. What can be done is done: it is thinnest there, and no drop falls from it before it is past her.

## What it would cost in the game

With the ax, four bytes a pixel, each picture with the one clear pixel round it that an atlas page has (`numbers.json`):

| | Pictures | In memory |
|---|---|---|
| What the scene at work needs | 25 | 244 KiB |
| of these: the two men at the hose, each in one view | 8 | |
| the man with the ax walking, and standing | 9 | |
| the man who looks up | 1 | |
| the hose on the ground, and the water | 7 | 138 KiB |
| **What the arrival adds** | 75 | 400 KiB |
| of these: the plain walk, in six of its eight directions | 32 | |
| the walk with the end of the hose, in three | 24 | |
| the walk with the ax on the diagonal | 8 | |
| the second man stepping back | 3 | |
| the two in their stance with the hose still flat, and the first with empty hands | 3 | |
| the flat hose on the ground | 1 | 11 KiB |
| the water climbing | 4 | 41 KiB |
| Everything here: the walk in eight directions and the hose in five too | 128 | 802 KiB |

The men are nearly all of what the arrival adds, and the plain walk is two fifths of that.

**Drawn in a frame: ten pictures more**: four men, their four shadows, the hose and the water. Beside them today's fire draws 18
flames and three plumes of smoke, and the new one 25 pictures. A picture is changed 4 times a second for each man at the
hose, 10 times for the water and about 12 times for the one who walks; the man who looks up and the hose on the ground never
change. While the hose is laid and fills it is up to six pieces for one. Nothing of it exists before the truck has parked, and it is
on one street of one day.

Long shadows, as the modelled people are to have, would be about as many pictures again as the men's.

## Open to overturn

Decided by the player: the ax. He carries it low at his side, his hand close under the head and the blade to the ground, so that
it is no threat. Chosen here, and not by the player:

- **Four men.** The player likes them and has not spoken of their number.
- **The first three come out over the truck's roof in the picture**, one after the other: the truck is too low to hide a man who
  walks along behind it. The fourth comes out past its tail.
- **The second man comes round the truck's nose** to its near side, and not out of a door.
- **The arrival takes 5.2 seconds** from the stop to the water at the window, and is not waited for: she walks on.
- **The stream is drawn across her and the pram as she passes**, though it goes over her in the street.
- **A cream hose**; yellow is the other usual color, and is the bands' color.
- **The red shield on the helmet.** It is the one thing on him that is not dark, yellow-green or pale.
- **Whether she can walk through a man.** The pictures say nothing about it. Solid, they leave her the 38 pixels.
- **The walk in all eight directions is not needed by this scene**, where the men walk in seven of them.

## Making it again

Source revision: the fire, the truck's model, the policeman's, the guard's and the robber's folders, the cars' and passers-by's
tools and the game's art are the ones at `8e25f369e35a50b2fcadf3572491ec4ab245f663`. The scripts of the firefighters are the ones
beside this file, and every revision of them is on `refs/pull/2286/head`. Blender 5.2.5 LTS, with no
window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/burning-building-firefighters-2026-12-14
FIRE=docs/evidence/burning-building-fire-2026-12-14
TRUCK=docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/town" art/events/flame.svg art/events/steam*.svg art/buildings/*.svg \
    art/events/policeman_waiting_*.svg art/checkpoints/guard_standing_*.svg art/events/robber_waiting_*.svg
model() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
counted() { uv run --with numpy==2.3.5 python "$@"; }
model $TRUCK/fire_truck.py -- --out "$SCRATCH/truck"
for scene in big small roof smoke; do model $FIRE/simulate.py -- --scene $scene --out "$SCRATCH/seen"; done
counted $FIRE/pixels.py --seen "$SCRATCH/seen" --out "$SCRATCH/simulated"
uv run python $FIRE/drawn.py --out "$SCRATCH/svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/drawn" "$SCRATCH"/svg/*.svg
uv run python $FIRE/parts.py --out "$SCRATCH/parts-svg"
tools/svg-preview.sh --scale 1 --out "$SCRATCH/parts" "$SCRATCH"/parts-svg/*.svg
counted $FIRE/rooms.py --seen "$SCRATCH/seen" --parts "$SCRATCH/parts" --out "$SCRATCH/rooms"
counted $FIRE/merged.py --seen "$SCRATCH/seen" --drawn "$SCRATCH/drawn" --simulated "$SCRATCH/simulated" \
    --parts "$SCRATCH/parts" --rooms "$SCRATCH/rooms" --out "$SCRATCH/merged"
model $HERE/firefighter.py -- --out "$SCRATCH/renders" --check-mirror --blend "$SCRATCH/firefighters.blend"
uv run python $HERE/water.py --renders "$SCRATCH/renders"
counted $HERE/compose.py --renders "$SCRATCH/renders" --truck "$SCRATCH/truck" --town "$SCRATCH/town" \
    --fire "$SCRATCH/merged" --fire-script $FIRE/whole.py --out "$SCRATCH/pictures"
```

**Another truck or another fire changes the last line alone**: `--truck` takes the folder any `fire_truck.py` wrote, and
`--fire` the merged pictures of the fire with the script that places them. Without `--fire` the fire is today's.
`--only-the-scene` leaves the sheets out.

Two runs of the last three commands into empty folders wrote the same pictures, clips and numbers byte for byte; the `.blend` is
written with a date and may differ. `renders.json` is the `report.json` that `firefighter.py` writes. `compose.py` reads each
clip back and stops when a pixel differs from what was drawn, and when a joint of the hose is more than 1.6 pixels open.

## Not tried

- The men in a run of the game, at dusk, or going back to the truck.
- A man on the truck's ladder, or the ladder raised to a window.
