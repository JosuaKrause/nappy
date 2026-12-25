# The works fence and the crane, modelled

For the queue entry curly-walrus, step 4. The player: "in the end nothing in the game should be flat -- everything should have a blender
model for it" (inbox #2736 in amber-marten). **The crane is in the game; the works fence is not**, and the queue's item for it holds
the design. The pictures laid into the game by `shots.gd` are followed by those of the crane as the game itself stands it.

**Claim.** Each thing stands on the streets as wide as the game has them, at 25 pixels a meter, and shuts what the game's own shuts.
**Limits.** The streets, the houses, she and the light are the running game's; the pictures laid into it by `shots.gd` collide with
nothing, so only those named `in-the-running-game` show the crane as the game stands it. Day 1, daylight, seed 4242. The drawn street trees, the crowd and the day's other events are taken off for the captures.

The car crash that this folder began with is drawn from the pull request that puts it into the game (#2797), and its models are there.

## The works fence

How can it be explained: the street's stones are being laid anew. Steel mesh panels on concrete feet run from wall to wall on both sides of the
works, with orange banners and the white plate STREET CLOSED in black letters, those of the sign ROAD CLOSED. Between them, from one wall to the other: new stones laid up to a stretched
line, more on two pallets, a plate compactor, a mallet and a level; the bed of sand drawn off along two pipes; the old bed laid bare, a heap of
sand with a shovel in it and a wheelbarrow. The new stones are the street's own, a little fresher.

- **It stands on a pedestrian street alone**, as today. The one that runs across lies along the southern shore, with houses above and the quay's
  rail below, so there it ends at the rail and goes under no roof. The rail and its lanterns are still drawn the old way, so that picture is
  cut off above them.
- **The plate** hangs on the fence at the lower end of a street running up; at the upper end it faces away, as ROAD CLOSED does there. On the one
  running across it stands behind the mesh on posts of its own, at the 24 degrees of ROAD CLOSED, whose angle the player called okay.
- **Seen from its end, on a street running across, the mesh is a line**; the works between the two rows are what shuts the way.
- **Room for a crew**: the bed of sand is left clear, 92 by 64 pixels on a street running up and 100 by 77 on one running across. No people are
  modelled here ("randomly with and without crew", inbox #2736 in amber-marten).

Its ground along the street is 93 pixels deep on a street running up and 144 on one running across; today's body is 48.

## The crane

How can it be explained: a truck crane lifts a new water tank up the front of the house above, onto its roof. It stands on its four feet in
the road. On the upper sidewalk lies what goes up after the tank: the iron stand it rests on in two halves, the beams of its floor, its pipes and
a ladder. On the lower one lies what came down, on under the roof: the old tank's gray staves, its rusty hoops and its lid; and beside it what the
crane brought: two slabs of counterweight, mats, a box of slings and a drum of oil. It stands behind the barriers and the sign of a shut street,
those of pull request #2762.

- **The truck** is after photographs of truck cranes at work in American streets, looked at and not kept: the driver's cab with doors, windows,
  mirrors, steps, rails, beacons and a striped bumper; a deck of ribbed plate with a spare tire, boxes, a tank for fuel and the exhaust; the feet
  with their jacks, striped ends and mats; the upper part with the cab of the one who leads it, the engine behind louvers, the winch and four slabs
  of counterweight; the arm in four flanged lengths with its ram, a small lattice arm folded along it, a head with sheaves, and the striped hook block.
- **On a street running across alone**, as today: on one running up, the arm would lie over the street's own length.
- **The arm is seen whole**: its head is 253 pixels above the middle of the street, in view from the barrier on the upper sidewalk. From the
  lower one the tank is out of view, and the truck and the foot of the arm are seen. It hides nobody, being inside the barriers and over the house.
- **It is no longer seen from the next street up**, as today's tower is (its top is 328 above the middle). That needs an arm that leaves her view
  in the street itself. Open to the player's word.

Its ground is 241 pixels along the street, wall to wall. It is a kind of closure, so the barriers shut the street.

### The tank swings

The player, of the pictures without it: "looks good. Have the water tower swing a bit or something like that" (inbox #2800 in brisk-alpaca).
Of a first loop, which swung 4 degrees to a side and had a slack line to the ground: "this can go in. but we could also make the movement even
more subtle and remove the rope to the ground. rope actually makes logical sense but here it is a bit of a distraction and has a bend in the
middle. the movement feels like strong wind right now" (inbox #2824). That loop is at 8dfd4f6082a85e58dc2881b83d212b87e01746a1. This one swings
half as far at the same pace, so half as fast, and has no line.

- **Its period is that of its rope**: from the head of the arm to the middle of the tank are 111 units of 4 cm, 4.44 m, so 2 pi sqrt(4.44 / 9.81)
  = 4.23 seconds. The loop is one swing, 84 pictures of 50 ms (4.2 seconds), and its last picture goes over into its first.
- **How far**: 2 degrees to either side along the house, 0.6 toward it and away, on axes turned by 10 degrees, so the tank goes round a slight
  oval; it turns 2 degrees about its rope with it. In the picture the tank goes 8 pixels from side to side.
- **What goes with it**: the four ropes, which turn as the block does, the hook block, the hook, the slings and the tank, which below the hook
  lean 1.12 times as far.
- **Its shadow moves on the street.** None falls on the house: the street's shadows fall to the lower left, away from the houses above.
- **The crane is one still picture, and what hangs is a loop of its own, laid under it**: of the crane only the arm is before the tank, and all
  that lies on the sidewalk is clear of it. The loop's shadow leaves out what the crane's own covers already, so none lies on another.
- **What it takes**: 66 by 122 pixels a picture and 98 by 81 for its shadow, 84 of each, 5.37 megabytes in full color. Painted with 255 colors
  by number (`colors.py`), as the burst water main is, 1.34; a color then moves by 1.5 of 255 on average, 99 of 100 by at most 9, none by more
  than 34. The loop's pictures are not in `pictures/`: `render.py` makes them.
- **From one picture to the next** the tank moves 0.4 pixels at most, across the seam as well.

| Picture | What it shows |
|---|---|
| `fence-with-the-plate-street-closed-street-{across,up}.webp`, `truck-crane-whose-tank-swings-lightly-street-across.webp` | Her before it, as large as on the screen |
| `fence-with-the-plate-street-closed-close-street-{across,up}.webp`, `truck-crane-whose-tank-swings-lightly-close-street-across.webp` | Three times as large |

| `truck-crane-whose-tank-swings-lightly-moving-across-upper.webp` | The tank swings, one round of 4.2 seconds, as large as on the screen. From the lower sidewalk the tank is out of view |

**In the running game** (`tests/probes/curly_walrus_the_crane_in_the_game.gd`, seed 4242, day 1, the crowd and the day's other events taken off):
she walks up against the barriers until she is stopped, 34 pixels from their middle at each end and on either sidewalk.

| Picture | What it shows |
|---|---|
| `truck-crane-in-the-running-game-right-upper.webp`, `truck-crane-in-the-running-game-left-lower.webp` | She is pressed against the barriers. Compare: no part of the barriers behind her lies over her or the stroller |
| `truck-crane-in-the-running-game-its-tank-swings.webp` | Ten seconds at the game's own pace: the tank swings behind the arm |

**Room in the city** (`tests/probes/curly_walrus_streets_for_the_crane.gd`, 30 cities, days 1 to 4): 1,515 streets take a crane
(`RoadClosure.takes_a_crane()`), and 19 cranes stand on those days, every one on a street with room; 12 of the 30
cities have one on a day of act I. The tower crane it takes the place of, which asked only for houses behind, could stand on 2,133
streets, 1,600 of them with no alley or archway between their barriers, no tree and no lamp or hydrant where this crane lies, and
made 20 cranes on those days.

`pictures/` has each at the game's size, its long shadow as a mask, and in `things.json` the middle of the street on both and the ground covered.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
8683f126490940af48b01af1f31530ee0de175c6; the
swinging tank on 320f85537719ce850dac2ce82118dedc3e77a64b, main with the closed road of pull request #2793.

```bash
here=docs/evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures --card --samples 16
cp $here/shots.gd tests/probes/shots.gd   # and away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/shots.gd   # with CLIP=1 for the swinging tank
uv run python $here/sheets.py --shots DIR/shots --out $here
uv run --script $here/colors.py --pictures DIR/pictures --out DIR/colors   # the loop by number
```

`pieces.py`, `street.py` and `works.py` are the files of those names of `curly-walrus-what-shuts-a-whole-street-2026-12-23` (pull request
#2762), unchanged.
