# golden-magpie: the modelled parents' chins in the front diagonals, her bob and her parting

Evidence for the queue entry golden-magpie: the mother and the father modelled in Blender, each with a face that
narrows to the chin, and her with a fuller bob and a clear parting. Nothing here is in the game, in `art/` or on an
atlas page.

**Why.** Of the modelled mother, beside the one drawn in the game today (inbox #2248 in busy-magpie): "SE and SW both
look odd in both cases she looks like her chin is huge", "in the original her bob was a bit more fluffy especially at
the back of her head" and "the asymmetric hair split in the front was more pronounced". The player spoke of her only.
The father is made the same way and had the same fault, so he has the same repair, in pictures of his own.

**Claim.** Going south-east and south-west both faces get narrower from the eyes to the chin, in all 17 pictures of
each direction; her hair swells out behind and at the sides with a broken edge, and parts as high as in today's
picture. Nothing changes outside their heads. **Limits.** The clips are put together from the pictures and not captured
from a run, and the player has not judged these heads.

## What is in the folder

In each of them "Today" is the game's picture, "Before" the model before and "After" the model now. Before is for her
the mother of `golden-magpie-blender-mother-2026-12-13/`, who looks at the baby, and for him the father of
`golden-magpie-father-sideburn-2026-12-14/`.

- `mother-front.png`, `father-front.png`: the head going south-east, south and south-west, in the game's own pixels ten
  times as large.
- `mother-heads.png`, `father-heads.png`: the same in all eight directions.
- `mother-standing.png`, `father-standing.png`: the whole figure with the stroller in all eight, and below at the size
  on screen.
- `mother-street.png`, `father-street.png`: a street at the size on screen, once with each.
- `mother-walk-diagonals.webp`, `mother-run-diagonals.webp`, `father-walk-diagonals.webp`, `father-run-diagonals.webp`:
  the front diagonals at the game's speed, enlarged twice in hard pixels.
- `mother-choices.png`: three ways to narrow her face, with the one picked as B.
- `mother-render.png`, `father-render.png`: before and after as the model renders them, finer than anything the game
  draws.
- `frames-mother.png`, `frames-father.png`: the 136 pictures of each at the game's size, a row a view: standing, then
  eight of the walk and eight of the run.
- `bob.py`, `jaw.py`: what differs in her model and in his. `show_heads.py`: the pictures, and the counts below.

The older folders' clips in the other directions, their turning clips and their pictures of both parents show the heads
as they were and are not made again.

## Making it again

Source revision: `fe91099957745924c2dd51c0deaad3a0abd9bb9f` for today's pictures, the paving and the scripts of the older
folders; the three scripts here are reachable through `refs/pull/2261/head`. Blender 5.2.5 LTS, with no window. From
the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/golden-magpie-front-diagonals-2026-12-14
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER docs/evidence/golden-magpie-blender-mother-2026-12-13/mother.py -- --out "$SCRATCH/her-before"
$BLENDER docs/evidence/golden-magpie-father-sideburn-2026-12-14/sideburn.py -- --out "$SCRATCH/him-before"
$BLENDER $HERE/bob.py -- --out "$SCRATCH/her"
$BLENDER $HERE/jaw.py -- --out "$SCRATCH/him"
$BLENDER $HERE/bob.py -- --gait stand --set CHEEK=0 --out "$SCRATCH/free"
$BLENDER $HERE/bob.py -- --gait stand --set MOUTH=2 --out "$SCRATCH/red"
uv run python $HERE/show_heads.py --her "$SCRATCH/her" --her-before "$SCRATCH/her-before" --him "$SCRATCH/him" \
  --him-before "$SCRATCH/him-before" --free "$SCRATCH/free" --red "$SCRATCH/red" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes, renders and pictures both.

## What made the chin huge

Each part was changed alone and looked at in the game's own pixels, her standing. A row is counted in pixels of face,
from the row of the eyes down:

| Going | Before | Narrow jaw alone | Hair before the cheek alone | Darker neck alone | All of it |
|---|---|---|---|---|---|
| south-east | 6, 6, 5, 1 | 6, 4, 4, 1 | 6, 5, 5, 1 | 6, 6, 5, 0 | 6, 4, 3, 0 |
| south-west | 7, 6, 6, 1 | 6, 5, 6, 1 | 7, 6, 6, 1 | 7, 6, 6, 0 | 6, 5, 4, 0 |

- **The jaw** was nearly as wide as the cheekbones, and is the largest part of it.
- **The nose** does not change the count, but the shape. Her head is bowed and seen from above, so what stands out
  forward lies lower in the picture: the tip of her nose was as low as her chin and beside it, and the two were the
  corners of one broad block. A shorter nose a little higher, and a chin further forward, leave one point at the bottom.
- **The neck** was nearly the color of the face and went on from it.
- **The cheek** was bare up to the hair at the ear.
- The collar lower down made no difference that showed, so the coat is as it was.

## What differs

Her, in `bob.py`:

- **A face that narrows** from the cheekbones to the chin, a shorter nose, a chin further forward, and a neck in the
  shade of the jaw.
- **Hair falls before both cheeks.**
- **A fuller bob.** It swells out behind and at the sides and tucks in at the nape. Seven short dark tufts, shapes in
  the hair and not painted marks, break its edge. From the side the hair is up to 12 pixels wide going east and 11 going
  west, where it was 10.
- **A parting over her left eye.** Going south a wedge of skin rises 4 pixels above the eye, where it was 2, and the hair
  on the other side comes down across the brow to the other eye. The model is turned and never mirrored, so the parting is
  on the same side of her head in every view: going south-east it is over her farther eye, at the edge of the face, and
  going south-west over the nearer one. Going west it shows as a step in the hairline and going east it is on the side
  turned away. Today's drawing is mirrored, and its parting changes sides between south-east and south-west.
- **Her mouth is a little fuller**, still in a tone of her skin. It is the one change that is a mark on the picture's
  pixels and not a shape.

Him, in `jaw.py`: the same jaw at six tenths, so he keeps a stronger one than she has, a shorter nose, the chin a little
further forward and a darker neck. His hair and sideburn are the same. From the side his nose stands out less as well.

Both: the canvases, the offsets, the place of the eyes and the bow of the head are the same, and so are the stroller's
pictures, to the last byte.

## Counted

`show_heads.py` prints these and stops where one fails:

- Outside the head nothing of him differs in any of the 136 pictures. Of her 8 of 170,272 pixels do, by at most 2 of 255:
  the light at an edge comes out a little different once a shape is added.
- Over the 17 pictures of a view no pixel of the hair over the eyes, out to its edge, differs by more than 2 of 255, and
  none of eyes and nose by more than 6. Beside and under the chin the collar moves in front of the face as they walk, as it
  did before.
- Both stand 45 pixels high in all eight directions.
- Going south-east, over the 17 pictures, her face is 6, 4 and 2 to 4 pixels wide from the eyes down, where it was 6, 6
  and 5; going south-west 6, 5 and 3 to 5, where it was 7, 6 and 5 to 6. His is 6, 5 and 3 to 5 in both, where it was 7, 6
  and 6 to 7. Where a row has two numbers the collar covers a part of it in some pictures.

## Three ways for her face

All three in `mother-choices.png` have the narrow jaw, the new nose, the bob and the parting.

- **A: the hair leaves her cheeks free.** Going west and south-west the cheek is still broad and plain.
- **B: the hair falls before them.** The face is narrowest, and the bob closes round it as today's does. **Picked.**
- **C: B with a mouth as red as today's.** Going south it lies on the edge of the collar and runs into the red coat, and in
  the diagonals it reads as painted lips.

## At the size on screen

In the streets and at the bottom of the standing sheets she has a face with a narrow chin in a ragged bob, and the light
wedge of her forehead shows going south and in both front diagonals. He has a face on a neck. Neither has a block
under the eyes, and nothing reads as a mask, a beard or a muzzle. Two things are still not today's: her face is lower and
shorter, because she looks down at the baby, and from the side more of it is behind her hair than before.

## Tried and not kept

- Hair further before her cheeks: going east and south-east it covered the nearer eye.
- A parting cut by its height alone: a slot with even sides that did not open toward the crown.
- Light locks at the nape: pale blobs on the dark hair.
- A bob 13 pixels wide from the side: a helmet.
- His jaw as narrow as hers: he lost the stronger jaw that tells him from her.

Not tried: a head bowed less in the front diagonals only, which would make her nod as she turns, and other places for the
eyes.
