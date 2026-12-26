# grassy-marten — A line that touches the wall splashes at once, and the stone is wet wherever water was · 2026-12-22

grassy-marten's one item, on the water calm-osprey built. The player, direct quotes (inbox #2560 in fluffy-koala): "regarding the bulkhead if the splash goes up the wall that area needs to be wet
afterwards. it's a simple rule. wherever there was any water/splash drawn it is wet and fades back to dry", "I would expect the moment
a white line hits the wall I get the splash -- that doesn't happen right now -- by white line I mean horizontal white line", and "you can
probably do that by just looking at the pixels one at a time or with a three or so pixel window -- if all three would be white the
splash starts". Shown clips: "splash is good -- let's limit how dark it can be though -- should be more subtle", "drying of the wall
should also take longer so it doesn't look like just a replay of the splash itself" (inbox #2569 in fluffy-koala), "we can do 0.35 for
wet if the drying takes like 20s or so?" and, of the clips as built, "water looks good" (inbox #2571). That answers calm-osprey's review
item too, whose question was the slide of the water toward the wall and whether the splash reads as water hitting stone; it is closed.

"the wetness is broken -- it doesn't always update" (inbox #2560 in fluffy-koala) was said while clips were being shown, and it is not known of
which. The encoder of the first two wrote only what changed by enough, so old dark patches stood still in them; the game's frames had none,
and every later clip is written whole.

**What it overturns** in the record calm-osprey: "The splash leaves none" of the wet stone, the splash that "begins 0.2 s after its
line lands", and the drying in 2.5 s.

**Why the splash seemed not to come:** of 235 level lines that touched in 25 s, 3 had a splash rising within 2 frames and 56 within
0.3 s. Lines were looked for on a tick of a fifth of a second and known a tick late; they were measured against the slope of the edge, so a
level line under a sloping edge was dropped; and over a low edge the splash was a pixel high or nothing.

**Built** (`SeaWallWater` and its shaders):
- **The splash starts from the water's own pixels**: three side by side, right under the edge, all white. Now 224 of the 235 rise within 2
  frames and 230 within 6, and none of 31 splashes that stand apart began without a line (2 of 35 at another height of the wall).
- **A line counts as gone once the three pixels are less white than 0.5** (`GONE`), and as come at 0.6. A splash's time runs from the last moment
  without a line, so at 0.3, the first build, it ran some frames before the touch: over 50 s 3 of 61 splashes began over half up, and now 1 of
  59, with no splash more without a line. The player's yes to the clips was to 0.3; nothing they show looks different.
- **The wet stone is a record of when each pixel of the wall's picture last had water or splash on it**, taken from that picture, so
  there is no second shape beside the one that is drawn. Checked against a plain record of what was drawn: nothing missing and nothing extra.
- **The record of the edge at the last ticks is gone**, and the two shader files with it: only the splash's start and the wet stone read it.

**A record kept from frame to frame, and not worked out from the clock.** Working it out needs the edge and the splash at
many past moments, which is what the dearest shader did, and for 20 s of drying it would be a hundred ticks. The price is that
the stone starts dry when the water is first drawn, before the shore is in sight. A pause holds it still. It keeps a moment to a
64th of a second for 72 hours of the city's clock before it wraps.

**Picks, open to the player's overturn:**
- "Hits the wall" is read as touching the white top edge of the risen water, and not the wall's foot, which the water runs over without a
  seam, so that nobody can see a line cross it.
- A splash is at least 2.5 px high over the lowest edge (`SPLASH_LEAST`), so that every line that touches is seen to splash.
- The stone dries as the cube of the time left, full for 0.8 s, half after about 5 and an eighth after about 10. As the square, 9 px up half of the bare
  stone stood over half the most, and marks ran together.

**What comes of 20 s:** along the water, in the lowest 8 px, 95% of the bare stone is visibly wet at any moment, one damp band. Above it,
to 17 px, 29% is, and single marks can be told apart.

**Tried and set aside:** 0.55, 0.28 and 0.2 dark; drying in 2.5 s; the two records of the lines as two shaders (the start took 394 ms
against 358 before, so they are one shader told which it draws).

**Cost:** the start's first drawing of the water's shaders 354 ms against 362 before, in turns on a busy machine, and a frame about 3.7 against
3.9 thousandths of a millisecond. A phone and a browser are untried. Evidence: `docs/evidence/calm-osprey-touch-and-wet-2026-12-21/`.
