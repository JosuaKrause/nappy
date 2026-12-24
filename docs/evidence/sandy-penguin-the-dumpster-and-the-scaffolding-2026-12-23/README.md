# The dumpster and the scaffolding, modelled and sized to shut a sidewalk

For the queue entry sandy-penguin. The player: the street blockers of the tutorial "don't read as blocking the sidewalk. we need to
properly model them and size them like we did with the van and construction" (inbox #2736). These are the two halves of one closed
street, the rows `skip` and `scaffolding`. Nothing in the game changes here.

**Claim.** Each stands on real ground from the house wall to the curb, at 25 pixels a metre, and nowhere shows a gap.
**Limits.** The streets, her and the light are the running game's; the new pictures are laid into it by a probe and nothing collides
with them. Day 1, daylight. The chute hangs from a window, so its picture fits only where a front has one at the tub's middle.

| Picture | What it shows |
|---|---|
| `dumpster-today-and-new.webp`, `scaffolding-today-and-new.webp` | Today above and new below, on the three kinds of sidewalk, as large as on the screen |
| `dumpster-close.webp`, `scaffolding-close.webp` | The new pictures three times as large as on the screen |

`pictures/` has each at the game's size, its long shadow as a mask, and in `things.json` the ground point on both and the ground covered.

## Their ground

In pixels of the game, across the screen by down it. On a street running across the ground point is the middle of the sidewalk's lower
edge, on one running up the middle of the ground.

| | Upper sidewalk, 72 deep | Lower sidewalk, 56 of 72 in sight | Street running up, 80 wide |
|---|---|---|---|
| Dumpster | 154 by 68 | 154 by 54 | 80 by 106 |
| Scaffolding | 103 by 72 | 103 by 54 | 83 by 96 |

- The tub is 4.7 m by 2.4 m and 1.6 m high to its rail, a small construction dumpster, and the same in every placement.
- On the lower sidewalk the edge of the roof lies over the lower 16 pixels, so both stand toward the curb there and their feet show.
- Against a front the scaffolding's decks are at the floors: 64 pixels on the screen each. Elsewhere it has one lift of 3.2 m.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
a320a2a293bd5c65115185eeb01672963c6ae4d1.

```bash
here=docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card
SLIDE=-64 SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd
uv run python $here/sheets.py --shots DIR/shots --pictures DIR/pictures --out $here
```

`--card` renders on the graphics card, as these were; without it the processor does.
