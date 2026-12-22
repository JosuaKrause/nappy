# The police drop the barrier's poles as they walk: two ways to carry them, as mocks

Why: the player asked for the police's barrier round day 12's park to be put up without bending down, "he can just drop
the poles as he walks" (inbox #2592). These clips show it before any of the game's code is changed.

**They are mocks, not the running game.** `clip.py` lays the game's own pictures (ground, trees, shadows, posts, tape, the
mother and the stroller) by the game's rules for where a pole stands and where the officer walks. The policeman is rendered
by `render.py` from his model in the 32 pictures of his approved walk; only his arms and what he carries differ. The park is a
small one of 6 by 5 tiles, and he goes at 70 px/s, an estimate from the clip of his walk in the running game; in the game
his pace depends on the park.

| Clip | What it shows |
|---|---|
| `underarm-up-and-across.webp` | bundle under the far arm, the other hand drops a pole and fetches the next: up a side, round the corner, across |
| `underarm-down-and-across.webp` | the same: down a side, round the corner, across below her |
| `underarm-large-quarter-speed.webp` | the same corner, three times as large at a quarter of the speed |
| `handful-*.webp` | the bundle upright in the hand on the barrier's side, one pole slips out of it; the same three |

In both a pole leaves his hand 0.2 s before he is beside its place, keeps his forward speed and stands there when he comes
by, which is when a post appears in the game today. The tape runs from the last pole to his hand.

What they do not show: diagonal ways, a walk round something in his way, a stop when she is too near a stretch, and the
stretches with no tape. The first pole of all lands 0.2 s later than today's.

Where: the pictures and the model are those of commit d06a5b45a936463bbf19d864a1ad1026ac7d834c.

How, from this folder, with Blender 5.2.5 and `MEN` and `SVG` two scratch folders:

```sh
tools/svg-preview.sh --out SVG --scale 1 art/closures/cordon_*.svg   # from the repository's root
for line in L R; do
  blender --background --factory-startup --python-exit-code 1 --python render.py -- --carry handful --line $line --out MEN
  blender --background --factory-startup --python-exit-code 1 --python render.py -- --carry underarm --line $line \
    --way north --way east --way south --reach 0 --reach 0.33 --reach 0.67 --reach 1 --out MEN
  blender --background --factory-startup --python-exit-code 1 --python render.py -- --carry underarm --line $line \
    --way north --way east --way south --held --reach 0 --reach 0.33 --reach 0.67 --out MEN
done
# For each of --carry underarm and --carry handful, with --men MEN --svg SVG --repo ROOT --out FILE:
uv run python clip.py --box 30,15,250,125 --from -0.3 --to 3.75 --quality 50                              # up-and-across
uv run python clip.py --box 30,115,250,245 --from -0.1 --to 4.0 --quality 50                              # down-and-across
uv run python clip.py --box 30,15,150,110 --from 0.5 --to 2.3 --larger 3 --slower 4 --quality 35          # large
```

## The pictures the game draws of the first way

The player chose the bundle under his arm (inbox #2601). `carrying.py` renders that look for the game and `cut.py` cuts it:
him in the 32 pictures of his walk and standing, without the arm that drops the poles, and that arm on its own at the seven
moments of its way to the bundle and back, which laid over him gives the whole picture back. Four ways, since he walks along
the four sides of a park, and the barrier at his right and at his left. `tools/render-models.sh policeman-carrying` runs both
and installs the pictures and the table of the hands (`assets/cordon_hands.json`); by hand, from this folder:

```sh
blender --background --factory-startup --python-exit-code 1 --python carrying.py -- --out MEN
uv run python cut.py --men MEN --out PICTURES --walk ROOT/art/illustrated/policeman
```


## The running game

Day 12's close in the running game with these pictures, at the game's own speed, 30 pictures a second:

| Clip | Build | What it shows |
|---|---|---|
| `in-game.webp` | 81fc8933f05f7d5696e6a3733d74245970aca8ac | seed 3, she stands: down a side, round the corner and across, both officers |
| `in-game-large-across.webp`, `in-game-large-up.webp` | the same run | a piece of it three times as large at a quarter of the speed |
| `in-game-she-leaves.webp` | 92f787e6f4e50100e0a763c92cdd84198e2b9f0e | seed 5: she walks out behind an officer, over the tape to his hand, which sinks to the ground for her |
| `in-game-she-leaves-large.webp` | the same run | the crossing, three times as large at a quarter of the speed |
| `in-game-people-leave.webp` | the same build | seed 5: the park's people walk out at the last gap, then she does; both officers wait on one spot in the middle of it |
| `in-game-people-leave-between-them.webp` | 7970e849deed879f13334fd89289eb37483efd09 | the same, with an officer at each side of the gap and the tape on the ground across it |
| `in-game-gap-closes.webp` | the same build | seed 5, nobody leaves: they stop beside the gap, the tape is handed across and pulled taut, the middle pole goes down |

**The two of the park's people are staged**: the park's people get up 7 seconds later than they do in play. In play they were out before the
officers came to the gap on each of the thirteen cities tried, so over loose tape one sees her, and somebody an escort fetches
at most.

`close_frames.gd` closes the park and keeps the pictures, `leave_the_park.gd` has her and the people leave as well. Both go into
the git-ignored `build/`, and the worktree's git-ignored `override.cfg` names the one that runs:

```ini
[autoload]

GameFrames="*res://build/leave_the_park.gd"
```

Then, with `FRAMES_OUT` an empty folder and in every run `FRAMES_RATE=60 FRAMES_TICKS=5 CLOSE_FROM=5 FRAMES_BOX=0,0,1280,720`:

```sh
godot --path . --resolution 1280x720 --disable-vsync -- --player-view --no-focus-pause --no-save --no-telemetry \
  --invincible --no-title --day 12 --seed SEED
# in-game*.webp           SEED 3  close_frames.gd    CLOSE_AT=0.3,0.35 FRAMES_FROM=60 FRAMES_COUNT=640
# in-game-she-leaves*     SEED 5  leave_the_park.gd  CLOSE_AT=0.5,0.7 CLOSE_LATE=0 CLOSE_LEAVE=200 CLOSE_ASIDE=-86 CLOSE_OUT=333 FRAMES_FROM=325 FRAMES_COUNT=130
# in-game-people-leave    SEED 5  leave_the_park.gd  CLOSE_AT=0.5,0.7 CLOSE_LATE=7 CLOSE_LEAVE=400 CLOSE_ASIDE=-10 CLOSE_OUT=410 FRAMES_FROM=345 FRAMES_COUNT=200
#   ...-between-them      the same with CLOSE_ASIDE=-6 FRAMES_FROM=335 FRAMES_COUNT=280
# in-game-gap-closes      SEED 5  leave_the_park.gd  CLOSE_AT=0.5,0.7 CLOSE_LATE=0 CLOSE_LEAVE=5000 CLOSE_ASIDE=0 CLOSE_OUT=5000 FRAMES_FROM=325 FRAMES_COUNT=130
```

`game_clip.py` of `leafy-stork-men-walk-in-32-2026-12-21` cuts the clips out of what was kept: `--from 104 --to 320 --box
820,0,1180,720 --quality 24`, `--from 0 --to 100 --box 420,200,820,500 --quality 45`, `--from 44 --to 84 --box 560,220,780,460
--larger 3 --slower 4 --quality 30`, `--from 6 --to 160 --box 460,240,840,520 --quality 45`, `--from 24 --to 210` of the same box
and `--from 20 --to 129 --box 480,300,860,540 --quality 45`.
