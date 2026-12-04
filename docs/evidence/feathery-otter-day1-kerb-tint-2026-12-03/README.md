# Day 1's kerb tint, before and after (inbox #1953)

**Claim**: with the change, day 1 draws the route's faint yellow kerb tint on the streets its tree walks; before it,
day 1 drew none. A later day (day 2) is drawn as before. **Limits**: one seed, one build, the opening frame only; the
tint is faint by design, so the pictures show it where a street's kerb runs yellow beside the plain stone of the
same frame. A capture is not a reference picture and does not show the tutorial route to the park's corner (the
test `tests/test_routes_kerb_tint.gd` holds that); the doorstep's own street is on no tree and is plain on every day.

- `before-day1-*.png`: day 1 with the old day check put back for the capture (`tint_the_route(tree if spec.day_number() > 1 else null)`).
- `after-day1-*.png`: the change as committed. `after-day2-opening.png`: day 2 on the same build, tinted as it was.

**Source**: branch feature-day1-kerb-tint on 6c6f90fbf45b1b8dd0533668da47c3f48e67d2e1, plus this change.
**Command**: `tools/shot.sh <out>.png 3 --seed 4242 --day N --no-save --invincible --player-view [--zoom 0.5]`
(opening: no zoom; zoomed out: `--zoom 0.5`). Retained: all five stills; nothing else the runs wrote.
