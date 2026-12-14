# rosy-kestrel: the ice cream truck modelled in Blender, with a sales window

Evidence for the queue entry rosy-kestrel: the ice cream truck (the row `ice_cream_van`) that stands parked at the curb from
day 2. It is built after the photo of a real one, `docs/reference/ice-cream-truck-at-kerb-01.jpg`, on the size and in the
colors of today's drawing. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture of the truck in eight directions, on today's 46 by 26 of ground and in today's
colors, with an open sales window on either side, a counter one buys at and a modelled room behind it.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. The game
only ever draws it heading east. How it reads while walking past has not been tried.

## Today's colors and marks, written down first

| In today's five drawings | Color | In the new one |
|---|---|---|
| Body, and its darker parts | `#7fc0d4`, `#5a93a6` | the body and the hood; the darker one is the band along the bottom |
| Roof and the scoop on it | `#e8ddc8` | the same |
| The cone under the scoop | `#e8b64a` | the same, and more of it shows |
| The line along the sides, front and rear, and the tail lamps | `#c4503c` | the same |
| Windshield | `#2f3742` | the same, in two parts |
| Bumpers, tires and the hatch's frame | `#221f28` | the bumpers and the tires; the window's frame is steel |

A hatch on every side a heading shows, with nobody in it; the big cone on the roof; two doors at the rear; no bob, since it
is parked.

## Part by part

