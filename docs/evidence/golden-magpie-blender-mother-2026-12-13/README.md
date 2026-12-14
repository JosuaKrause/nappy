# golden-magpie: the mother and her stroller modelled in Blender, beside today's

Evidence for the first item of the queue entry golden-magpie, a trial: the mother and her stroller
modelled in Blender beside today's drawings. Nothing here is in the game, in `art/` or on an atlas page.
**The trial is not finished**: the folder holds her standing in the five views, one clip of the walk from
the side and one of the walk at three rates of steps. The run is not shown on this model.

- `standing.png`: the modelled pair standing, large and at the size on screen, and today's.
- `side-view.gif`: walking east, enlarged twice, today's pair above and the modelled one below.
- `steps-a-second.gif`: walking east and north at the game's 92 pixels a second, today's pair and the
  modelled one at three rates of steps, with how far a standing foot slides in each step. The stroller,
  the poses and the speed are the same in all three.
- `mother.py`, `stand.json`, `walk.json`, `run.json`, `compose.py`: the models, the poses and the
  scripts.
- `superseded/`: earlier looks as they were shown, unchanged.

Source revision: today's pictures and the paving are the ones at
`f902ef52c2c7efd85da11acd293d0a7273896fd5`; the scripts are the ones beside this file, reachable through
`refs/pull/2208/head`. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a
fresh folder:

```sh
HERE=docs/evidence/golden-magpie-blender-mother-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/mother.py -- \
    --gait stand --gait walk --out "$SCRATCH/renders"
uv run python $HERE/compose.py --look --renders "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

`mother.py` stops when a hand is half a pixel off the bar, a standing foot slides half a pixel over the
ground at the rate that lets it stand still, her shoulders are behind her hips, the cover stands above the
tub's rim, or a picture runs over its canvas.
