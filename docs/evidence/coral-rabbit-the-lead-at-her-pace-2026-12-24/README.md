# coral-rabbit: the growing lead at her new pace

**Why.** The lead that grows the longer she walks one way (crisp-sparrow, #2758) was tuned and shown to the player at 92 px a second. She walks 124 now, and it grows over the same stretch of street, in fewer seconds.

**Claim.** The view moves ahead of her, turns about with her, stops and starts to run without a jerk: from picture to picture its step changes by at most some 8 px of the street, at a turn. As she turns about it swings a little aside and back, since she turns round by way of the side, as it did at the old pace. How far it leads her is what the player chose.
**Limits.** One city and one walk of each kind, with nothing able to end the day. Recorded at 60 steps of the game a second in place of its 30, since a movie draws nothing between two steps and every picture has to be as far on as the last; at 30 the drawn game puts the pictures in between itself.

| File | What it shows |
|---|---|
| `walk-along-and-up.webp`, `walk-up-stop-and-down.webp` | The walk of crisp-sparrow's `walk-now.webp`, its legs 1.35 times shorter in time: along a street with two short steps aside, up a side street, a stop, about and down |
| `run-and-about.webp`, `run-up-and-stop.webp` | From a walk into a run, about, back, a stop, a run up the street and a stop |
| `walk.json`, `run.json` | Their scenes |

**How.** `tools/record.sh --out walk.mp4 -- --recipe walk.json --invincible`, and `run.json`, with `common/physics_ticks_per_second=60` in the checkout's `override.cfg`; every third picture of 60 a second, 512 by 288, 50 ms each.

**Where.** Commit `b6604b50732cf34413eccdf9b23599b36499629c`, in `refs/pull/2615/head`.
