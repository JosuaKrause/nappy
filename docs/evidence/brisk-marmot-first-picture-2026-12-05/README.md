# brisk-marmot, the first picture of the held passer-by

Review stills for the player, made before any code: does the take read as a grab at game scale, with the passer-by
an abduction van's man takes looking like any walker in that coat? The queue entry is brisk-marmot, the abduction van
that drives up, someone grabs a passer-by, and the van drives off (`docs/todo/2026-12-04-brisk-marmot/`); the
player's words are in the playtest downy-owl (#2013 and #2016). The design asks for this picture first and says
what it shows (its section 9.2, "Pictures owed").

**The current proposal is v2: each man grips the held passer-by, who is drawn under him.** The player asked for
"someone getting out grabbing the person and taking them in" (inbox #2013 in downy-owl), so the pair has to read as a
grab. In v1 the men walk back in their unchanged lunging pictures, which reach forward toward the van, and the pair
can read as someone pressed against the man's back. v2 gives the policeman and the guardsman a gripping picture of
their own (the near hand reaching back to the held passer-by's collar, pulling) and draws the held passer-by under
the man, so his arm lies across them. The held passer-by is the same drawing in both.

**These are drafts, not assets.** The SVGs here are the side view only, two frames each. Nothing in the game draws
them: they have no line in `assets/atlases/membership.json`, and `docs/` is outside Godot's import. The full set
of views waits on the build's step that draws the held passer-by's pictures: the held passer-by's twenty
(`held_passer_by_{front,back,side,front_diagonal,back_diagonal}_{body,trim}{,_b}.svg`) and, with the grip, ten per
uniform (`policeman_gripping_{view}{,_b}.svg` and `guard_gripping_{view}{,_b}.svg`, one layer each since a man is
not tinted), forty pictures in all where the design counted twenty.

## What is in the folder

| File | What it is |
|---|---|
| `first-picture-v2@4x.png`, `first-picture-v2@2x.png` | The current still. Top row the policeman with a held passer-by in the blue-grey coat, bottom row the guardsman with one in the tan coat, each walking back east to the van's open side door with the held passer-by 12 px behind him. Left column: v1, the lunging picture, the held passer-by drawn over him. Middle and right columns: v2, the gripping picture and its stride frame, the held passer-by under him, in its first and its scrabbling frame. An ordinary walker in the same coat stands at the left of each panel for comparison. 2x is the size the game shows a world pixel at (the camera's zoom 2 over a 1280x720 window); 4x is the enlargement. |
| `grip-v2@8x.png` | The two v2 pairs close: the policeman's first and stride frames, then the guardsman's. |
| `first-picture-v1@4x.png`, `first-picture-v1@2x.png` | v1: both men in their lunging pictures, first and scrabbling frames, the held passer-by drawn over the man. |
| `painter-order-v1@4x.png` | v1's two drawing orders: left (A) the held passer-by over the man, right (B) under him. B is the order v2 uses. |
| `figure-v1@8x.png` | The held passer-by alone, close, on sidewalk color: per coat, an ordinary walker, the held passer-by, and its scrabbling frame. |
| `held_passer_by_side_{body,trim}{,_b}.svg` | The held passer-by. 18x38, feet at (9,38), the crowd walker's canvas and anchor; the body layer is the walker's white and greys, drawn in a walker's coat by the same multiply `WalkerLook` uses. |
| `policeman_gripping_side{,_b}.svg`, `guard_gripping_side{,_b}.svg` | The men's gripping pictures, each on its lunging picture's canvas (34x44 and 36x44) with the same legs, stride frame and head, so nothing steps where the game swaps one for the other. |
| `composite.py` | Builds every picture here from per-layer renders (below). |

## What the figures are

**The held passer-by** faces west and is dragged east: the side file names the direction the figure travels, as a
walker's side view does, and the figure faces the other way, being pulled backward. The crowd walker's coat,
mirrored and leant back toward the pull; the near arm yanked back and up, its fist showing behind the head; the far
arm flung forward; the legs thrust ahead of the body with the heels dug in and the toes up; the walker's own head and
hair, turned back toward the street, mouth open. In the second frame the far leg is thrust out with its heel dragging
and the near knee kicked up, its foot off the ground. The head, coat and trousers are the walker's own shapes and
colors, so a held figure in a coat is the walker in that coat.

**The gripping men** face east, toward the van. The near hand reaches straight back at shoulder height and closes
on the held passer-by's collar: with the held passer-by 12 px behind him, the collar is at (7,19) on the
policeman's canvas and (8,19) on the guardsman's, which is where each hand is drawn. The far arm swings forward; the
policeman's far hand carries his baton low in front, since his baton is in his left hand in every view. Legs, head
and stride frame are the lunging picture's: the policeman's `_b` is `policeman_lunging_side_b.svg`'s passing
stride, and the guardsman, whose lunge has no stride frame, gets one drawn the same way (the far leg swung through
bent, the near leg planted, the body a pixel higher).

## How the stills were made, and what they cannot show

Every layer is rendered by `tools/svg-preview.sh`, the game's own SVG parser, at 2, 4 and 8 pixels per world
pixel, and `composite.py` places each at its ground anchor the way `Sprites.draw_standing()` does
(bottom-centre), tints each body layer by multiplying it by its coat (`Palette.COATS` `6b7a8c` and `94806a`),
and lays them on the road's color (`Palette.ASPHALT`) and the sidewalk's (`Palette.SIDEWALK`). The held
passer-by stands 12 px behind the man, the design's `TakeSpec.held_offset()`. The van is `unmarked_van.svg`
with its wheels, as authored.

They are composites of source renders, not captures of the game, so they show none of these: the exact shadows
(each figure here has a plain oval at the shadow's 22% black, 18x6 px under the man and 14x5 under a walker, where
the game draws each row's own shadow shape); the van's bob and its body anchor; the atlas bake's filtering; the two
figures' frames falling out of step, since each composite pairs like frames. Side view only, as the design asks
for this picture.

`tools/art-defect-check.py` at 8x finds nothing in the new drawing. Its findings are the feet standing on the
canvas bottom, as every figure's do, and, in the men's pictures, two pairs of near colors copied unchanged from
their lunging pictures (the cap's peak `#121218` beside the belt's `#17171c`, the helmet's `#46513d` beside
`#4a5438`).

## Reproduce it

From a checkout at the commit that adds this folder's v2, with Godot at `/Applications/Godot.app` or `GODOT`
set, into a fresh directory (the pictures delivered here are never overwritten):

```sh
d=docs/evidence/brisk-marmot-first-picture-2026-12-05
out=$(mktemp -d)
tools/svg-preview.sh --out "$out/render" --scale 2 --scale 4 --scale 8 \
  art/crowd/walker_side_body.svg art/crowd/walker_side_trim.svg \
  art/crowd/walker_side_body_b.svg art/crowd/walker_side_trim_b.svg \
  art/events/policeman_lunging_side.svg art/events/policeman_lunging_side_b.svg \
  art/checkpoints/guard_lunging_side.svg art/events/unmarked_van.svg art/events/unmarked_van_wheels.svg \
  $d/held_passer_by_side_body.svg $d/held_passer_by_side_trim.svg \
  $d/held_passer_by_side_body_b.svg $d/held_passer_by_side_trim_b.svg \
  $d/policeman_gripping_side.svg $d/policeman_gripping_side_b.svg \
  $d/guard_gripping_side.svg $d/guard_gripping_side_b.svg
uv run python $d/composite.py "$out/render" "$out/pictures"
```

It writes the v1 pictures byte for byte as they are here, and the v2 ones. The men, the walker and the van are read
from `main` at `4139d4fe28f2ff02487e47012a0e76bcdbc59025`, the commit this branch starts from.
