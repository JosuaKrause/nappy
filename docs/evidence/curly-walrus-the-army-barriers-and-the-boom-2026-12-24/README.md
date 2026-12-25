# The army's roadblock with a fence on a concrete wall, the police's in concrete, and the boom with its sign on it

For the queue entry teal-egret, after the player's words on the pictures of pull request #2773 (inbox #2800). Of the army's barriers: "this
doesn't read right. Maybe it's the perspective. Maybe it's the barbed wire". Of the police's: "those look like plastic barriers (like for
construction)", and with their photographs: "Concrete for actual blocking". Of the boom: "how does the stop sign not move with the boom? I've
never seen one where it stays level". Of three kinds of the army's on a first sheet: "But your barbed wires just don't look right" (inbox #2806), and
with further photographs: "I think the one with concrete plus wired fence plus barbed wire looks best." Of the sheet
with that one: "I like the police one and the straight wires. The rings look nothing like the reference anyway".

**Claim.** Each stands on the ground the first version's stood on, so no body, place or way past changes. The booths are the first version's,
unchanged: "Don't use the guardhouses from my photos. I think yours looked better."
**Pictures**, all of the running game: `army-and-police.webp` (the army's and the police's; both kinds of street,
shutting and with a sidewalk free), `boom-shut-half-up.webp`, `boom-goes-up-and-down.webp` (a picture every 50 ms of the game's own time, three of
its frames at 60 a second; `CLIP=boom DAY=9`), `variants.webp` (the first sheet).
`boom-beside-its-photographs.webp` is no capture: `boom_sheet.py` puts the model of `boom_with_its_sign.py` between the game's booths, beside the
three photographs. The two captures of the boom show the model before it, which the game draws.
**Limits.** `variants.webp` is the running game's, on its own streets, with the drawn street trees, sacks and litter taken off.

## The army's: a fence on a wall

`fence_on_wall.py`. Lengths of pale concrete that reach her chest, a dark joint between two, stains, ARMY stenciled on every other one; on
them posts, a top rail and chain link as high again; every post ends in a Y of two arms with barbed wire along them; KEEP OUT hangs on the
fence of the one that shuts its street.

Two straight strands of wire lie along either arm, a barb at every even step. Three lengths of wall make a piece, so no post stands before the man at its middle.

Tried and left: rings, a flat row of them on the far arm between two strands, which the player turned down; three strands to an arm and a barb
every 28 cm, which ran into a gray band; soot on the concrete, which read as a small arch at the game's size.

## The first sheet's three kinds, none of them chosen

- **A**: walls of concrete 1.7 m high with a broad foot, a notch in each top, a band of olive paint, and one coil of wire on top.
- **B**: baskets of steel mesh lined with olive cloth and filled with earth, 1.4 m high, a parapet of sandbags on them, no wire.
- **C**: blocks of concrete 1.1 m high with steel hedgehogs before and behind them, but where a man stands.

They are `army.py`'s and stand in `variants.webp`.

## The police's

Lengths of concrete, 27 units (1.1 m) high: a foot that flares, a slope, an upright with a narrow top, an open joint, a chipped lower edge,
notches at the foot; two dark blue stripes along both faces that POLICE interrupts. No lamps, since the photographs show none.

## The boom

A yellow truss of two bars that run together at its end, red and white stripes along both, the STOP sign fixed between them, a short striped arm
and the counterweight behind the pivot, on a block of concrete. Length, place, height, the six pictures and their time are the first version's.

- **On a street running up** the sign turns with the arm and lies on its side when the arm is up.
- **On one running across** the game draws the lowered arm in three parts (`BarrierKit.BOOM_CUTS`), so that the plates lie before a car of the
  upper lane and behind one of the lower. The arm is seen from its end, where a plate square to the cars shows only its edge. Two plates stand on it as a V, each
  turned 30 degrees to its own side; they go up with the arm and tip over backwards.

## What was looked at

The player's photographs: a barrier with a dragon painted on it, one with two stripes and lettering, a boom that is down and one that is up; a wall of
concrete with a fence of chain link on it, posts that end in a Y and wire along them; a flat row of rings of barbed wire over an iron fence; a gate with straight strands. And on
Wikimedia Commons, looked at and not kept:

| Photograph | What was taken from it |
|---|---|
| `Concrete Barriers and Concertina Wire in Minneapolis - Chauvin Trial (50986979888).jpg`, `Derek Chauvin Trial Security - Concertina Wire and Fences in Minneapolis - Hennepin County.jpg` | From above: wire is one coil, wide rings over each other, seen through |
| `20131207 Istanbul 119.jpg` | A coil pulled out along a wall, from the side |
| `591st Engineer Company places Concertina Wire on top of HESCO barriers at NDA 2.png`, `Afghan Local Police checkpoint construction DVIDS494296.jpg` | Baskets: the mesh, the cloth behind it, the joints, one coil at most |
| `55SB Balad IZ T-Wall.jpg` | The broad foot and thin upright of a wall |
| `War damages in Kyiv, 15 March 2022 (51).jpg`, `Udobne check-point.jpg`, `Транспортний коридор АТО (16260777941).jpg` | Hedgehogs: three beams with flanges, how large, how far apart |
| `Несение службы военнослужащими ВДВ на блокпостах в Киевской области 008.png` | A STOP hung on the boom itself |
| `Блокпост у с.Шпитьки.jpg`, `Chonhar Russian Checkpoint.jpg` | Sandbags stacked beside a post; blocks across a road |

Most were taken from a man's height; the two of Minneapolis look down.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. The scripts take their frame, blocks,
booths and renderer from `curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24`, at 0772dfae1f4b20f26389141a6c7c59e9b56310ae
(refs/pull/2773/head).

```bash
here=docs/evidence/curly-walrus-the-army-barriers-and-the-boom-2026-12-24
KIND=F blender --background --factory-startup --threads 4 --python $here/render_kit.py -- --out DIR/F   # A, B and C the same way
cp DIR/F/*.png art/illustrated/barrier-kit/ && uv run python $here/anchors.py DIR/F/things.json
cp docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24/in_the_game.gd tests/probes/   # and away again
STAND=1 DAY=13 SEED=4242 SHOTS=DIR/shots-F godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/in_the_game.gd
uv run python $here/sheet.py --out army-and-police.webp "Army=DIR/shots-F" "Police=DIR/shots-police"
```

The police's row is day 8's, the army's day 13's.
