# The raid's car and a car of the crowd keep apart

**Seen** (on `main`): while the night raid's car drives back and forth before her door, a car of the crowd in the same lane lies in it for a while.

**How often:** 1.8 s of 70 s on day 10 of seed 4242; 1.4 s before the car had its real size. Other cities are not counted.

**Replay:** `tools/run.sh --seed 4242 --day 10` and walk out of sight of her door, which sets the raid off, then come back. The review's count set the raid off at once, with a probe that is not checked in.

**To find out:** which of the two cars fails to look, and the count over many cities. **The fire truck's change does not settle this** (branch `feature-golden-pelican-the-fire-truck-at-real-size`): it makes the crowd's cars give way to an event's car longer than 128 px, the engine, and not to the raid's car, which is 85.5 px; what it builds is the neighbor to reuse.

**Done when:** the two are never inside each other, over many cities, and neither stands for good.

**Proposed, not asked for:** the crowd's cars keep behind the raid's car as they keep behind one another.
