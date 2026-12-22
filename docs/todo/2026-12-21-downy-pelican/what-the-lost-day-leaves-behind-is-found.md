# What the lost day leaves behind is found

**What to do:** play a day that ends in a loss, then the next in the same run of the game, and the same next day on its own from the same saved state; find the first moment and the first thing in which the two differ. Then the cause: a value kept in an object that outlives the day, a random draw taken before the day is seeded, or the order in which things are built.

**Where to begin:** `tests/probes/snowy_ferret_same_days.gd`, which pull request #2533 brings. It plays its one charged day, which ends in a loss, last, so that this does not show; with a day booted after it, it does. Its header says so. The game's own way from a lost day to the retry is then looked at too, since that is what the player meets.

**Built when:** the two are the same line for line, with a test that fails without the cure. If what differs is nothing she can meet and costs too much to cure, the record says what it is and the probe keeps its order.

**Waits for:** pull request #2533, for the probe.
