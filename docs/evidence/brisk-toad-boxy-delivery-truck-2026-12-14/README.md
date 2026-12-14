# brisk-toad: the delivery van modelled a second way, as a tall boxy truck

Evidence for the vehicles of the events in the queue entry brisk-toad: the delivery van parked on the sidewalk from day
1, modelled as a tall box with a short sloping nose (B), beside the plain van modelled before it (A) and today's
drawing. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** B stands on the same ground as A, 45 pixels long and 28 wide over its tires and mirrors, in the same
blue-gray and by the same camera, light and line, and has a shape of its own. Its rear stands open on a room that is
modelled and not painted. And the ground a model covers below the mother's height can be read off any of the modelled
vehicles by one script. **Limits.** The pictures are put together from the art as the game's code stands it, and not
captured from a run. Daylight only. No blocking shape was changed or tried in the game.

## What is in the folder

Everything but `render.png` and the upper half of `blocks.png` is in the game's own pixels, at the size on screen or
enlarged in hard pixels.

- `in-play.png`: today's, A and B heading east on the sidewalk, the one view the game shows, with a passer-by.
- `rear.png`: B's open rear in the three views that show it, in three steps of dark, large and at the size on screen,
  beside the player's two photos. The bottom one is the player's pick and the truck's.
- `rear-painted.png`: the rear that was left, painted flat on the box.
- `van-rear.png`: A from behind, with the black rear windows it had and with glass in them.
- `street.png`: each parked where the game parks it, among the same people and cars, at the size on screen.
- `left-off-the-side.png`: what was drawn on the side and left, cut from sheets of earlier commits of this pull request
  (`57babea55` and `50843d487`).
- `sheet.png`: the eight directions of each, beside one of the crowd's cars.
- `blocks.png`: the ground each model covers, beside the shape the game has today.
- `render.png`: B's render, finer than anything the game draws.
- `boxy_truck.py`: B. `plain_van.py`: A with glass in its rear windows. `footprint.py`: the ground a model covers.
  `compose.py`: the sheets. `numbers.json`: what was measured.
- `boxy_truck.blend`: the scene; rendered from that file a picture lacks the line round the whole truck.

Footprint: 16 files, 2.4 MB.

## Making it again

Source revision: the photos, today's drawings, the plain van, the mother, the police car, the crowd's cars and people,
the shadows, the tiles and the scripts these run are the ones at `7a138469c2ba248afd19bf6e7b47c6fbb7e2dc8e`; the four
scripts are the ones beside this file, reachable through `refs/pull/2269/head`. Blender 5.2.5 LTS, with no window. From
the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
VAN=docs/evidence/brisk-toad-blender-delivery-van-2026-12-14
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/delivery_van*.svg
run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/clean" --blend "$SCRATCH/truck/clean.blend"
run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/painted" --rear painted
for dark in first darker; do
    run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/$dark" --inside $dark
done
run $VAN/delivery_van.py -- --out "$SCRATCH/van/black"
run $HERE/plain_van.py -- --out "$SCRATCH/van/glass"
run $HERE/footprint.py -- --out "$SCRATCH" $HERE/boxy_truck.py $VAN/delivery_van.py \
    docs/evidence/brisk-toad-blender-police-car-2026-12-14/police_car.py docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py
uv run python $HERE/compose.py --truck "$SCRATCH/truck" --van "$SCRATCH/van" --footprints "$SCRATCH/footprints.json" \
    --photo docs/reference/delivery-truck-open-rear-0[12].jpg --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte. `boxy_truck.blend` is the first run's
`truck/clean.blend`. The `.blend` files and the passes Blender leaves in `passes/` carry a date and differ.

## The truck

`boxy_truck.py` takes the plain van's length, width, axles, paint and lamps, and makes its body with the parts of
`van.py`, which renders it. Its wheels are also written apart from the body, for a truck that drives. `--rear` says
whether the rear is the room or the first, painted one, and `--inside` how dark the room is.

**The references.** The player's two photos of a real delivery truck (`docs/reference/delivery-truck-open-rear-01.jpg`
and `-02.jpg`): the tall plain box, the small lamps along the top edge, and the open rear: a floor that is light at the
sill and dark inside, things standing along both walls with the middle free, straps on the wall, the door rolled up
under the ceiling. They show a workman's truck, with no shelves and no parcels; those are the model's own. The toy food
truck (`docs/reference/toy-food-truck-*.jpg`): the short nose narrower than the box, the flat windshield between them,
the vent on the roof. The ice cream truck at the curb (`ice-cream-truck-at-kerb-01.jpg`): the same build in a real one.
The two photos of real repair vans lend it nothing.

