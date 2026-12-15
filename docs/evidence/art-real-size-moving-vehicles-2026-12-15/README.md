# The modelled vehicles at real size, moving, on plan Q's streets

Pictures for the player's look at the vehicles at real size: every vehicle modelled in Blender that drives in the game,
1.9 times today's size, driving, stopping and letting its people out on the streets of plan Q, beside today's drawing
doing the same on today's street. Vehicles at 1.9 times today's size beside people at their size are the player's choice.
The streets are the ones the plan of the queue entry golden-pelican (real-size vehicles on footprint-sized streets)
draws for them: a sidewalk of 64 everywhere, a road of 64 on a street running across the screen and of 96 on one running
up it. Those widths are not settled, nor are the houses: the player has chosen to have the whole city drawn bigger round
people and vehicles, and the entry sandy-penguin (the city drawn and modelled at people's scale) decides what stands
around them. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each clip shows a vehicle as it would look moving at real size, at the game's speed and at the size on screen,
with a passer-by and the parent pushing the stroller, the same people at the same size, for scale; the still
`all-at-real-size-2.png` has all seven side by side.
**Limits.** The clips are put together from pictures, as the game's code stands them, and not captured from a run: the
crowd, the traffic and the timing are this folder's, not a day's. The people are the game's pictures as they are today
(the crowd's walker, the policeman, the guardsman, the held passer-by), the modelled firefighters of
`burning-building-firefighters-2026-12-14`, which the game does not have, and the modelled parent and stroller of pull
request #2311; nobody's size changes. What the men do who get out of a vehicle is in neither panel what the game does
today: that one is there whole from his first picture, looks at the one he is after and is gone at once is pull request
#2341, which is not merged. Daylight only.

## The clips

Each is an animated WebP at 30 pictures a second, two pixels on screen for each pixel of the game, and plays in a loop.
On the left is today: today's drawing on today's street, a road of 64 both ways. On the right is real size. A name that
ends in `-2` is a picture made again after it was first shown.

| Clip | What it shows, and what moves |
|---|---|
| `car-across-2.webp` | The crowd's car: four pass each other on a street running across, two each way, at 150 px a second; their spoked wheels turn and their bodies bob. |
| `car-crossroads-2.webp` | The crowd's car: one comes up the street running up, slows to the turning speed of 60 px a second, and turns left into the street running across, while another comes down past it. |
| `taxi-across-2.webp`, `taxi-up-2.webp` | The taxi among the crowd's cars, both ways; its wheels turn. Today's is the modelled taxi the game draws now, at today's size. |
| `police-car-across.webp`, `police-car-up.webp` | The police car with its light bar, on its patrol at 74 px a second, stops; the policeman is there whole by its side, raises his hand looking at the parent passing by, walks a step and back, and is gone; it drives on. Today's is the modelled police car the game draws now, at today's size. |
| `unmarked-van-across-2.webp`, `unmarked-van-up-2.webp` | The unmarked van drives up at 130 px a second and stops; its sliding door opens; its man is there whole from his first picture, looks at a passer-by coming along and turns with him, runs at him, takes him by the arm and walks him back to the door, where both are gone at once; the door shuts and the van drives on, and the clip ends as it has left the picture. |
| `riot-van-across-2.webp`, `riot-van-up-2.webp` | The riot van parked on a sidewalk; as the parent comes along the other one, its door opens, its two men are there, raise their hands looking at her as she passes, and go back in; the door shuts. |
| `army-truck-across.webp`, `army-truck-up.webp` | Day 13's column, three army trucks one behind the other at 120 px a second. The game's column drives only on the main road, which runs up the screen; on the street running across it is there to show the size. |
| `fire-truck-arrives-2.webp` | Real size alone: the fire truck comes at 190 px a second to a burning building and stands in its lane at the curb; its four firefighters come out from behind it, the first to the hose's place, the second round the nose to lay the hose along the truck and up to the first, the third to the sidewalk behind the truck, the fourth with his ax; the hose fills and the water climbs to a window. The parent walks along the front as they come. The windows and the entrance burn. |
| `fire-truck-arrives-today.webp` | The same street and fire today, beside it in the pull request: today's fire engine comes and stands. The game has no firefighters. |
| `fire-truck-up.webp` | The fire truck called to a fire, up a street and down it, at 190 px a second. |
| `all-at-real-size-2.png` | The still: all seven standing in a lane, a passer-by beside each and the parent at the end; today's drawings above, real size below. |

## Where things stand

- **A driving vehicle** keeps to the middle of its lane, on the right, and stands there when it stops.
- **The fire truck at the fire** stands where it drove, its middle 16 from the curb. The ground it stands on is 34.2 deep
  as the camera sees it, in a lane of 32: its tires reach 1.1 px over the curb line and as much onto the yellow line,
  which is 4 px wide, and none of them is past it.
- **A parked one** stands along the street, by the ground its tires stand on; mirrors and running boards do not count.
  It stands with its tires on the curb line where that leaves less than the 28 the parent needs toward the house, and in
  the middle of the sidewalk otherwise (the player's rule, and 5.1 and 5.3 of golden-pelican's plan). The riot van stands
  on 50.0: its body is 26 wide at today's size and each tire stands 0.15 out of it, times 1.9. On a street running
  across the camera sees 0.643 of that, 32.1 of the sidewalk's 64, which at the curb would leave 31.9, so it stands in
  the middle with 15.9 on each side, and its men beside it on the sidewalk, 8 from the curb. On a street running up it
  stands at the curb and leaves 14.0; its door there is on the road's side, and so are its men. Today's riot van stands
  in the middle of the sidewalk, as the game stands it. Both head the way the lane beside them goes, as the game heads a
  parked vehicle (`PlanBuilder.parked_heading()`): west on the north sidewalk of a street running across, north on the
  east sidewalk of one running up.
- **A vehicle is stood by the spot on the ground under its middle**, laid by the rows its render reports, as the size study
  lays it; today's by its own folder's `compose.py`, as the game draws it.
- **Where a man stands when he is out** is beside his door: 30 px from the middle of the real-size police car on a street
  running across and 36 on one running up (20 and 22 for today's), 24 and 34 for the real-size unmarked van (18 and 22).

## Choices the design does not make

- **Day 13's column keeps the game's spacing**: three trucks (`Tuning.COLUMN_TRUCKS`) with their middles 128 apart
  (`Tuning.COLUMN_SPACING`), at both sizes. That number is the game's and not a vehicle's size, so it is not grown. In the
  clip on the street running across it leaves 17 px between one real-size truck's tail and the next one's nose; on the
  street running up, the only kind the game's column drives on, the trucks' length is seen shortened and the road
  between them is far longer.
- **The crowd's car's and the police car's wheels** are the spoked ones of `busy-koala-wheels-with-spokes-2026-12-14`, in
  its muted design, three pictures of their turn; the taxi's are its own. The light bar does not flash: the police car's
  model has one picture of it lit.
- **The unmarked van's door slides** through four pictures on the street running across; on the street running up the
  door is on the far side of the picture and is open or shut.
- **The firefighters' scene is grown round the bigger truck** (`firetruck.py` says how, and writes `layout.json`): the men,
  who stay their size, keep their places on the sidewalk and their distance ahead of the nose and behind the tail; what is
  along the truck moves out with it. The man who waits by the truck stands 27 from the curb and not 11, since its roof
  hides the sidewalk behind it that far, which leaves 28 between his ground and the house. The water reaches the window
  five tiles west of the truck's middle. The hose on the ground is rendered again by the firefighters' own `firefighter.py` along the grown layout, and the way the second man
  walks as he lays it is worked out again from its line. Where his picture changes direction the end from his hand is up
  to 3.1 px from the laid hose for two or three pixels of his walk; for today's truck the firefighters' folder holds it
  to 1.6, which is the bound its `compose.py` stops at and which `firetruck.py` raises to 3.2.
- **The burning building** is eight tiles wide beside a house that does not burn, drawn with the game's pictures of the
  fire in its windows and its entrance, stood where the game's `BuildingFire` stands them; the smoke over the roof and the
  fire on it are left out.
- **The held passer-by** is drawn as the game draws one (`HeldPasserByLook`): the walker's place when he takes hold, eased
  to the place his heading names, 0.3 of a pixel for every pixel he walks.

## How the clips are written

A file here may hold 1 MB at most. Each clip is written without loss in a palette of the colors it uses most, 256 of them
or fewer, read back and compared picture by picture with what was put in; a color off the palette takes the nearest on
it. `car-across-2.webp` has 128 colors, `fire-truck-arrives-2.webp` 96 and `army-truck-across.webp` 64, the rest 256, and
the still 256. The most used colors of the unmarked van, the grooves of its roof among them, are on its clips' palette
as they are, and so are the flames' yellow, the yellow line in the truck's shadow and the edge of the water on that of
`fire-truck-arrives-2.webp`. `clips.py` and `firetruck.py` print, for each clip, how far the palette moves a color at
most. The column of army trucks is 6 seconds long, where it ends as the last real-size truck goes out of view, and the fire truck's arrival
is two files, today's and real size, and shows 40 rows of the near sidewalk, since anything more is larger than a file
here may be.

## Making it again

Source revision: the game's art, the models' scripts and the compose scripts they are read from are the ones at
`397ffea1086a4ba940e59ba336602a6b8b57b8c8`; the parent and the stroller are the ones at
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
is not there yet, so it wants an empty folder after `layout.json` has changed. Rendering all seven vehicles and the
firefighters from an empty folder takes about half an hour; from the renders of one, every clip and the still come out
byte for byte as they are here.

- `render.py`: each modelled vehicle grown 1.9 times by its own script, read and not changed, with its long shadow
  pressed; `render.sh` runs it for each vehicle.
- `clips.py`: the streets, the people, the routes, the clips and the still.
- `firetruck.py`: the fire truck's clips, and `layout.json`, the firefighters' scene grown round the truck at real size
  (`firetruck.py --layout` writes it again byte for byte).
- `here.py`: runs the firefighters' `firefighter.py` or `water.py`, read and not changed, so that it reads this folder's
  `layout.json`.
- `make.sh`: the one command.

Footprint: 23 files.
