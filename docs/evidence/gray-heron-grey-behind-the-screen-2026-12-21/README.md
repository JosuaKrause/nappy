# gray-heron: the world behind a lost day's screen

**Claim:** the world behind a lost day's screen is drawn grey for as long as the screen is up; before
the change its colour came back as the screen came up. It shows most on her, her coat and the pram
in the middle of the frame: the screen's own dim covers 86% of the world, so the difference is faint.

**Limits:** one still each, of a day run out by its clock. The frames say nothing of the beat before
the screen or of dismissing it, which `tests/test_main.gd` holds. The readout on the right is the
debug build's.

- `heron-screen-colour-before.png`: commit `4f478860ef406e9362f3cc90df92b754665c531f` (main with
  the pull request this one stands on).
- `heron-screen-grey-after.png`: commit `ffa1d8952d42366201cc957735dbeb281c4beda8`.

Both, on Linux under WSL with `DISPLAY=:42 GALLIUM_DRIVER=d3d12`:

```sh
tools/shot.sh out.png 9 --seed 4242 --day-length 3 --walk 2e --no-save --no-telemetry
```
