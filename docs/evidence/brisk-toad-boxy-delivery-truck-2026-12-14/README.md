# brisk-toad: the delivery van modelled a second way, as a tall boxy truck

Evidence for the vehicles of the events in the queue entry brisk-toad: the delivery van parked on the sidewalk from day 1,
modelled as a tall box with a short sloping nose (B), beside the plain van modelled before it (A) and today's drawing.
Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** B stands on the same ground as A, 45 pixels long and 28 wide over its tires and mirrors, in the same blue-gray
and by the same camera, light and line, and has a shape of its own, so that it is told from the unmarked van that takes
people even where the two are bare shapes. It comes clean and sprayed with graffiti. And the ground a model covers below the
mother's height can be read off any of the modelled vehicles by one script.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight
only. Whether B is told apart was judged on these pictures by the builder and by nobody at play. No blocking shape was
changed or tried in the game.

## What is in the folder

Everything but `render.png` and the upper half of `blocks.png` is in the game's own pixels, at the size on screen or
enlarged in hard pixels.

- `in-play.png`: today's, A and B, clean and sprayed, heading east on the sidewalk, the one view the game shows, with a
  passer-by.
- `graffiti.png`: the three pieces sprayed on it, large and, under each, on the street at the size on screen.
- `sides.png`: B's clean side, with nothing and with one parcel as its mark.
- `rear.png`: the three from behind, B with its rear open.
- `street.png`: each parked where the game parks it, among the same people and cars, at the size on screen.
- `told-apart.png`: the delivery van on the sidewalk and the unmarked van on the road, at the size on screen, and the two
  as bare shapes: today's pair, A with its own body painted as the unmarked van, B with that one, clean and sprayed, and B
  with today's.
- `sheet.png`: the eight directions of each, beside one of the crowd's cars.
- `blocks.png`: the ground each model covers, beside the shape the game has today.
- `render.png`: B's render, finer than anything the game draws.
- `boxy_truck.py`: B. `graffiti.py`: what is sprayed on it. `unmarked_van.py`: A's body painted as today's unmarked van, a
  stand-in for the comparison and no
  proposal. `footprint.py`: the ground a model covers. `compose.py`: the sheets. `numbers.json`: what was measured.
- `boxy_truck.blend`: the scene; rendered from that file a picture lacks the line round the whole truck.

Footprint: 17 files, 1.6 MB.

## Making it again

Source revision: today's drawings, the plain van, the mother, the police car, the crowd's cars and people, the shadows, the
tiles and the scripts these run are the ones at `fe91099957745924c2dd51c0deaad3a0abd9bb9f`; the five scripts are the ones
beside this file, reachable through `refs/pull/2269/head`. Blender 5.2.5 LTS, with no window. From the repository
root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
VAN=docs/evidence/brisk-toad-blender-delivery-van-2026-12-14
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/delivery_van*.svg art/events/unmarked_van*.svg
for side in clean sign crossed bubbles parcel; do
    run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/$side" --side $side --blend "$SCRATCH/truck/$side.blend"
done
run $VAN/delivery_van.py -- --out "$SCRATCH/van"
run $HERE/unmarked_van.py -- --out "$SCRATCH/unmarked"
run $HERE/footprint.py -- --out "$SCRATCH" $HERE/boxy_truck.py $VAN/delivery_van.py \
    docs/evidence/brisk-toad-blender-police-car-2026-12-14/police_car.py docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py
uv run python $HERE/compose.py --truck "$SCRATCH/truck" --van "$SCRATCH/van" --unmarked "$SCRATCH/unmarked" \
    --footprints "$SCRATCH/footprints.json" \
    --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte. `boxy_truck.blend` is the first run's
`truck/clean.blend`. The `.blend` files and the passes Blender leaves in
`passes/` carry a date and differ.

## The truck

`boxy_truck.py` takes the plain van's length, width, axles, paint and lamps, and makes its body with the parts of `van.py`,
which renders it. Its wheels are also written apart from the body, for a truck that drives. `--side` says what is on its sides.

