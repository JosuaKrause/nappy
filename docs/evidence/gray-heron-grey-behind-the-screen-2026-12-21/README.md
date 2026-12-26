# gray-heron: the world behind a lost day's screen

**Claim:** the world behind a lost day's screen is drawn grey for as long as the screen is up; before
the change its colour came back as the screen came up. It shows most on her, her coat and the pram
in the middle of the frame. In the two `heron-screen-*` pictures the screen's own dim covers 86% of
the world, so the difference is faint; the `heron-dim-*` pictures show a lost day's screen at 72%,
where it is seen.

**Limits:** one still each, of a day run out by its clock. The frames say nothing of the beat before
the screen or of dismissing it, which `tests/test_main.gd` holds. The readout on the right is the
debug build's.

- `heron-screen-colour-before.png`: commit `4f478860ef406e9362f3cc90df92b754665c531f` (main with
  the pull request this one stands on).
- `heron-screen-grey-after.png`: commit `ffa1d8952d42366201cc957735dbeb281c4beda8`.

Both, on Linux:

```sh
tools/shot.sh out.png 9 --seed 4242 --day-length 3 --walk 2e --no-save --no-telemetry
```

## A lighter screen for a loss

**Claim:** a loss's screen that dims the world less shows it is black and white.
`heron-dim-four-steps-day.png` and `heron-dim-four-steps-dusk.png` set 86 %, 75 %, 65 % and 55 % beside
each other, each cell the game's own 1280x720; the pick is 72 %, shown alone before (86 %) and after for
a crying day by daylight and a day run out at dusk, and on `GAME OVER`.

**Limits:** the four steps were captured by editing the dim's alpha in `scenes/ui/day_summary.tscn` for
the run and putting it back; only 86 % and 72 % are states of the game.

- The four steps and `heron-dim-before-*.png`: commit `da974c3a90e65c129d36ee696727fd8cd857ee0f`.
- `heron-dim-pick-*.png`: commit `93b6ee7a1efbbadfc5590daf5eb5eb3dc7764b59`.

```sh
tools/shot.sh day.png 9 --seed 4242 --meters 0 90 --walk 3E3W --press key:4 1 --no-save --no-telemetry
tools/shot.sh dusk.png 9 --seed 4242 --day-length 3 --walk 2e --press key:4 1 --no-save --no-telemetry
tools/shot.sh gameover.png 5 --seed 4242 --ending bad --press key:4 1 --no-save --no-telemetry
```
