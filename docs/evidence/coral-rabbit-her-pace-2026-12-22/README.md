# coral-rabbit: her pace, before and now, in the running game

Evidence for the queue entry coral-rabbit: she walks and runs 1.35 times as fast on the bigger city.

**Why.** The player judges a pace by seeing it at its own speed, beside the one they know.

**Claim.** The same street, the same seed and the same seconds: she walks 124 px a second where it was 92 and runs 227 where it was
168, the same sideways and up the screen, and the people around her walk as fast as they did. The day-3 dog, met going up the street and
answered by turning and running 0.3 s after its badge comes up, does not reach her in either game.
Turning back, stopping and starting to run, her camera moves over the same ground as before in fewer seconds, and does not jerk: read
off the pictures, its fastest is 10 px a picture where it was 7.5 at a walk and 13.5 where it was 10 at a run.
**Limits.** One city, one walk each way, one dog. The two walks are taken with nothing able to end the day; the dog is not. The
dog's row is sent again every four seconds of walking (`--force`), so the clip stops before the second one's badge, and this
is no day a player meets. How it feels under the thumb is not in a clip.

## What is in the folder

- `walk-sideways.webp`, `run-sideways.webp`: before above, now below, three seconds each, at the game's speed and half its size.
- `walk-up.webp`, `run-up.webp`: the same up the screen, before on the left.
- `dog-going-up.webp`: the day-3 dog, before on the left. In these five clips her camera still trails her by a third more than in the game as it is.
- `turn-stop-run.webp`: her camera as she walks, turns back, stops and runs, before above.
- `feet-stop-and-start.webp`: her legs as she stops from a walk and starts again, before on the left. Every row is the same piece of ground, a twentieth of a second after the row above, so a foot that stands is under itself; the number is the picture's.
- `days.md`: whole days walked by the route rig, before and now.
- `clips.py`: cuts two recordings into one clip.

## Making it again

Before: `cd54adf48d570576bdb5f6f445309dbe6137dc11`. Now: `5dfc97004beda10eec1931590f5d4525a8ffc91c`. The camera's clip: before `cd54adf48d570576bdb5f6f445309dbe6137dc11`, now `805f5b2985b83f6037770fb3afe2a5f56bf853b5`. Her feet: before `63ff4db96`, now `caf401892`, `--walk 0.5p2e0.6p0.5e0.6p0.1e0.6p1E0.7p1w0.6p --after 8.4`, pictures 146 to 221. Godot 4.7.2. In a checkout of each, with `$OUT` a fresh folder:

```sh
RUN="$GODOT --path . --resolution 1280x720 --write-movie $OUT/frame.png --fixed-fps 60 -- --player-view --no-focus-pause --no-save \
  --no-telemetry --seed 4242 --parent mother --screenshot $OUT/last.png"
$RUN --invincible --day 1 --walk 0.5p3e3E1p --after 8                     # sideways
$RUN --invincible --day 1 --spawn arterial --walk 0.5p3n3N1p --after 8    # up
$RUN --invincible --day 1 --walk 0.5p1.5e1.5w1p1.5E1p --after 7.2         # the camera
$RUN --day 3 --force charging_dog 4 --flee 0.3 --after 14 --walk 2.5p0.8s2.05w12n   # the dog, before
$RUN --day 3 --force charging_dog 4 --flee 0.3 --after 14 --walk 2.5p0.6s1.5w12n    # the dog, now: the same way, in fewer seconds
```

```sh
C="uv run python clips.py --quality 20 --size 0.5"
$C --before B/east --after N/east --box 160,130,1120,470 --stack --from 30 --to 210 --says 0:walking --out walk-sideways.webp
$C --before B/east --after N/east --box 160,130,1120,470 --stack --from 212 --to 390 --says 0:running --out run-sideways.webp
$C --before B/north --after N/north --box 420,40,860,680 --from 30 --to 210 --says 0:walking --out walk-up.webp
$C --before B/north --after N/north --box 420,40,860,680 --from 212 --to 390 --says 0:running --out run-up.webp
$C --before B/dog --after N/dog --box 420,0,860,720 --size 0.45 --quality 18 --from 380 --to 644 --out dog-going-up.webp
uv run python clips.py --quality 10 --size 0.4 --before B/turn --after N/turn --box 160,130,1120,470 --stack --from 34 --to 400 \
  --says 0:standing,40:walking,126:back,214:standing,278:running,374:standing --out turn-stop-run.webp
```
