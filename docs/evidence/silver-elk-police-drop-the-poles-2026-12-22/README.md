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
and installs the pictures; by hand, from this folder:

```sh
blender --background --factory-startup --python-exit-code 1 --python carrying.py -- --out MEN
uv run python cut.py --men MEN --out PICTURES --walk ROOT/art/illustrated/policeman
```

