# quiet-puffin: the robber modelled in Blender, waiting, coming at her, running, and fleeing with the bag

Evidence for the figures who chase her in the queue entry quiet-puffin: the robber as one Blender model, made with
the policeman's scripts (`../quiet-puffin-blender-policeman-2026-12-14/`), beside today's drawings. Nothing here is in
the game, in `art/` or on an atlas page.

**Claim.** One model gives every picture the game draws of him, in all eight directions, at the size and in the
colors the game draws him: the hood with nothing but the dark in it, the long dark coat, his hands in it while he
waits and out of it when he comes. He runs the same library's runs as the policeman, and a western picture of him
may be the eastern one mirrored.
**Limits.** The clips are put together from the pictures and not captured from a run of the game. In them he goes
straight ahead, so a turn from one view to the next is not shown. The jog or the sprint is open; everything here is
shown with the sprint, and the jog beside it in one clip. The guard in `street.png` is today's drawing.

## What is in the folder

Every comparison shows both at the game's own size, enlarged in hard pixels. Only the last row of `standing.png` is
the model's render, finer than anything the game draws, and it says so.

- `standing.png`: waiting in the alley, his hands in his coat.
- `poses.png`: warning her where he stands, coming at her, lunging at her, and fleeing with the bag.
- `street.png`: him on one sidewalk with today's robber, the modelled policeman, today's guard, the game's
  pedestrians and the mother.
- `creep-straight.webp`, `creep-diagonal.webp`: he comes at her at 40 pixels a second, his notice before the chase.
- `run-straight.webp`, `run-diagonal.webp`: the chase at 130, today's above and the sprint below.
- `jog-or-sprint.webp`: the two runs alone.
- `chase.webp`: he runs after today's mother, who walks and then runs.
- `walk-off-straight.webp`, `walk-off-diagonal.webp`: he walks off at 100 after a chase he lost.
  `walk-or-jog-off.webp`: **A** that walk, **B** the jog at the same speed.
- `flee-straight.webp`, `flee-diagonal.webp`: the thief of day 3 at 150, with the red handbag and his hood turned back.
- `thief-and-policeman.webp`: the two of day 3 on one street, the policeman 64 pixels behind, today's pair at the left
  and the modelled pair at the right.
- `bag.png`: **A** the bag under the arm that can be seen, **B** always under his left.
- `mirror.png`: western pictures rendered, the eastern ones mirrored, and what differs.
- `sheet-creep.png`, `sheet-sprint.png`, `sheet-jog.png`, `sheet-walk.png`, `sheet-fleeing.png`: every picture of a gait.
- `frames.png`: all 344 pictures at the game's size, a row a direction: waiting, warning her, lunging, then eight each of
  coming at her, the walk, the jog, the sprint and the flight.
- `robber.py`: his colors, hood, coat, bag and poses; the rest it takes from `policeman.py`, with the same camera,
  scale, line, skeleton, legs and gaits. `compose.py`: the sheets and the clips, with the policeman's `compose.py`.
  `renders.json`: each picture's canvas and the pixel he stands on. `numbers.json`: the numbers quoted below.

The clips are animated WebP without loss and without a palette. `compose.py` reads each one back and stops when any
pixel differs from what was drawn. The paving is the game's in two of its own colors. To repeat without a jump a clip
ends after whole tiles and whole cycles, which makes each cycle in it up to 9 in 100 longer or shorter than its own
(`numbers.json`). Today's robber has the bob the game gives him while he moves, up to 2.5 pixels off his shadow
(`EventLook.current_bob()`).

## Making it again

