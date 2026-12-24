# The roadblocks, and the checkpoint's booths and boom, modelled

For the queue entry curly-walrus, step 10. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it" (inbox #2736 in amber-marten). They are in the game (`BarrierKit`).

**Claim.** One kit of what the police and the army put across a street, at 25 pixels a meter, the scale of the people and the vehicles. Each
thing stands on the ground the game's own body covers, so nothing it blocks has to change.
**Limits.** The pictures named `in-the-game-*` are the running game's, on its own streets: `in_the_game.gd` takes the drawn street trees,
the sacks and the litter off, and the crowd but for the cars at the boom. Those the table names as laid in show the models before they were in
the game, and with each roadblock's signs where they stood then.

## The roadblocks

- **The police's**: barriers of blue and white plastic filled with water, hooked into each other, POLICE on the blue ones and a blue lamp on
  the white ones; the one that closes its street has the sign POLICE, ROAD CLOSED.
- **The army's**: blocks of concrete with ARMY on them, a coil of barbed wire on top and one on the ground on either side, a wall of sandbags in
  the middle of the road as a soldier's cover; the one that closes its street has the sign ARMY, KEEP OUT.
- **The open one has no sign**, since she may pass on the far sidewalk, and on a street running across the army's has no wire on top at its upper
  end, where it would lie over that sidewalk.
- **The sign** stands behind the row on a street running up. On one running across one stands on either side, each turned to whoever comes from
  beyond the row, who reads it behind the barrier.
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

The roadblock's signs stand behind the row on a street running up, 17 pixels at most, and up to 40 pixels from its middle on one running across.

`pictures/` has 56 pictures and 34 shadows. A booth with its door open and a thing with its lamps out have the shadow of the plain one.
`things.json` says for each its size, its ground point on the picture and on the shadow, the ground it covers and its height. In the game they are
a page of 929 by 1090, 4.0 MB in memory, held for the whole run; with the policeman's jog the pages grow by 4.7 MB together.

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
