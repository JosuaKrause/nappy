# The resistance's graffiti in two colors, four pairs of them

Evidence for the resistance's graffiti (inbox #2273, answered in inbox #2284): the sprout, the closed eye and the two birds as spray
pieces with a fill and an outline, in four pairs of colors. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each sign holds a fill at least 2 pixels broad inside an outline of another hue, with two drips or more of each color, at the
size the game would draw it on a wall, over a poster and on the side of the delivery truck. Both layers are flat white and take any
tint, so a pair of colors is two numbers and no new picture.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How well a look reads
was judged on these pictures by the builder alone, and by nobody at play.

## What the player has said

Inbox #2273: "graffitis we can use multiple versions. the sprout, birds, and eye I like. for the van maybe scale it down a tad".
"for graffiti's can we get different two color versions (use the same approach as with coloring cars). graffitis with outlines like the
original one on the van and then two color pairs", "for variety". "the color droops can come from each color in multiple places just
make the inner color droop draw over the outer one".

Inbox #2284, on the first round: "the two color combinations so far work. on the wall make the graffiti a bit smaller. also add another
two combinations". Then: "actually the purple one looks like the darker purpler is shaded purple making it look like a modeled
sculpture let's avoid that", and "should not be the same hue with different lighting".

## What is in the folder

Everything is in the game's own pixels; nothing is finer. The first round is the folder at `d27c4738baf1df3352c561212bf3cfc8ba0be5ca`.

- `looks.png`: the three signs in the four pairs on a wall, over the two posters and on the truck, twice the size on screen.
- `looks-on-screen.png`: the same at the size on screen, each sign over both posters, and the truck heading west too.
- `street-with-four-pairs.png`: one street at the size on screen, before any task and with three tags and a sprayed truck.
- `sprout-old-and-new.png`: the first round's sprout beside the one of now, in every pair, on the wall and the truck.
- `old-and-new-size.png`: the first round's size on a wall and over the posters, and the size now.
- `lilac-outlines.png`: three outlines for the lilac. `turned-down.png`: the other pairs left, with the reason.
- `both-layers.png`: the two layers of every piece as they are in the files, and tinted one over the other.
- `every-ground.png`: the four pairs on all six colors of wall, a burnt building, the power station, both posters and the truck, by day
  and at dusk.
- `beside-the-marks.png`: one look of each pair beside today's chalk mark, the carets, the colors of the rim and the arrows, and a shut
  shop with the scribble it has today.
- `layers/`: the twelve SVGs, an outline and a fill for each sign, for a wall and for the truck.
- `spray.py` writes the SVGs; the ways the can goes and the places of the drips are in it. `sheets.py` makes the pictures.
- `numbers.json`: the size of every layer, what shows of every drip, how many pieces a sign is, and how far the colors are from each
  other and from the ones that mean something.

Footprint: 26 files, 0.8 MB.

## Making it again

Source revision: the walls, posters, tiles, people, cars and scripts are the ones at `152e8cf8e6f6c5b94ce3dac9ce513337c93b6c74`. The truck is the model at
`d5a8a43772c0559c54791cc88c4c2efe7fc01ef1`, reachable through `refs/pull/2269/head`; Blender 5.2.5 LTS, with no window. The signs are
the ones at `6c02053bc0d1ed63d179a19e73f675c56d2f4ca4`, reachable through `refs/pull/2276/head`, drawn again for these sizes. The first
round is reachable through `refs/pull/2281/head`. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/resistance-graffiti-2026-12-14
git worktree add --detach "$SCRATCH/model" d5a8a43772c0559c54791cc88c4c2efe7fc01ef1
(cd "$SCRATCH/model" && blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/brisk-toad-boxy-delivery-truck-2026-12-14/boxy_truck.py -- --out "$SCRATCH/truck" --side clean)
git archive d27c4738baf1df3352c561212bf3cfc8ba0be5ca $HERE/layers | tar -x -C "$SCRATCH"
uv run python $HERE/spray.py --out $HERE/layers
uv run python $HERE/sheets.py --truck "$SCRATCH/truck" --before "$SCRATCH/$HERE/layers" --scratch "$SCRATCH/renders" \
    --out "$SCRATCH/pictures"
