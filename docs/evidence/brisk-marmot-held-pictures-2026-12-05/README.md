# brisk-marmot, the held passer-by's and the gripping men's pictures

Review sheets for the player, made before any code draws these pictures. The question is whether, at game
scale and in every view, the take reads as a grab: the policeman or the guardsman walking back to the van with a
passer-by held by the collar, and the passer-by looking like any walker in that coat. The queue entry is
brisk-marmot, the abduction van that drives up, someone grabs a passer-by, and the van drives off
(`docs/todo/2026-12-04-brisk-marmot/`). The player's words are in the playtest downy-owl (#2013 and #2016). The
design's step "the held passer-by's pictures and look" asks for these pictures, and the orchestrator's amendment
to it, made after the first picture (`docs/evidence/brisk-marmot-first-picture-2026-12-05/`), adds the gripping
men.

**These are the assets, as registered**, at the commit named under "Reproduce it". Nothing in the game draws them
yet: the look class that draws the pair is a later step.

## What is in the folder

| File | What it is |
|---|---|
| `pairs-v1@2x.png`, `pairs-v1@4x.png` | Every view of the pair, one row each: front (walking south, toward the viewer), front diagonal (south-east), side (east), back diagonal (north-east), back (north). Columns: an ordinary walker in the blue-grey coat facing the way the held passer-by faces, then the policeman with a held passer-by in that coat in his first and his stride frame; the same for the tan coat and the guardsman. 2x is the size the game shows a world pixel at (the camera's zoom 2 over a 1280x720 window); 4x is the enlargement. |
| `figures-v1@4x.png` | Every picture alone, one row per view: the held passer-by in both coats and both frames, then the policeman's lunging picture beside his two gripping frames, then the guardsman's. |
| `order-v1@4x.png` | The drawing order in the two views where it is a choice: the front view with the held passer-by under the man (A) and over him (B), the back view under (C) and over (D); the policeman above, the guardsman below. |
| `review.py` | Builds the three sheets from per-layer renders (below). |

## What the pictures are

**The held passer-by** (`art/events/held_passer_by_{view}_{body,trim}{,_b}.svg`, 18x38, feet at (9,38)) is the
crowd walker on the walker's canvas: its coat, trousers, head and hair, the coat a body layer in the walker's white
and greys that the game multiplies by the walker's coat, the rest an untinted trim layer above. It is dragged
backward, so it faces against the way it travels, and each file is named for the way it travels, as a walker's
is: the front file shows its back and the back file its face. The comparison walker in `pairs` is the walker view
that looks the same way, mirrored where that view is east-authored. In every view it is pulled off balance, its
heels dug in and its arms flailing; in the views where its face shows, its mouth is open. Frame `_b` has the
feet scrabbling, one knee kicked up off the ground.

**The gripping men** (`art/events/policeman_gripping_{view}{,_b}.svg`, 34x44, and
`art/checkpoints/guard_gripping_{view}{,_b}.svg`, 36x44, feet at (17,44)) each keep their lunging picture's
canvas, legs and head, so nothing steps where the game swaps one for the other; only the arms are new. The near
hand is closed on the held passer-by's collar, 12 px behind him: back at shoulder height in the side view, up over
his shoulder past his cap in the front and front diagonal views, back and down to the passer-by's shoulder in the
back and back diagonal views. The policeman keeps his baton in his left hand, carried low. `_b` is the passing
stride. The policeman's comes from his lunge's own stride frame. The guardsman's lunge has none, so his is drawn
the same way: legs under the hip, body a pixel higher. The side views of all three figures are the first
picture's v2 drafts, unchanged.

**The drawing order is a pick, open to the player's overturn**: the figure nearer the viewer is drawn over the
other, and in the side view, where neither is nearer, the man is drawn over the held passer-by, as the amendment
says. So in the front views (A, the man nearer) the held passer-by is under him, and only its head and flailing
arms show past him. In the back views (D, the held passer-by nearer) it is over him, with his fist at its
shoulder. B and C draw the farther figure over the nearer one, and each then shows the wrong one in front.

## How the sheets were made, and what they cannot show

Every layer is rendered by `tools/svg-preview.sh`, the game's own SVG parser, at 2, 4 and 8 pixels per world
pixel. `review.py` places each at its ground anchor the way `Sprites.draw_standing()` does (bottom-centre),
tints each body layer by multiplying it by its coat (`Palette.COATS` `6b7a8c` and `94806a`), and lays them on
the sidewalk's color (`Palette.SIDEWALK`). In each pair the held passer-by stands 12 px behind the man along his
heading (the design's `TakeSpec.held_offset()`; on a diagonal 8.5 px on each axis).

They are composites of source renders, not captures of the game. They do not show any of these:

- The game's own shadows. Each figure here has a plain oval at the shadow's 22% black.
- The atlas bake's filtering.
- West-going views, which the game mirrors from the east-authored files.
- The two figures' frames falling out of step: each composite pairs like frames.
- Whatever the later look class does when it places the pair.

`tools/art-defect-check.py` at 8x finds nothing new in the forty pictures. What it does find is inherited:

- feet standing on the canvas bottom, as every figure's do;
- the held passer-by's head touching the canvas top, as the walker's head does;
- in the men's pictures, the pairs of near colors their lunging pictures already have.

## Reproduce it

From a checkout at `2c62c597166d889da5ff5b5844da03b1aa0b1ffe`, the commit that adds the forty pictures
(fetch `refs/pull/<PR>/head` first if the branch is gone), with Godot at `/Applications/Godot.app` or `GODOT`
set, into a fresh directory, since a delivered picture is never overwritten:

```sh
d=docs/evidence/brisk-marmot-held-pictures-2026-12-05
out=$(mktemp -d)
tools/svg-preview.sh --out "$out/render" --scale 2 --scale 4 --scale 8 \
  art/events/held_passer_by_*.svg art/events/policeman_gripping_*.svg art/checkpoints/guard_gripping_*.svg \
  art/crowd/walker_*.svg \
  art/events/policeman_lunging_{front,back,side,front_diagonal,back_diagonal}.svg \
  art/checkpoints/guard_lunging_{front,back,side,front_diagonal,back_diagonal}.svg
uv run python $d/review.py "$out/render" "$out/pictures" v1
```

The SHA-256 of each delivered sheet:

| File | SHA-256 |
|---|---|
| `figures-v1@4x.png` | `ccc03d230b1a5e904d74e9facc0ac35b3ebaebfb67748878a5074cfb811b6769` |
| `order-v1@4x.png` | `3d38bfc826ccb2466b15bf89e28412a71b8f9ee28bd70ac62cef0c283dcbe926` |
| `pairs-v1@2x.png` | `f6d05daa12e9f30cbc2f6a9d4923b823c293446406a3c461b1b7a555860346ca` |
| `pairs-v1@4x.png` | `4cb902b1a40036af79432908a23fb6408e401c3e83ac0d6e5de68e8aa5fe5e4e` |
