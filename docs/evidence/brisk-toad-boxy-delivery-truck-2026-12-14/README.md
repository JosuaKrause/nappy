# brisk-toad: the delivery van modelled a second way, as a tall boxy truck

Evidence for the vehicles of the events in the queue entry brisk-toad: the delivery van parked on the sidewalk from day
1, modelled as a tall box with a short sloping nose (B), beside the plain van modelled before it (A) and today's
drawing. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** B stands on the same ground as A, 45 pixels long and 28 wide over its tires and mirrors, in the same
blue-gray and by the same camera, light and line, and has a shape of its own, so that it is told from the unmarked van
that takes people even where the two are bare shapes. Its rear stands open on a room that is modelled and not painted.
And the ground a model covers below the mother's height can be read off any of the modelled vehicles by one script.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run.
Daylight only. Whether B is told apart was judged on these pictures by the builder and by nobody at play. No blocking
shape was changed or tried in the game.

## What is in the folder

Everything but `render.png` and the upper half of `blocks.png` is in the game's own pixels, at the size on screen or
enlarged in hard pixels.

- `in-play.png`: today's, A and B heading east on the sidewalk, the one view the game shows, with a passer-by.
- `rear.png`: B's open rear as it was first and as it is, in the three views that show it, large and at the size on
  screen, beside the player's two photos.
- `van-rear.png`: A from behind, with the black rear windows it had and with glass in them.
- `sides.png`: B's side, with nothing and with one parcel as its mark.
- `street.png`: each parked where the game parks it, among the same people and cars, at the size on screen.
- `told-apart.png`: the delivery van on the sidewalk and the unmarked van on the road, at the size on screen, and the
  two as bare shapes: A with today's unmarked van, A with its own body painted as the unmarked van, A with a parcel on
  its side and that one, B and that one.
- `graffiti-left.png`: three pieces of graffiti that were left, cut from a sheet of an earlier commit of this pull
  request (`57babea55`, `graffiti.png`).
- `sheet.png`: the eight directions of each, beside one of the crowd's cars.
- `blocks.png`: the ground each model covers, beside the shape the game has today.
- `render.png`: B's render, finer than anything the game draws.
- `boxy_truck.py`: B. `graffiti.py`: lays a drawing on its side as paint. `plain_van.py`: A with glass in its rear
  windows, and with a parcel if asked. `unmarked_van.py`: A's body painted as today's unmarked van, a stand-in for the
  comparison and no proposal. `footprint.py`: the ground a model covers. `compose.py`: the sheets. `numbers.json`: what
  was measured.
- `boxy_truck.blend`: the scene; rendered from that file a picture lacks the line round the whole truck.

Footprint: 19 files, 2.2 MB.

## Making it again

Source revision: today's drawings, the plain van, the mother, the police car, the crowd's cars and people, the shadows,
the tiles and the scripts these run are the ones at `fe91099957745924c2dd51c0deaad3a0abd9bb9f`; the six scripts are the
ones beside this file, reachable through `refs/pull/2269/head`. Blender 5.2.5 LTS, with no window. From the repository
root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
VAN=docs/evidence/brisk-toad-blender-delivery-van-2026-12-14
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/delivery_van*.svg art/events/unmarked_van*.svg
for side in clean parcel; do
    run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/$side" --side $side --blend "$SCRATCH/truck/$side.blend"
done
run $HERE/boxy_truck.py -- --out "$SCRATCH/truck/painted" --rear painted
run $VAN/delivery_van.py -- --out "$SCRATCH/van/black"
run $HERE/plain_van.py -- --out "$SCRATCH/van/glass"
run $HERE/plain_van.py -- --out "$SCRATCH/van/parcel" --parcel
run $HERE/unmarked_van.py -- --out "$SCRATCH/unmarked"
run $HERE/footprint.py -- --out "$SCRATCH" $HERE/boxy_truck.py $VAN/delivery_van.py \
    docs/evidence/brisk-toad-blender-police-car-2026-12-14/police_car.py docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py
uv run python $HERE/compose.py --truck "$SCRATCH/truck" --van "$SCRATCH/van" --unmarked "$SCRATCH/unmarked" \
    --footprints "$SCRATCH/footprints.json" \
    --photo docs/reference/delivery-truck-open-rear-0[12].jpg --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures and numbers byte for byte. `boxy_truck.blend` is the first run's
`truck/clean.blend`. The `.blend` files and the passes Blender leaves in `passes/` carry a date and differ.

## The truck

