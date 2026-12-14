# teal-yak: the modelled fire truck, improved after photos of real ones

Evidence for the record teal-yak, the fire truck among the vehicles of the entry brisk-toad. The player, in the inbox note #2266, after handing over photos of
fire trucks at work: "use the real firetrucks to improve the model if you find something that is missing or different than how
you modeled it (in general it looked good already but there is always room to improve I guess)", and "those are nested ladders
btw you can extend them multiple times. there are up to three ladders with railings that slide inside each other". In the note
#2285: "firetruck A looks less noisy", of the ladder with six slanted bars a side. In the note #2294, of a basket at the ladder's
end: "if you want to add the basket the truck needs to be longer. otherwise let's not add that".
In the note #2303, of the improved truck while the ladder's tip stood upright and was closed: "the improved one is good except for
the basket. let's just use the previous ladder but keep the other updates", and then "we can still nest the ladder. just the end
should be diagonal and there shouldn't be a basket".
In the note #2277, of every model: "don't skimp on models we don't need to worry about complexity of the model since it's
rendered anyway", with "too much detail might make things noisy", "but that is something to fix after it became too noisy".
Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The long ladder's three sections end in a slope, nothing closes its tip and nothing stands up there, in all eight
directions. The truck has sixteen things the real ones have, modelled with depth, each of which can be left
out by itself. It stands on the same ground and is the same size in the picture heading east and west, the two ways in play.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
The player has said that the improved truck is good; the ladder's new end they have not seen.

**This folder holds the one model of the fire truck**, `fire_truck.py` and the scene it builds. The two folders before it,
`docs/evidence/brisk-toad-blender-fire-truck-2026-12-14/` and `docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14/`, hold
what was shown of the truck before. "Approved" in the pictures is the truck of the second, which has the player's yes.

## What is in the folder

