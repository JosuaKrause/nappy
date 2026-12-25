# The fallen house front and the fallen wall, on every side of a house

For the queue entry curly-walrus, the item the-fallen-house-front-and-wall. The player of the first models: "the one for the north wall
looked good" · "The one for the South Wall doesn't read correctly" · "the East West ones have the rubble at the wrong position" · "The
rubble goes where the gap would be on the ground" (inbox #2800 in brisk-alpaca). Nothing in the game changes here.

**Claim.** Whichever wall of a house falls, its heap lies on the ground right under the gap it left, by one rule for all sides, shuts the
street there from wall to wall, and has the color of its house's bricks.
**Limits.** The streets, the houses, her and the light are the running game's; the new pictures are laid into it by a probe and nothing
collides with them. Day 1, daylight, seed 4242. The drawn street trees and the crowd are taken off the streets for the captures. Of the
six colors of brick two are rendered, and the open front for a house of three floors. The barriers and the sign before a fallen wall are
the game's own closed road's and are not in these pictures.

| Picture | What it shows |
|---|---|
| `front-north-and-south.webp` | The north wall of the house below fallen, and the front of the house above |
| `front-west-before-and-now.webp`, `front-east-before-and-now.webp` | The heap beside its gap, as the first model had it, and on the ground under it |
| `front-west-side-edge-whole-or-torn.webp` | A house of three floors, its roof's edge whole below the gap, and torn down to the heap |
| `wall-on-four-sides.webp` | The fallen wall, lower and with no windows in it, the rooms behind it bare |
| `open-front-close.webp` | The open front three times as large as on the screen |

All but the last are as large as on the screen. Today the game has the drawings these take the place of, and none of them is in a picture.

## The rule

`drawn.py`. A lot's front takes its lowest `floors` * 64 pixels and its roof the rest (`src/city/building.gd`), so a point so many
pixels up a house is drawn that much further up the screen than the ground under it. Every side uses it:

- **West and east wall.** The heap lies `floors` * 64 pixels lower than its gap. Both have to be on the house: the gap no farther up than its
  roof, the heap no farther down than its lot (`fits()`). At two floors gap and heap nearly touch on the screen; at three 50 pixels of the
  side edge lie between them, at one they overlap.
- **South wall.** The foot of the front is the heap's upper end and the roof's lower edge the top of the open part.
- **North wall.** The one place where the game does not follow the rule: the roof ends 16 pixels past its lot instead of a house's height
  farther up, so that no street is hidden behind a house. What shows past that edge is the ground right behind the wall, and there the heap
  lies: right as it was, and unchanged but for the color.

**The side edge between gap and heap.** The wall stands edge on there, so nothing of it is seen, and of a wall that fell from top to bottom
the roof south of the gap hides the rest. Torn, the edge shows the bare head of the wall with its coping gone, a strip 9 pixels wide down
to the heap. The builder's pick is the torn one at three floors and the whole one below that, open to the player's overturn.

## The parts and what each does

- **The bank of bricks** is the wall's own weight where it came down: highest at the house, thin at the far wall, which nothing leans on.
- **Pieces of wall with window heads, sills and sashes, cornice stones, beams** say that it was a front with rooms behind it.
- **The floors** carried the rooms and end in the air: boards, the joists that carried them, the plaster of the ceiling under them.
- **The back wall with its doors** leads to the rest of the house, which still stands. **The wall between two rooms** is broken off
  toward the street, since it was tied into the front.
- **Bed and bath, sofa and shelf, stove and cupboard**, one room of each kind to a side, and a lamp on its wire from each ceiling.
- **The front beside the break** carries itself on its piers, so it breaks in the middle of one and in the steps of its bricks. Its next
  windows are empty and dark with laths hanging behind them, boards stand before the lowest and the brick is worn, after
  `docs/reference/house-abandoned-open-windows-01.jpg` and `-02.jpg`.
- **The roof** is torn back over the rooms, with its boards and its covering hanging; no brick lies on it, since the wall fell outward.

## For putting it into the game

- **West and east**: of 37 and 22 places in this city that would do (a gap 116 long, no roof unit in it or right before it, 80 from the
  crossings), most houses have one. **South**: 2 places, since the probe asks for two bays with windows alone, no door in the bay beside them,
  no shop and no fire escape. A house chosen before its windows and door are dealt could be dealt them to suit.
- The gap is a child of the building under its roof units; the open front is one over the front, and
  nothing may move behind that house's windows (`RoomRunner`), which would show through the empty ones; the probe hides it.
- The heap sorts 24 pixels below its middle on a street running up and 118 on one running across, as the first models did.
- Pictures still to render: the other colors of brick, and the open front of two floors and of one more than three.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
2f15e7daa6ae48c77e11759a5e2a5c36028532fd. A heap takes about a minute and a half on the graphics card.

```bash
here=docs/evidence/curly-walrus-the-fallen-house-front-2026-12-25
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/make.py -- --out DIR/pictures --card --only heap_front_west_1 gap_front_west_1
PICTURES=DIR/pictures SHOTS=DIR/shots TAKE="front:west:5" godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_the_fallen_house_front_shots.gd
uv run python $here/sheets.py --shots DIR/shots --out $here --take front-west-5 --as one.webp
```

`make.py --help` names every picture; with no `TAKE` the probe prints the places that would do. `sheets.sh` has the lines the pictures here
were put together with. `pictures/` holds the renders.
