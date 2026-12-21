# The stroller's wheels turn by the ground they cover

**Proposed, not asked for** (the filer's proposal): the player asked for no sliding feet; the wheels beside those feet slide too, and this item fixes them.

**What the player gets:** pushing the stroller, its wheels turn as far as the ground under them asks, so they do not slide over the paving.

**What there is today.** The stroller's wheels turn as the crowd's cars' do (`RollingWheels`, `src/visuals/rolling_wheels.gd`, called from `src/player/pushing_figure.gd`): three pictures, each a third of the way from one spoke to the next, one taken every 8 px of ground, and not the road a wheel truly covers. So they turn about a quarter of a turn where they should turn about once, and going north they do not turn at all (the assistant's finding and figures, pull request #2504).

**What it replaces, or what limits it.** That slow turning is deliberate: a picture is drawn again at most once a tick, and a wheel turned by the road it truly covers moves more than half a spoke in a tick at a run, which reads as flicker or as rolling backward. The stroller's use of `RollingWheels` is what this item replaces, as far as that limit allows: at walking pace and at a run it is shown how close to the true turn a wheel reads as rolling forward, with more pictures or with wheels drawn with fewer spokes. Going north and south the pictures show nothing of a wheel's inside (`SEEN_FROM_AN_END`), so what turns there is a picture question. The crowd's cars keep `RollingWheels` as it is.

**The player's words it keeps:** the header of `RollingWheels` records their "if you draw the spokes they need to be turning".

**What is judged:** by the player, in the game: whether the wheels still slide, and whether they ever seem to roll backward.
