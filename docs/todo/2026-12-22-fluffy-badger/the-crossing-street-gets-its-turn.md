# The crossing street gets its turn

**What happens:** at a junction with no traffic light, cars of one street stand 12 s and longer because the other street's cars keep coming. A car is asked for the right of way only while the junction is empty, so a steady line on one street keeps the other out. Measured with her far away, over three days of 40 s each: 8 stands of 12 s or more, the longest 29 s (21 and 40 s before pebbly-gecko). Over six whole days: 101 of 12 s or more, 23 of 20 s or more and 5 of 40 s or more, the longest 49 s. Those five are one queue of four cars, twice, at a junction whose far side was full of a queue that hardly moved (seed 5150, day 7, at 1936, 2740), so there the wait is for room beyond and not for a turn.

**Not looked into yet:** what the queue beyond that junction stood for.

**What it should do:** a car that has waited its turn at a junction gets it, however many come on the other street.

**Files:** `src/crowd/crowd.gd`, `src/crowd/car_strategy.gd`, and the suites of the crowd's junctions; **crowd-traffic** governs them. **Check:** `tests/probes/plush_lark_cars_at_crosswalks.gd`, with her far away, before and after: the stands of 12 s and more; that no two cars are inside each other in a junction; and that no other queue stands longer for it.
