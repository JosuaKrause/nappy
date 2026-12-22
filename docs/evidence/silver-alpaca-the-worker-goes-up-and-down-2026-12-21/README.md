# The sewer worker goes up and down in his hole

For the queue entry silver-alpaca. The player, of the worker who stood still in the open manhole behind the sewer crew's repair van: "the
manhole man should go up and down" (inbox #2333 in pebbly-otter) and "can you show the animation for the sewer worker?" (inbox #2559).
So he climbs up out of the hole and down again, over and over, and only he is drawn again: van and site stay one picture, as with the
seller in the ice cream truck ("via overlay maybe?", "so the whole thing isn't animated in full", inbox #2529). Nothing in
the game changes.

**Claim.** One round has 24 pictures of him, none larger than 29 by 33 pixels. Each holds only the pixels in which he shows, cut by the
rim of the hole and by the rail, the barrier and the hose before him. Laid on the picture with nobody in the hole they give the whole
render, but for at most 4 pixels in the see-through line round the site. **Limits.** The clips and `close.png` are put together from the
art and are no capture of the game. Daylight only.

The player on the first clip: "correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past)
otherwise looks good" (inbox #2572).

| Picture | What it shows |
|---|---|
| `at-the-games-size-2.webp` | A van on a street running across and one on a street running up, as large as on the screen, 17 seconds, one round each. Only the two workers move |
| `three-times-as-large-2.webp` | The two holes side by side, the same 17 seconds |
| `close.png` | The van on the street running across with the worker at his highest, three times as large as on the screen |
| `strip-<view>.png` | Every step in one view, five pixels for one of the game |

`empty/` has the picture of van and site with nobody in the hole, `worker/` the worker as `<view>_<step>.png`, and `measures.json` where
the top left corner of each lies on the picture.

## Where the vans stand

Not where the pictures of #2316 have them (`quiet-bunny-sewer-repair-van-real-size-2026-12-21/`), in the middle of their sidewalks. The
player's rule is that somebody who tries to sneak past a parked van on the side of the road is hit by a car. By the note on inbox #2572,
12 pixels lower than the middle, as the first clip had it, leaves her 1.5 pixels out of a car's way, and so does the middle on a street
running up, by more. So:

| Street | The van stands | Left between its site and the road |
|---|---|---|
| Running across, upper sidewalk | 14 pixels lower than the middle | 2.9 |
| Running up, right sidewalk | 9 pixels closer to the road than the middle | 1.2 |

Van and site are one picture, so the site goes along. The distances to a car are the note's and are not measured here.

## What he does

| Steps | What is seen | Held, in seconds |
|---|---|---|
| `up_00` to `up_12` | He climbs, 2 pixels of height a picture and two pictures a rung, leaning to the side of the foot he stands on; first the hat, dark in the depth, then the face, then the shoulders | 0.12 on the way, 0.26 to 0.36 on the rung |
| `still` | The van's own picture of him: head and shoulders out, both hands at work below | 0.5 to 0.9 |
| `brings`, `over`, `lays` | His right hand brings up a pipe wrench and lays it on the rim | 0.18, 0.18, 0.34 to 0.44 |
| `lets_go`, `grips` | Both hands go to the rim | 0.18, 0.28 to 0.38 |
| `pushes`, `rises`, `top` | He pushes himself up to about the waist | 0.16, 0.16, 0.5 to 1.1 |
| `looks_left`, `looks_right` | A look to either side, in any order | 0.7 to 1.3 each |
| All of it the other way round | He takes the wrench and climbs down | as above |
| `gone` | Nothing is drawn | 3.5 to 6.0 |

A round takes 16.8 to 20.8 seconds, 19.0 on average, over 400 seeds; for a quarter of it he is gone. `round_of()` in `steps.py` is the
whole clock. In the clips he stays below for 3.0 and 2.1 seconds only, so that a round fits into 17.

**Two vans do not move in step**: each draws every wait anew from a seed of its own. **He is no warning.** The clock is told the time and
never where she is. From one picture to the next he rises by a pixel or two, no hand goes higher than his shoulder, and nothing flashes.

## The views

| View | The picture it is laid on | Its top left corner | Wide and high |
|---|---|---|---|
| `east` | van and site, heading right | 16, 57 | 24 by 28 |
| `west` | van and site, heading left | 160, 70 | 24 by 29 |
| `north` | van and site, heading up | 13, 150 | 29 by 33 |
| `south_ahead` | the van heading down, the site in front of its nose | 13, 150 | 29 by 33 |
| `south_alone` | the site by itself, behind a van heading down | 30, 27 | 29 by 28 |

`south_alone` is for a site that is seen with no van in front of it: a van heading down hides a site behind it.

**What it costs.** 24 pictures in each of five views are 120, 98,256 pixels: 393 KB in memory and 103 KB as PNG files. The four views the
game parks the van in, without `south_alone`, are 96 pictures and 78,768 pixels, 315 KB. He changes about 2.5 times a second, and each
change draws one small picture and never the van.

## In the game

- **The van's picture has to be the one in `empty/`.** A small picture can only add, and the one of #2316 has him in it. `still` laid on
  the empty hole gives that picture again.
- **The long shadow** of #2316 has the still worker's in it. With nobody in the hole up to 99 of its pixels would be others, and with him
  at his highest up to 121; heading up it is 0 and 3. In the clips it stays the still one.
- The small pictures are cut for the sewer van. The hose that lies over the edge of the hole is in them, so the cable and the power crew
  need their own, which `worker.py` renders once their vans are made.

## How it was made

`worker.py` runs the van's own scripts, so the camera, the light and the lines are theirs, and gives the van's worker another pose and
depth: his size is unchanged. It renders only the part of the picture round the hole. `steps.py cut` stops when the still step is more
than one step of 255 off the van's own picture there.

## What looks weak

- The upper ring of the rail crosses his hat at his highest, and the near bar of the barrier his chest or chin on the way.
- Heading right or left the wrench is a few pixels of steel and red, and seen from behind he hides it.
- His shadow does not move.

## Tried and left

- The vans 12 pixels lower and in the middle: the first clips, at `652b13ea7b6205fb68d8b53129ad7c75a899567e`.
- Laying him on the van's own picture, with him in it: where he goes down the street behind him has to show, which nothing laid on top gives.
- His highest 1.6 pixels higher: the ring of the rail lay over his eyes.
- The dark gloves of the van's worker: a hand on the rim was not seen. In every step but `still` they are leather.
- Two more pictures, a first one of the hat and one of the hand that reaches down: hardly a pixel changed.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on
f1d68b9656c14a69facd6c2af76029452dca21ac (`refs/pull/2316/head`), which has the van's folder. The folders `all` and `parts` are made as in
the README of that folder. The scripts here are at the head of the pull request that adds this folder.

```bash
here=docs/evidence/silver-alpaca-the-worker-goes-up-and-down-2026-12-21
worker() { blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/worker.py -- --out DIR/worker "$@"; }
worker
worker --shadow --step still --step gone --step top
uv run python $here/steps.py cut --renders DIR/worker
uv run python $here/steps.py show --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
```

The renders take about half an hour.
