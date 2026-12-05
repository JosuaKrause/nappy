# brisk-marmot, the first picture of the held passer-by

A review still for the player, made before any code: does the passer-by an abduction van's man takes read as the
same person as a walker in that coat, and as held, at game scale, beside the policeman and the guardsman? The queue
entry is brisk-marmot, the abduction van that drives up, someone grabs a passer-by, and the van drives off
(`docs/todo/2026-12-04-brisk-marmot/`); the player's words are in the playtest downy-owl (#2013 and #2016). The
design asks for this picture first and says what it shows (its section 9.2, "Pictures owed").

**These are drafts, not assets.** The four SVGs here are the side view only (two frames, each a tintable body and an
untinted trim layer) of the twenty pictures the design names for `art/events/`. Nothing in the game draws them:
they have no line in `assets/atlases/membership.json`, and `docs/` is outside Godot's import. The step that
builds the held passer-by's look draws the other views and installs the family once the player has judged this one.

## What is in the folder

| File | What it is |
|---|---|
| `first-picture-v1@4x.png`, `first-picture-v1@2x.png` | The still. Top row: the policeman walking back to the van's open side door with a held passer-by in the blue-grey coat 12 px behind him; bottom row: the guardsman with one in the tan coat. Left column the first frame, right column the scrabbling frame (and the policeman's stride frame). An ordinary walker in the same coat stands at the left of each panel for comparison. 2x is the size the game shows a world pixel at (the camera's zoom 2 over a 1280x720 window); 4x is the enlargement. |
| `painter-order-v1@4x.png` | The one question this still raises that is a choice. Left column (A): the held passer-by drawn over the man, as the design words it. Right column (B): drawn under him, so his far arm crosses the held person's chest. First frame only, both men. |
| `figure-v1@8x.png` | The figure alone, close, on sidewalk color: per coat, an ordinary walker, the held passer-by, and its scrabbling frame. |
| `held_passer_by_side_{body,trim}{,_b}.svg` | The drafts. 18x38, feet at (9,38), the crowd walker's canvas and anchor; the body layer is the walker's white and greys, drawn in a walker's coat by the same multiply `WalkerLook` uses. |
| `composite.py` | Builds the three pictures from per-layer renders (below). |

## What the figure is

Facing west and dragged east: the side file names the direction the figure travels, as a walker's side view does,
and the figure faces the other way, being pulled backward. The crowd walker's coat, mirrored and leant back toward
the pull; the near arm yanked back and up toward whoever holds it, its fist showing behind the head; the far arm
flung forward; the legs thrust ahead of the body with the heels dug in and the toes up; the walker's own head and
hair, turned back toward the street, mouth open. In the second frame the far leg is thrust out with its heel
dragging and the near knee kicked up, its foot off the ground. The head, coat and trousers are the walker's own
shapes and colors, so a held figure in a coat is the walker in that coat.

## How the still was made, and what it cannot show

Every layer is rendered by `tools/svg-preview.sh`, the game's own SVG parser, at 2, 4 and 8 pixels per world
pixel, and `composite.py` places each at its ground anchor the way `Sprites.draw_standing()` does
(bottom-centre), tints each body layer by multiplying it by its coat (`Palette.COATS` `6b7a8c` and `94806a`),
and lays them on the road's color (`Palette.ASPHALT`) and the sidewalk's (`Palette.SIDEWALK`). The man walks
back east, toward the door, in his lunging pictures (`policeman_lunging_side`, which has a stride frame, and
`guard_lunging_side`, which has none), as the game draws a man walking back to his vehicle today; the held
passer-by stands 12 px behind him, the design's `TakeSpec.held_offset()`. The van is `unmarked_van.svg` with
its wheels, as authored.

It is a composite of source renders, not a capture of the game, so it shows none of these: the game's own
painter order between the man and the held figure (the step that builds the look decides it, and the painter-order
picture shows both); the exact shadows (each figure here has a plain oval at the shadow's 22% black, 18x6 px under
the man and 14x5 under a walker, where the game draws each row's own shadow shape); the van's bob and its body
anchor; the atlas bake's filtering. It shows the figures side view only, as the design asks for this picture.

## Reproduce it

From a checkout at the commit that adds this folder, with Godot at `/Applications/Godot.app` or `GODOT` set:

```sh
d=docs/evidence/brisk-marmot-first-picture-2026-12-05
out=$(mktemp -d)
tools/svg-preview.sh --out "$out/render" --scale 2 --scale 4 --scale 8 \
  art/crowd/walker_side_body.svg art/crowd/walker_side_trim.svg \
  art/crowd/walker_side_body_b.svg art/crowd/walker_side_trim_b.svg \
  art/events/policeman_lunging_side.svg art/events/policeman_lunging_side_b.svg \
  art/checkpoints/guard_lunging_side.svg art/events/unmarked_van.svg art/events/unmarked_van_wheels.svg \
  $d/held_passer_by_side_body.svg $d/held_passer_by_side_trim.svg \
  $d/held_passer_by_side_body_b.svg $d/held_passer_by_side_trim_b.svg
uv run python $d/composite.py "$out/render" "$out/pictures"
```

The men, the walker and the van are read from `main` at `4139d4fe2`, the commit this branch starts from.
