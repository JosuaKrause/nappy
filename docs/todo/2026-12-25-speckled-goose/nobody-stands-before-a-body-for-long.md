# Nobody stands before a body for long

**What the player gets:** nobody of the crowd stands still for seconds in front of something on their way.

**Found, not asked for** (by the builder of pull request #2799): on days booted and walked with her led to the farthest calm ground and back, a few people stand before a body for 3 to 12 s. Two spots were looked into, and in both the person had looked for a way round with the body already there:

- One is caught between bodies that shut each lane at another row (seed 7, day 2; the same without that pull request's change).
- The other has crossed a street toward a corner where a café stands, long after the last body changed, and the rule that keeps him on his line while he crosses (`LaneMover`) skips his look for a way round (seed 24757, day 3, 7.9 s; seen with that change only, though the café stands there without it).

**Proposed, not asked for** (open to the player's overturn): the two causes are each found again with the probe (`tests/probes/pebbly_ferret_bodies_change.gd`, which comes with that pull request) before either is changed; whoever cannot get by turns back.
