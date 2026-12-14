# golden-magpie: the mother looking straight ahead, beside the one that looks at the baby

Evidence for a question of the queue entry golden-magpie: which way the modelled mother looks. The player:
"So I changed my mind about her looking at the baby. Let's see how it looks when she looks straight ahead"
(inbox #2237). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The same modelled mother stands, walks and runs looking straight ahead (**B**) as well as looking at the
baby (**A**), in all eight directions, with the same face, haircut, coat, steps, arms and stroller. **Limits.** The
clips are put together from the pictures and not captured from a run. Which of the two she is, the player decides.

## What is in the folder

Every picture is in the game's own pixels, enlarged in hard ones.

- `standing.png`: today's, A and B standing with the stroller in the eight directions, five times as large.
- `heads.png`: their heads, ten times as large.
- `head-angles.png`: B's head turned down by 0, 4, 7, 10 and 13 degrees, eight times as large. 7 is B.
- `walk-straight.webp`, `walk-diagonal.webp`, `run-straight.webp`, `run-diagonal.webp`: A beside B in every
  direction at the game's speed, enlarged twice. The view follows them.
- `street.png`: one street at the size on screen, with today's, with A and with B.
- `frames-ahead.png`: B's pictures at the game's size, a row a view: standing, eight of the walk, eight of the run.
  A's and the stroller's are in `docs/evidence/golden-magpie-blender-mother-2026-12-13/`.
- `ahead.py`: what differs from A, as settings over that folder's `mother.py` and `figure.py`. `show_ahead.py`: the
  pictures, made with that folder's `compose.py`.

## Making it again

Source revision: `272b8ea58767db70a09a6f8cb0fcf28eaf87cfce` has the mother's scripts, today's pictures, the
pedestrians, the paving and the modelled car; the two scripts are the ones beside this file. Blender 5.2.5 LTS, with no
window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERS=docs/evidence/golden-magpie-blender-mother-2026-12-13
HERE=docs/evidence/golden-magpie-mother-looks-ahead-2026-12-14
blender --background --factory-startup --python-exit-code 1 --python $HERS/mother.py -- --out "$SCRATCH/baby"
blender --background --factory-startup --python-exit-code 1 --python $HERE/ahead.py -- --out "$SCRATCH/ahead"
for DOWN in 0 4 10 13; do
    blender --background --factory-startup --python-exit-code 1 --python $HERE/ahead.py -- --out "$SCRATCH/down-$DOWN" --gait stand --head-down $DOWN
done
uv run python $HERE/show_ahead.py --baby "$SCRATCH/baby" --ahead "$SCRATCH/ahead" --angles "$SCRATCH"/down-* --out "$SCRATCH/pictures"
```
