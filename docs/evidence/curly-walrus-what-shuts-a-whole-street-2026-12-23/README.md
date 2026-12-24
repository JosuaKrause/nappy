# What shuts a whole street, modelled: the fallen tree

For the queue entry curly-walrus, step 4. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it", and of what shuts a way: "if it is clearly readable that a path is blocked then people won't try" (inbox #2736 in
amber-marten). Nothing in the game changes here.

**Claim.** Each thing fills its street from house wall to house wall, on the road and on both sidewalks, at 25 pixels a meter, and nowhere
shows a gap a stroller would fit through. On a street running across it goes on under the roof of the house below, to that house's wall.
**Limits.** The streets, the houses, her and the light are the running game's; the new pictures are laid into it by a probe and nothing
collides with them. Day 1, daylight, seed 4242. The drawn street trees are taken off the streets for the captures.

| Picture | What it shows |
|---|---|
| `fallen-tree-today-and-new-street-{across,up}.webp` | Today above and new below, as large as on the screen |
| `fallen-tree-close-street-{across,up}.webp` | The new picture three times as large as on the screen |

## The tree

An old linden, the street's own kind: the bark, the leaves and the way the crown is made are those of the modelled street trees
(`trees.py` of `sandy-penguin-the-streets-furniture-2026-12-19`). Its roots came out of their pit with the earth between them, the slabs
round the hole are heaved up as far as the house wall, and its crown lies on the other sidewalk against the house.

**It is larger than the standing ones.** Those are 4.7 m high, drawn low so that their crowns hide little; a street is 11.5 m from wall to
wall on one running up and 15 m on one running across, so a tree that shuts it is 9.5 m and 12.5 m long.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
0f9f57b60a24a16757847f29538cdef66582a95d.

```bash
here=docs/evidence/curly-walrus-what-shuts-a-whole-street-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card
SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_whole_street_shots.gd
uv run python $here/sheets.py --shots DIR/shots --pictures DIR/pictures --out $here
```

`--card` renders on the graphics card, as these were; without it the processor does. `pieces.py` is the file of that name of the dug-up
sidewalk (`sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23`), unchanged, so that both have one barricade.
