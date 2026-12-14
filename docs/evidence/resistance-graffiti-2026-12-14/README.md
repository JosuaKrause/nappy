# The resistance's graffiti in two colors, two pairs of them

Evidence for the resistance's graffiti (inbox #2273): the sprout, the closed eye and the two birds as spray pieces with a fill and an
outline, in two pairs of colors, so six looks. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each sign holds a fill at least 2 pixels broad inside an outline of another color, with drips of both, at the size the game
would draw it on a wall, over a poster and on the side of the delivery truck. Both layers are white and gray and take any tint, so a
pair of colors is two numbers and no new picture.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How well a look reads
was judged on these pictures by the builder alone, and by nobody at play.

## What the player has said

All in inbox #2273: "graffitis we can use multiple versions. the sprout, birds, and eye I like. for the van maybe scale it down a tad".
"for graffiti's can we get different two color versions (use the same approach as with coloring cars). graffitis with outlines like the
original one on the van and then two color pairs", "for variety". "the color droops can come from each color in multiple places just
make the inner color droop draw over the outer one".

## What is in the folder

Everything is in the game's own pixels; nothing is finer.

- `six.png`: the six on a wall, over the two posters, and on the truck heading east and west, twice the size on screen.
- `six-on-screen.png`: the same at the size on screen.
- `street.png`: one street at the size on screen, before any task and with three tags and a sprayed truck.
- `layers.png`: the two layers of every piece as they are in the files, and tinted one over the other.
- `grounds.png`: one look of each pair on the other walls, by day and at dusk.
- `told-apart.png`: three looks beside today's chalk mark, the carets, the colors of the rim and the arrows, and a shut shop with the
  scribble it has today.
- `layers/`: the twelve SVGs, an outline and a fill for each sign, for a wall and for the truck.
- `spray.py` writes the SVGs; the ways the can goes and the places of the drips are in it. `sheets.py` makes the pictures.
- `numbers.json`: the size of every layer, whole and trimmed.

Footprint: 22 files, 0.8 MB.

## Making it again

Source revision: the walls, posters, tiles, people, cars and scripts are the ones at `152e8cf8e6f6c5b94ce3dac9ce513337c93b6c74`. The truck is the model at
`d5a8a43772c0559c54791cc88c4c2efe7fc01ef1`, reachable through `refs/pull/2269/head`; Blender 5.2.5 LTS, with no window. The signs are
the ones at `6c02053bc0d1ed63d179a19e73f675c56d2f4ca4`, reachable through `refs/pull/2276/head`, drawn again for these sizes. From the
repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/resistance-graffiti-2026-12-14
git worktree add --detach "$SCRATCH/model" d5a8a43772c0559c54791cc88c4c2efe7fc01ef1
(cd "$SCRATCH/model" && blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/boxy_truck.py -- --out "$SCRATCH/truck" --side clean)
uv run python $HERE/spray.py --out $HERE/layers
uv run python $HERE/sheets.py --truck "$SCRATCH/truck" --scratch "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

Two runs of the two scripts into empty folders wrote the same files byte for byte.

## The colors

| | fill | outline |
|---|---|---|
| pink in pale green | `c4708f` | `9fcab0` |
| lilac in plum | `a985d0` | `4a2a6e` |

The first pair is the one of the first sprayed truck, from its script (`boxy_truck.py` at
`cfc32e6bdaffb5c17d5aa5ed3616647dd8243a88`). **The second is the builder's pick, open to the player's overturn.** It turns the first
around, a light fill in a dark outline, so that the two differ in light and dark as well as in hue. No color that tells the
player something is violet (`src/palette.gd`), so it borrows no meaning. It reads on brown brick, the gray steel of the power station, the dark poster
and the truck. On the dark poster its outline is nearly lost and the fill does the work; on the truck it stands out more than the pink,
whose pale outline is close to the truck's paint in lightness. At dusk everything on the street is darkened toward blue, the lilac with
it.

**Tried and left**, each on the wall, the posters and the truck:

- Violet in pale yellow (`7b4bb5`, `d6dc9a`): a pale yellow rim round a shape is what the game draws round a thing that costs her.
- Lime in plum (`a6d04a`, `3d2a52`): the most visible of all, and the nearest to the green of a traffic light.
- Turquoise in plum (`45b8a4`, `4a2350`): near the blue of the arrows.
- A brighter lilac (`b48be0`): it glowed on the street more than anything else there.

## The drawing

- **Two layers on one canvas.** The outline is the same way of the can, sprayed broader, and is drawn first with its drips; the fill is
  drawn over it with its own. So a drip of the fill runs down over the outline and past it. Each layer drips in two to four places.
- **The edge** is uneven, since the line is laid in short pieces of unequal breadth, and has a faint mist round it.
- **The closed eye is neither of its two drawings as it stands.** It has the second's four lashes and the first's plain thin lid. With
  three lashes as fat as the fill and outline need, the first read as a horned head; the second's thick lid filled up and read as a
  comb. On the wall the lashes are three quarters as broad as the lid.
- **On a wall and a poster** a piece is up to 38 by 34 pixels with its outline, its mist and its drips, so it reaches over the edges of
  a poster, which is 20 by 22. One size serves both. The fill is 3 pixels broad, the eye's lashes 2.25, the outline 1.5 on either side.
- **On the truck** it is a drawing of its own, about 19 by 14 without the drips, four fifths of the 24 by 18 first shown. The fill is 2
  pixels broad, the outline 1.1. At least one pixel of blue-gray is left on every side, and no drip runs over a wheel, the door or
  its window.
- **Heading west** the picture is mirrored, sign and all. The sprout's larger leaf and the birds then point the other way; none of the
  three has a right way round.

**How they read, as the builder sees it.** On a wall all three read at the size on screen. Over a poster the sprout hides most of the
sheet, the birds tangle with the leader's face, and the eye lies best. On the truck the sprout is plain and the birds and the eye are
at the limit: somebody who has seen them on a wall knows them, and by itself the eye can be a claw. Larger is not possible beside the
door; fewer strokes would be another sign.

**Beside the marks that mean something** (`told-apart.png`): a danger is a small filled triangle or a thin rim in pale yellow, orange or
red, and a chalk mark is one thin pale line on the alley's floor, which also holds for the five candidates for a new one (pull request
2279). A piece is fat, has two colors and drips, and stands on a wall. The pale green outline is a grayer green than the touched
chalk mark's.

## What it costs in the game

- **Twelve pictures**, three signs by two layers by two sizes: 34 KiB of pixels trimmed, before the space between pictures on a page.
  Six go on the `buildings` page, with the posters, and six on the `events` page, with the delivery van.
- **Two draws a tag**, each from the page that the wall or the van is drawn from already. A building's front is drawn again only when it
  changes.
- **The tint needs no new code and no shader**: `FrontDrawer.paint()`, which draws a picture on a building's front, and
  `Sprites.draw_standing()`, which draws a car's body, both take a color. What is new is the list of pairs, the choice of one for each
  tag, and the two layers drawn after the van's body.
- **A third pair is two more colors and no picture.** Six finished pictures in color for each size would be twelve too, with one draw a
  tag, and a third pair would add six.

## Not tried

- Any of it in a run of the game; the light of the later days; whether a policeman minds a sprayed poster.
- Tags that overlap, or a size between the two; a piece turned a little; the sign on the notices with pale paper.
- The truck's slanted views, which the game does not show.
