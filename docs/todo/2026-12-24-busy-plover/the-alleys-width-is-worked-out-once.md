# The alley's width is worked out once

**What there is** (`src/routes/seal_planner.gd`): `_seal_alley_mouths()` gives what fills a sidewalk a width of `2.0 * alley_mouth_body_reach()`, the alley's width, and `_filling_from()` sets that width again from the size of the mouth's row of tiles. The two agree today; nothing holds that they do.

**Proposed, not asked for:** one of the two goes. It can ride along with the next change to the seals.

**Built when:** one place says how wide a filled alley mouth is, and every seal stands where it did.
