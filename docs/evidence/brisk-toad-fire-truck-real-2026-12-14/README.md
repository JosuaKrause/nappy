# brisk-toad: the modelled fire truck, improved after photos of real ones

Evidence for the fire truck in the queue entry brisk-toad. The player, in the inbox note #2266, after handing over photos of
fire trucks at work: "use the real firetrucks to improve the model if you find something that is missing or different than how
you modeled it (in general it looked good already but there is always room to improve I guess)". Of its ladder's railings:
"I'm torn between the A and C ladder. D ladder looks bad", and "those are nested ladders btw you can extend them multiple times.
there are up to three ladders with railings that slide inside each other". Nothing here is in the game, in `art/` or on an atlas
page.

**Claim.** The truck the player said yes to has nine things the real ones have, each of which can be left out by itself, and is
the same size on the ground and in the picture heading east and west, the two ways in play.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. Daylight only.
That it reads as a fire truck at a glance, and better than before, is the builder's own judgment, and the player's to make.

**This folder holds the one model of the fire truck**, `fire_truck.py` and the scene it builds. The two folders before it,
`docs/evidence/brisk-toad-blender-fire-truck-2026-12-14/` and `docs/evidence/brisk-toad-fire-truck-ladder-2026-12-14/`, hold
what was shown of the truck before. "Approved" in the pictures is the truck of the second: the player has said yes to it but for
its railings, of which they like A and C.

## What is in the folder

Every picture but `slid-out.png` is in the game's own pixels, at the size on screen or enlarged in hard pixels.

- `bars.png`: the question, the ladder with six (A), eight and ten (C) slanted bars a side.
- `beside-the-photos.png`: west and east, approved and improved, under the two photos.
- `sheet-straight.png` and `sheet-aslant.png`: the eight directions, today's drawing, the approved and the improved truck, ten
  times enlarged and at the size on screen. The game shows this truck heading east or west and no other way.
- `what-each-adds.png`: the truck with and without each of the nine.
- `left-out.png`: three more that were tried and are not on it.
- `parked.png`: at the curb by the fire, with A, with C, and as approved.
- `driving.webp`: heading east at its 190 pixels a second, at the size on screen: today's, approved, A and C.
- `slid-out.png`: the model's own render with its three ladders slid out, for how it is built. The game never shows it.
- `fire_truck.py`: the model and its pictures. `fire_truck.blend`: the scene it builds. `render.sh`: every run of the model the
  pictures need. `compose.py`: the sheets and the clip. `numbers.json`: what was measured.

Footprint: 4 files, 0.1 MB.

## What the real trucks have, and what went in

The photos are `docs/reference/fire-trucks-from-above-01.jpg`, two ladder trucks, and `-02.jpg`, two pumpers. What counted was
whether a thing reads at the size on screen, and whether it helps to see at a glance that this is a fire truck. The name in
brackets is the one `--without` and `--also` of `fire_truck.py` take.

| The real trucks have | On the model | Why |
|---|---|---|
| A basket at the ladder's end, over the tail (the ladder trucks) | In (`basket`) | A light ring round a dark hole at the tail. Its ladder lies the other way round for it: the turntable behind the cab, on the silver panel, and the tip at the tail |
| Up to three ladders that slide into each other | In (`nested`) | The true build is in the model. Slid together, only the rails of the inner two show, as two more lines beside the near rail |
| White ladder rails over a darker bed | In (`white`) | The bars stand out better against the dark between them. The rungs are darker than before for the same reason |
| Two axles at the rear (the ladder trucks) | In (`axles`) | The plainest sign of a heavy truck. They stand about where the one did |
| Amber, white and amber stripes along the side | In (`stripes`) | Three rows of pixels where there was one stripe of amber. The toy has them too |
| Gray mats and boxes on the cab's white roof | In (`roof`) | The ladder ends behind the cab, so the roof is in view, and bare it is one white patch |
| Bright hubs | In (`hubs`) | Plain discs with a dark middle, no spokes: those have a question of their own (the entry busy-koala) |
| White floodlights, an orange cone, hoses and tools on the box | In part (`gear`) | Two floodlights and a yellow roll of hose. More turned to specks. The least of the nine: it reads as things on the box, not as what they are |
| A silver end with an amber band and a dark line | In (`tail`) | Seen only from behind, which is not in play. No slanted stripes are to be made out on the ends in these photos |
| Silver roller shutters high on the side | Tried, left out (`shutters`) | Heading west they take the side's red, which says fire truck before anything else does |
| A red lamp on each front corner of the cab's roof | Tried, left out (`lamps`) | Two red specks that run together with the red bar, which stays. Most of the real trucks here have the corner lamps and no bar |
| Silver edges round the wheels' arches | Tried, left out (`fenders`) | Less than a pixel wide: gray specks between the tires |
| About four times as long as wide | Out | The size on the ground is today's, 58 by 26, and the player walks round it |
| A step up in the cab's roof, and a third window | Out | The step is one pixel. A third window leaves three of four pixels each |
| A gray deck on the box | Out | The red roof of the box is the largest red there is |
| Metal ladders on the side, and an open bed of folded hoses (the pumpers) | Out | The wooden ladder is the toy's and has the player's yes. The bed lies under the long ladder |
| The ram that lifts the ladder, a water pipe, the stand for who steers it | Out | Under two pixels each, in the ladder's shade |
| Red legs that fold out, a step before the tail, mirrors, a hose and lamps on the bumper | Out | Under two pixels each, and the wheels and the silver panel take the room |
| Letters, numbers, emblems, a flag | Out | The game's city has none |
| A darker red | Out | The red is today's |

