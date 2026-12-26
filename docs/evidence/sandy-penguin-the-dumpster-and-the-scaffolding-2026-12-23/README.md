# The dumpster, the scaffolding and the dug-up sidewalk, modelled and sized to shut a sidewalk

For the queue entry sandy-penguin. The player: the street blockers of the tutorial "don't read as blocking the sidewalk. we need to
properly model them and size them like we did with the van and construction" (inbox #2736). The first two are the halves of one closed
street, the rows `skip` and `scaffolding`; the third is the row `construction`, which is there "randomly with and without crew" (inbox
#2736). Nothing in the game changes here.

**Claim.** Each stands on real ground from the house wall to the curb, at 25 pixels a metre, and nowhere shows a gap.
**Limits.** The streets, her and the light are the running game's; the new pictures are laid into it by a probe and nothing collides
with them. Day 1, daylight. The chute hangs from a window, so its picture fits only where a front has one at the tub's middle.

**A thing on the lower sidewalk of a street running across is the upper sidewalk's, whole.** "use the full sidewalk and include the part
under the roof in the measurement" (inbox #2752). That sidewalk is 72 pixels deep like the upper one, the lower 16 of them under the
building's roof, which the game draws over the near part of what stands there. So there is one picture for both, and the ground under the
roof is shut like the rest.

**The scaffolding has no place on the lower sidewalk of a street running across**: "scaffolding only works on a vertical street or the
north side on a horizontal. the south version doesn't make sense" (inbox #2752). It leans on a front, and there no front is seen. So on
such a street the pair is the scaffolding above and the dumpster below. The dug-up sidewalk leans on nothing, and has all its places.

| Picture | What it shows |
|---|---|
| `dumpster-today-and-new.webp`, `scaffolding-today-and-new.webp`, `dug-up-sidewalk-today-and-new.webp` | Today above and new below, on each kind of sidewalk they have, as large as on the screen |
| `lower-sidewalk-before-and-now.webp` | The lower sidewalk: above, cut short to end at the roof's edge (3771ab7c2), and below, going on under the roof |
| `dumpster-close.webp`, `scaffolding-close.webp`, `dug-up-sidewalk-close.webp` | The new pictures three times as large as on the screen |
| `dug-up-sidewalk-without-and-with-crew.webp` | The same site with nobody there above and two at work below |
| `dug-up-sidewalk-crew-digging.webp` | The two at work, a picture every 50 ms, 10.8 seconds and round again |
| `digging-close-street-across.webp`, `digging-close-street-up.webp` | The digging alone, the same pictures three times as large |

`pictures/` has each at the game's size, its long shadow as a mask, and in `things.json` the ground point on both and the ground covered.
`crew/` has every picture of the two workers' rounds, twelve to a row, and their shadows; `crew.json` says how large a cell is, where the
site's ground point is on it, and which picture shows in each 50 ms.

## Their ground

In pixels of the game, across the screen by down it. On a street running across the ground point is the middle of the sidewalk's lower
edge, on one running up the middle of the ground.

| | Street running across, 72 deep, either sidewalk | Street running up, 80 wide |
|---|---|---|
| Dumpster | 154 by 72, of which its things touch 68 | 80 by 106 |
| Scaffolding | 103 by 72, the upper sidewalk alone | 83 by 96 |
| Dug-up sidewalk | 137 by 72 | 83 by 105 |

- The tub is 4.7 m by 2.4 m and 1.6 m high to its rail, a small construction dumpster, and the same in every placement.
- Against a front the scaffolding's decks are at the floors: 64 pixels on the screen each. On a street running up it has one lift of 3.2 m.
- The trench is 0.8 m deep. The striped barricades stand all round it; the cone's, the lamps' and the boards' colors are the repair crews'.

## The two who may work there

The site is one picture, shut either way, and the workers are pictures of their own, so the game can leave them out. They are the repair
crews' worker (the crowd's modelled pedestrian, in a hard hat and a vest). Their feet stay where they are planted. One leans on his
shovel, nods, looks round and wipes his face.

The other digs, after footage of a man digging a hole for a tree (Wikimedia Commons, "The gardener digs a hole to plant a tree sapling",
2020; looked at, not kept). "the shovel go fully in and then that part is what is lifted up and it should land on the pile" (inbox #2752):

- He stands over a bank of loose earth on the trench's bottom and drives the blade in, with his knees and his weight, until all of it is
  gone. He pries, and a clump as large as the blade comes up on it and leaves a dent.
- The clump is one body from there to the heap (`earth.py`). It leaves the blade as he throws, is in the air for 0.45 seconds on a street
  running across and 0.5 on one running up, falling as anything does, with four crumbs, and lies on the heap where it lands.
- Two throws, to two places. Then he rests on the shovel, and meanwhile the lumps slide down the heap and into it and loose earth fills
  the dents, over two and a half seconds, so that the round ends as it began.
- Both his hands are on the shaft in every picture. The bank belongs to his pictures and not to the site's.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
a320a2a293bd5c65115185eeb01672963c6ae4d1. The workers take about an hour and a half.

```bash
here=docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/crew_render.py -- --out DIR/pictures --card \
    --samples 12 --site dug_up_across dug_up_up
SLIDE=-64 CLIP=216 SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd
uv run python $here/sheets.py --shots DIR/shots --pictures DIR/pictures --out $here
```

`<row>-across-lower-before.png` in `DIR/shots`, for the sheet of the lower sidewalk, is the same capture made at 3771ab7c2. `cut.py` takes
apart the pictures an encoder joins, so that every picture of a clip lasts 50 ms.

`--card` renders on the graphics card, as these were; without it the processor does.
