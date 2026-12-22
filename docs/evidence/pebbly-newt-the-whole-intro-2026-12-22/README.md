# The whole intro in one city, with its people and its obstacles

Why: the player waits to see day 1's opening shot whole, slower, resting on the park, along the streets and
with people and obstacles on its way (inbox #2355, #2493, #2566, #2573, #2579). It shows one city, seed 7, whose
way passes the man who shouts, the delivery van, the dog walker and the food stand; it is no measure of others.

- `intro-1-park-to-the-man-who-shouts.webp`, `intro-2-van-to-her-door.webp`: the intro in two parts, 640x360 at the
  real speed, 15 frames a second, each frame a whole picture.
- `intro.mp4`: both parts in one, 30 frames a second.

Where: 7ca48bbf064e09801fc156099a0e2c005a4b0149 merged with
ef5fa052f085b88b0d7d7f19bf2c5a352ced19b5 (the obstacles on the way); the merge was made for the recording
and is not pushed.

How: `CLIP_SEED=7 CLIP_AFTER=45 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 30
res://tests/tests.tscn -- probes/shot_clip.gd` on a virtual display, frames 18 (the shot's first, under the black) to
427, scaled to half.