Source revision: today's drawings, the paving, the speeds and the policeman's scripts are the ones at
`774f1d845634da0bcbd65edd4a91727b8f29555d`; the robber's scripts are the ones beside this file, reachable through
`refs/pull/2233/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/quiet-puffin-blender-robber-2026-12-14
POLICE=docs/evidence/quiet-puffin-blender-policeman-2026-12-14
tools/svg-preview.sh --scale 1 --out "$SCRATCH/today" art/events/robber_*.svg art/events/policeman_lunging*.svg \
  art/checkpoints/guard_standing_*.svg art/checkpoints/guard_lunging*.svg
blender --background --factory-startup --python-exit-code 1 --python $POLICE/policeman.py -- --out "$SCRATCH/police"
blender --background --factory-startup --python-exit-code 1 --python $HERE/robber.py -- --out "$SCRATCH/renders"
uv run python $HERE/compose.py --renders "$SCRATCH/renders" --police "$SCRATCH/police" --today "$SCRATCH/today" \
  --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes. `renders.json` is the `report.json` that `robber.py` writes.

## The model

- **Colors, height and style are today's.** Waiting, he is 42 to 43 pixels from the lowest sole to the top of the hood
  in the eight directions, and today's is 42, counted the same way. His coat ends 2 pixels higher than today's, so that
  more of his legs shows when he runs.
- **There is no face in the hood**, as today: a hollow ball of cloth, open in front, with the dark in it. Only the
  thief who looks back shows the edge of a chin there, where today's shows a sliver of cheek.
- **The hood holds still while he moves.** In each picture its middle is laid on whole pixels and it nods in none, so
  through a gait it is the same pixels and only moves by whole ones. `robber.py` compares them in every gait and view
  and stops when one changes by more than 6 of 255; the most is 1.
- **His hands are in his coat while he waits**, and no skin shows in any direction. They are out and low as he warns her,
  standing or coming at her, and there a fifth larger than when he runs; the one that reaches for her in the lunge is
  nearly half as large again.
- **He warns her standing as well.** When he has noticed her and covers no ground, the game draws him with both feet
  down: the man at the task's roadblock on day 13 for a full second before he charges, and the robber of an alley who
  holds at 116 pixels from her. That picture has both feet flat and apart and a hand out on either side of him in all
  eight directions.
- **The coat goes with his thighs.** Below the hip its front swings with the leg that is ahead and its back with the
  other, so it lies over every raised thigh. `robber.py` stops when any of a leg comes through it, the line drawn round
  such a place counted too: none does, in all 344 pictures.
- **Coming at her is a walk of his own**: the library's, with his hips 8 in 100 lower, leaning 13 degrees in place of 7,
  his feet wider apart and his arms held off him. From the side his near hand is about 15 pixels up, where today's is
  16. At 40 pixels a second he takes 2.1 steps a second, and going east or west a standing foot keeps its spot.
- **The flight is the sprint with one arm clamped over the bag.** He leans 18 degrees in place of 33, as somebody
  does who looks behind him, and his hood is turned 125 degrees over the shoulder the bag is under.
- **He reaches with the hand that can be seen**, as the modelled policeman does, and the bag is under the arm that can be
  seen, his left going south or north. Today's bag changes arms by direction too; going north-east and north-west
  today's is on his far side.

## The west may be the east mirrored

He has nothing on one side while he waits, walks or runs, and unlike the policeman he is lit from neither side. Reaching
and fleeing he uses the near hand in the east and in the west, so there too one is the mirror of the other. All eight
views are rendered all the same, and each western picture is laid over the eastern one mirrored, half a cycle on:

| | Waiting | Warning her | Lunging | Coming at her | Walk | Jog | Sprint | Fleeing |
|---|---|---|---|---|---|---|---|---|
| Pixels that differ by more than 24 of 255, in the worst picture | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| The largest difference in any color, of 255 | 10 | 9 | 6 | 12 | 10 | 12 | 12 | 15 |

What is left is the renderer's scatter along the edges of his sleeves (`mirror.png` shows it four times as strong). So
five views are enough. A bag that stays under one arm (`bag.png`, B) forbids it for the flight alone: going east it
would be hidden behind him, with next to none of it showing (4 to 6 reddish pixels before his chest in three of the eight
pictures), where the near arm shows 37 pixels of it.

## His gaits in numbers

| | Coming at her | Walking off | Jog | Sprint | Fleeing |
|---|---|---|---|---|---|
| Speed, pixels a second | 40 | 100 | 130 | 130 | 150 |
| Ground one cycle of two steps covers | 38 | 54 | 121 | 87 | 87 |
| Steps a second | 2.1 | 3.7 | 2.1 | 3.0 | 3.5 |
| Slide of a standing foot in one step, east and west | 0 | 8.0 | 0 | 0 | 0 |
| In the diagonals | 7.8 | 14.6 | 8.8 | 7.4 | 7.4 |
| North and south | 11.0 | 19.0 | 12.4 | 10.4 | 10.4 |
| Ground he covers while one picture is held | 4.8 | 6.8 | 15.2 | 10.8 | 10.8 |

Going north or south the camera sees 0.42 of every step, and the rest is the slide. Walking off at 100 is fast for a
walk: 3.7 steps a second is a scurry, and the jog at that speed takes 1.6.

## What it would cost in the game

| | Today | New, eight views | New, five views and the mirror |
|---|---|---|---|
| His pictures: waiting, warning her, lunging, and 8 each of coming at her, the walk, one run and the flight | 37 drawings | 280 | 175 |
| A page of his alone, with the sprint | 250 by 232, 227 KiB in memory | 512 by 876, 1752 KiB | 530 by 517, 1070 KiB |
| The events page he is on, with the sprint | 1286 by 800, 4019 KiB | 1137 by 1205, 5352 KiB | 1241 by 991, 4804 KiB |
| The events page, with the jog | | 1241 by 1115, 5405 KiB | 1241 by 992, 4809 KiB |
| Chasing in the sprint and leaving in the jog, without the walk | | 280 pictures, 896 by 1550, 5425 KiB | 175 pictures, 896 by 1374, 4809 KiB |
| Leaving in the run he chases in, the sprint | | 216 pictures, 1098 by 1184, 5078 KiB | 135 pictures, 810 by 1429, 4521 KiB |
| Leaving in the run he chases in, the jog | | 216 pictures, 1241 by 1049, 5085 KiB | 135 pictures, 810 by 1439, 4553 KiB |

All rows from the third on give the events page. The mirror saves 105 pictures, and 548 KiB of that page with the sprint. Leaving
in a jog saves pictures only if the jog is also the run he chases in. The pages are what the game's own packer
(`AtlasLibrary.plan()`) makes of these sizes, at four bytes a pixel. A page may be 2048 on a side. The modelled
policeman is on the same page and not counted here.

## Where he is better than today's, and where he is worse

- Better: he runs and creeps, with knees, a coat that flies and arms that swing. Today he holds one lunge and swaps the
  legs under it, after a chase he lost as well, when he walks off with his arm still stretched out at nobody.
- Better: his reaching arm joins his shoulder in every view, and waiting he has sleeves that go into his coat.
- Better: the thief looks back over his shoulder in every direction. Today's hood faces ahead going south and north.
- Worse: today's outstretched arm says "after you" from further away than the run does, and the run keeps that for the
  lunge.
- Worse: from the side the dark in the hood is a sliver 2 pixels wide, where today's is 4, so going east and
  west he shows less at a glance which way he faces.
- Worse: coming at her east or west, both hands are before him and close together, and the far one is hidden in three of
  the eight pictures and a sliver in two. Today's first picture has one hand on either side of him.
- Worse: the thief who comes at the viewer looks away, so going south the dark in his hood, by which he is
  known, is not seen. Going north the bag is a narrow strip behind his arm, 12 pixels, where today's is plainly red.
- Worse: fleeing north-east and north-west his hood is turned fully to the viewer, with the chin, over a body that runs
  away, so for a moment he can seem to come toward you. Today's shows only a sliver of the dark there.
- Worse: in the two pictures of a run in which his legs pass he is narrow and low, and the long coat leaves little of
  his legs to see going south and north.
