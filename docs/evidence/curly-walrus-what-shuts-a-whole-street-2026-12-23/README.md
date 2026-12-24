# What shuts a whole street, modelled

For the queue entry curly-walrus, step 4. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it", and of what shuts a way: "if it is clearly readable that a path is blocked then people won't try" (inbox #2736 in
amber-marten). Nothing in the game changes here.

**Claim.** The fallen tree, the barrier with its sign, the roadworks, the burst water main, the fallen house front and the fallen wall each
fill their street from house wall to house wall, on the road and on both sidewalks, at 25 pixels a meter, and nowhere show a gap a stroller
would fit through. On a street running across each goes on under the roof of the house below, to that house's wall.
**Limits.** The streets, the houses, her and the light are the running game's; the new pictures are laid into it by a probe and nothing
collides with them. Day 1, daylight, seed 4242. The drawn street trees and the cars are taken off the streets for the captures.

| Picture | What it shows |
|---|---|
| `<thing>-today-and-new-street-{across,up}.webp` | Today above and new below, as large as on the screen |
| `<thing>-close-street-{across,up}.webp` | The new picture three times as large as on the screen |
| `road-dug-up-after-the-photos-street-{across,up}.webp`, `...-close-street-{across,up}.webp` | The closed road new alone, and three times as large |
| `trench-before-and-after-the-photos-street-{across,up}.webp` | The trench as it was above, and after the photos below |
| `straight-barricades-and-the-sign-behind-street-{across,up}.webp` | The closed road with the trench as it was; made at 1e10f265474fe493e01ab2ead270ed4d311fd7b4 |
| `straight-barricades-and-the-sign-behind-close.webp` | The barricades and the sign, three times as large |
| `the-front-fell-outward-no-bricks-on-the-roof-street-{across,up}.webp`, `the-wall-fell-outward-...-street-{across,up}.webp` | The heap and the broken house, new alone, as large as on the screen |
| `the-front-fell-outward-...-close-street-{across,up}.webp`, `the-wall-fell-outward-...-close-street-{across,up}.webp` | The same captures at the broken roof, three times as large |
| `three-ways-to-set-up-the-barricades.webp` | Three rows the player chose from: a zigzag, straight, and like slats; made at 7c5e5ba37c7d2c89e5e4c76cc352bc61a62aa2c7 |
| `burst-water-main-moving-street-{across,up}.webp` | The water as it moves, 24 pictures of 50 ms and round again |
| `one-old-linden-in-two-blocks.webp`, `the-day-it-has-fallen.webp` | A street with one old linden on its upper sidewalk, before and after |
| `behind-and-before-the-old-linden.webp` | Her and people of the crowd behind the old linden and before it |

`pictures/` has each at the game's size, its long shadow as a mask, and in `things.json` the middle of the street on both and the ground
covered, in pixels. `<fall>_roof.png` lies over the roof of the house the fall came off.

## The ground each shuts

Today a fallen tree, a burst main and a fallen front are a body right across the street, 48 pixels along it, and a shut street has a barrier
24 deep at each end. In pixels along the street:

| | Street up | Street across | To ask of the game |
|---|---|---|---|
| Fallen tree | 125, the trunk 20 | 244, at a slant | The body has to follow the roots, the trunk and the crown |
| Barrier | 11, with the sign's feet 24 | 17, with the sign's feet 43 | 24 deep covers the barricades; the sign stands on the shut side |
| Roadworks | 125 | 182 | None: it lies between the barriers |
| Burst water main | 118, the broken road 78 | 164, the broken road 122 | More, or she wades; the barricades stand in the middle 48 |
| Fallen front, fallen wall | 41 to 82, with loose bricks 112 | 64 to 128, with loose bricks 175 | The heap without the loose bricks, wide at the house it came off |

## The tree

An old linden, the street's own kind: the bark, the leaves and the way the crown is made are those of the modelled street trees
(`trees.py` of `sandy-penguin-the-streets-furniture-2026-12-19`). Its roots came out of their pit with the earth between them, the slabs
round the hole are heaved up as far as the house wall, and its crown lies on the other sidewalk against the house.

