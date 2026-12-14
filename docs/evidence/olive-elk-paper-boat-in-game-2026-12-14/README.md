# The paper boat in the game

**Claim.** The mark of a resistance task is the paper boat wherever the game shows it: on the alley's ground, with her
line under it once she has touched it, and in the thought bubble when the mark first comes into view. It reads on the
ground of the last days, beside cracks and rubbish, and in a day's last light, and the red arrow to the task stands
clear of it. A touched mark stands at full strength, also when she touches it at its faintest.
**Limits.** Stills, judged by the builder at the size on screen, and by nobody at play. The untouched mark rises and falls between
half and full strength, and these show it at the moment of the capture. How the boat looks near its faintest at dusk is
`game_dusk_faint.png` in `docs/evidence/chalk-mark-2026-12-14/`.

Footprint: 4 files, 0.4 MB.

- `before-after.png`: day 6 at one seed, before and after the change: the alley, the touched mark, the bubble. The
  alley is at the size on screen and the bubble at twice that.
- `other-light.png`: day 13 before and after the touch, an alley that runs up the screen, and day 10 in the last light before
  and after the touch, at the size on screen.
- `touched-at-its-faintest.png`: day 6, the mark touched when it is near half strength, as it kept that strength and as it
  stands now. The robber is on her since she waited beside him.

All are pieces of captures laid beside each other, nothing drawn over them.

## Making them again

Source revisions: "before" is `6e22be0abbb1093115cc08f791633c6668b6704d`, "after" is
`d9444c2c962ce3cd72bd31ce7724eed9a3bca88b` (`refs/pull/2307/head`); for the mark touched at its faintest,
"before" is `b4db0ee98076181178dd0cf92d8da37b5e223854` and "after" is `db9e791e91718b6a212a1ed19c8120d2bac0bf76`. Each capture is
`tools/shot.sh <file> <seconds> --player-view` and:

| picture | seconds | and |
|---|---|---|
| day 6, before she touches it | 1.2 | `--spawn contact --invincible --seed 4242 --day 6` |
| touched | 1.9 | the same and `--walk 1w1e` |
| touched at its faintest | 3.7 | the first row's and `--walk 1.8p1w1e` |
| the thought bubble | 3.2 | `--invincible --seed 4242 --day 6 --walk 1.2s5p` |
| day 13 | 1.2 | `--spawn contact --invincible --seed 11 --day 13` |
| day 13, touched | 3.5 | the same and `--walk 1w1n1e` |
| an alley that runs up the screen | 1.2 | `--spawn contact --invincible --seed 11 --day 6` |
| day 10, the last light | 7.4 | `--spawn contact --seed 11 --day 10 --day-length 8` |
| day 10, the last light, touched | 3.5 | `--spawn contact --seed 11 --day 10 --day-length 3.8 --walk 1w1n1e` |

The two at dusk go without `--invincible`, under which the day's clock stands still.
