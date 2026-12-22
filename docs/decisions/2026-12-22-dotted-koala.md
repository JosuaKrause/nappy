# dotted-koala — The intro's camera follows the streets, and its last corner is square · 2026-12-22

dotted-koala's one item, in one pull request with pebbly-newt, tall-penguin and round-llama.

**The camera cut corners because the shot's line went from point to point**: the park's middle, the junctions of the tutorial route, her door. The first leg crossed the park slantwise and the last one her home's block.

**Now every leg runs along one axis** (`OpeningShot.line_for()`, `begin()`): out of the park straight across to the street beside it, along that street and the lesson streets, along her own street until level with her door, then straight to it, as the player asked (inbox #2579 in plush-magpie). In 120 cities no leg runs slantwise.

**The last corner is square, the ones at the junctions are rounded** (a quarter circle of 120 px), so the camera does not jerk there. The first clips had them all rounded, and the player asked for the turn at the end not to be smoothed (inbox #2588 in tiny-pelican). Shown a clip with rounded corners at the junctions and the square one at her door, they answered that it looks good (inbox #2601 in misty-hare). The plainer alternative, square corners all the way, is not taken.

**Chosen, open to the player's overturn:** that no leg anywhere is slantwise, the way out of the park included: the player named the home's block.

**What it costs:** the camera runs along half a block of the street beside the park, which is no lesson street (`docs/CITY.md` says so).
