# The checks of the door hold at any frame rate

**Where:** `_check_her_door_opens_and_shuts()` in `tests/test_main.gd`, run for day 3 and day 4. Two of its checks, that the day's clock holds still while the door stands open and that the street moves on behind it, want more than 3 drawn frames read before she is shown (`clock.size() > 3`, `street.size() > 3`). The door stands open for half a second (`DoorOpening.OPEN_SECONDS`), so a machine that draws slowly gives fewer frames and both fail together, with the clock and the street as they should be.

**What it takes:** checks that ask what they are for, the clock held and the street moving, and not how many frames were drawn in that half second.

**Proposed** (the assistant's): that the readings are taken on the physics ticks, or that the beat is stepped by the test and not by real time, whichever **writing-tests** allows with the seams that are there. Lowering the 3 alone is the plainer alternative; it fails again on a slower machine.

**What is judged:** the suite passes several times over with other work running, and each check still fails when the clock runs or the street stands still.
