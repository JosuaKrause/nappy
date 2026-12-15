# The modelled vehicles at real size, moving, on plan Q's streets

Pictures for the player's look at the vehicles at real size: every vehicle modelled in Blender that drives in the game,
1.9 times today's size, driving, stopping and letting its people out on the streets of plan Q, beside today's drawing
doing the same on today's street. The sizes are the ones decided in the queue entry real-size-streets: vehicles 1.9 times
today's, people their size, a sidewalk of 64 everywhere, a road of 64 on a street running across the screen and of 96 on
one running up it. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each clip shows a vehicle as it would look moving at real size, at the game's speed and at the size on screen,
with a passer-by and the parent pushing the stroller, the same people at the same size, for scale; the still
`all-at-real-size.png` has all seven side by side.
**Limits.** The clips are put together from pictures, as the game's code stands them, and not captured from a run: the
crowd, the traffic and the timing are this folder's, not a day's. The people are the game's pictures as they are today
(the crowd's walker, the policeman, the guardsman, the held passer-by), the modelled firefighters of
`burning-building-firefighters-2026-12-14`, which the game does not have, and the modelled parent and stroller of pull
request #2311; nobody's size changes. Daylight only.

## The clips

Each is an animated WebP at 30 pictures a second, two pixels on screen for each pixel of the game, and plays in a loop.
On the left is the game today: today's drawing on today's street, a road of 64 both ways. On the right is real size.

| Clip | What it shows, and what moves |
|---|---|
| `car-across.webp` | The crowd's car: four pass each other on a street running across, two each way, at 150 px a second; their spoked wheels turn and their bodies bob. |
| `car-crossroads.webp` | The crowd's car: one comes up the street running up, slows to the turning speed of 60 px a second, and turns left into the street running across, while another comes down past it. |
| `taxi-across.webp`, `taxi-up.webp` | The taxi among the crowd's cars, both ways; its wheels turn. The game has no taxi, so the left panel has the crowd's car in its place. |
| `police-car-across.webp`, `police-car-up.webp` | The police car with its light bar, on its patrol at 74 px a second, stops; the policeman is there whole by its side, raises his hand looking at the parent passing by, walks a step and back, and is gone; it drives on. Today's is the modelled police car the game draws now, at today's size. |
| `unmarked-van-across.webp`, `unmarked-van-up.webp` | The unmarked van drives up at 130 px a second and stops; its sliding door opens; its man is there whole from his first picture, looks at a passer-by coming along and turns with him, runs at him, takes him by the arm and walks him back to the door, where both are gone at once; the door shuts and the van drives on. |
| `riot-van-across.webp`, `riot-van-up.webp` | The riot van parked on a sidewalk; as the parent comes along the other one, its door opens, its two men are there, raise their hands looking at her, and go back in; the door shuts. |
| `army-truck-across.webp`, `army-truck-up.webp` | Day 13's column, three army trucks one behind the other at 120 px a second. |
| `fire-truck-arrives.webp` | Real size alone: the fire truck comes at 190 px a second to a burning building and stands at the curb; its four firefighters come out from behind it, the first to the hose's place, the second round the nose to lay the hose along the truck and up to the first, the third to the curb by the truck, the fourth with his ax; the hose fills and the water climbs to a window. The parent walks along the front as they come. The windows and the entrance burn. |
| `fire-truck-arrives-today.webp` | The same street and fire today, beside it in the pull request: today's fire engine comes and stands. The game has no firefighters. |
| `fire-truck-up.webp` | The fire truck called to a fire, up a street and down it, at 190 px a second. |
| `all-at-real-size.png` | The still: all seven standing in a lane, a passer-by beside each and the parent at the end; today's drawings above, real size below. |

## Where things stand

- **A driving vehicle** keeps to the middle of its lane, on the right, and stands there when it stops.
- **A parked one** stands along the street. The riot van stands at the curb, since on a sidewalk of 64 its footprint leaves
  less than 28 toward the house, the width the parent needs: on a street running across its footprint is its width times
  0.643, what the camera sees of ground that runs away from it, as the size study of pull request #2339 lays it (37.9
  deep, leaving 24), and on a street running up its width (58.9, leaving 3). Today's riot van stands in the middle of the
  sidewalk, as the game stands it. Both head the way the lane beside them goes, as the game heads a parked vehicle
  (`PlanBuilder.parked_heading()`): west on the north sidewalk of a street running across, north on the east sidewalk
  of one running up.
- **A vehicle is stood by the spot on the ground under its middle**, laid by the rows its render reports, as the size study
  lays it; today's by its own folder's `compose.py`, as the game draws it.
