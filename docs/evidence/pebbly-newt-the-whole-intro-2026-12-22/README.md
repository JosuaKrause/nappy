# The whole intro in one city, and its people and cars counted

Why: day 1's opening shot as the player asked for it: a rest on the park once the picture is whole, one speed (300 px
a second), along the streets and straight to her door, with people, cars and obstacles on its way (inbox #2355, #2493,
#2566, #2573, #2579, #2588). The clip is one city, seed 7; the table below is what says it holds in others.

- `intro-1-the-park.webp`, `intro-2-along-the-streets.webp`, `intro-3-to-her-door.webp`: the intro in three parts,
  640x360 at the real speed, 15 frames a second, each frame a whole picture. The obstacles are the day's own:
  the man who shouts is in the picture for 1.5 s, the delivery van 1.3 s, the dog walker 1.5 s, the food stand 2.3 s.
- `intro-whole.mp4`: the three in one, 30 frames a second.

Where: 9bcc5e6545b83816eb4e3bf3f3e90feea9f9e13f (the clip, and the obstacles' seconds). The "now" column is that commit
for seeds 1 to 19 and 4242, and 58074fabda52b8583c40a18d45602fc2fa9ee332 for seeds 21 to 40; "before" is
b6dca9e263bc33d1d4f6031d6807f8d6efde6e92, the code before this work on the same streets, seeds 1 to 19 and 4242, with the probe copied in.

| | before, 20 cities | now, 40 cities |
|---|---|---|
| people in view on the way, beside a crowd in play at the same places | 5.3 of 11.8 | 11.7 of 12.4 |
| the same by fifths of the way | 0.00 0.57 0.64 0.23 0.74 | 0.92 0.88 1.02 0.99 0.93 |
| places with nobody where play has 3 or more | 87 of 300 | 2 of 1317 |
| people in her first picture as the shot ends, beside in play | 15.2 of 11.6 | 11.5 of 10.6 |
| walkers that appear or vanish in view | 0 | 0 |
| walker-ticks in her way, at the door and in her first 1.2 s | 135, 48 | 0, 0 |
| share of the way with a car in view, lowest and median | 0.75, 0.78 | 0.71, 0.78 |
| car-ticks in her home's picture; cars that appear or vanish in view (20 cities) | not counted | 0; 0 |
| the camera's travel | 5.0 s | 10.8 s |
| the longest frame from the press on, median and longest | 298, 484 ms | 347, 696 ms |

The home count differs from in play by 0.9 people with a standard error of 0.6, so by nothing the 40 cities can tell;
before it was 3.6 with 1.0. Frames were timed on a machine shared with other runs, headless, and say only that nothing
grew by much. **What it does not show**: how it feels, and a phone.

How: the clip, `CLIP_SEED=7 CLIP_AFTER=30 godot --path . --resolution 1280x720 --write-movie <folder>/f.png --fixed-fps
30 res://tests/tests.tscn -- probes/woolly_lynx_shot_clip.gd` on a virtual display, frames 18 (the shot's first, under the
black) to 484, scaled to half. The people and cars, `PAN_SEEDS=1:19,4242 PAN_WAITS=30 tools/test.sh
probes/pebbly_newt_pan_people.gd`; the cars in the home picture, the same with `probes/busy_owl_pan_cars.gd`; the
obstacles' seconds, `SHOT_SEEDS=7 tools/test.sh probes/woolly_lynx_shot_events.gd`, any part of the figure counted.
