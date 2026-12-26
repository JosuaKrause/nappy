# The frame in which she was gone on her way out of her door

`walk-out-frame-before-and-after.png`: three drawn frames in a row as she crosses the foot of the wall her door is
in, day 3, at 60 drawn frames a second. In the upper row the middle frame has the pram's wheels and
the shadow only; in the lower row she and the pram are in all three.

**Claim:** every drawn frame of the crossing shows her. **Limits:** one seed, one door position, the
frame rates of the table below; `--fixed-fps` stands for a screen's rate, not for a real device with
uneven frames.

**Source revisions** (`refs/pull/2769/head`): the upper row is `4dc0b76c31e036c8d2dd9675876ff57e5278400b`
with the probe laid on it, the lower row `fc87138df94bc5be601a02119b2a99371d7d5691`.

**Command**, from the project root on a windowed display (the Compatibility renderer through WSL's
Direct3D driver), with `N` the frame rate, `WALK_OUT_DAY` the day and `WALK_OUT_SEALED=1` for the
raid's sealed door, set on the open door by the probe; seed 4242 is the probe's own:

```sh
WALK_OUT_OUTPUT=<folder> WALK_OUT_DAY=3 godot --path . --resolution 1280x720 --fixed-fps N \
  --disable-vsync res://tests/probes/walk_out_frames.tscn -- --no-save
```

**Frames she is missing from**, before and after, as the probe counts them (she is among the street's
things while drawn with her feet not yet past the wall's foot):

| frames a second | day 1 | day 3 | sealed door |
|---|---|---|---|
| 60 | 1, then 0 | 1, then 0 | 1, then 0 |
| 120 | 1, then 0 | 1, then 0 | 1, then 0 |
| 144 | 1, then 0 | 1, then 0 | 1, then 0 |
| 40 | 0, then 0 | 0, then 0 | 0, then 0 |

**Retained:** the one picture, cut from the probe's crops of frames 7, 8 and 9 of each day 3 run at
60 and scaled by whole pixels. The other frames and logs were left in scratch space.
