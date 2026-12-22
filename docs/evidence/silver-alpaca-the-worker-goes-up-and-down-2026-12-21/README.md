# The sewer worker goes up and down in his hole

For the queue entry silver-alpaca. The player, of the worker who stood still in the open manhole behind the sewer crew's repair van: "the
manhole man should go up and down" (inbox #2333 in pebbly-otter) and "can you show the animation for the sewer worker?" (inbox #2559).
So he climbs up out of the hole and down again, over and over, and only he is drawn again: van and site stay one picture, as with the
seller in the ice cream truck ("via overlay maybe?", "so the whole thing isn't animated in full", inbox #2529). Nothing in
the game changes.

**Claim.** One round has 24 pictures of him, none larger than 29 by 33 pixels. Each holds only the pixels in which he shows, cut by the
rim of the hole and by the rail, the barrier and the hose before him. Laid on the picture with nobody in the hole they give the whole
render, but for at most 4 pixels in the see-through line round the site. **Limits.** The clips and the pictures of the street are put together from the
art and are no capture of the game. Daylight only.

The player on the first clip: "correct position -- assuming it passes the sneak test (you get hit by a car if you try to sneak past)
otherwise looks good", and on two mock-ups with cones: "Cones on the road it is. draw one of them tipped over and it's perfect" (both
inbox #2572). So a row of cones stands on the road beside the van. Of the row on the street running up, whose tipped cone lay along
the row: "horizontal looks fine. vertical the cone should fall towards the curb", "otherwise it just looks like an upside down floating
cone" and "you can just use the horizontal tipped cone, no?" (all inbox #2582). So there it lies across the row, as it does on the
street running across.

| Picture | What it shows |
|---|---|
| `at-the-games-size-4.webp` | A van on a street running across and one on a street running up, as large as on the screen, 17 seconds, one round each. Only the two workers move |
| `three-times-as-large-4.webp` | The two holes side by side, the same 17 seconds |
| `close-with-cones.png` | The van on the street running across with the worker at his highest, three times as large as on the screen |
| `the-tipped-cone-beside-the-one-before.png` | The rear of the row on the street running up, three times as large as on the screen: as it was, and as it is |
| `street.png` | The same two vans and one that faces down the screen, the site in front of its nose |
| `cones.png` | The row of cones in the eight directions, three pixels for one of the game |
| `strip-<view>.png` | Every step in one view, five pixels for one of the game |

`empty/` has the picture of van and site with nobody in the hole, `worker/` the worker as `<view>_<step>.png`, and `measures.json` where
the top left corner of each lies on the picture. `models/1.00/repair_van_cones/` has the row of cones with its long shadow, in the form
the van's folder has, and `cones.json` what it covers of the ground.

## Where the vans stand, and their cones

On a street running across the van stands 12 pixels lower than the middle of the upper sidewalk, and on one running up in the middle.
The pictures of #2316 (`quiet-bunny-sewer-repair-van-real-size-2026-12-21/`) have it in the middle on both, which the player called "the
wrong position" on the street running across.

The cones are there because the player picked them: "cones make sense for the sewer van" (inbox #2572). They stand in her way like the
van, and whoever goes round them is on the road.

They came out of the player's rule that somebody who tries to sneak past a parked van on the side of the road is hit by a car. Pressed
against the van without cones her middle is 7.5 pixels past the curb on a street running across and 1.2 on one running up. A car that
strikes her middle as wide as it is drawn does so from 9.0 and 8.6 on, and so would miss her there: that is the reckoning of the note on
inbox #2572. At the curb the van passes it, but "leaves a gap on the other side vertically and horizontally it is parked on the
curbstone" (the player, same note). The player's later rule takes the place of that strike: a car never overlaps her, and touching a
moving one is lethal but at its back (inbox #2575). By it a car's side reaches her beside the van without cones too, since she is 14
pixels to each side of her middle.

Going round the cones her middle is about 19 and 22 pixels past the curb. There she is hit by all three: the strike in the game, 14
pixels to either side of the car's line, which on the new streets is from 10 and 18 on; the one as wide as the car is drawn; and any
touch. That is worked out and not played.

| The row of cones | |
|---|---|
| How many, and how long | 7 on 191.8 pixels, along van and site, which are 196 |
| How far out into the road | On a street running across 8.0 pixels of ground from the curb on, 5.1 of the picture. On one running up 7.8 |
| The widest gap between two | 23.0 pixels of ground, 14.8 of the picture on a street running up; she needs 28 |
| A cone, high | 16.4 pixels, the van's own cone at nine tenths of its size, so that the row is not wider than 8 |
| The tipped one, heading right or left | The third from the rear, along the row, its tip toward the van's nose |
| The tipped one, heading any other way | The third from the rear, heading down the fourth, across the row: its foot on edge on the road, its tip toward the van, 9.4 pixels over the curb |

**On a street running up a car of the crowd passes the row by 0.8 pixels of ground**: it is 46.7 wide, half the road is 64, and so its
side is 8.6 from the curb. A car that is not exactly on its line brushes the cones. **Whatever is wider than 48.4 pixels and drives in the
middle of its lane goes over them**: the army truck and the unmarked van (49.4), the fire truck (53.2) and the mail truck (54.4, its side
4.8 from the curb). On a street running across they all pass.

The row is a picture of its own, laid on the edge of the road beside the middle of van and site, so it does not depend on where the van
stands on its sidewalk. **The tipped cone looks the same on both streets**: heading up it is turned as in the view heading right, and
heading down as in the one heading left, so its tip points to the van in both. Only where it lies and its shadow are of that street. The
four slanted views, in which no van is parked, have it across the row too. Its tip lies on the sidewalk between the curb and the van,
whose box is 12.8 pixels from the curb there. Heading down it is the fourth cone and not the third, whose tip would meet the van's mirror
in the picture. `cones.json` has what the row covers in each of the three rows this makes.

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
than one step of 255 off the van's own picture there. `cones.py` stands the cone of the van's site in a row, and stops when the row
reaches further than 8 pixels into the road. The model has every cone upright and the three that lie in some view, and each view shows one
of those.

A second run of `worker.py` was stopped after 84 pictures, all of the three views with the site behind the van among them: 82 were the
same byte for byte, and two had 2 and 3 pixels that were 1 of 255 off.

## What looks weak

- The upper ring of the rail crosses his hat at his highest, and the near bar of the barrier his chest or chin on the way.
- Heading right or left the wrench is a few pixels of steel and red, and seen from behind he hides it.
- His shadow does not move.
- Heading right, on the lower sidewalk of a street running across, the van stands between the viewer and its cones and should hide most
  of them. No picture has it.
- In the two views that head left at a slant the tipped cone shows the underside of its foot. No van is parked that way.
- On the street running across the last cone of the row stands before a cone of the site.

## Tried and left

- The vans without cones, at the same places: the first clips, at `652b13ea7b6205fb68d8b53129ad7c75a899567e`.
- The tipped cone along the row on the street running up, its tip down the screen: at the game's size it looks like a cone on its head
  (`c4854aeccdc07c0b0a7ccfa8e96436d980b25df6`). With its tip up the screen its foot hides the rest of it.
- Heading down, the third cone tipped over: its tip met the van's mirror on the screen (`f3a194e6c3746b12cbf3b1416171e2b28d2c63b7`).
- The vans at the curb, 14 pixels lower and 9 closer to the road, without cones: `842642875280ef79261b85d48c68c936abb1978d`.
- Laying him on the van's own picture, with him in it: where he goes down the street behind him has to show, which nothing laid on top gives.
- His highest 1.6 pixels higher: the ring of the rail lay over his eyes.
- The dark gloves of the van's worker: a hand on the rim was not seen. In every step but `still` they are leather.
- Two more pictures, a first one of the hat and one of the hand that reaches down: hardly a pixel changed.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on
f1d68b9656c14a69facd6c2af76029452dca21ac (`refs/pull/2316/head`), which has the van's folder. The folders `all` and `parts` are made as in
the README of that folder. The scripts here are at the head of the pull request that adds this folder. The people walking by are drawn from `art/illustrated/` as it
is at that commit, so `steps.py show` runs in a tree with that `art/`.

```bash
here=docs/evidence/silver-alpaca-the-worker-goes-up-and-down-2026-12-21
worker() { blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/worker.py -- --out DIR/worker "$@"; }
worker
worker --shadow --step still --step gone --step top
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/cones.py -- --out DIR/cones
row=models/1.00/repair_van_cones
mkdir -p $here/$row/shadow
cp DIR/cones/repair_van_cones/shadow/repair_van_cones_*.png $here/$row/shadow/
cp $(ls DIR/cones/repair_van_cones/*.png | grep -v -e _body -e _wheels) DIR/cones/repair_van_cones/report.json $here/$row/
cp DIR/cones/cones.json $here/
uv run python $here/steps.py cut --renders DIR/worker
uv run python $here/steps.py show --evidence DIR/all/docs/evidence --parts DIR/parts/docs/evidence
git show 0022b8d9cb942e80d5f83ce57c9dae79e601b26a:$here/street.png > DIR/street-before.png
uv run python $here/steps.py beside --before DIR/street-before.png
```

The renders take about an hour while others run on the machine.
