# The rooms behind the windows move, in the game

For the entry busy-goose. **Claim:** in the running game something moves behind some windows of the houses, by day and at dusk: a television's
light in the two windows of one room, a pot on the stove, a shadow on the shower's curtain, a cat, curtains at an open window, on the ground floor behind
its bars too, and a light that goes on or off by itself. With the power out all of it is dark and still from one frame to the next.

**Limits.** Five streets of five cities. The clips are cut out of recordings at the size the game draws at 1280 by 720, without sound, and packed smaller, so their colors are a little off.

| File | Seed | What it shows |
|---|---|---|
| `dusk.webp` | 71 | The house at the left of her, 20 s: the pot at the top left, the television in the two windows of the middle floor, curtains behind the bars at the bottom, in the middle |
| `day-the-same-house.webp` | 71 | The same house as the day begins, 20 s |
| `dusk-the-cat.webp` | 35 | 16 s: the cat on the upper floor, in the middle, a pot under it at the right |
| `dusk-a-light-goes-off.webp` | 92 | 8 s: the light behind the bars goes off, over it a shower |
| `day-a-light-goes-on.webp` | 27 | 8 s: the light behind the bars goes on, over it a shower |
| `the-power-goes-out.png` | 66 | Two frames after each other as the city goes dark: a shower, two pots and every lit window |

Recorded from ca256b03318987aa545f0422bf1fff5113688dce (`refs/pull/2720/head`) with the game's movie writer, one frame after another at 60 a second, each cut to 50 ms a picture:

```bash
tools/record.sh --out dusk.mp4 -- --seed 71 --day 2 --spawn arterial --daylight 0.05 --walk 0.1s --invincible --no-title --after 23
```

The others are the same line with their own seed, those by day without `--daylight`, and the power with `--seed 66 --blackout --walk 5p1s`: she walks out of the distance
from the power station at which the city goes dark.

A place is seen in play with `tools/run.sh --seed 71 --day 2 --spawn arterial --daylight 0.05 --invincible --no-title --no-save`.
