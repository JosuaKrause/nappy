# The whole intro in one city, with its people and its obstacles

Why: day 1's opening shot as the player asked for it: a rest on the park once the picture is whole, one speed (300 px
a second), along the streets and straight to her door, with people and obstacles on its way (inbox #2355, #2493,
#2566, #2573, #2579). One city, seed 7, whose way passes the man who shouts (in the picture for 1.5 s), the delivery van (1.3 s),
the dog walker (1.5 s) and the food stand (2.3 s); it is no measure of others.

- `intro-300-1-park-to-the-van.webp`, `intro-300-2-dog-walker-to-her-door.webp`: the intro in two parts, 640x360 at the
  real speed, 15 frames a second, each frame a whole picture.
- `intro.mp4`: both parts in one, 30 frames a second.

Where: 561cfd0441289169f7416596fc5c86cdbdeae2ae merged with
1f753f045f97ab170d61dd18263cfcc0ce7951cc (the obstacles on the way, a pull request of its own); the
merge was made for the recording and is not pushed. **This branch alone has no obstacles on the way.**

How: `CLIP_SEED=7 CLIP_AFTER=45 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps 30
res://tests/tests.tscn -- probes/woolly_lynx_shot_clip.gd` on a virtual display, frames 18 (the shot's first, under
the black) to 495, scaled to half. The seconds in the picture are `probes/woolly_lynx_shot_events.gd`'s, any part of the figure counted.
