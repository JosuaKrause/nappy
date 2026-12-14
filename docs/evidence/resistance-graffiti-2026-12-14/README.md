# The resistance's graffiti in two colors, four pairs of them

Evidence for the resistance's graffiti (inbox #2273, answered in inbox #2284, #2291 and #2301): the sprout, the closed eye and the two birds as spray
pieces with a fill and an outline, in four pairs of colors. Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** Each sign holds a fill at least 2 pixels broad inside an outline of another hue, with two drips or more of each color, at the
size the game would draw it on a wall and over a poster, and the sprout also on the side of the delivery truck. Both layers are flat
white and take any tint, so a pair of colors is two numbers and no new picture.
**Limits.** The pictures are put together from the art as the game's code stands it, and not captured from a run. How well a sign reads
was judged on these pictures by the builder alone, and by nobody at play.

## What the player has said

Inbox #2273: "graffitis we can use multiple versions. the sprout, birds, and eye I like. for the van maybe scale it down a tad".
"for graffiti's can we get different two color versions (use the same approach as with coloring cars). graffitis with outlines like the
original one on the van and then two color pairs", "for variety". "the color droops can come from each color in multiple places just
make the inner color droop draw over the outer one".

Inbox #2284, on the first round: "the two color combinations so far work. on the wall make the graffiti a bit smaller. also add another
two combinations". Then: "actually the purple one looks like the darker purpler is shaded purple making it look like a modeled
sculpture let's avoid that", and "should not be the same hue with different lighting". On the second round, of lilac in green: "purple
in green is a bit hard on the eyes".

Inbox #2291, of the truck: "let's not use the eye on the truck". Inbox #2301, of the four pairs as they are here: "new graffiti colors are
good".

## What is in the folder

Everything is in the game's own pixels; nothing is finer. The first round is the folder at `d27c4738baf1df3352c561212bf3cfc8ba0be5ca`,
the second at `f4cd4128db667bd6606a7fec73999b80d84c9c47`.

- `four-pairs.png`: the three signs in the four pairs on a wall and over the two posters, and the sprout on the truck heading east and
  west, twice the size on screen. `four-pairs-on-screen.png`: the same at the size on screen, each sign over both posters.
- `street-and-truck.png`: one street at the size on screen, before any task and with three tags and a sprayed truck.
- `purples.png`: three calm pairs with purple, of which violet in sand is taken.
- `other-hues.png`: pairs that bring another hue, beside two of the second round.
- `left-out.png`: what is turned down, the player's two first.
- `truck-signs.png`: the sprout, the eye, two birds and one bird on the truck.
- `sprout-then-and-now.png`: the first round's sprout beside the one of now, in every pair, on the wall and the truck.
- `size-then-and-now.png`: the first round's size on a wall and over the posters, and the size now.
- `layers-and-tints.png`: the two layers of every piece as they are in the files, and tinted one over the other.
- `grounds-day-and-dusk.png`: the four pairs on all six colors of wall, a burnt building, the power station, both posters and the truck.
- `among-the-marks.png`: one look of each pair beside today's chalk mark, the carets, the colors of the rim and the arrows, and a shut
  shop with the scribble it has today.
- `layers/`: the eight SVGs, an outline and a fill for each sign on a wall and for the truck's sprout.
- `spray.py` writes the SVGs; the ways the can goes and the places of the drips are in it. `sheets.py` makes the pictures.
- `numbers.json`: the size of every layer, what shows of every drip, how many pieces a sign is; and for every pair, the left ones too,
  how far fill and outline are apart in hue and lightness, how strong each is, and which color that means something is nearest.

Footprint: 24 files, 1 MB.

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

Hues are degrees on the color circle, where 180 is the opposite side. Lightness goes from 0, black, to 100, white.

