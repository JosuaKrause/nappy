# The roadblocks, and the checkpoint's booths and boom, modelled

For the queue entry curly-walrus, step 10. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it" (inbox #2736 in amber-marten). Nothing in the game changes here.

**Claim.** One kit of what the police and the army put across a street, at 25 pixels a meter, the scale of the people and the vehicles. Each
thing stands on the ground the game's own body covers, so nothing it blocks has to change.
**Limits.** The streets, the houses, she and the light are the running game's; the new pictures are laid into it by `shots.gd` and nothing
collides with them. Day 1, daylight, seed 4242. The drawn street trees, the crowd and the day's other events are taken off for the captures.
The men are the game's policeman and guard.

## The roadblocks

- **The police's**: barriers of blue and white plastic filled with water, hooked into each other, POLICE on the blue ones and a blue lamp on
  the white ones; behind them the sign POLICE, ROAD CLOSED, true of the open one too, where the far sidewalk is free.
- **The army's**: blocks of concrete with ARMY on them, a coil of barbed wire on top and one on the ground on either side, a wall of sandbags in
  the middle of the road as a soldier's cover, and the sign ARMY, KEEP OUT.
- **Out of pieces**: a sidewalk's, a road's and an alley mouth's. The one that closes its street is sidewalk, road, sidewalk; the open one is a
  sidewalk and the road; a wall between two districts is the same three pieces, with no seam left at its sidewalks' edges. On the lower sidewalk
  the piece is as long as on the upper one and goes on under the roof.
- **No roadblock of the game closes while she looks.** `closing_roadblock` is the one that closes its whole street, and `RoadblockLook` keeps
  both of them standing from the moment they are placed ("Nothing here appears and nothing disappears"). So there are no pictures of one being
  set up. Pieces put down one after the other would show it.

Which is which is open: today both kinds have the same guard, in olive. A proposal is the police's until day 12 and the army's from day 13,
the morning the army arrives (`docs/NARRATIVE.md`); the policeman would then stand at the police's.

## The booths

A booth of steel for one man, as at the gates of garages and yards: a window with a shelf her papers are laid on, a lit room with a table and a
stove whose pipe goes out through the roof, a lamp over the door, a flood lamp, a notice, and CHECKPOINT over its front. Sandbags on either side
and a grating of boards the guard stands on, off the wet stones. Striped rails fill what the body leaves to the wall and to the curb.

- **On a street running up** the front is toward the camera, the door at the houses' side, the window at the road's. Two pictures, not
  mirrored: the words would be.
- **On one running across** the upper one shows its front too. The lower one is seen from behind, its foot under the roof; its door is on the
  road's side, out of sight, and whoever steps out of it walks out from behind it.
- **The door** has two pictures, shut and open.

## The boom

A red and white arm with bars hanging from it, so that nobody ducks under, a counterweight, red lamps and STOP; it turns on a cabinet at the curb
and comes down on a fork across the road.

- **Six pictures, up in a quarter of a second.** The game raises it in one tick, once a car has stood before it for 1.2 seconds
  (`Crowd.GATE_STOP_SECONDS`). That car stands 8 pixels short of it and pulls away at 150 pixels a second for each second, so its nose is under
  the arm 0.33 seconds later. Five changes of 50 ms are 0.25.
- **On a street running across it turns on the upper curb**, today's on the lower one. On the screen a thing 6 m high is as long as one that lies
  6 m up the picture, so an arm raised at the lower curb would cover the road it has just opened.
- **There the arm is seen from its end**, so the two STOP signs stand beside it, each turned to those who come from its side.
- The game has no stop line of its own at a boom, and none is added.

## Bodies and pictures

In pixels, from the ground point, across the street by along it.

| Thing | Body in the game | Foot of the picture |
|---|---|---|
| Roadblock that closes, street up | 288 by 48 | 288 by 14 (police), by 43 (army) |
| Roadblock that closes, street across | 240 by 48 | 240 by 22 (police), by 50 (army) |
| Open roadblock | 208 by 48, 168 by 48 | the same less one sidewalk |
| In an alley's mouth | a disc of 64 | 64 by 14 or 22 (police), 43 or 50 (army) |
| Hut, street up | a disc of 64 on a sidewalk of 80 | 79 by 58 with its rails |
| Hut, street across | a disc of 64 on a sidewalk of 72 | 68 by 66 |
| Boom, lowered | 128 by 24, 96 by 24 | 151 by 14, 109 by 44 with its two signs; the arm itself is 3 thick |

The roadblock's signs stand behind the row on a street running up, 17 pixels at most, and up to 40 pixels from its middle on one running across.

`pictures/` has 33 pictures and 30 shadows (a booth's two pictures share one): 256 KB and 78 KB as files, 297,000 and 261,000 pixels of a page.
`things.json` says for each its size, its ground point on the picture and on the shadow, the ground it covers and its height.

## What the game would have to change

- `EventPictures`: `ROADBLOCK_*`, `CLOSING_ROADBLOCK_*`, `HUT_*`, `BOOM_GATE_*` and their anchors, and `BOOM_DRAWN_OVER_ROAD`, whose stretch along
  the arm goes: each road has its own picture.
- `SpreadLook._spread_pictures()` repeats one segment of 22 pixels; the pieces are laid whole and cut into slices instead, as a wide scene is.
- `EventFootprints.guard_post_offset()` measures the barrier off its picture. The captures have the guards 46 below and 34 above the middle of a
  row on a street running up, as today, and 46 to either side on one running across, today 23, which is inside the army's wire.
- `CheckpointLook`: the hut's four pictures become the four here by the side of the street, with the open door while a guard steps out
  (`CheckpointController` sets him on her from the hut's wall), and the boom's step from the time since `GateState` changed. The guard's place
  beside the hut (22 pixels, `HUT_GUARD_BESIDE`) stays.
- The raised arm's oval shadow (`_raised_arm_shape()`) goes: each step has its long shadow.
- The badges at the screen's edge (`checkpoint_block`, `closing_roadblock_block`) are signs on the screen and stay drawn; they show red stripes,
  which neither roadblock has here.
- A booth is 92 to 97 pixels high above its ground point, today's 52. Whoever comes down to one from above is partly behind it where the guard
  takes her in, 80 pixels from its middle.

## The pictures

| Picture | What it shows |
|---|---|
| `police-roadblock-*`, `army-roadblock-*`, `checkpoint-booths-and-boom-*` with `street-up` or `street-across` | Her before it, as large as on the screen |
| the same names with `close`, and `checkpoint-lower-booth-close-street-across.webp` | Three times as large |
| `open-roadblocks-one-sidewalk-free.webp` | The open kind of both |
| `boom-rises-and-comes-down-street-*.webp`, `guard-steps-out-of-the-booth-and-runs-after-her.webp` | Moving, 50 ms a picture, each also `-close` |

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
f19f703c7d23bdbf02773e1452fb407eab7ad85e. The concrete, the wire on its pickets, the
sandbags and the boom were held against photographs of an army camp, a border crossing and car parks, looked at and not kept; for the police's
barriers and the booth none was found, so they are after how such things are built.

```bash
here=docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 16
cp $here/shots.gd tests/probes/shots.gd   # and away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
# the moving ones: the same with THING=checkpoint and CLIP=boom ONLY=up, CLIP=boom ONLY=across-upper, CLIP=door ONLY=up
uv run python $here/sheets.py --shots DIR/shots --out $here
```

`pieces.py` is the file of that name of `curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24` (pull request #2765), unchanged. It and
`render.py` run the street furniture's scripts from `sandy-penguin-the-streets-furniture-2026-12-19`.