**What differs from A:**

- **It is two fifths higher**: the box is 34 pixels high where A is 24, and the vent on it ends at 36. Heading east its
  picture is 43 pixels high, A's 35 and today's 28, so it hides fifteen more rows of what stands behind it than today's
  does. The passer-by beside it is 37 high, so it stands six rows over their head.
- **The side of the box is plain**, as A's is, with a light edge under the roof and a small lamp at either end of it.
- **The rear stands open**, its door rolled up, a room behind it and five small red lamps along the top. Today's van has
  its back doors open too; A's are shut, with windows, which are the glass of the crowd's cars. **The game never shows
  the rear**: it draws the van heading east and no other way.
- **The roof has a lighter raised edge, three ribs across it and a vent** at the back. It is a third of the picture.
- **The windshield is a flat pane the width of the box**, dark, with two light streaks across it. Heading east it is
  four pixels wide, and the streak in it still shows.
- **The cab's sliding door is tall, with a window**, in front of the box and not in the middle of the side.
- **Its two sides are alike.** A mirrored picture is wrong in 37 to 93 of about 1,800 pixels: the streaks on the
  windshield, and what is stowed in the rear. So it could do with five pictures where A needs eight. The shadow needs
  eight either way.

## The open rear

The player on the first one, a dark field with two parcels laid flat on the outside of the box: "the open back of the
van looks like a flat painting. model the inside properly" (inbox #2277 in sandy-heron). The box is cut open, and
everything in it is modelled:

- **A floor over the wheels, two walls with ribs, the ceiling, and the bulkhead** with the door to the cab and its
  window.
- **Shelves along both walls**, two high, on posts, with light front edges; parcels on them and under them at different
  depths, two more out in the aisle, two straps on one wall, and the door rolled up in two slats under the ceiling.
- **The light comes in at the opening**: on the floor, what stands at the opening keeps four fifths of its color, what
  stands halfway in a fifth, and what stands at the far end a tenth; up to the ceiling nearly half of that is lost. Each
  parcel has a light top, a face and darker sides.

Going north one looks over the floor to the parcel in the aisle between two filled shelves; in each diagonal one sees
one wall's shelves from the side and the ends of the other's. **What was toned down after a picture showed it to be
noisy**: white labels and pale tape on the parcels, which turned to pale dots at the game's size; the light edges of the
shelves and their posts, which crossed the parcels every two or three pixels; and how far a parcel's top, face and sides
are apart. The outside is as it was, but for two columns of pixels at the rear edge heading east and three heading west,
where the flats stood out a fifth of a pixel.

**How dark it is.** The player on the room as it was first: "make the van interior a bit darker" (inbox #2288 in teal-magpie).
`rear.png` shows that one and two steps darker, `INSIDES` in `boxy_truck.py`. In both the light is lost sooner on the
way in and fades up to the ceiling, the grays of the floor, the walls and the shelves keep less than the parcels do, and
what lies side by side is closer in tone. Measured in the game's pixels where the first, painted rear had its dark
field:

| | middle brightness, of 255: N, NE, NW | darker than 60: N, NE, NW |
|---|---|---|
| the first | 94, 95, 96 | 14%, 6%, 2% |
| a bit darker | 70, 71, 71 | 32%, 21%, 24% |
| a step darker still, the truck's | 51, 54, 54 | 67%, 58%, 60% |

**The truck's is the darkest of the three**, the player's pick: "the bottom row delivery van is my pick the other ones are
too bright" (inbox #2298 in jolly-newt). At the size on screen the parcels along both walls still read as parcels, the shelves as dark
lines between them, and the far end and the room under the ceiling are nearly black in all three views.

## The sides

**Nothing is drawn on either body.** The player: "unmarked van and delivery truck should use different models. delivery
truck shouldn't rely on a drawn package on its side -- let's remove that package drawing" (inbox #2292 in teal-magpie). So the unmarked
van, which takes people, gets a model of its own instead of A's body (the entry brisk-toad), and neither delivery body
needs a sign to be told from it. In play their places tell them apart too: a delivery van stands on the sidewalk at the
curb and never moves, and the unmarked van comes driving on the road, with its warning first, and stops there.

**The sprayed truck is not here**: the resistance's signs are drawn in two colors, and shown on this truck, by the entry
pebbly-squirrel, and the truck turns sprayed as the resistance's tasks are done and not by the day (inbox #2268 in
fluffy-finch).

