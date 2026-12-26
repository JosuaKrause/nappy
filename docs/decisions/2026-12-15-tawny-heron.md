# tawny-heron — Where the time of the game's tests goes · 2026-12-15

The first item of the entry: the fifteen heaviest suites, each timed twice and its work counted, and the game's own dawn beside the one of 2026-11-10. The tables, the probes and what was not measured are in `docs/evidence/tawny-heron-suite-time-2026-12-15/`.

**Found.**
- **Growing a day's routes** (`RouteTree.for_day()`) is about 1,040 of the fifteen suites' 2,390 seconds: 2,287 trees, about 0.45 s each, and half of those seconds go to a tree the same suite has already grown for the same city, day and state of the map.
- **Cities laid again** are 33 s. **Frames waited for** are nothing, but for 34 s in `test_main`.
- **The park cordon's sweeps** spend about 68 of 126 s on looking for the tapes and the officers at every tick, the tapes twice.
- **The game's dawn did not get slower as a whole**: about 0.82 s for the stages timed, against 1.52 on 2026-11-10. The gain is that the units are drawn as she nears them, so about half a second of drawing is moved into her walk and not gone. Three of its stages did: the day's routes, 459 ms against 155, most of it since the routes to a park end at the park's junction (6c6f90fbf, #1965), and the rest probably since no route runs beside another open park (#1968); the seals, 53 against 22, probably because the first of these places about twice as many (the record tiny-toad); laying a city, 357 against 298, most of it the second tutorial park (#1987).

**What follows.** The repeats, ranked by what they save, are the entry's next item: together an estimated 550 to 600 of the 2,390 seconds, with no seed, day, check or city dropped. Two were tried and gave the same counts: `test_scheduler_mouse_piles` 119 to 74 s, `test_routes_closures_c` 121 to 78 s. The slower routes are an entry of their own, crisp-puffin, since they are the game's and she waits for them.

**Not certain.** "The same tree" means the same inputs by the key the count used, proven only for the two suites that were changed. `test_park_cordon_seeds_b` and the other 395 suites were not timed.
