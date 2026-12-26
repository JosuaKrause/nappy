# The picture moves further ahead the longer she walks one way (crisp-sparrow)

**Why.** The player: "in general we can let the camera smoothly move so she can see more ahead of her" (inbox #2728 in silver-bunny). The two clips show the same walk before and now; the still shows where her thought's words lie while she walks up the screen.

| File | What it shows |
|---|---|
| `walk-before.webp` | Along a street, two short steps aside, up a side street, a stop, about and down, with `--lead-grows 0`. |
| `walk-now.webp` | The same walk with the game's own reach, 110 px across, 45 down and 33 up. |
| `her-words-walking-up.png` | Day 1's thought about the dog, three seconds after she turned up the street: the words lie under her. |
| `walk.json` | The clips' scene recipe. |

**How.** `tools/record.sh --out walk.mp4 -- --recipe docs/evidence/crisp-sparrow-lead-grows-2026-12-23/walk.json --invincible --lead-grows 0`, and 110; seconds 2.5 to the end at 20 pictures a second, 640 by 360. The still is second 17.6 of `tools/record.sh -- --seed 2 --day 1 --after 21 --walk "0.3@225@3.6w1.9s7.9w5n" --no-title`.

**Where.** The clips: commit `7020b2d637b21df1a721fe35588f52ca2a1f55c8`. The still: commit `efd0c8c9a`. Both are in the pull request's `refs/pull/2758/head`.

**Limits.** One seed and one walk at 92 px a second, no events in the clips. The crowd is not the same person for person once the two views differ.