The player: "use the toy for additional perspectives if needed" (inbox #2314 in bouncy-beaver). It was not needed: the
one photo shows the front, a side and the roof, and today's drawing says what the rear is. So no part is the toy's.

| Part | From | Why |
|---|---|---|
| Tall straight box, short sloped hood, upright windshield in two parts | the real one | it is what makes it a truck one buys at, and no delivery van |
| Sales window high in the side, its steel frame and counter | the real one | one sees at once where one buys |
| Panels with painted treats beside it, the sundae and the cone on the side | the real one | shapes only, no words; two panels, since four were a checkerboard at the game's size |
| Open sliding door behind the windshield, with the cab behind it | the real one | the second opening, with a step, a seat and a steering wheel in it |
| Band along the bottom, round the hood | the real one | in today's darker blue, with today's red line over it |
| Round front lamps, small lamps along the roof's edge, hazard lamps | the real one | |
| White air unit and two hatches on the roof | the real one | the roof is half of what the game's camera sees |
| Two tires on each side at the rear | the real one | modelled, and hardly seen: the outer one hides it |
| The big cone on the roof | today's | the mark one knows it by from afar |
| The two doors at the rear, the tail lamps | today's | the photo does not show the rear |
| The other side | the real one, mirrored | today's has a hatch on every side a heading shows |
| The room: a freezer with lids, the soft-serve machine, shelves with cups, a hanging lamp | how such trucks are built | the photo shows no more of it than that it is there |
| Wheels with muted spokes | the crowd's cars | the player's yes to them (the entry busy-koala) |

## What is in the folder

Everything but `render.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `today-and-new-straight.png`, `today-and-new-aslant.png`: today's beside the new one in eight directions, ten times
  enlarged and at the size on screen.
- `street.png`: at the curb among the modelled cars, the two delivery vehicles and people, the new one and today's, by day
  and at dusk, at the size on screen. Dusk is the game's `LIGHT_DUSK` times act I's tint.
- `seller.png`: with nobody at the window, and with a seller.
- `colors.png`: in today's colors, and in the photo's white with a blue band.
- `outlines.png`: where the outline is today's, the new one's, or both.
- `render.png`: the model's render, finer than anything the game draws.
- `ice_cream_van.py`: the model and its pictures. `ice_cream_van.blend`: the scene; rendered from that file a picture
  lacks the line round the whole truck, which the script draws afterwards. `compose.py`: the sheets. `numbers.json`: what
  was measured.

Footprint: 12 files, 1.7 MB.

## Making it again

Source revision: today's drawings, the two delivery vehicles, the cars, the people, the tiles and the scripts these run are
the ones at `7ec245edac82d37b44fca1ffd0c072d99a518b64`; the two scripts are the ones beside this file, reachable
through `refs/pull/2318/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/rosy-kestrel-ice-cream-van-2026-12-14
BOXY=docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/ice_cream_van*.svg
run() { blender --background --factory-startup --python-exit-code 1 --python "$@"; }
run $HERE/ice_cream_van.py -- --out "$SCRATCH/renders" --blend "$SCRATCH/ice_cream_van.blend"
run $BOXY/plain_van.py -- --out "$SCRATCH/plain"
run $BOXY/boxy_truck.py -- --out "$SCRATCH/boxy"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --today "$SCRATCH/today" --plain "$SCRATCH/plain" \
    --boxy "$SCRATCH/boxy" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same sheets, the same numbers and the same pictures at the game's size, byte for
byte. Of the finer ones, one differed in one pixel by 5 of 255 (the seller heading south-west, which no sheet shows). The
`.blend` and the passes Blender leaves in `renders/*/passes/` carry a date and differ.

## Where it departs from today's outline

The ground stays 46 by 26. What stands over it is taller:

| Heading | Today, pixels wide and high | New |
|---|---|---|
| east, west | 46 by 39 | 46 by 46 |
| south-east, south-west | 49 by 45 | 50 by 53 |
| north-east, north-west | 49 by 45 | 50 by 49 |
| south | 30 by 41 | 30 by 53 |
| north | 30 by 41 | 30 by 47 |

- **The side shows the roof**, as the crowd's modelled cars do, since the camera looks down on it. So heading east, the one
  heading in play, it hides 7 pixels more of what is behind it than today's, the cone included in both.
- The body is closed between the wheels, where today's stands high on big wheels and shows the ground under it.
- The counter stands out on either side, and the mirrors at the front.
- It casts a long shadow of its own shape, where today's has two ovals.

## In numbers

| | Pictures | KiB in memory, before the atlas trims them |
|---|---|---|
| Today | 5 | 43 |
| New, eight directions | 8 | 88 |
| New, the west as the east mirrored | 5 | 52 |
| New, long shadows | 8 | 91 |
| New, only the east heading, which is the one in play | 1 and its shadow | 9 and 11 |

- **The wheels are in the one picture**, as in today's: it never drives.
- **A mirrored picture would do for the west**: at most 15 of about 1,800 pixels differ by more than a tenth of the full
  range, where the driver's seat is seen through the open door. The shadow falls one way and needs its eight.
- Heading east it is 46 pixels high with its cone, the boxy delivery truck 43 and the delivery van 35.

## Picks

- **Nobody at the window**, as today. Enlarged, a seller says more plainly that one buys there; at the size on screen
  the red shirt and the cap are one more colored spot between the painted treats.
- **Today's colors.** The white one is nearer to the real truck and reads as clean; but the light blue with the red line is
  the van the player knows, and it is further from the gray delivery vehicles.
- The light bar over the window is an awning rolled up in its case. The photo shows none let down, and one would hide
  the window.

## Where it is better than today's, and where it is worse

- Better: it is a truck with a window one buys at and a room behind it, where today's has a cream board in a black frame.
- Better: one sees the cone under the scoop, and the roof has things on it.
- Worse: today's hatch is larger and its black frame reads from further away. The new window is 9 pixels wide and 8 high
  from the side, since the roof takes the upper part of the picture.
- Worse: the scoop has the roof's color, so only the line round it parts the two where they overlap.
- The treats on the panels are 2 pixels wide: colored specks at the size on screen, and no more.

## Tried and left

- A first model after the toy, with an awning and a red nose: the toy has no sales window (inbox #2314 in bouncy-beaver).
- Four treats on the panels, and louvers on the air unit: a checkerboard at the game's size.
- A waffle pattern on the cone, which broke its outline and darkened it.
- The line tool's lines on every fold of the body, which ran into a brown mesh. The folds that count are thin bars.

## Not tried

- The truck in a run of the game, or a danger mark over it.
- The other wheels, lit lamps, or light in the room at dusk.
