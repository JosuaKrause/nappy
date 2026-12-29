# The army's roadblock with a fence on a concrete wall, the police's in concrete, and the boom with its sign on it

For the queue entry teal-egret, after the player's words on the pictures of pull request #2773 (inbox #2800). Of the army's barriers: "this
doesn't read right. Maybe it's the perspective. Maybe it's the barbed wire". Of the police's: "those look like plastic barriers (like for
construction)", and with their photographs: "Concrete for actual blocking". Of the boom: "how does the stop sign not move with the boom? I've
never seen one where it stays level". Of three kinds of the army's on a first sheet: "But your barbed wires just don't look right" (inbox #2806), and
with further photographs: "I think the one with concrete plus wired fence plus barbed wire looks best." Of the sheet
with that one: "I like the police one and the straight wires. The rings look nothing like the reference anyway".

Of the first boom with its sign on it: "the boom looks nothing like its reference" · "also the stop sign shouldn't stick out" (inbox #2806), and:
"the most obvious detail about the boom is the trapezoid narrows to the bottom (since the boom closes off the street almost without gap and it
needs to be narrower to not collide with anything). while your version has a gap below the boom that one could almost drive under (with a sports
car maybe) and it narrows to the top" (inbox #2813 in spotted-otter).

Of the next one's foot, on the sheet beside the photographs: "how is the anchor and counterweight in front of the sand bags? that doesn't look
right. also the counter weight is bigger" · "needs to be bigger", and on the clip: "here the counterweight is behind the building" (inbox #2830 in bouncy-bunny).

**Claim.** Each stands on the ground the first version's stood on, so no body, place or way past changes. The booths are the first version's
("Don't use the guardhouses from my photos. I think yours looked better."), but for the sandbags beside the boom, which leave its counterweight
the ground it sinks to (`booths.py`): one stack is gone from the right booth of a street running up, and the one before the guard's place at the
upper booth of a street running across is one row deep.
**Pictures**, all of the running game but the first sheet: `army-and-police.webp` (the army's and the police's; both kinds of street,
shutting and with a sidewalk free), `boom-shut-half-up.webp` and `boom-goes-up-and-down.webp` (both kinds of street; a picture every 50 ms of the
game's own time, three of its frames at 60 a second; `CLIP=boom DAY=9`), `variants.webp` (the first sheet).
`boom-beside-its-photographs.webp` lays captures of the running game beside the three photographs (`boom_in_the_game.py`).
**Limits.** The captures are the running game's, on its own streets, with the drawn street trees, sacks and litter taken off. In the boom's
nobody but her walks, and the arm goes up and down by itself.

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

`boom_with_its_sign.py`, after the player's three photographs. Length, place, height, the six pictures and their time are the first version's.

| Part | What it does | What follows for its shape |
|---|---|---|
| cabinet | holds the motor and carries the arm | plain steel, to her waist, a door with a handle, from the curb on, so that nothing of it stands in the road |
| bearings | the arm turns between them | two cheeks on the cabinet's lid with the bolt through them |
| counterweight | balances the arm | a short striped arm behind the pivot, outside the cabinet and on the viewer's side of it, so it sinks as the long one rises; a block of steel two and a half times as wide as that arm, its corners taken off, that ends just over the ground |
| upper beam | carries everything | thick, from the pivot to the fork, deepest near the pivot |
| lower beam | closes the gap a car or a pram could go under | 16 cm over the road, shorter at both ends, so it hits nothing |
| gusset, slanted end, crosspiece | tie the lower beam to the upper one | a solid plate near the pivot, a slope and a post at the far end |
| red and white plates | show the arm to a driver | let into the yellow, on both faces |
| STOP sign | tells the driver | between the beams in the arm's own plane, lettered on both sides, turning with the arm |
| signal | says that the way is shut | two red lenses to either side, on a post beside the cabinet; dark once the arm is up |
| fork | takes the arm's end | steel, at the far curb |

- **On a street running across** the arm is seen from its end, where neither its faces nor the sign show. The red and white goes round its outer edges
  there as well. The game draws the lowered arm in three parts (`BarrierKit.BOOM_CUTS`), so that it lies before a car of the upper lane and behind one
  of the lower.
- **The counterweight against the photograph**, both measured by the thick beam at the pivot: there the block is 1.65 beams wide, 1 long, and its
  arm 0.6 wide; here 1.85 wide, 1.25 long and 0.75, a little larger so that it reads at the game's size.
- **What stands where.** Cabinet, short arm and weight stand nearer to the viewer than the booth's wall and its window's ledge, and nothing else stands
  on the ground the weight sinks to. On a street running up the game draws them as a part of its own, sorted at its own foot
  (`BarrierKit.BOOM_FOOT`), over the booth; the weight ends short of the guard, who stands nearer still.
- **Nothing of it stands in the road.** The cabinet, the signal's post and the fork begin at the curb on both kinds of street, since none has a body
  and she and the cars pass under the raised arm. On a street running up the cabinet goes on away from the road, before the booth's wall and under its
  window's ledge, wide as the photograph's is on that side.
- **Smaller than in the photographs**: the counterweight's arm is short, since there is no more room between the curb and the guard before the booth.

Tried and left: a truss of two striped bars that ran together at its end, narrow above and high over the road, which the player turned down; two
plates set as a V on the arm on a street running across, which stuck out; a second plate on the sign's far face, which showed as a white ghost once
the arm leaned.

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
KIND=F blender --background --factory-startup --threads 4 --python $here/render_kit.py -- --out DIR/F --card   # A, B and C the same way
cp DIR/F/*.png art/illustrated/barrier-kit/ && uv run python $here/anchors.py DIR/F/things.json
cp docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24/in_the_game.gd tests/probes/   # and away again
STAND=1 DAY=13 SEED=4242 SHOTS=DIR/shots-F godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/in_the_game.gd
uv run python $here/sheet.py --out army-and-police.webp "Army=DIR/shots-F" "Police=DIR/shots-police"
```

The police's row is day 8's, the army's day 13's.

The boom's three pictures, taken on the tree of the commit that holds them, on the street running up with `FAR=1`, so that the whole arm is in the picture:

```bash
FAR=1 CLIP=boom DAY=9 SEED=4242 EACH=1 FIRST=3 ONLY=checkpoint_gate-3-up SHOTS=DIR/boom godot ... probes/in_the_game.gd   # as above
CLIP=boom DAY=9 SEED=4242 EACH=1 FIRST=2 ONLY=checkpoint_gate-3-across SHOTS=DIR/boom godot ... probes/in_the_game.gd
uv run python $here/boom_in_the_game.py --up DIR/boom/checkpoint_gate-3-up-4 --across DIR/boom/checkpoint_gate-3-across-3 --photos docs/reference --out DIR
```
