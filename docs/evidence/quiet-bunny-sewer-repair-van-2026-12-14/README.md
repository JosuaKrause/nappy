# quiet-bunny: the sewer crew's repair van and its work site modelled in Blender, beside today's

Evidence for the item "The sewer repair van modelled with the work site around its manhole" of the queue entry quiet-bunny:
the gray-green one of the three utility crews (the row `repair_van`) that stand at the curb from day 2 with a worker in an
open manhole. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model of the van and its site gives both pictures the game draws of this crew, in today's colors, on the
ground the row has across (48 pixels), with every part today's has and a room behind the open rear doors. The site is a
script of its own that another crew's van can stand beside.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. The dusk is
the game's dusk light multiplied over the finished scene. The cable and the power crew are today's drawings.

## What is in the folder

- `today-and-new.png`: today's and the new one side on and end on, ten times enlarged and at the size on screen.
- `street.png`: at the size on screen on streets in both directions, by day and at dusk, among the modelled cars, the
  modelled delivery van and walkers, and the same streets with today's.
- `three-crews.png`: the new sewer crew beside today's cable crew and power crew.
- `render.png`: the model's render in eight directions, finer than anything the game draws. The game shows two of them.
- `site-alone.png`: the site with no van.
- `work_site.py`: the site. `sewer_van.py`: the van, the two put together, and the rendering. `compose.py`: the sheets.
  `numbers.json`: what was measured.
- `sewer_van.blend`: the scene.

Footprint: 11 files, 2.3 MB.

## Making it again

Source revision: today's drawings, the crowd's cars and people, the delivery van, the shadows, the tiles and the scripts
these run are the ones at `7ec245edac82d37b44fca1ffd0c072d99a518b64`; the three scripts are the ones beside this file,
reachable through `refs/pull/PRNUMBER/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a
fresh folder:

```sh
HERE=docs/evidence/quiet-bunny-sewer-repair-van-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/repair_*.svg
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/brisk-toad-blender-delivery-van-2026-12-14/delivery_van.py -- --out "$SCRATCH/delivery"
blender --background --factory-startup --python-exit-code 1 --python $HERE/sewer_van.py -- \
    --out "$SCRATCH/renders" --blend "$SCRATCH/sewer_van.blend"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" \
    --delivery "$SCRATCH/delivery" --out "$SCRATCH/pictures"