## The ground it blocks

The player's idea is to cut a model just above her height and press what is left onto the ground (inbox #2254 in
freckled-pelican).

- **Her height**: the mother's model stands 46 pixels high (`mother.py`, golden-magpie, standing with the stroller), so
  the cut is at 47.
- **Nothing is cut away from any of the four.** B is 36 high, A 24, the police car 21, the crowd's car 18: people are
  drawn larger beside cars than they are. The cut will matter for what reaches over her: an awning, a crane, a raised
  ladder.
- **The outline does not hang on the exact height.** Length and width stay the same for any cut above 14 pixels for B,
  12.5 for A and 3.5 for the two cars: the tires, the bumpers and the mirrors are the widest things, and all are low.

| | the model, long by wide | the game today | of the model's ground the game leaves open | ground the game blocks beside the model |
|---|---|---|---|---|
| B, the boxy truck | 45.2 by 28.4 | a circle, 44 across | 7% | 40% |
| A, the plain van | 45.2 by 28.4 | a circle, 44 across | 8% | 40% |
| the police car | 43.6 by 24.6 | a capsule, 42 by 24 | 14% | 2% |
| the crowd's car | 46.6 by 24.6 | a box, 52 by 28 | 0% | 36% |

The shares are of the model's own ground. The crowd's car blocks nobody: its box is the one that strikes her, and only
its front half does. The other three are solid and stop her. The police car's capsule is its body: she walks round it
whether it drives or stands, and it strikes her only in front, while it drives.

**A plain box stands for each outline well**: one as long and as wide leaves nothing open and blocks 7 to 13% more than
the model. A capsule as long and as wide leaves the corners open, 9 to 10%. The game has both shapes; only buildings are
boxes today.

**Taking the outline would change what a parked van does.** On a street from west to east today's circle leaves her 26
pixels of sidewalk, and she needs 28, so the van sends her to the other side: that is its whole job on day 1. The
outline would leave her 34, and she would walk past it. On a street from north to south, where the van lies across the
sidewalk, 25 are left and it blocks as today. So it would need to stand further from the curb, or be allowed to leave a
way past.

The circle and the outline are drawn round the spot the game stands the van on, which is the line under its near tires.
So in the picture both reach half their width below the tires, over bare ground, whichever shape is taken.

## Tried and left

- What was drawn on the side, in `left-off-the-side.png`. The first three are graffiti, after the player asked to think
  about what people would tag (inbox #2273 in sandy-heron). From left to right:
  - **The ring with the cross of the chalk marks**, in green: it comes near a hate symbol, a cross in a ring, and the
    player's word on that is "let's not use that then" (inbox #2273 in sandy-heron). It goes as the chalk mark of a task
    too (the entry olive-elk).
  - **The regime's emblem crossed out**: the cross covers the emblem it crosses out.
  - **A name in bubbles**: it reads as graffiti and says nothing about this city.
  - **A parcel on the truck**: the real truck has nothing there.
  - **A parcel on the plain van**, to tell it from an unmarked van on the same body: "let's remove that package drawing"
    (inbox #2292 in teal-magpie).
- The rear as flats on the outside of the box (`--rear painted`, `rear-painted.png`): the player's no.
- Graffiti before those three: a pink cloud in a green edge, which read as a candy truck's own sign; three leaning
  strokes, which read as the word "lil"; a cloud with a scribble over it, which nobody would spray.
- The rear door shut, in slats: dark lines between them became a checkerboard in the diagonals.
- A small window between the door and the windshield, and the mirror behind it: from the east the three ran together.
- A more upright windshield: heading east it was two pixels wide and did not read as glass.

## Not tried

- A box higher or lower than this, or white as the real one; a roof of another color. A and B on one street, each in the
  places the entry busy-marten gives it.
- Dusk; blinking lamps; a driver; somebody unloading.
- The truck turned along a street from north to south. The truck in a run of the game.
- Any blocking shape in the game, and what it would do to the routes.
- In the finest render a few short stray lines stand behind the lamps and by the rear, a fault of Blender's line tool.
