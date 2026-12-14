# golden-magpie: the father's sideburn grows out of his hair

Evidence for the queue entry golden-magpie: the father modelled in Blender, with a sideburn that is part of his
hair. Nothing here is in the game, in `art/` or on an atlas page.

**Why.** "The sideburn on the dad looks weird and disconnected from the hair" (inbox #2238 in velvet-ferret).
In the pictures of `docs/evidence/golden-magpie-blender-father-2026-12-14/` it is a stroke painted on the skin
of his cheek, which meets his hair at one corner at most.

**Claim.** His hair itself comes down before his ear, one piece with the side of his head, in all 136 pictures of
him standing, walking and running, and nothing outside his head changes. **Limits.** The clips are put together from the pictures and
not captured from a run, and the player has not judged this sideburn.

## What is in the folder

- `heads.png`: his head in the eight directions, today's, before and after, in the game's own pixels ten times
  as large.
- `heads-render.png`: before and after as the model renders them, finer than anything the game draws.
- `choice.png`: without a sideburn (A) and with it (B), in the game's own pixels and at the size on screen.
- `standing.png`: him and the stroller standing in the eight directions: today's, the new one, the model's
  render, and the size on screen.
- `walk-straight.webp`, `walk-diagonal.webp`, `run-straight.webp`, `run-diagonal.webp`: today's and the new one
  moving at the game's speed in all eight directions, enlarged twice in hard pixels.
- `looking-ahead.png`: him standing with his head bowed to the baby, as in every other picture, and looking
  straight ahead. Nobody asked for it of him; the player asked to see it of the mother (inbox #2237 in
  velvet-ferret).
- `frames-father.png`: the 136 pictures themselves at the game's size, a row a view: standing, then eight of the walk
  and eight of the run.
- `sideburn.py`: what differs in the model. `show.py`: the pictures, and the counts below.

These take the place of the pictures of the same names in the older folder, whose `both-parents.png`,
`head-angles.png`, `street.png`, `turning.gif`, sheets and clips at the size on screen show him with the
painted stroke and are not made again. Everything its README says of him, his face and his steps holds here, the
sideburn and the place of his ear aside.

## Making it again

Source revision: `272b8ea58767db70a09a6f8cb0fcf28eaf87cfce` for today's pictures, the paving and the scripts of the two older folders;
the two scripts here are reachable through `refs/pull/2246/head`. Blender 5.2.5 LTS, with no window. From the
repository root, with `$SCRATCH` a fresh folder:

```sh
OLD=docs/evidence/golden-magpie-blender-father-2026-12-14
HERE=docs/evidence/golden-magpie-father-sideburn-2026-12-14
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $OLD/father.py -- --out "$SCRATCH/before"
$BLENDER $HERE/sideburn.py -- --out "$SCRATCH/after"
$BLENDER $HERE/sideburn.py -- --no-sideburn --gait stand --out "$SCRATCH/none"
$BLENDER $HERE/sideburn.py -- --gait stand --head-down 0 --out "$SCRATCH/ahead"
uv run python $HERE/show.py --before "$SCRATCH/before" --after "$SCRATCH/after" --none "$SCRATCH/none" --ahead "$SCRATCH/ahead" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes, and the pictures of him before are the bytes of the older folder's
`frames-father.png`. `sideburn.py` changes three things of `father_figure.py` and runs `father.py` as it is.

## What differs

- **The painted strokes are gone.**
- **The hairline has a sideburn in it.** `FREE`, the table that says where his skin is free of hair, has one edge
  a side; `sideburn.py` lays a second table over it, with the sideburn's edge to the face and its edge to the ear.
  It is the same surface as the rest of his hair, with the dark tone of its sides and no line between, and it
  narrows to a tip.
- **His ear lies 0.8 of a pixel further back**, behind the sideburn, which would cover its front half. In the
  render it shows as a slit of skin between the sideburn and the side of his hair.

Everything else is the same: the canvases, the offsets, the stroller's pictures and the place of his eyes.

## Counted

`show.py` prints these and stops where one fails:

- 1,648 of the 185,504 pixels of his 136 pictures differ from before, 12 a picture, and **none outside his head**. They lie
  between his temple and his jaw. 340 of them are in his outline, from the front and from behind, where the sideburn and the
  ear change it by at most 0.3 of a pixel. In the render, at 16 times the size, 134,166 of 47,489,024 differ and none outside his
  head.
- In the render, before, at its full size, hair lay apart from the rest of his hair in 102 of the 136 pictures, every one
  but those going south and north. After, in none.
- His head is the same pixels in all 17 pictures of a view: no pixel of hair, eyes and nose differs by more than 4
  of 255.

## At the game's size

Going east and west the sideburn is two dark pixels wide beside the brow and one beside the eye; in the front
diagonals it is two dark pixels at the temple. All of them touch the dark side of his head. Its tip is a little
under the middle of the ear, since that is where it ends on the edge of a pixel.

**Without a sideburn** (A in `choice.png`) his hair reads as hair too, but going east and west the line round his
ear leaves two brown pixels under the hairline, and in the front diagonals his skin goes up to the hair beside
the collar. With it the side of his head is one dark shape with a clear edge, as today's is, so B is in the pictures.

Tried and not kept:

- A thin one, 1.2 pixels wide: in the render nothing but its own dark line, a hook.
- One that reaches further to the face: a dark pixel beside the eye, like a second eyebrow.
- One that ends at the middle of the ear: going east its end is half hair and half skin, two tan pixels.
- One as broad below as above: beside the eye two middle browns in place of one dark pixel and one light.
- One down to the lobe: longer than today's father has it, and its end is tan again going east and west.

Not tried: longer hair over the ears, no ear at all, and another color for his brows.

## The other marks on his face

Looked at in every view for the same fault, a mark that floats between skin and hair:

- **The brow.** Going east and west the painted stroke began where the brow ends, and the two ran together into one streak from
  his eye to his ear. With the stroke gone a pixel of skin parts the brow from the hair. It stands alone on the skin, as
  a brow does.
- **The line round his ear** is a brown of his skin and lies against the hair. It stays.
- The light on his cheek and forehead, the shade of his jaw, his nose and his mouth are tones of skin and lie clear of the hair.