**The references.** The player's two photos of a real delivery truck (`docs/reference/delivery-truck-open-rear-01.jpg` and
`-02.jpg`): the tall plain box, the open rear with the dark inside, the small lamps along the top
edge, the graffiti. The toy food truck (`docs/reference/toy-food-truck-*.jpg`): the short nose narrower than the box, the flat
windshield between them, the vent on the roof. The ice cream truck at the curb (`ice-cream-truck-at-kerb-01.jpg`): the same
build in a real one. The two photos of real repair vans lend it nothing.

**What differs from A:**

- **It is two fifths higher**: the box is 34 pixels high where A is 24, and the vent on it ends at 36. Heading east its picture
  is 43 pixels high, A's 35 and today's 28, so it hides fifteen more rows of what stands behind it than today's does. The
  passer-by beside it is 37 high, so it stands six rows over their head.
- **The side of the box is plain**, with a light edge under the roof and a small lamp at either end of it.
- **The rear stands open**, its door rolled up, two parcels in the dark inside and five small red lamps along the top. Today's
  van has its back doors open too; A's are shut, with windows. **The game never shows the rear**: it draws the van heading
  east and no other way.
- **The roof has a lighter raised edge, three ribs across it and a vent** at the back. It is a third of the picture.
- **The windshield is a flat pane the width of the box**, dark, with two light streaks across it. Heading east it is four
  pixels wide, and the streak in it still shows.
- **The cab's sliding door is tall, with a window**, in front of the box and not in the middle of the side.
- **Its two sides are alike**, the graffiti a mirrored picture of itself. A mirrored picture is wrong in 42 to 93 of about
  1,800 pixels: the streaks on the
  windshield, and the two parcels in the rear. So it could do with five pictures where A needs eight. The shadow
  is the same clean or sprayed and needs eight either way.

## Clean and sprayed

