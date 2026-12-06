# brisk-marmot, the held passer-by's and the gripping men's pictures

Review sheets for the player, made before any code draws these pictures. The question is whether, at game
scale and in every view, the take reads as a grab: the policeman or the guardsman walking back to the van with a
passer-by held by the collar, and the passer-by looking like any walker in that coat. The queue entry is
brisk-marmot, the abduction van that drives up, someone grabs a passer-by, and the van drives off
(`docs/todo/2026-12-04-brisk-marmot/`). The player's words are in the playtest downy-owl (#2013 and #2016). The
design's step "the held passer-by's pictures and look" asks for these pictures, and the orchestrator's amendment
to it, made after the first picture (`docs/evidence/brisk-marmot-first-picture-2026-12-05/`), adds the gripping
men.

**The v2 sheets are the current proposal**, and they show the assets as registered at the commit named under
"Reproduce it". Nothing in the game draws these pictures yet: the look class that draws the pair is a later step.
The v1 sheets are the first round, superseded in the front view only (the last section).

## What is in the folder

| File | What it is |
|---|---|
| `pairs-v2@2x.png`, `pairs-v2@4x.png` | Every view of the pair, one row each: front (walking south, toward the viewer), front diagonal (south-east), side (east), back diagonal (north-east), back (north). Columns: an ordinary walker in the blue-grey coat facing the way the held passer-by faces, then the policeman with a held passer-by in that coat in his first and his stride frame; the same for the tan coat and the guardsman. 2x is the size the game shows a world pixel at (the camera's zoom 2 over a 1280x720 window); 4x is the enlargement. |
| `alert-v2@2x.png`, `alert-v2@4x.png` | Each man's raised-hand alert picture, the one warning the design gives both men (`art/events/policeman_alert_{front,front_diagonal}.svg`, `art/checkpoints/guard_alert_{front,front_diagonal}.svg`), beside his pair in the same view: alert front, the front pair in both frames, alert front diagonal, the front diagonal pair in both frames; the policeman above, the guardsman below. It is there to show that a man walking back with someone held does not show the alert's outline. |
| `figures-v2@4x.png` | Every picture alone, one row per view: the held passer-by in both coats and both frames, then the policeman's lunging picture beside his two gripping frames, then the guardsman's. |
| `order-v2@4x.png` | The drawing order in the two views where it is a choice: the front view with the held passer-by under the man (A) and over him (B), the back view under (C) and over (D); the policeman above, the guardsman below. |
| `review.py` | Builds the sheets from per-layer renders (below). |
| `pairs-v1@2x.png`, `pairs-v1@4x.png`, `figures-v1@4x.png`, `order-v1@4x.png` | The first round (the last section). |

## What the pictures are

**The held passer-by** (`art/events/held_passer_by_{view}_{body,trim}{,_b}.svg`, 18x38, feet at (9,38)) is the
crowd walker on the walker's canvas: its coat, trousers, head and hair, the coat a body layer in the walker's white
and greys that the game multiplies by the walker's coat, the rest an untinted trim layer above. It is dragged
backward, so it faces against the way it travels, and each file is named for the way it travels, as a walker's
is: the front file shows its back and the back file its face. The comparison walker in `pairs` is the walker view
that looks the same way, mirrored where that view is east-authored. In every view it is pulled off balance, its
heels dug in and its arms flailing; in the views where its face shows, its mouth is open. Frame `_b` has the
feet scrabbling, one knee kicked up off the ground. In the front view its knees buckle, so its collar sits at the
man's shoulder height beside him, and its arms are flung out to its side and behind it rather than up.

**The gripping men** (`art/events/policeman_gripping_{view}{,_b}.svg`, 34x44, and
`art/checkpoints/guard_gripping_{view}{,_b}.svg`, 36x44, feet at (17,44)) each keep their lunging picture's
canvas, legs and head, so nothing steps where the game swaps one for the other; only the arms are new. The near
hand is closed on the held passer-by's collar: out to his side at shoulder height in the front view, never above
his head; back at shoulder height in the side view; up over his shoulder in the front diagonal view; back and down
to the passer-by's shoulder in the back and back diagonal views. The policeman keeps his baton in his left hand,
carried low. `_b` is the passing stride. The policeman's comes from his lunge's own stride frame. The guardsman's
lunge has none, so his is drawn the same way: legs under the hip, body a pixel higher. The side views of all three
figures are the first picture's v2 drafts, unchanged.

**Where the held passer-by stands is 12 px from the man.** In four views it is straight behind him along his
heading, as the design's `TakeSpec.held_offset()` says (on a diagonal 8.5 px on each axis). **In the front view
it is 10 px to his near-hand side and 6.6 px behind him, (-10, -6.6) from his feet in screen pixels**, still
12 px long. This is the orchestrator's pick, **open to the player's overturn**, and it amends the design for the
look's code step, which places the pair. The reason: straight behind a man walking toward the viewer, the held
passer-by's 18 px canvas lies behind his head and cap, its 11 px head cannot clear his brim, and the only grip
that reaches its collar is a fist raised to his cap, the outline of his raised-hand alert picture (the review of
#2026, round 1). Beside him, his arm reaches out sideways at shoulder height, and `alert-v2` shows the two side by
side at game scale.

**The drawing order is a pick, open to the player's overturn**: the figure nearer the viewer is drawn over the
other, and in the side view, where neither is nearer, the man is drawn over the held passer-by, as the amendment
says. So in the front views (A, the man nearer) the held passer-by is under him, and shows beside him in the
front view and past his shoulder in the front diagonal. In the back views (D, the held passer-by nearer) it is
over him, with his fist at its shoulder. B and C draw the farther figure over the nearer one, and each then shows
the wrong one in front.

## How the sheets were made, and what they cannot show

Every layer is rendered by `tools/svg-preview.sh`, the game's own SVG parser, at 2, 4 and 8 pixels per world
pixel. `review.py` places each at its ground anchor the way `Sprites.draw_standing()` does (bottom-centre),
tints each body layer by multiplying it by its coat (`Palette.COATS` `6b7a8c` and `94806a`), and lays them on
the sidewalk's color (`Palette.SIDEWALK`). Each pair puts the held passer-by at the offset above from the man.

They are composites of source renders, not captures of the game. They do not show any of these:

- The game's own shadows. Each figure here has a plain oval at the shadow's 22% black.
- The atlas bake's filtering.
- West-going views, which the game mirrors from the east-authored files.
- The two figures' frames falling out of step: each composite pairs like frames.
- Whatever the later look class does when it places the pair.

`tools/art-defect-check.py` at 8x finds nothing new in the forty pictures. What it does find is inherited:

- feet standing on the canvas bottom, as every figure's do;
- the held passer-by's head touching the canvas top in the back view, as the walker's head does;
- in the men's pictures, the pairs of near colors their lunging pictures already have.

## Reproduce it

From a checkout at `41559fb2fb1facee5572fee6281b6374ddd1b207`, the commit that redraws the front view and
holds this `review.py` (fetch `refs/pull/2026/head` first if the branch is gone), with Godot at
`/Applications/Godot.app` or `GODOT` set, into a fresh directory, since a delivered picture is never
overwritten:

```sh
d=docs/evidence/brisk-marmot-held-pictures-2026-12-05
out=$(mktemp -d)
tools/svg-preview.sh --out "$out/render" --scale 2 --scale 4 --scale 8 \
  art/events/held_passer_by_*.svg art/events/policeman_gripping_*.svg art/checkpoints/guard_gripping_*.svg \
  art/crowd/walker_*.svg \
  art/events/policeman_lunging_{front,back,side,front_diagonal,back_diagonal}.svg \
  art/checkpoints/guard_lunging_{front,back,side,front_diagonal,back_diagonal}.svg \
  art/events/policeman_alert_{front,front_diagonal}.svg art/checkpoints/guard_alert_{front,front_diagonal}.svg
uv run python $d/review.py "$out/render" "$out/pictures" v2
```

The SHA-256 of each delivered v2 sheet:

| File | SHA-256 |
|---|---|
| `alert-v2@2x.png` | `4fb9dbf8b10ca7ed4e29c068e6c16a72dd485a5e3dbcb0d1085a0bf820337692` |
| `alert-v2@4x.png` | `b1b6272222f1ea14b19f682598e6d23624bc3162bfbdac9e0d13837bf0f5ce9a` |
| `figures-v2@4x.png` | `580ccd963ed15a4021c46aeea61c2ec87e7d188079d307fd97741f642c2d9d9d` |
| `order-v2@4x.png` | `b85c3d22a96b6216aa9d93418a39ccd4e7389c4ffb39a2941e827a04ab1c642c` |
| `pairs-v2@2x.png` | `a006f541ae3d5ad247ec8c02c11685890b1ac89dc7a2230d3e10f0ca8a6709b3` |
| `pairs-v2@4x.png` | `75c3826feca03205e4943940a3d6c31956e30ef81a9184fe08d005bc15c0cf5e` |

## The first round, v1

The v1 sheets drew the front view with the held passer-by 12 px straight behind the man and his near fist raised
to his cap to reach its collar; the review of #2026, round 1, found that outline the same as his raised-hand alert
picture and the held passer-by only a dome of hair above his cap, and v2 redraws the front view's eight files. The
other views are the same in both rounds. The v1 sheets come from a checkout at
`9d77b995e93d9b01ac8d1e48785bca3e6612aa89` with the command above, without the alert pictures in the render list
and with `v1` for `v2`:

| File | SHA-256 |
|---|---|
| `figures-v1@4x.png` | `ccc03d230b1a5e904d74e9facc0ac35b3ebaebfb67748878a5074cfb811b6769` |
| `order-v1@4x.png` | `3d38bfc826ccb2466b15bf89e28412a71b8f9ee28bd70ac62cef0c283dcbe926` |
| `pairs-v1@2x.png` | `f6d05daa12e9f30cbc2f6a9d4923b823c293446406a3c461b1b7a555860346ca` |
| `pairs-v1@4x.png` | `4cb902b1a40036af79432908a23fb6408e401c3e83ac0d6e5de68e8aa5fe5e4e` |
