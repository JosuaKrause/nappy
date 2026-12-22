# The crossing street gets its turn

**What happens:** at a junction with no traffic light, cars of one street stand 12 to 40 s because the other street's cars keep coming. A car is asked for the right of way only while the junction is empty, so a steady line on one street keeps the other out. Measured on the new streets (pull request #2511 with `main`), over three days of 40 s each with her far away: 21 stands of 12 s or more, the longest the whole 40 s. One of the cars stood 13 of its 40 s for an event's figure and not for the traffic.

**Not looked into yet:** whether it is so on `main`'s streets, and what #2551 leaves of it.

**What it should do:** a car that has waited its turn at a junction gets it, however many come on the other street.

**Files:** `src/crowd/crowd.gd`, `src/crowd/car_strategy.gd`, and the suites of the crowd's junctions; **crowd-traffic** governs them. **Better after** #2551 and plush-lark, which change the same files. **Check:** `tests/probes/plush_lark_cars_at_crosswalks.gd` on plush-lark's branch, with her far away, before and after: the stands of 12 s and more; that no two cars are inside each other in a junction; and that no other queue stands longer for it.
