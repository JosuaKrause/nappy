# The roadblocks, and the checkpoint's booths and boom, modelled

For the queue entry curly-walrus, step 10. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it" (inbox #2736 in amber-marten). They are in the game (`BarrierKit`).

**Claim.** One kit of what the police and the army put across a street, at 25 pixels a meter, the scale of the people and the vehicles. Each
thing stands on the ground the game's own body covers, so nothing it blocks has to change.
**Limits.** The pictures named `in-the-game-*` are the running game's, on its own streets: `in_the_game.gd` takes the drawn street trees,
the sacks and the litter off, and the crowd but for the clips with a car.

## The roadblocks

- **The police's**: barriers of blue and white plastic filled with water, hooked into each other, POLICE on the blue ones and a blue lamp on
  the white ones; the one that closes its street has the sign POLICE, ROAD CLOSED.
- **The army's**: blocks of concrete with ARMY on them, a coil of barbed wire on top and one on the ground on either side, a wall of sandbags in
  the middle of the road as a soldier's cover; the one that closes its street has the sign ARMY, KEEP OUT.
- **The open one has no sign**, since she may pass on the far sidewalk, and on a street running across the army's has no wire on top at its upper
  end, where it would lie over that sidewalk.
- **The sign** stands behind the row on a street running up, to the right of the man there. On one running across one stands on either side, up the
  road from him, each turned to whoever comes along its own side, who reads it in front of the barrier (inbox #2806).
- **The men** stand 23 pixels to either side of a row on a street running across. The army's wire on the ground leaves that place free
  (`POSTS` in `roadblock.py`): at the sandbags of the row that closes its street, half a sidewalk from the middle of the road's piece of the
  open one, and in the middle of an alley's piece and of a sidewalk's that is a body of its own (`army_sidewalk_manned_across`).
- **Out of pieces**: a sidewalk's, a road's and an alley mouth's. The one that closes its street is sidewalk, road, sidewalk; the open one is a
  sidewalk and the road; a wall between two districts is the same three pieces, with no seam left at its sidewalks' edges. On the lower sidewalk
  the piece is as long as on the upper one and goes on under the roof.
- **No roadblock of the game closes while she looks.** `closing_roadblock` is the one that closes its whole street, and `RoadblockLook` keeps
  both of them standing from the moment they are placed ("Nothing here appears and nothing disappears"). So there are no pictures of one being
  set up. Pieces put down one after the other would show it.

The police's stand until day 12 and the army's from day 13, the morning the army arrives (`docs/NARRATIVE.md`).

## The booths

A booth of steel for one man, as at the gates of garages and yards: a window with a shelf her papers are laid on, a lit room with a table and a
stove whose pipe goes out through the roof, a lamp over the door, a flood lamp, a notice, and CHECKPOINT over its front. Sandbags on either side
and a grating of boards the guard stands on, off the wet stones. Striped rails fill what the body leaves to the wall and to the curb.

- **On a street running up** the front is toward the camera, the door at the houses' side, the window at the road's. Two pictures, not
  mirrored: the words would be.
- **On one running across** the upper one shows its front too. The lower one is seen from behind, its foot under the roof; its door is on the
  road's side, out of sight, and whoever steps out of it walks out from behind it.
- **The door** has two pictures, shut and open.
- **With no power** the lamp over the door, the window and the boom's lamps are out: `NAME_dark.png`, over the shadow of the lit one.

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

The roadblock's signs stand behind the row on a street running up, 17 pixels at most, and up to 42 pixels from its middle on one running across.

`pictures/` has 57 pictures and 35 shadows. A booth with its door open and a thing with its lamps out have the shadow of the plain one.
`things.json` says for each its size, its ground point on the picture and on the shadow, the ground it covers and its height. In the game they are
a page of 957 by 1036, 4.0 MB in memory, held for the whole run; with the policeman's jog the pages grow by 4.7 MB together.

## The pictures

All from the running game, days 8, 9, 10, 13 and 14 of seed 4242, as large as on the screen: the roadblocks and the men who leave them at
188058f2495a144669e232699ceb12b9c7ace78c, with her pace of #2615 in it, but for the first three of the two kinds (1c713644f3e2aedb7e1887560bfaecf5fed0feeb), and but for what shows a shut row on a street running across, taken with its signs turned (c69427fc72aaeafd2e13d84e311a5a27c439bb98, days 10 and 13: the two kinds; on top of it with the burst water main merged in, days 9 and 13: the men at a wall and the guard who leaves); the checkpoint's stills and its cars at 8509f08b1fec92162a643cdb1843c6c4e0605e8b (all refs/pull/2773/head). The clips run at the
game's own pace: a picture is three frames of a game held to 60 a second and is shown for 50 ms, and she walks 124.2 pixels in a second of
the clip, as she does in the game (the line `PACE` of `in_the_game.gd`).

| Picture | What it shows |
|---|---|
| `in-the-game-two-kinds-*` | The roadblock that shuts its street beside the one that leaves a sidewalk free, for the police and the army, on a street running up and across |
| `in-the-game-men-at-*` | The men at a wall between two districts, the army's and the police's, and at an alley's mouth: nothing of the row lies over them |
| `in-the-game-checkpoint-street-across.webp`, `-checkpoint-dusk-and-blackout.webp` | The booths and the boom; the lamps lit, and out with the power |
| `in-the-game-boom-and-car-*` | A car stops, the arm goes up, the car goes through, the arm comes down |
| `in-the-game-guard-leaves-street-up.webp`, `-guard-leaves-street-across.webp`, `-policeman-leaves-street-across.webp` | A hand raised in warning, and the man after her; the row stays |
| `in-the-game-guard-comes-out-of-the-booth.webp` | She has walked under the raised boom: the hand, the open door, the guard |

## What is drawn over the men

`tests/test_roadblock_men.gd` stands each form the game has and counts the opaque pixels of a man that lie under something of the row, the booth or the
boom sorted in front of him. Before: the row cut a tile apart, and the army's sign 8 px higher. The test counts a part level with a man's feet
as covering him, which asks more than the game's drawing does, where a man added after such a part lies over it. Before is what the game drew, so an
alley's mouth, where the row ended level with its men's feet, reads 0.

| Force, street | Form | Before | Now |
|---|---|---|---|
| Police, both kinds of street | shut, open to either side, a wall between two districts, an alley's mouth | 0 | 0 |
| Either, both kinds of street | a checkpoint, its boom down and up | 0 | 0 |
| Army, street across | shut | 11, the right man | 0 |
| Army, street across | open, the upper sidewalk shut | 0 | 0 |
| Army, street across | open, the lower sidewalk shut | 10 left, 18 right | 1 left, 0 right |
| Army, street across | a wall, the men on the upper sidewalk | 46 each, their boots under the sign | 0 |
| Army, street across | a wall, the men on the lower sidewalk | 0 | 0 |
| Army, street across | an alley's mouth | 0 | 0 |
| Army, street up | the men before the row, in every form | 0 | 0 |
| Army, street up | the men behind it: shut; open; a wall; an alley's mouth | 13; 34 and 35; 40 each; 38 | the same |

What is left stands nearer to the viewer than he does: the loop of wire that begins on the lower sidewalk below him, at the tip of a boot, and
behind a row that lies across the screen the wire on the ground, at his boots and nothing above them.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. The concrete, the wire on its
pickets, the sandbags and the boom were held against photographs of an army camp, a border crossing and car parks, looked at and not kept; for the
police's barriers and the booth none was found, so they are after how such things are built.

```bash
here=docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24
tools/render-models.sh barrier-kit policeman      # the pictures, and the jog the policeman leaves his post at
cp $here/in_the_game.gd tests/probes/in_the_game.gd   # and away again afterwards; its head lists what it can take
STAND=1 DAY=9 SEED=4242 SHOTS=DIR godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/in_the_game.gd
uv run python $here/sheets.py DIR/A.png DIR/B.png --out NAME.webp --box 340 0 940 470 --says "one" "the other"
```

`pieces.py` is the file of that name of `curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24` (pull request #2765), unchanged. It and
`render.py` run the street furniture's scripts from `sandy-penguin-the-streets-furniture-2026-12-19`.
