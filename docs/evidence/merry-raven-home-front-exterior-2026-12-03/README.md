# her home front is exterior again, with the escape's floor and window counts

Both frames: seed 4242, day 1, zoom 0.75, `--invincible --no-save --walk 1n`, windowed, `ps` showed no
other windowed Godot, the dev readout on. The build string differs: the before frame is the clean
commit `3845bbb04` (`g3845bbb04`), the after frame is that commit plus this branch's changes
(`-dirty`, since the capture was taken before committing).

- `before-seed4242-day1.png`: her block drawn with the escape's plaster, brick and four-pane window,
  a window in every column on the floors above and on the ground floor.
- `after-seed4242-day1.png`: the district's own wall and windows; her building shows four floors
  (a ground floor with none and three floors with four windows each), the counts of the escape's
  lobby and three hallways.

```sh
tools/shot.sh <out>.png 4 --seed 4242 --invincible --no-save --zoom 0.75 --walk 1n
```

One frame each from one seed; the still says nothing of the lit-window roll or the boarded window.
