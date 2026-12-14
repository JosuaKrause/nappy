# golden-magpie: the mother looking straight ahead, beside the one that looks at the baby

Evidence for a question of the queue entry golden-magpie: which way the modelled mother looks. The player:
"So I changed my mind about her looking at the baby. Let's see how it looks when she looks straight ahead"
(inbox #2237 in velvet-ferret). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The same modelled mother stands, walks and runs looking straight ahead (**B**) as well as looking at the
baby (**A**), in all eight directions, with the same face, haircut, coat, steps, arms and stroller. **Limits.** The
clips are put together from the pictures and not captured from a run. The player picked A (inbox #2248 in busy-magpie).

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

The modelled car that stands in `street.png` is read from its own evidence folder; `--evidence` says where that is if
it is not beside this one. Two runs into empty folders write the same bytes, and A's renders are those of its own folder's
script, run unchanged. `show_ahead.py` stops if the stroller differs by a pixel between A and B, or if a pixel of her
hair, eyes and nose differs by more than 4 of 255 over the 17 pictures of a view. It prints her height, 45 pixels in every view.

## What differs from A

Eight settings at the top of `ahead.py`, each with A's value beside it. `--set NAME=VALUE` tries another.

| | A | B | Why |
|---|---|---|---|
| `HEAD_DOWN`, her head turned down | 28 | 7 | The question itself |
| `NECK_DOWN`, her neck forward over her lean | 4 | 8.5 | A lifted head on A's neck sits back over the hood, and she seems to lean backwards |
| `NAPE`, the height her neck turns at | 33.6 | 31 | The same |
| `HEAD_UP`, her head higher | 0 | 0.2 | She is as high from the front as from the side |
| `NOSE_OUT`, the nose out of the face | 1.7 | 1.5 | Made for a bowed head, the nose and the chin were a beak that points up |
| `NOSE_AT`, the nose's height | -0.4 | -0.7 | The same |
| `CHIN_OUT`, the chin forward | 1.0 | 0.8 | The same |
| `NAPE_HAIR`, the hair longer behind | 1.4 | 0.9 | A bowed head needed more to reach the collar |

Her lean, her back, her arms and hands, both gaits, the marks of her eyes, lash, nose and mouth, the haircut and its
parting are A's. Running she leans as A does, 11 degrees, with the same 7 degrees of her head.

## The angles

In `head-angles.png` every row has B's other settings. At 4, 7 and 10 degrees she looks almost the same in the game's
pixels. At 0 her nose points up and, going south-west, the farther eye runs into the edge of her face. At 13 her forehead goes
under the hair from the side, and she begins to look down at the hood. Of the five, 7 is the one at which she is as high in
every view; the others are a pixel higher or lower in some.

## What was tried and not kept, and what was not tried

- Her neck 5 degrees forward: running in the diagonals her head stepped a pixel aside and back in every cycle. At 8.5 it
  never steps sideways in either gait; up and down it moves over two pixels
  walking east and west, where A's moves over one, and over one running east and west, where A's stays level.
- Her neck 12 degrees forward: a pixel lower from the front than from the side. Fuller hair behind the crown to
  make that up made her higher from the side too.
- The chin forward by 0.45: from the side the face ran to a point at the collar.
- Not tried: a head that looks up when she runs and down when she stands, the father looking ahead, and a glance at the baby
  now and then while she looks ahead.