```

Two runs of the last two commands into empty folders wrote the same pictures and numbers byte for byte. The `.blend` and the
passes Blender leaves in the folders `passes/` carry a date and differ. The `.blend` here is packed
again with `zstd -19` for its size, and Blender opens it as it is. Blender prints that the line tool's strokes are
empty; no line of it is used.

## The model

**The reference photo** is `docs/reference/repair-van-at-manhole-01.jpg`. From it are the cab with a higher box behind it, the
vent on the roof, the barrier of posts with one striped bar between them, the round rail in plain steel over the hole, the
cover lying flat, the coil and the cone. From today's drawing (`repair_van_sewer.svg`, `repair_van_sewer_end.svg`) are every
color, the cream stripe, the reel and its hose, the two cones in front and the worker in a yellow hat and an orange vest.

**What was added because a sewer crew has it**: a bay in the left side that the big reel sits in; the suction hose from it
into the hole; a room behind the rear doors with a boarded floor and lined walls, a second reel with a thin hose over the sill
into the same hole, a shelf with a pump and a bucket, a red toolbox and pipes; an amber beacon; and two sewer pipes on the roof.

**The site** is a hole of 15 pixels across in an iron ring, with a brick shaft that gets darker downward and rungs in its wall.
Seen from 40 degrees the ground hides most of the shaft, as it would. The barrier stands on three sides and is open to the van. The
worker is the crowd's pedestrian (`walker.py`, speckled-magpie) down to the waist in the hole, with arms that reach into it.

`work_site.build()` takes the place, the way the worker faces and the color of the coil, so that the cable crew's van can
have the same site with a coil of its own.

The camera, the light, the steps of color and the long shadow are the delivery van's (`van.py`, brisk-toad) and those of the scripts
it runs. Nothing of them is copied. The line is a dark skin round each thing, and not Blender's line tool.

## What differs from today's

- **Where the site stands.** Today's two pictures are two layouts: side on the site is at the van's rear, end on it is in the
  middle in front of the rear. The new one stands at the rear end of the van's left side in both, so that end on it is beside the open
  rear, and the hose, the van and the hole agree from both sides.
- **The outline side on** is 48 wide as today's and 48 high where today's is 30: the roof is seen, and the site stands in
  front of the van and not on one line with it. **End on** it is 44 wide where today's is 33, and 45 high where today's is 47.
- **The worker is as big as the people walking by**, about twice today's.
- **The barrier** has one bar a side where today's has two, and posts on rubber feet. Round the hole is the steel rail, which today's lacks.
- **The cover lies on the ground**; today's leans. A coil of hose lies beside it.
- **The reel sits in the van's side** with its hose; today's hangs on the outside, and end on it hangs on the closed rear.
- **The wheels** are the modelled police car's kind, with a dished disc and five holes. The rear wheel is behind the site.
- **A long shadow of its own shape.** The row casts none today (`LookSpec.casting_no_shadow()`), since its contact shadows are
  in its pictures; these pictures have none in them.

The badge silhouette of the row (`repair_site.svg`) is not redrawn: the row raises no badge, and the silhouette's cone and barrier
are still the site's. Nothing on the picture is a danger mark: there is no ring, no caret and no exclamation mark, and the colors that warn are
the barrier's and the cones', as today.

## In numbers

- **On the ground**: side on it reaches 22.8 pixels to the left of its spot and 23.5 to the right, end on 21.1 and 20.5. The row's circle
  has a radius of 24. Up the picture it reaches 26.7 and 29.8, so the van's far side is about 3 and 6 pixels beyond the circle's top, and its
  far corner, 34.9 and 35.8 from the spot, is 11 and 12 beyond.
- **Pictures**: 2 of the crew and 2 long shadows, where today has 2. Before the atlas trims them that is 18 KiB and 17 KiB in
  memory, where today's are 14 KiB. The game's packer was not run.
- **Canvases**: 48 by 50 side on (today 48 by 40) and 46 by 47 end on (today 34 by 50).

## Where it is better than today's, and where it is worse

- Better: the hole, the barrier and the worker read as a site one could walk round, and the worker belongs with the people on the sidewalk.
- Better: the hose says what the crew does. End on one looks into the van.
- Worse: side on the worker and the barrier cover the rear third of the van, and the van is the second thing seen. Today's van is the first.
- Worse: it is busier than today's. At the size on screen the two cones, the coil and the cover in front of the van run close together.
- Worse until the others are modelled: beside today's cable and power crews it looks like another kind of event. The barrier, the cones and the yellow hat
  are what the three share.

## Tried and left

- The van a tenth higher: it looked stubby, and stood over the modelled delivery van.
- The crowd's dark glasses on the worker: under the brim of the hat one lens showed and read as an eyepatch. He has two eyes.
- The worker's hands on the edge of the hole: the arms covered the hole and came out through the barrier.
- Both rear doors standing straight out: side on the far one was a loose panel over the roof. It is folded back against the side.
- Four thin pipes or rods on the roof, which ran together into a plank. Two thick ones read.
- A round rail with three rings and six uprights: a lattice before the worker's face.
- A reel with pale spokes: a checkerboard at the game's size.
- Lines by Blender's line tool: broken, and scribbled where things stand close together.

## Not tried

- The crew in a run of the game.
- The cable and the power crew's vans at this site.
- The photo's orange and white bars: today's yellow and red were kept.
- The site in the middle behind the van end on, as today: the van's room would be hidden by the worker.