The player asks for a clean version and one with graffiti that shows up later (inbox #2258 in fluffy-finch). Of strokes that
stood for graffiti they say that it "doesn't necessarily read as graffiti", and to think about what people would tag
(inbox #2273). So `graffiti.png` shows three things somebody in this city would spray, each over the side's panel lines and
bigger than the door, and **which of them it is, is the open question**:

1. **The resistance's sign**, the ring with the diagonal cross of its chalk marks (`art/props/chalk_mark.svg`), large, in one
   quick green line: the ring not quite closed, a haze of paint beside it, drips. It is in paint and not in the chalk's white,
   since a chalk mark is something she walks to and touches and this is not, and it has no arrow.
2. **The regime's emblem crossed out**: the sign of the dark poster (`art/events/posters/poster_uniform.svg`) in its cream,
   under
   a big pink cross.
3. **A name in bubbles**, as one looks from afar: three fat pink shapes with a dark outline and a shine, and a scribbled green
   tag beside them. The shapes are lumps and spell nothing.

**The builder's pick is 1**: graffiti grows with the resistance's tasks, and the sign then says who was there. It is also the
clearest at the size on screen. 2 is the one that needs a second look, since the cross covers the emblem it crosses out.
`in-play.png`, `street.png`, `sheet.png` and `told-apart.png` show the sprayed truck with 1.

**No color of a warning is used**: amber and red say something to the player over a person or a thing, and the resistance's
guide
is a red arrow. So the paint is green and pink, and the cream is the poster's own.

**The sign is made to be swapped.** The player thinks of a logo for the resistance. `SIGN` in `graffiti.py` holds the sign's
strokes in a square from -1 to 1; other strokes there are another sign, and the place, the color, the haze and the drips are
added to whatever it holds.

**The cross stays diagonal and inside the ring**, since a ring with an upright cross is a hate symbol. Seen from the side both
arms stand at about 45 degrees. On the four slanted views the truck's side is skewed, and the arms with it, to 34 and 64
degrees
from level, so they read as a leaning cross there. The game does not show these views; if it ever does, a sign without a cross
is the safer one.

**The truck turns sprayed as the resistance's tasks are done, not by the day**, the player's decision (inbox #2268 in
fluffy-finch): clean at the start, and clean all through for a player who never helps. How many tasks turn a truck, and whether
each turns on its own or all at once, is settled by the work that puts it into the game (the entry quiet-bunny).

## The harmless one and the dangerous one

`told-apart.png`, as the builder sees it: today the two are alike in shape and told apart by their color, the dark open door
and the missing windshield. With A on the unmarked van's own body, the shapes are the same and the color does all the work.
With B they differ in height, and in the step of the nose, and the color comes on top; the graffiti sets it further apart.

## The ground it blocks

The player's idea is to cut a model just above her height and press what is left onto the ground (inbox #2254 in
freckled-pelican).

- **Her height**: the mother's model stands 46 pixels high (`mother.py`, golden-magpie, standing with the stroller), so the
  cut is at 47.
- **Nothing is cut away from any of the four.** B is 36 high, A 24, the police car 21, the crowd's car 18: people are drawn
  larger beside cars than they are. The cut will matter for what reaches over her: an awning, a crane, a raised ladder.
- **The outline does not hang on the exact height.** Length and width stay the same for any cut above 14 pixels for B, 12.5 for
  A and 3.5 for the two cars: the tires, the bumpers and the mirrors are the widest things, and all are low.

| | the model, long by wide | the game today | of the model's ground the game leaves open | ground the game blocks beside the model |
|---|---|---|---|---|
| B, the boxy truck | 45.2 by 28.4 | a circle, 44 across | 7% | 40% |
| A, the plain van | 45.2 by 28.4 | a circle, 44 across | 8% | 40% |
| the police car | 43.6 by 24.6 | a capsule, 42 by 24 | 14% | 2% |
| the crowd's car | 46.6 by 24.6 | a box, 52 by 28 | 0% | 36% |

The shares are of the model's own ground. The crowd's car blocks nobody: its box is the one that strikes her, and only its
front half does. The other three are solid and stop her. The police car's capsule is its body: she walks round it
whether it drives or stands, and it strikes her only in front, while it drives.

**A plain box stands for each outline well**: one as long and as wide leaves nothing open and blocks 7 to 13% more than the
model. A capsule as long and as wide leaves the corners open, 9 to 10%. The game has both shapes; only buildings are boxes
today.

**Taking the outline would change what a parked van does.** On a street from west to east today's circle leaves her 26 pixels
of sidewalk, and she needs 28, so the van sends her to the other side: that is its whole job on day 1. The outline
would leave her 34, and she would walk past it. On a street from north to south, where the van lies across the sidewalk, 25 are
left and it blocks as today. So it would need to stand further from the curb, or be allowed to leave a way past.

The circle and the outline are drawn round the spot the game stands the van on, which is the line under its near tires. So
in the picture both reach half their width below the tires, over bare ground, whichever shape is taken.

## Tried and left

- One parcel as the mark on a clean side (`sides.png`): it says delivery, and the real truck has nothing there. It went inside
  the rear. Light and without a dark edge it read as a lit window.
- A first spraying, a pink cloud in a green edge and a round blot on a stem: it read as the truck's own sign, for candy.
- A second, three leaning strokes of unequal height with an arc over the short one: heading east it read as the word "lil". A
  third, a cloud with a scribble over it: no letter, and nothing anybody would spray.
- For the name in bubbles: four shapes of one height, which read as sausages at the size on screen; shapes with holes and
  straight
  stems, which read as letters.
- The rear door shut, in slats: dark lines between them became a checkerboard in the diagonals.
- A small window between the door and the windshield, and the mirror behind it: from the east the three ran together.
- A more upright windshield: heading east it was two pixels wide and did not read as glass.

## Not tried

- The three pieces on one street, so that two trucks differ; another sign of the resistance; a box higher or lower than this,
  or white as the real one; a roof of another color.
- Dusk; blinking lamps; a driver; somebody unloading.
- The truck turned along a street from north to south. The truck in a run of the game.
- Any blocking shape in the game, and what it would do to the routes.
- In the finest render a few short stray lines stand behind the lamps and by the rear, a fault of Blender's line tool.