| | fill | outline | hues apart | lightness | lightness apart |
|---|---|---|---|---|---|
| pink in pale green | `c4708f` | `9fcab0` | 166 | 57, 78 | 20 |
| violet in sand | `5a4580` | `d2a684` | 125 | 34, 71 | 37 |
| peach in dark teal | `e89f80` | `1f474a` | 166 | 72, 28 | 44 |
| dark green in rose | `2f6b50` | `e8a9c0` | 175 | 41, 76 | 35 |

The pink pair is the one of the first sprayed truck, from its script (`boxy_truck.py` at `cfc32e6bdaffb5c17d5aa5ed3616647dd8243a88`),
and the player said yes to it first. The other three are the builder's, and **the player said yes to all four**.

**What makes a pair calm.** The player found lilac in green hard on the eyes. Its two colors are both strong and 12 apart in lightness, so
the edge between them shimmers. In the three picks fill and outline are 35 or more apart, and at most one of them is strong. The pink
pair is the closest of the four, at 20; its green is pale, and the player has seen it and said yes.

**Variety.** The fills are a pink, a violet, a peach and a green, three in a light outline and one in a dark one. The dark green in rose is
the pink pair's two hues changed round.

**No outline reads as the fill's shadow**, looked at in hard pixels enlarged and at the size on screen. Each layer is one white, and
between fill and outline there is no pixel of a color in between. The only soft pixels are a faint mist outside the outline.

**On the truck** (paint `6b7a8c`), contrast of lightness: the pale green outline stands out (2.4:1) and the pink fill is as light as the
paint (1.3:1). The rose outline stands out (2.3:1), its green fill less (1.4:1). Violet (1.8:1) and sand (2.0:1) both do, and so do
peach (2.0:1) and dark teal (2.3:1).

**On the walls** the dark green fill is as light as the first brown brick (1.0:1) and the violet is near it (1.3:1); their light outlines carry
the sign (3.2:1 and 2.8:1). The dark teal is faint on that brick (1.6:1) and nearly lost on the dark poster, where the peach carries the
sign. At dusk all four darken toward blue and are still told apart.

**How near to a color that means something** (a distance as the eye sees it, in `numbers.json`; the larger, the further): the pale green is 13
from the touched chalk mark's, a grayer green than that. Of the three picks the nearest are the dark teal, 19 from the dark poster's
black, and the sand, 22 from the posters' cream.

**The others**, each on the wall, the dark poster and the truck:

- **Lilac in plum** (`a985d0`, `4a2a6e`), turned down by the player: one purple that looked shaded. The two hues are 1 degree apart.
- **Lilac in green** (`a985d0`, `2f8460`), turned down by the player: hard on the eyes.
- **Turquoise in wine red** (`48a99a`, `5b2340`): nothing speaks against it; four pairs were asked for.
- Lime in purple (`9fbe50`, `74307a`), of the second round: the strongest two colors together, and the lime
  is the nearest of all fills to a traffic light's green (26).
- Turquoise in peach (`48a99a`, `ecb9a8`): lively, but 16 apart in lightness, toward lilac in green.
- Rust in pale blue (`9c4a2c`, `a9c6d6`): 20 from the red caret and 13 from the blue arrow.
- Gray lilac in near black (`a99ac0`, `1d3538`): 18 from the blue arrow and 11 from the dark poster's black, and dull on the street.
- Gray lilac in off-white (`a99ac0`, `ece6ea`): 8 from the chalk mark's white.
- Violet in pale yellow (`7b4bb5`, `d6dc9a`): 11 from the pale rim that the game draws round a thing that costs her.
- A brighter lime in plum (`a6d04a`, `3d2a52`): the strongest color of all, and 29 from a traffic light's green.

## The drawing

- **Two layers on one canvas.** The outline is the same way of the can, sprayed broader, and is drawn first with its drips; the fill is
  drawn over it with its own. So a drip of the fill runs down over the outline. On a wall a sign has three or four drips of each color,
  on the truck two of each.
