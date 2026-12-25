# A scar asks whether its street is shut

**A finding of the assistant's**, open to the player's overturn.

**What the player gets:** a barricade an earlier day left does not show between the feet of a crane that shuts that street today.

**What happens:** `DawnScars` (`src/events/model/dawn_phases/dawn_scars.gd`) stands an earlier day's mark again where it was, asking only whether it covers a tile a route runs along or the street she starts on (`DawnContext.keeps_the_routes()`), never whether its street is closed that day. So a barricade can stand under a crane: it takes act IV, the barricade's first, and a crane on a later day in the same street, so it is rare, and she cannot reach it. Seen with a barricade left on day 4 in the street of the crane of seed 4242, which on day 5 showed under the truck; the reviewer forced the case, and how often a day does it by itself is not counted. Nothing in that phase spares the roadworks, the crash or the rubble of a fallen house front either; the crane covers more ground.

**What it is:** the phase asks whether the mark's street is shut that day before it stands it, so that nothing is moved or taken away afterwards. What else it spares (the roadworks, the crash, the rubble) is settled with the count.

**Checks:** over cities and days of act IV, no mark of an earlier day stands on a closed street's ground. **events** and **city** govern the files.