## The ladder

- **Three sections, each with its own rungs, bed and railings**, each 0.8 pixels narrower on either side than the one it lies in and its
  top rail 0.6 pixels higher. So the far rails lie over one another, and the near ones side by side.
- **What is drawn when they are slid together**: all of the outer one, and of the inner two the top rail, the post at the heel and the
  rungs. Their slanted bars would stand behind the outer one's and fill its gaps. `--slide` slides each out of the next by a number,
  and then they have their bars.
- **The inner ends stand out 1 pixel each** at the tip, behind the basket. The railings are as tall as they were, with no step along them.
- **A, six bars, is the pick.** The ladder is 28 pixels long where it was 45, since it ends behind the cab and the basket takes
  the tail, so the bars of A stand 4.5 pixels apart where they stood 6.4. Those of C stand 2.7 apart: gaps of one pixel, a fine grain
  at the size on screen. Eight bars, 3.4 apart, lie between and fall on the pixels unevenly. So A on this ladder is nearly as close as C
  was on the one before, which had 3.9.
- The length is set so that A's bars fall on whole pixels two by two. Uneven, its gaps were each of another shape.
- Nothing shimmers in the clip by itself: the truck is one picture and its body rises by whole pixels of the screen. What can
  flicker is the eye's reading of a fine pattern that passes, and that is the player's to judge.

## What changes in the picture

- **East and west: 60 by 39 pixels, as before**, with the lowest row where it was, in all eight directions. Heading south it is 2
  pixels lower than the approved one, where the ladder's tail stood up.
- **Less of it is red**: heading east 14 of 100 pixels where it was 19, heading west 19 where it was 24. The second axle takes most
  of it.
- **The red bar of lights shows as it did**, to one pixel in the two southern diagonals.
- **The wheels' picture holds only wheels.** It is compared with a truck that has nothing new but its wheels and its stripes, the lowest of
  which covers the top of the arches: WHEELS
- The long shadow is pressed from the model, so it has the basket and the shorter ladder.

## Making it again

Source revision: the scripts these run, today's drawings, the photos and the game's art are the ones at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`; the three scripts are the ones beside this file, reachable through
`refs/pull/PULL/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/brisk-toad-fire-truck-real-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/fire_engine*.svg art/events/flame.svg art/events/steam.svg \
    art/buildings/wall.svg art/buildings/wall_base.svg art/buildings/window_dark.svg art/buildings/window_lit.svg
$HERE/render.sh "$SCRATCH/runs"
uv run python $HERE/compose.py --renders "$SCRATCH/runs" --today "$SCRATCH/today" --out "$SCRATCH/pictures"
```

Two runs into empty folders wrote the same pictures, clip and numbers byte for byte. The `.blend` and the passes Blender
leaves in `passes/` carry a date and differ. `compose.py` reads the clip back and stops when a pixel differs from what was
drawn. With everything left out (`--just nothing`) the model writes the pictures of the approved truck byte for byte, the body and the
wheels in all eight directions.

## Not tried

- The ladder raised or slid out in a picture of the game's size: nothing in the game does it.
- The truck in a run of the game, at dusk, or with a caret over it.