`boxy_truck.py` takes the plain van's length, width, axles, paint and lamps, and makes its body with the parts of
`van.py`, which renders it. Its wheels are also written apart from the body, for a truck that drives. `--side` says what
is on its sides, and `--rear` whether the rear is the room or the first, painted one.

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
- **The side of the box is plain**, with a light edge under the roof and a small lamp at either end of it.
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
van looks like a flat painting. model the inside properly" (inbox #2277). The box is cut open, and everything in it is
modelled:

- **A floor over the wheels, two walls with ribs, the ceiling, and the bulkhead** with the door to the cab and its
  window.
- **Shelves along both walls**, two high, on posts, with light front edges; parcels on them and under them at different
  depths, two more out in the aisle, two straps on one wall, and the door rolled up in two slats under the ceiling.
- **The light comes in at the opening**: what stands at the opening keeps about nine tenths of its color and what stands
  at the far end about a fifth, and each parcel has a light top, a face and darker sides.

Going north one looks over the floor to the parcel in the aisle between two filled shelves; in each diagonal one sees
one wall's shelves from the side and the ends of the other's. **What was toned down after the first picture**: white
labels and pale tape on the parcels, which turned to pale dots at the game's size; the light edges of the shelves; and
the depth, which is darker, since in the diagonals the floor, the shelves and the parcels ran together. The outside is
as it was, but for one column of pixels at the rear edge heading east and west, where the flats stood out a fifth of a
pixel.

## The graffiti

The sprayed truck is not here: the resistance's signs are drawn in two colors, and shown on this truck, on the branch
`art-resistance-graffiti`, and the truck turns sprayed as the resistance's tasks are done and not by the day (inbox
#2268 in fluffy-finch). `boxy_truck.py -- --out DIR --spray FILE.svg` lays a drawing on both sides as paint and renders
the eight directions. `graffiti.py` reads it: an SVG of stroked paths with the commands M, L, H, V and C, the later over
the earlier, so an outline is the same path first, in its color and broader. It is made as large as the room between the
rear and the cab's door allows, clear of the wheels and the window.

## The harmless one and the dangerous one

The unmarked van takes people, and it is to be built on A's body. `told-apart.png`, as the builder sees it:

- **Today's unmarked van beside A**: told by its paint, near black beside blue-gray, by the dark open door, by its one
  blacked-out window, and by being lower and square at both ends, since it is drawn
  and not modelled.
- **Once it has A's build** the shape and the height say nothing any more. The paint is left, and the open door, which
  is on its right side alone and so not seen while it heads west; its black windows are lost, since A's are dark from
  the side too. In daylight the paint is enough to tell them side by side; a van seen alone has nothing to be compared
  with.
- **The proposal is a parcel on A's side** (`plain_van.py --parcel`), behind the sliding door, with a dark edge: it says
  what the van is for, and the unmarked one has no sign of any kind. On the sidewalk it is seen at once at the size on
  screen.
- **B needs none**: it is higher, with a step at the nose.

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

- One parcel as the mark on a clean side (`sides.png`): it says delivery, and the real truck has nothing there. It went
  inside the rear. Light and without a dark edge it read as a lit window.
- The rear as flats on the outside of the box (`--rear painted`, the upper row of `rear.png`): the player's no.
- Graffiti: a pink cloud in a green edge, which read as a candy truck's own sign; three leaning strokes, which read as
  the word "lil"; a cloud with a scribble over it, which nobody would spray. Then three pieces, after the player asked
  to think about what people would tag (inbox #2273), in `graffiti-left.png` from left to right:
  - **The ring with the cross of the chalk marks**, in green: the mark of a task already, so it would say two things.
  - **The regime's emblem crossed out**: the cross covers the emblem it crosses out.
  - **A name in bubbles**: it reads as graffiti and says nothing about this city.
- The rear door shut, in slats: dark lines between them became a checkerboard in the diagonals.
- A small window between the door and the windshield, and the mirror behind it: from the east the three ran together.
- A more upright windshield: heading east it was two pixels wide and did not read as glass.

## Not tried

- A box higher or lower than this, or white as the real one; a roof of another color. A and B on the streets the
  proposal has them on: B before shops, A where people live.
- Dusk; blinking lamps; a driver; somebody unloading.
- The truck turned along a street from north to south. The truck in a run of the game.
- Any blocking shape in the game, and what it would do to the routes.
- In the finest render a few short stray lines stand behind the lamps and by the rear, a fault of Blender's line tool.