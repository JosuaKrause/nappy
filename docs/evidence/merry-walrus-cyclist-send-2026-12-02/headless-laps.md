# Headless laps of the cyclist's sending ask

Throwaway timing, applied to a disposable checkout of each tree and never committed: `EventDirector._has_a_route_while_its_badge_is_up()` timed whole and in parts (`enum` the spots' enumeration, `ask`, `just` and `loop` the three parts of `PendingWarning._down_her_line()` summed over the spots, `route` the route down her line and its `Navigator.trim()` summed over the spots, `spots` how many were asked, `cands` the places tried), and `Navigator.trim()` counted (`whole_clear` legs open whole, `halved` legs cut by the halving search and `halve_us` its time, `zero` legs cut to nothing). All times in microseconds. `--seed S --day D --route mark,task,calm,home --invincible --no-title --no-focus-pause --no-save --frame-record --player-view --after 60`, headless, one run each, one Godot at a time, lines copied from the runs' output; `pf` is the physics frame the ask was made in. The change's `route` is the route and `Navigator.keeps_a_leg()`; its `trims` are the other `trim()` calls of the same ask's tick (the sent route's own).

## day 11 seed 67, main

```
[LAP] badge ask pf=713 ok=true { "ask": 190, "just": 73, "loop": 1230, "cands": 323, "route": 8853, "spots": 69, "enum": 394, "total": 10864, "asks": 0 } { "trims": 70, "whole_us": 1782, "whole_clear": 35, "halve_us": 6855, "halved": 35, "len_sum": 18858, "zero": 0 }
```

## day 11 seed 67, change

```
[LAP] badge ask pf=713 ok=true { "ask": 191, "just": 74, "loop": 1232, "cands": 323, "route": 555, "spots": 69, "enum": 398, "total": 2580, "asks": 0 } { "trims": 1, "whole_us": 36, "whole_clear": 1, "halve_us": 0, "halved": 0, "len_sum": 0, "zero": 0 }
```

## day 14 seed 4242, main

```
[LAP] badge ask pf=1123 ok=false { "ask": 35, "just": 16, "loop": 89, "cands": 13, "route": 833, "spots": 7, "enum": 624, "total": 1628, "asks": 0 } { "trims": 9, "whole_us": 383, "whole_clear": 5, "halve_us": 881, "halved": 4, "len_sum": 2189, "zero": 1 }
[LAP] badge ask pf=1163 ok=false { "ask": 155, "just": 66, "loop": 1602, "cands": 275, "route": 9771, "spots": 34, "enum": 820, "total": 12518, "asks": 0 } { "trims": 35, "whole_us": 1775, "whole_clear": 15, "halve_us": 8532, "halved": 20, "len_sum": 14564, "zero": 1 }
[LAP] badge ask pf=1200 ok=false { "ask": 8, "just": 4, "loop": 46, "cands": 6, "route": 127, "spots": 1, "enum": 723, "total": 924, "asks": 0 } { "trims": 2, "whole_us": 81, "whole_clear": 0, "halve_us": 684, "halved": 2, "len_sum": 1458, "zero": 1 }
```

## day 14 seed 4242, change

```
[LAP] badge ask pf=1123 ok=false { "ask": 35, "just": 16, "loop": 86, "cands": 13, "route": 194, "spots": 7, "enum": 690, "total": 1052, "asks": 0 } { "trims": 2, "whole_us": 61, "whole_clear": 0, "halve_us": 465, "halved": 2, "len_sum": 799, "zero": 0 }
[LAP] badge ask pf=1163 ok=false { "ask": 150, "just": 61, "loop": 1545, "cands": 275, "route": 591, "spots": 34, "enum": 693, "total": 3135, "asks": 0 } { "trims": 1, "whole_us": 67, "whole_clear": 0, "halve_us": 583, "halved": 1, "len_sum": 786, "zero": 0 }
[LAP] badge ask pf=1200 ok=false { "ask": 8, "just": 3, "loop": 42, "cands": 6, "route": 110, "spots": 1, "enum": 621, "total": 798, "asks": 0 } { "trims": 1, "whole_us": 61, "whole_clear": 0, "halve_us": 513, "halved": 1, "len_sum": 763, "zero": 0 }
```

Each run laps every ask of its walk (a day 14 walk has three, ticks 1123, 1163 and 1200; the one at 1163 is the item's refusal). The lines are the walk's own: the first run of main on day 11 printed the same ask at 11556 us total with the timer's own cost in it, and the line kept is its second run, which also counts `trim()`. The price of a spot is `route`, not `ask` and `just`: of the 10.9 ms of the day-11 ask on main, 8.9 are the 69 spots' routes, 6.9 of them the halving search of the 35 legs a solid cuts; the view each spot builds (`ask` and `just`) is 0.26 and the places' search (`loop`) 1.2.