- **Where a man stands when he is out** is beside his door: 30 px from the middle of the real-size police car on a street
  running across and 36 on one running up (20 and 22 for today's), 24 and 34 for the real-size unmarked van (18 and 22).

## Choices the design does not make

- **Day 13's column keeps the game's spacing**: three trucks (`Tuning.COLUMN_TRUCKS`) with their middles 128 apart
  (`Tuning.COLUMN_SPACING`), at both sizes. That number is the game's and not a vehicle's size, so it is not grown; at real
  size it leaves 17 px between one truck's tail and the next one's nose, which is what the clip shows.
- **The crowd's car's and the police car's wheels** are the spoked ones of `busy-koala-wheels-with-spokes-2026-12-14`, in
  its muted design, three pictures of their turn; the taxi's are its own. The light bar does not flash: the police car's
  model has one picture of it lit.
- **The unmarked van's door slides** through four pictures on the street running across; on the street running up the
  door is on the far side of the picture and is open or shut.
- **The firefighters' scene is grown round the bigger truck** (`firetruck.py` says how, and writes `layout.json`): the men,
  who stay their size, keep their places on the sidewalk and their distance ahead of the nose and behind the tail; what is
  along the truck moves out with it. The water reaches the window five tiles west of the truck's middle. The hose on the
  ground is rendered again by the firefighters' own `firefighter.py` along the grown layout, and the way the second man
  walks as he lays it is worked out again from its line. Where his picture changes direction the end from his hand is up
  to 2.9 px from the laid hose for about two pixels of his walk; for today's truck the firefighters' folder holds it to
  1.6, which is the bound its `compose.py` stops at and which `firetruck.py` raises to 3.
- **The burning building** is eight tiles wide beside a house that does not burn, drawn with the game's pictures of the
  fire in its windows and its entrance, stood where the game's `BuildingFire` stands them; the smoke over the roof and the
  fire on it are left out.
- **The held passer-by** is drawn as the game draws one (`HeldPasserByLook`): the walker's place when he takes hold, eased
  to the place his heading names, 0.3 of a pixel for every pixel he walks.

## How the clips are written

A file here may hold 1 MB at most. Each clip is written without loss in a palette of the colors it uses most, 256 of them
or fewer, read back and compared picture by picture with what was put in; a color off the palette takes the nearest on
it. `car-across.webp` has 128 colors, `fire-truck-arrives.webp` 96 and `army-truck-across.webp` 64, the rest 256, and the
still 256. `clips.py` and `firetruck.py` print, for each clip, how far the palette moves a color at most. The column of
army trucks is 6 seconds long, where it ends as the last real-size truck goes out of view, and the fire truck's arrival
is two files, today's and real size, and shows 40 rows of the near sidewalk, since anything more is larger than a file
here may be.

## Making it again

Source revision: the game's art, the models' scripts and the compose scripts they are read from are the ones at
`7c3d66b6798e146a2a07635e54009c0c6f95f9b0`; the parent and the stroller are the ones at
`2e7ec12adc1c9bb1a60d3a363003bbcb598a1c7a`, on `refs/pull/2311/head`, the same pictures the game has at that commit. Blender 5.2.5 LTS, with no window and nothing
installed beside it.

From the repository root, with `$SCRATCH` a folder outside the repository:

```sh
docs/evidence/art-real-size-moving-vehicles-2026-12-15/make.sh "$SCRATCH" police-car
```

makes the clips named (any of `car taxi police-car unmarked-van riot-van army-truck fire-truck sheet`, all of them
without a name) into `$SCRATCH/clips`, everything they are made from first: today's drawings and the houses' tiles with
`tools/svg-preview.sh --scale 1`, the parent and the stroller from the commit above with `git archive`, each vehicle at
real size with `render.sh`, which runs `render.py` in Blender, and for the fire truck the firefighters, their hose and
their water by their own folder's `firefighter.py` and `water.py`, run through `here.py`. A second run makes only what
is not there yet. From an empty folder it made the fire truck's three clips byte for byte as they are here, rendering
all seven vehicles and the firefighters on the way, in 31 minutes; from the folder that left, it made the police car's
and the riot van's clips and the still byte for byte as well.

- `render.py`: each modelled vehicle grown 1.9 times by its own script, read and not changed, with its long shadow
  pressed; `render.sh` runs it for each vehicle.
- `clips.py`: the streets, the people, the routes, the clips and the still.
- `firetruck.py`: the fire truck's clips, and `layout.json`, the firefighters' scene grown round the truck at real size
  (`firetruck.py --layout` writes it again byte for byte).
- `here.py`: runs the firefighters' `firefighter.py` or `water.py`, read and not changed, so that it reads this folder's
  `layout.json`.
- `make.sh`: the one command.

Footprint: 23 files.
