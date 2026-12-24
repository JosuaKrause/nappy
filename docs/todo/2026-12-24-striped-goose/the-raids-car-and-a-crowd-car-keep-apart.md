# The raid's car and a car of the crowd keep apart

**Seen** (on `main`): while the night raid's car drives back and forth before her door, a car of the crowd in the same lane lies in it for a while.

**How often:** 1.8 s of 70 s on day 10 of seed 4242; 1.4 s before the car had its real size. Other cities are not counted.

**Replay:** `tools/run.sh --seed 4242 --day 10` and walk out of sight of her door, which sets the raid off, then come back. The review's count set the raid off at once, with a probe that is not checked in.

**To find out:** which of the two cars fails to look, and the count over many cities. **Asked again after the fire truck's change lands** (branch `feature-golden-pelican-the-fire-truck-at-real-size`), which makes the crowd's cars and an event's car know of each other.

**Done when:** the two are never inside each other, over many cities, and neither stands for good.

**Proposed, not asked for:** the crowd's cars keep behind the raid's car as they keep behind one another.
