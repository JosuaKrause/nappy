# A waiting car gets its turn

**What the player gets:** cars that wait at a crosswalk for people and then go, however busy the sidewalk is, and that do not wait for her while she stands somewhere near with no sign of crossing.

**The player's words it rests on:** "cars indefinitely stay at crosswalks because there are always people" and "I was standing far enough away that anyone reasonably would not expect me to cross" (inbox #2566 in fluffy-koala).

**What the design says today** (`docs/MECHANICS.md`, "The zebra is a negotiation"): traffic gives way at a crossing somebody is waiting at. It names no end to the wait.

**Not looked into yet:** which crosswalks it happens at, how long the waits are, on today's streets as well as on the trial's, and whether the people who hold the car are crossing, waiting, or only walking past the crosswalk's end. The last would be a fault of its own. **And whether they stand for her:** by the code a car waits for as long as she is within 56 px of the crossing along the street and within half a street's width across, which takes in places where nobody would expect her to cross.

**Proposed, not asked for** (the assistant's, open to the player's overturn): once a car has stood for some seconds, the people of the crowd who have not stepped off the curb yet wait and let it through, and then cross again. The plainer alternative is that fewer of the crowd cross where there is no light.

**What may not change:** a car gives way to her every time she is at the curb by the crosswalk or on her way to it, however long it has stood; a car never drives at somebody who is on the crosswalk; it stops at the line and not on the paint; the crosswalk stays the safe way over for her.

**The check:** how long cars stand at a crosswalk, over several crowds of some minutes and at the busiest act, before and after; that no wait grows without end; that her own crossings are given way to as early as today; and that no car stands for her where she is near and not about to cross. **crowd-traffic** governs the files (`src/crowd/car_strategy.gd`, `walker_strategy.gd`, `crowd.gd`).

**What is judged:** by the player, at a busy crosswalk.