Every picture but `slid-out.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `the-ladder.png`: the ladder as the model has it now, from the tail to the bar of lights, beside two others.
- `ladder-or-the-previous.png`: the question, the improved truck and, as the fallback, the same truck with the ladder it had before,
  heading west, east and in the four diagonals.
- `beside-the-photos.png`: west and east, approved and improved, under the two photos.
- `driving.webp`: heading east at its 190 pixels a second, at the size on screen: today's, the approved and the improved truck.
- `what-each-adds.png`: the truck with and without each of the sixteen.
- `left-out.png`: eight more that were tried and are not on it, the upright, closed tip and a cage among them.
- `flat-and-full.png` and `flat-and-full.webp`: the truck with its gear, panels and lockers as plain boxes, and as modelled, both
  without the seven things the plain one lacks.
- `sheet-straight.png` and `sheet-aslant.png`: the eight directions, today's drawing, the approved and the improved truck, ten
  times enlarged and at the size on screen. The game shows this truck heading east or west and no other way.
- `parked.png`: at the curb by the fire, improved and approved.
- `slid-out.png`: the model's own render with its three ladders slid out, for how it is built. The game never shows it.
- `fire_truck.py`: the model and its pictures. `fire_truck.blend`: the scene it builds. `render.sh`: every run of the model the
  pictures need. `compose.py`: the sheets and the clips. `numbers.json`: what was measured.

Footprint: 18 files, 3.8 MB.

## What the real trucks have, and what went in

The photos are `docs/reference/fire-trucks-from-above-01.jpg`, two ladder trucks, and `-02.jpg`, two pumpers. Each thing that is
"In" or "Tried" was modelled in full and judged on the picture at the size on screen: what runs together or turns to specks there
was toned down or left out. The last five rows, "Out", were decided without a try, for the reason each gives. The name in brackets is the one `--without` and `--also` of `fire_truck.py` take.

| The real trucks have | On the model | What the picture shows |
|---|---|---|
| A ladder with its turntable behind the cab and its tip at the tail (the ladder trucks) | In (`turned`) | The cab's roof is free, and the ladder ends inside the truck's length in a slope |
| An upright tip, closed by posts and bars | Tried, left out (`closed`) | It reads as a basket over the tail: "the improved one is good except for the basket" (the inbox note #2303) |
| A cage at the ladder's end, over the tail | Tried, left out (`basket`) | Two dark openings between light posts. It reaches past the truck's end, and the player keeps the truck's length over it: "if you want to add the basket the truck needs to be longer. otherwise let's not add that" (the inbox note #2294) |
| Up to three ladders that slide into each other | In (`nested`) | Slid together, the rails of the inner two show, as two more lines beside the near rail |
| White ladder rails over a darker bed | In (`white`) | The bars stand out against the dark between them |
| A ram that lifts the ladder, a round turntable, a stand with a seat for who steers it | In, with the ladder | The ram is a slanted silver line under the ladder, the plainest sign that it rises. The stand is a few gray pixels, seen heading west |
| Two axles at the rear (the ladder trucks) | In (`axles`) | The plainest sign of a heavy truck. They stand about where the one did |
| Amber, white and amber stripes along the side | In (`stripes`) | Three rows of pixels where there was one stripe of amber. The toy has them too |
| A raised middle of the cab's roof, with gray mats and a box with fans | In (`roof`) | The ladder ends behind the cab, so the roof is in view, and bare it is one white patch. The two fans are pale gray: dark, they ran together into a cross |
| Bright hubs, dished, with a ring of nuts | In (`hubs`) | A bright ring round a dark middle. The nuts are lost. No spokes yet: the wheel with muted spokes (the record busy-koala) comes with the truck's own step into the game |
| White floodlights and rolled hose on the box | In (`gear`) | Two pale lamps and a yellow roll |
| Hose folded in an open bed, with walls between the rows (the pumpers) | In (`hoses`), on the left, where the lamps and the roll are not | One hose in three rows with a bend from each to the next. One long pale line beside the black hose: calmer than lamps on both sides |
| A pump panel with gauges, levers and an intake | In, in the silver panel | Two gray dots over three dark ones over one: it reads as a panel with things on it |
| Lockers with handles, set into the side | In, on the left | Two darker doors with a pale dot each |
| Three windows on each side of the cab | In (`windows`) | The slim one in the middle takes away none of the look of the two |
| Seams, handles and grab rails on the cab's doors | In (`doors`) | Barely to be seen: one pale pixel of a handle, and a lighter edge at the cab's end |
| Legs that fold out, red with silver feet | In (`jacks`) | A lighter red edge beside the silver panel |
| Mirrors | In (`mirrors`) | A dark nub beside the windshield in the diagonals, next to nothing from the side |
| A hose and two lamps on the front bumper, a step at the tail | In (`bumpers`) | A yellow line and red corners, seen only from ahead and aslant |
| White lamps on the rear corners of the cab | In (`masts`) | One pale pixel on the far corner. The least of them, and not noisy |
| A silver shutter in the end, under an amber band with a dark line | In (`tail` for the band) | Seen only from behind. No slanted stripes are to be made out on the ends in these photos |
| Silver roller shutters high on the side | Tried, left out (`shutters`) | Clean and true to the photos, but heading west they take the side's red: 16 of 100 pixels are red for 20. The nearest to a change of mind |
| A red lamp on each front corner of the cab's roof | Tried, left out (`lamps`) | Two red specks that run together with the red bar, which stays. Most of the real trucks here have the corner lamps in place of a bar |
| Silver edges round the wheels' arches | Tried, left out (`fenders`) | Gray specks between the tires, less than a pixel each |
| About four times as long as wide | Out | The size on the ground is today's, 58 by 26, and the player walks round it |
| A gray deck on the box | Out | The red roof of the box is the largest red there is, and no picture was made of it in gray |
| Metal ladders on the side | Out | The wooden ladder is the toy's and has the player's yes |
| Letters, numbers, emblems, a flag | Out | The game's city has none |
| A darker red | Out | The red is today's |

## The ladder

- **Three sections, each with its own rungs, bed and railings**, each 0.8 pixels narrower on either side than the one it lies in and its
  top rail 0.6 pixels higher. So the far rails lie over one another, and the near ones side by side.
- **What is drawn when they are slid together**: all of the outer one, and of the inner two the top rail, the post at the heel and the
  rungs. Their slanted bars, as far apart as the outer one's, run together with those (`left-out.png`, `--also bars`). `--slide`
  slides each out of the next by a number, and then they have their bars.
- **Six bars a side, as the player chose.** The ladder is 36 pixels long where it was 45, since it ends behind the cab. So the bars stand
  5 pixels apart where they stood 6.4. Its length is set so that they fall on whole pixels two by two, and the gaps between them are
  open triangles.
- **The end is a slope**: over the last 5 pixels the top rail of each section comes down to its rail at the foot, as on the ladder before.
  Nothing joins the two sides there. All three sections end at one place. Stepped back by 1 to 3 pixels each, their slopes run together
  into a dark patch at the tip in the two diagonals that show the truck's front; over 8 pixels the slope closes to a loop there.
- **The previous ladder is the fallback** (`--without turned --without nested --without white`): one section from the tail to the bar of
  lights, gray, on its plain stand. It lies over the cab. So the cab's roof loses the white box in its middle, the raised part is
  0.3 pixels lower, and the fans stand beside the ladder on smaller boxes, behind shorter mats. The ram, the round turntable and
  the stand with the seat go, and the lamps and the yellow roll lie closer to the cab, clear of the ladder's stand.
- **A dark bed lies under the rungs.** Open, the red of the box shows through in specks (`--also open`).

## How the depth is modelled

- Windows, lockers, the pump panel, the grille, the open bed and the end are hollows cut into the body, with what stands in them.
  Lamps, hoses, rungs, rails and the ram are round.
- **The inner lines are those of the body uncut.** Blender's line tool draws stubs along every edge a cut leaves in a wall, and a line
  round each hollow is as wide as the post between two windows. So each cut body has a twin that only the line tool sees.
- **Plain boxes or modelled** (`flat-and-full.png`): modelled is the pick. It shows the ram, the panel and the open bed, and nothing on
  it runs together heading east or west. What did was toned down: the fans, which were dark and close, and the black top of the
  stand. The plain truck is an earlier state of the script, which has no third window, door seams,
  mirrors, legs, folded hoses, lamps on the cab's rear corners or things on the bumpers, so the modelled one is shown without them
  too. The raised part of the cab's roof and its fans, and the ram with the stand, are in the modelled one alone.

## What changes in the picture

- **East and west: 60 by 39 pixels, as before**, with the lowest row where it was, in all eight directions. Heading north and south the
  mirrors make it 2 pixels wider, in the diagonals 1. In the three directions that show its front it is 2 pixels less tall, since the
  ladder's end comes down.
- **Less of it is red**: heading east 16 of 100 pixels where it was 19, heading west 20 where it was 24. The second axle takes most of it.
- **The red bar of lights shows as it did**, pixel for pixel, but heading north, where the box on the cab's roof stands before 10 of its 80.
- **The wheels' picture holds only wheels.** It is compared with a truck that has nothing new but its wheels and what stands before
  them, the stripes, the legs, the grab rails, the windows and the mirrors: no pixel differs in any
  direction. One pixel heading east and one heading south-east carry amber, at 1 of 255 opacity.
- The long shadow is pressed from the model, so it has the ladder as it lies here.

## Making it again

Source revision: the scripts these run, today's drawings, the photos and the game's art are the ones at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`; the three scripts are the ones beside this file. They and the truck of plain boxes, which
`render.sh` reads without its basket and with this ladder's ends from commit `dd65cbe2a352452f5b0d93fde4bf37b32b950f61`, are reachable through `refs/pull/2302/head`.
Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-fire-truck-real-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/fire_engine*.svg art/events/flame.svg art/events/steam.svg \
    art/buildings/wall.svg art/buildings/wall_base.svg art/buildings/window_dark.svg art/buildings/window_lit.svg
$HERE/render.sh "$SCRATCH/runs"
uv run python $HERE/compose.py --renders "$SCRATCH/runs" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs of everything into empty folders wrote the same pictures, clips and numbers byte for byte. The `.blend` and the passes Blender leaves in `passes/` carry a date and differ. `compose.py` reads the clips back and
stops when a pixel differs from what was drawn.

## Not tried

- The ladder raised or slid out in a picture of the game's size: nothing in the game does it.
- The truck in a run of the game, at dusk, or with a caret over it.
