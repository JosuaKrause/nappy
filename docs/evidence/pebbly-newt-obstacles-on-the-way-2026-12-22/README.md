# The opening shot's way, before and after its obstacles stand on it

Why: day 1's opening shot passes streets whose planned events were not in the world, since she is at her door
(inbox #2573). These show the whole travel in one city, seed 7, which has thirty planned events in view on it.

- `both.mp4`: before above, after below, half size, every frame of the run at 30 a second.
- `before.webp`, `after.webp`: the same two apart, 15 frames a second, each frame a whole picture.

Where: before is commit b6dca9e263bc33d1d4f6031d6807f8d6efde6e92, after is commit e32de45aacb1fb62e675ea6761b5bd8a0749a5c1.

How: `tests/probes/shot_clip.gd` with `CLIP_SEED=7 CLIP_AFTER=30`, the engine's `--write-movie` at
`--fixed-fps 30` and 1280x720 on a virtual display, frames 18 to 242 scaled to 640x360. The shot is the one of
those commits: one second of rest and five of travel. The cars and walkers are the crowd's own and differ a
little where a body stands on the way.