**It is larger than the standing ones.** Those are 4.7 m high; a street is 11.5 m from wall to wall on one running up and 15 m on one
running across. So on a street running across it is one of the "occasional big trees on upper sidewalks" (inbox #2752), 11.7 m high,
and the same script builds it standing. The one on a street running up has no standing tree and is not proposed for the game for now.

Its pit is 42 by 36 pixels and its crown 118 wide, which has to keep off a door. Before a front it covers one column of windows and the near
edges of the columns beside it. How long it hides her, her body alone counted (14 by 40 pixels, at 92 pixels a second), by `old_tree.py`:
half of her or more for at most 0.18 s and nearly all of her for 0.03 s; the small linden up to 0.63 s and 0.36 s, its crown being lower.
The street in the captures has two small trees in the game; six more are set out 128 pixels apart, as the game's runs are.

## The rest

- **Barrier.** The dug-up sidewalk's barricades, on the road the higher ones of three boards that American crews close a road with, in one
  straight line from wall to wall on both kinds of street. On a street running across it is seen from its end: posts and lamps. The player
  chose that row from three: "A, straight but put the sign behind the barrier. sign angle is okay" (2026-12-24, on #2762).
- **The sign.** The white plate ROAD CLOSED behind the barricades, on the shut side, its foot 2.2 m up, so that it is read over them, mirrored
  at a street's right end. On a street running up it is the same, and at the upper end it faces away: whoever comes from above sees its back.
- **Roadworks.** The next section. In the captures of a street running up the site lies nearer the barrier than the middle of the street,
  where it would be out of view; on one running across the trench lies 54 pixels left of the middle, clear of the door there.
- **Burst water main.** The road pushed up round the hole, the water in gushes, three to a loop, and a sheet of it over the whole width.
- **Fallen front, fallen wall.** Pieces of brick wall with window heads, sills and sashes in them, lengths of cornice and beams on a bank of
  bricks. The fallen wall is lower and has no windows.

## The trench

Of the closed road the player said that it "can go in but look at the references on how things look like when you dig up the road a little
bit" (inbox #2763). `trench.py` follows `docs/reference/street-dig-pipes-and-cables-01.jpg` and `street-dig-fenced-01.jpg`; barricades,
sign and cones are as they were.

- **The cut.** Asphalt broken off, a thick pale concrete base standing out under it, sand and stones below; the curb's own stone cut
  through, the sidewalk's slabs on a thinner bed, and at either end the foot of the house's wall.
- **In it.** The thick rusty main with its flanges, which is dug up; beside it the new green one with black wraps, a bolted valve and a
  branch, which ends where it is laid to; white conduits out of the side with the cables hanging out of them; and orange, blue, yellow and
  black cables, slung by yellow ropes from the beams and sagging between.
- **Timber and steel.** Boards and posts against the side, beams laid across from ground to ground, a sheet of plywood over the conduits,
  a steel plate over one part.
- **The ground** is light sand with patches of gray gravel.
- **Beside it.** The sand out of the trench with its stones, a white bulk bag of gravel for the new pipe's bed, the lengths of that pipe
  still to be laid, and the road in large pieces, one turned over with its concrete up.

## The house it fell off

On a street running across it is the house below, whose front is never seen, on one running up the house on the right. The bank is highest
and widest there and thins out toward the house across, where nothing leans on the wall or the door and only loose bricks lie at its foot.

`house.py` builds what is left of that house: the roof's edge bitten away over the width of the heap, its felt torn and hanging in at the
rim, the boards and joists broken off round it, the stump of the wall, and the open top floor, with a bed and a bath behind a front and
bare behind a wall. The wall fell outward ("why would there be bricks on the roof?", inbox #2763), so no brick lies on the roof or farther
in than the front edge of the rooms; the rest is in the street. Heap and house are one scene, so the two pictures meet at the roof's edge
without a seam.

- **It fits any roof.** The picture has none of the roof's covering in it, so it needs no color of its own for each.
- **It stands clear of what is on a roof.** It is at most 46 pixels deep from the roof's edge: 16 that the roof reaches over the
  sidewalk, and 30 of the first tile, which the game keeps free. On a street running up the edge has no reach, so it goes up to 14 into
  the second tile.
- **From the upper sidewalk of a street running across the broken roof is just out of view**, as every roof on the lower side is.

What the game would need, read from `src/city/building.gd`: a child of the building drawn before its roof units, so over the roof and under
a water tank. The building has to be a house, not the power station or a front yard; its roof has to run 74 pixels to either side of the
fall's middle, and on a street running up the fall has to lie beside its roof and not beside its front; no unit may stand in the bite or right
before it; and on a street running across no door of the house opposite within 60 pixels. The probe asks all of it (`_house_for()`), before it
lays anything. The bricks are red, so on a street running up, where the house's front is seen, the probe takes a red house: two of
the six colors of brick. For the other four the heap would need the house's color.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
0f9f57b60a24a16757847f29538cdef66582a95d. The water takes most of an hour.

```bash
here=docs/evidence/curly-walrus-what-shuts-a-whole-street-2026-12-23
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 16
SLIDE=269 CLIP=24 SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_what_shuts_a_whole_street_shots.gd
uv run python $here/sheets.py --shots DIR/shots --pictures DIR/pictures --out $here
uv run python $here/old_tree.py --shots DIR/shots --pictures DIR/pictures --out $here --of 5 0
```

`--card` renders on the graphics card, as these were; without it the processor does. `pieces.py` is the file of that name of the dug-up
sidewalk (`sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23`), unchanged, so that both have one barricade.
