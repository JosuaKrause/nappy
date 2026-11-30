priority: next

# misty-beaver — A car on the spine gives way to somebody at the kerb on one city only · filed 2026-11-29

**The defect.** "a car on the spine does not give way to somebody at the kerb" (`_test_a_main_road_is_kept_by_its_lights` in `tests/crowd_rig.gd`) passes on city 4242 only. On main it fails on every city from 4243 to 4251: the tested car drops from 157 or 172 px/s to a stop within the case's two seconds. Either the car stops for something the case does not control (a light, a car ahead), or main-road traffic gives way at a crossing on most cities, which the design says it does not (the light is the contract); the review of pull request 1853 (golden-sparrow, one street then four) confirmed it on main.

**Read as:** find which, and either hold the case's cars clear of what stops them or fix the traffic, so the case holds on every city.

**Proposed, not asked for:** the band `next`, the filer's reading; the crowd and traffic skill's fairness contract is what a main-road car that gives way would change.