- **The edge** is uneven, since the line is laid in short pieces of unequal breadth.
- **The sprout** has a larger leaf that stands up, a smaller one lower down, and a stem. On a wall it stands on one short stroke of
  ground; on the truck there is no ground. The first round's had two even leaves over two ground strokes as fat as they were, and in
  its outline it was a butterfly or a bow: it is turned down. **In pull request 2276 the sprout comes up through a broken bar**, the foot
  of the regime's emblem; here the ground is one whole stroke, since the two pieces were the butterfly's lower wings.
- **The closed eye is neither of its two drawings in pull request 2276 as it stands.** It has the second's four lashes and the first's
  plain thin lid, since in fat lines the first read as a horned head and the second as a comb.
- **The two birds are two**: their outlines do not touch, and no drip joins them.
- **On a wall and over a poster** a sign is 26 by 26 pixels (the sprout), 30 by 20 (the eye) and 30 by 25 (the birds) without its
  drips and mist. Its whole picture is about five sixths of the first round's each way. One size serves both. The fill is 2.5 pixels
  broad, the eye's lashes 2, the outline 1.4 on either side. A sign still reaches over the edges of a poster, which is 20 by 22, and
  more of the sheet shows than in the first round.
- **On the truck there is the sprout alone**, a drawing of its own, 16 by 14 pixels without drips. The fill is 2 pixels broad, the outline
  1.1. Every pixel of it, the mist too, lies on the blue-gray side, and none on a wheel, the door or its window.
- **Heading west** the picture is mirrored, sign and all. The sprout's larger leaf then points the other way, which is as right.

**How they read, as the builder sees it.** On a wall all three read at the size on screen. Over a poster the sprout leaves a side of the
sheet in sight, the eye lies best, and the birds tangle with the leader's face. On the truck the sprout is a small plant.

**Why no other sign is on the truck** (`truck-signs.png`): the eye is out by the player's word. That the birds are not there either is the
builder's pick, open to the player's overturn. They were tried again. Two small ones
are two mustaches or a scribble. One bird as large as the side allows is a bird to who knows it, and a letter M to who does not; it
is also no longer this sign, which is known by there being two, and comes nearer to the one gull of a real party.

**Beside the marks that mean something** (`among-the-marks.png`): a danger is a small filled triangle or a thin rim in pale yellow,
orange or red. A chalk mark, today's and the candidates for a new one in pull request 2279, is one pale color with no outline in a
second color and no drips, on the alley's floor. A piece has two colors and drips, and stands on a wall or a truck.

## For whoever builds it

- **The closed eye is never drawn upside down**: turned over it is a rising sun, a real party's sign. **The two birds are never turned a quarter**: they
  become two bent strokes side by side.
- The real signs that the sprout and the birds come near, two leaves of a party in Tamil Nadu and the gull of a party in Spain, are in
  the README of `docs/evidence/resistance-logo-2026-12-14/`.
- A tag over a poster is drawn after `Building._draw_posters()`, which puts the posters on the front.

## What it costs in the game

- **Eight pictures**: three signs by two layers for walls and posters, and the sprout's two layers for the truck. 19 KiB of pixels trimmed,
  before the space between pictures on a page. Six go on the `buildings` page, with the posters, and two on the `events` page, with the
  delivery van.
- **Two draws a tag**, each from the page that the wall or the van is drawn from already. A building's front is drawn again only when it
  changes.
- **The tint needs no new code and no shader**: `FrontDrawer.paint()`, which draws a picture on a building's front, and
  `Sprites.draw_standing()`, which draws a car's body, both take a color. What is new is the list of four pairs, the choice of one for
  each tag, and the two layers drawn after the van's body.
- **Another pair is two more colors and no picture.** Finished pictures in color, with one draw a tag, would be sixteen for four
  pairs, and four more for each pair after them.

## Not tried

- Any of it in a run of the game; the light of the later days; whether a policeman minds a sprayed poster.
- Tags that overlap, or a size between the two; a sign turned a little; the sign on the notices with pale paper.
- The truck's slanted views, which the game does not show.