```

Two runs of the two scripts wrote the same files byte for byte.

## The colors

Hues are degrees on the color circle, where 180 is the opposite side.

| | fill | outline | their hues | apart |
|---|---|---|---|---|
| pink in pale green | `c4708f` | `9fcab0` | 338, 144 | 166 |
| lilac in green | `a985d0` | `2f8460` | 269, 155 | 114 |
| dark green in rose | `2f6b50` | `e8a9c0` | 153, 338 | 175 |
| lime in purple | `9fbe50` | `74307a` | 77, 295 | 142 |

The pink pair is the one of the first sprayed truck, from its script (`boxy_truck.py` at `cfc32e6bdaffb5c17d5aa5ed3616647dd8243a88`),
and the player said yes to it. **The lilac's outline and the last two pairs are the builder's picks, open to the player's overturn.** Two
pairs have a light outline and two a dark one. The four fills are four hues, and so are told apart before the outlines are looked at.

**No outline reads as the fill's shadow**, looked at in hard pixels enlarged and at the size on screen. The lilac and its green are
nearly alike in lightness (1.5:1), so nothing there looks lit and unlit. The paint is flat too: each layer is one white, and between
fill and outline there is no pixel of a color in between. The only soft pixels are a faint mist outside the outline.

**On the truck** (paint `6b7a8c`), contrast of lightness: the pale green outline stands out (2.4:1) and the pink fill is as light as the
paint (1.3:1). The rose outline stands out (2.3:1), its dark green fill less (1.4:1). Lime (2.1:1) and its purple (2.0:1) both do. The
lilac is the quietest: 1.5:1, in a green as light as the paint (1.0:1), so it stands out by hue alone.

**On the walls** the dark green fill is as light as the first brown brick (1.0:1), and its rose outline carries the sign. On the dark poster
the purple outline is nearly lost (1.7:1) and the lime carries it. At dusk all four darken toward blue and are still told apart.

**Turned down**, each on the wall, the dark poster and the truck (`turned-down.png`, `lilac-outlines.png`):

- **Lilac in plum** (`a985d0`, `4a2a6e`), by the player: it looked like one purple, shaded, on a modeled sculpture.
- Lilac in pale lime (`d3dfa0`) and violet in pale yellow (`7b4bb5`, `d6dc9a`): a pale yellow rim round a shape is what the game draws
  round a thing that costs her.
- Lilac in brown (`6b3a24`): the outline is lost on the brick.
- A brighter lime in plum (`a6d04a`, `3d2a52`): nearer to the green of a traffic light. The lime of now is yellower and duller.
- Turquoise in wine red (`48a99a`, `5b2340`) and in peach (`48a99a`, `ecb9a8`): near the blue of the arrows.

## The drawing

- **Two layers on one canvas.** The outline is the same way of the can, sprayed broader, and is drawn first with its drips; the fill is
  drawn over it with its own. So a drip of the fill runs down over the outline. On a wall a sign has three or four drips of each color,
  on the truck two of each.
- **The edge** is uneven, since the line is laid in short pieces of unequal breadth.
- **The sprout** has a larger leaf that stands up, a smaller one lower down, and a stem. On a wall it stands on one short stroke of
  ground; on the truck there is no ground. The first round's had two even leaves over two ground strokes as fat as they were, and in
  its outline it was a butterfly or a bow: it is turned down.
- **The closed eye is neither of its two drawings in pull request 2276 as it stands.** It has the second's four lashes and the first's
  plain thin lid, since in fat lines the first read as a horned head and the second as a comb. On the truck it has three short lashes.
- **The two birds are two**: their outlines do not touch, and no drip joins them.
- **On a wall and over a poster** a sign is 26 by 26 pixels (the sprout), 30 by 20 (the eye) and 30 by 25 (the birds) without its
  drips and mist. Its whole picture is about five sixths of the first round's each way. One size serves both. The fill is 2.5 pixels
  broad, the eye's lashes 2, the outline 1.4 on either side. A sign still reaches over the edges of a poster, which is 20 by 22, and
  more of the sheet shows than in the first round.
- **On the truck** it is a drawing of its own, 16 to 19 pixels broad and 13 to 16 high without drips. The fill is 2 pixels broad, the
  outline 1.1. Every pixel of it lies on the blue-gray side, and none on a wheel, the door or its window.
- **Heading west** the picture is mirrored, sign and all. The sprout's larger leaf and the birds then point the other way; none of the
  three has a right way round.

**How they read, as the builder sees it.** On a wall all three read at the size on screen. Over a poster the sprout leaves a side of the
sheet in sight, the eye lies best, and the birds tangle with the leader's face. On the truck the sprout is a small plant, and the birds
are two bent strokes that somebody who has seen them on a wall knows. **The eye does not read there**: with four lashes it is a claw or a
comb, with three or two short ones a mustache, a bat or a cat's head. **The proposal is that trucks carry the sprout and the birds
only**; the best eye for the truck is in the pictures so that it can be judged.

**Beside the marks that mean something** (`beside-the-marks.png`): a danger is a small filled triangle or a thin rim in pale yellow,
orange or red. A chalk mark, today's and the candidates for a new one in pull request 2279, is one pale color with no outline in a
second color and no drips, on the alley's floor. A piece has two colors and drips, and stands on a wall or a truck. The nearest color is
the pale green outline, a grayer green than the touched chalk mark's.

## For whoever builds it

- **The closed eye is never drawn upside down**: turned over it is a rising sun, a real party's sign. **The two birds are never turned a quarter**: they
  become two bent strokes side by side.
- The real signs that the sprout and the birds come near, two leaves of a party in Tamil Nadu and the gull of a party in Spain, are in
  the README of `docs/evidence/resistance-logo-2026-12-14/`.
- A tag over a poster is drawn after `Building._draw_posters()`, which puts the posters on the front.

## What it costs in the game

- **Twelve pictures**, three signs by two layers by two sizes: 24 KiB of pixels trimmed, before the space between pictures on a page.
  Six go on the `buildings` page, with the posters, and six on the `events` page, with the delivery van. Without the eye on trucks it is
  ten.
- **Two draws a tag**, each from the page that the wall or the van is drawn from already. A building's front is drawn again only when it
  changes.
- **The tint needs no new code and no shader**: `FrontDrawer.paint()`, which draws a picture on a building's front, and
  `Sprites.draw_standing()`, which draws a car's body, both take a color. What is new is the list of four pairs, the choice of one for
  each tag, and the two layers drawn after the van's body.
- **Another pair is two more colors and no picture.** Finished pictures in color, with one draw a tag, would be twenty-four for four
  pairs, and six more for each pair after them.

## Not tried

- Any of it in a run of the game; the light of the later days; whether a policeman minds a sprayed poster.
- Tags that overlap, or a size between the two; a sign turned a little; the sign on the notices with pale paper.
- The truck's slanted views, which the game does not show.
