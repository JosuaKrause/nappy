# A roof runs up the wall behind it as far as its own house is high

Footprint: 5 files.

**What it shows.** tawny-rabbit: a low house that stands right before a higher one reads as built onto it. Its roof
goes up the wall behind it a floor for each floor of its own house, the floors above show with their windows, and it
has no raised edge there. Each picture is before on the left and now on the right, in the game's own drawing.

- `one-floor-before-one-two-three.png`: a shop of one floor before houses of one, two and three floors. A front of
  one floor has windows and no storefront in the game, so the shop shows none.
- `two-floors-before-one-two-three.png`: shops of two floors before the same three houses.
- `one-two-three-before-three.png`: houses of one, two and three floors before one wide house of three.
- `a-street-in-play.png`: the block of a generated city whose houses stand highest over the ones before them, as it
  is met on day 3. The right part of the view.

**What it does not show.** The first three blocks are laid by hand on the generated city, in place of its own lots.
What stands on a roof is rolled over the roof's own size, so it differs between before and now where the size does.

**Where from.** Before: `0a3b7c85ae84b247f71976bad38fca65db493a68`. Now: `4b48e7621ccd13ef5fd65f259aa3d43c60b210bf`
of the branch `feature-tawny-rabbit-a-roof-ends-at-its-own-height`.

**How.** `tests/probes/tawny_rabbit_roof_heights.tscn`, the same rig on both, seed 4242, 1280x720, one crop per
block (its header has the command); the last with `SHADOWS_MODE=play --day 3 --player-view`.
