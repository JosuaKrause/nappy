# It waits before the junction

**What happens:** a car on an ordinary street gives way to her when she is on the crosswalk on the far side of a junction. It stops short of that crosswalk's paint, and that is inside the junction, where it stands across the other street's way. In the walk the record freckled-swan describes, over a street at a crosswalk, cars stand 312 car-seconds in a junction.

**What it should do:** a car that can still stop before the junction waits there while she is on the far crosswalk, as an event's car does already (`GiveWay.waits_past_the_box()`). One that is in the junction when she steps out stops short of her, as today.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/crowd.gd`, and the suites of the crowd's junctions; **crowd-traffic** governs them. **Better after** pull request #2551, which changes the same files. **Check:** the same walk, how long a car stands in a junction before and after; that she is given way to as early as today; and that no queue stands longer for it.
