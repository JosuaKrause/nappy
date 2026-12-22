# Touching a car

Three pieces of the running game at its real speed, the day's own traffic, seed 4242, day 2, on the game of commit
9e54211cc7c53bb0fffcd73dd1975da90af5cf17.

- `she-stands-at-a-cars-nose.webp`: a car stops for her at a crosswalk; she walks up against its nose and stands there, and
  it stands; once she is back on the sidewalk and the crossing street is free, it drives on.
- `a-car-drives-off-from-her.webp`: a car waits at the light of the main road; she walks up against its back, the light turns
  green and it drives off from her. Nothing happens to her.
- `she-walks-in-front-of-a-car.webp`: she walks off the curb between two crosswalks in front of a car that drives. It ends the
  day at the touch.

**Why.** The player's rule (inbox #2575 in frosty-elk): touching a car is harmless only while it stands or at its back.

**How they were made.** `tests/probes/speckled_wombat_clip.gd`, whose header has the whole command, 1280x720 at 30 frames a
second: `CLIP_TAKE=front CLIP_AT=2 CLIP_SETTLE=16`, `CLIP_TAKE=behind CLIP_SETTLE=8 CLIP_BLOCK=4` and
`CLIP_TAKE=lethal CLIP_AT=0 CLIP_SETTLE=8`. The probe puts her near the car and presses the keys. The first two run with
`--invincible`, and no day would have been lost in either; the third without it. Another run of the same command can meet other cars.

**What they do not show.** Behind the car at the light there is a gap in the picture where the ground of the two touches: on a
street running up the screen a car stands on more ground than its picture covers until it is drawn at its real size (golden-pelican).
