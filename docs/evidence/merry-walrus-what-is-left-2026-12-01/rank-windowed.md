### Frames over a line, by day: how many, swap wait, short work or script work, and the largest-excess bucket

**Over 16.7 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 31577 | 368 | 1.17 | 265 | 103 | 0 | render 368 |
| 3 | 35821 | 478 | 1.33 | 342 | 133 | 3 | render 459, unit_draw 10, physics_tail 3, events 3 |
| 8 | 38572 | 45 | 0.12 | 26 | 10 | 9 | render 32, physics_tail 6, events 6, unit_draw 1 |
| 10 | 55590 | 93 | 0.17 | 54 | 25 | 14 | render 73, events 14, resistance 6 |
| 11 | 44294 | 78 | 0.18 | 64 | 5 | 9 | render 68, physics_tail 5, events 4, resistance 1 |
| 12 | 71925 | 603 | 0.84 | 471 | 123 | 9 | render 577, unit_draw 8, resistance 6, events 5 |
| 14 | 34922 | 78 | 0.22 | 56 | 18 | 4 | render 72, events 6 |
| all | 312701 | 1743 | 0.56 | 1278 | 417 | 48 | render 1649, events 38, unit_draw 19, physics_tail 18, resistance 13 |

**Over 25 ms**

| day | frames | over | % | swap wait | short work, no swap wait | script work | largest excess (count) |
|---|---:|---:|---:|---:|---:|---:|---|
| 1 | 31577 | 191 | 0.60 | 189 | 2 | 0 | render 191 |
| 3 | 35821 | 246 | 0.69 | 244 | 2 | 0 | render 246 |
| 8 | 38572 | 10 | 0.03 | 10 | 0 | 0 | render 10 |
| 10 | 55590 | 27 | 0.05 | 17 | 1 | 9 | render 18, resistance 6, events 3 |
| 11 | 44294 | 9 | 0.02 | 8 | 0 | 1 | render 8, physics_tail 1 |
| 12 | 71925 | 388 | 0.54 | 384 | 2 | 2 | render 386, physics_tail 2 |
| 14 | 34922 | 38 | 0.11 | 38 | 0 | 0 | render 38 |
| all | 312701 | 909 | 0.29 | 890 | 7 | 12 | render 897, resistance 6, physics_tail 3, events 3 |

Of the 890 swap-wait frames over 25 ms, the render's own CPU time (`render_cpu_usec`) has a median of 1.1 ms; `render - render_cpu` has a median of 17.3 ms (10th to 90th percentile 17.0 to 17.6), one 60 Hz refresh.

### By seed and the machine's load (the larger of before and after, per core)

**seed and load**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| seed 1234, load 0.65 or more | 2 | 40 to 41 | 15083 | 305 | 2.02 | 232 | 2 | 187 | 1.24 | 184 | 1 |
| seed 1234, load under 0.65 | 12 | 15 to 39 | 79343 | 769 | 0.97 | 532 | 9 | 409 | 0.52 | 401 | 3 |
| seed 4242, load under 0.65 | 14 | 1 to 42 | 109845 | 221 | 0.20 | 157 | 19 | 79 | 0.07 | 77 | 2 |
| seed 67, load 0.65 or more | 2 | 32 to 33 | 22222 | 334 | 1.50 | 280 | 3 | 204 | 0.92 | 203 | 1 |
| seed 67, load under 0.65 | 12 | 8 to 34 | 86208 | 114 | 0.13 | 77 | 15 | 30 | 0.03 | 25 | 5 |

### By whether another engine was seen beside the run (`other_engines_seen`), with the runs' order

**another engine**

| group | runs | run order | frames | over 16.7 ms | % | swap wait | script work | over 25 ms | % | swap wait | script work |
|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| another engine seen | 25 | 18 to 42 | 184628 | 1611 | 0.87 | 1189 | 27 | 897 | 0.49 | 882 | 8 |
| none seen | 17 | 1 to 17 | 128073 | 132 | 0.10 | 89 | 21 | 12 | 0.01 | 8 | 4 |

### Frames over 16.7 ms with 4 ms or more of script excess in one bucket, and whether the other run of the day and seed has one at the same tick (within 1)

| day | seed | trial | tick | frame ms | bucket | its excess ms | render ms | steps | at the same tick in another run |
|---|---:|---|---:|---:|---|---:|---:|---:|---|
| 3 | 67 | r1 | 1741 | 18.5 | events | 9.3 | 1.6 | 1 | r2 19.5 ms events |
| 3 | 67 | r2 | 1741 | 19.5 | events | 9.4 | 1.7 | 1 | r1 18.5 ms events |
| 3 | 1234 | r2 | 319 | 21.9 | physics_tail | 4.3 | 2.1 | 1 | no |
| 8 | 67 | r1 | 363 | 16.9 | physics_tail | 7.5 | 2.0 | 1 | r2 16.9 ms physics_tail |
| 8 | 67 | r1 | 773 | 21.2 | events | 14.7 | 1.5 | 1 | r2 20.2 ms events |
| 8 | 67 | r2 | 363 | 16.9 | physics_tail | 7.3 | 2.2 | 1 | r1 16.9 ms physics_tail |
| 8 | 67 | r2 | 773 | 20.2 | events | 13.1 | 1.5 | 1 | r1 21.2 ms events |
| 8 | 1234 | r1 | 185 | 17.9 | physics_tail | 7.1 | 1.9 | 1 | r2 22.4 ms physics_tail |
| 8 | 1234 | r1 | 706 | 24.8 | events | 16.6 | 1.8 | 1 | r2 21.8 ms events |
| 8 | 1234 | r2 | 185 | 22.4 | physics_tail | 7.6 | 5.1 | 1 | r1 17.9 ms physics_tail |
| 8 | 1234 | r2 | 706 | 21.8 | events | 14.2 | 1.8 | 1 | r1 24.8 ms events |
| 8 | 4242 | r1 | 158 | 19.4 | physics_tail | 7.1 | 2.2 | 1 | r2 20.8 ms physics_tail |
| 8 | 4242 | r1 | 736 | 24.1 | events | 15.9 | 1.8 | 1 | r2 24.4 ms events |
| 8 | 4242 | r2 | 158 | 20.8 | physics_tail | 7.5 | 2.4 | 1 | r1 19.4 ms physics_tail |
| 8 | 4242 | r2 | 736 | 24.4 | events | 15.9 | 1.8 | 1 | r1 24.1 ms events |
| 10 | 67 | r1 | 397 | 28.8 | resistance | 14.9 | 2.1 | 1 | r2 32.0 ms resistance |
| 10 | 67 | r1 | 810 | 17.4 | events | 10.5 | 1.8 | 1 | no |
| 10 | 67 | r1 | 847 | 17.5 | events | 9.7 | 2.0 | 1 | r2 17.1 ms events |
| 10 | 67 | r1 | 888 | 27.7 | events | 20.9 | 1.9 | 1 | r2 25.0 ms events |
| 10 | 67 | r1 | 968 | 26.0 | events | 18.8 | 2.1 | 1 | r2 24.6 ms events |
| 10 | 67 | r1 | 1155 | 19.6 | events | 12.9 | 1.9 | 1 | r2 19.8 ms events |
| 10 | 67 | r2 | 397 | 32.0 | resistance | 15.9 | 2.5 | 1 | r1 28.8 ms resistance |
| 10 | 67 | r2 | 847 | 17.1 | events | 8.8 | 2.4 | 1 | r1 17.5 ms events |
| 10 | 67 | r2 | 888 | 25.0 | events | 18.3 | 1.8 | 1 | r1 27.7 ms events |
| 10 | 67 | r2 | 968 | 24.6 | events | 17.9 | 2.2 | 1 | r1 26.0 ms events |
| 10 | 67 | r2 | 1155 | 19.8 | events | 12.4 | 2.1 | 1 | r1 19.6 ms events |
| 10 | 1234 | r1 | 185 | 49.3 | resistance | 34.1 | 2.1 | 1 | r2 54.6 ms resistance |
| 10 | 1234 | r2 | 185 | 54.6 | resistance | 37.5 | 2.3 | 1 | r1 49.3 ms resistance |
| 10 | 4242 | r1 | 80 | 49.2 | resistance | 32.4 | 2.4 | 1 | r2 50.8 ms resistance |
| 10 | 4242 | r1 | 985 | 16.8 | events | 8.7 | 1.7 | 1 | no |
| 10 | 4242 | r1 | 1121 | 19.4 | events | 11.6 | 1.9 | 1 | r2 18.7 ms events |
| 10 | 4242 | r2 | 80 | 50.8 | resistance | 33.2 | 2.5 | 1 | r1 49.2 ms resistance |
| 10 | 4242 | r2 | 1084 | 16.8 | events | 9.8 | 1.6 | 1 | no |
| 10 | 4242 | r2 | 1121 | 18.7 | events | 11.3 | 1.9 | 1 | r1 19.4 ms events |
| 10 | 4242 | r2 | 1164 | 17.4 | events | 10.1 | 1.6 | 1 | no |
| 11 | 67 | r1 | 394 | 22.0 | physics_tail | 7.9 | 2.2 | 1 | r2 24.6 ms physics_tail |
| 11 | 67 | r1 | 703 | 19.8 | events | 12.1 | 2.1 | 1 | r2 21.8 ms events |
| 11 | 67 | r2 | 394 | 24.6 | physics_tail | 8.7 | 2.5 | 1 | r1 22.0 ms physics_tail |
| 11 | 67 | r2 | 703 | 21.8 | events | 13.2 | 2.3 | 1 | r1 19.8 ms events |
| 11 | 1234 | r1 | 187 | 23.5 | resistance | 8.0 | 2.1 | 1 | r2 29.0 ms physics_tail |
| 11 | 1234 | r2 | 187 | 29.0 | physics_tail | 9.8 | 3.3 | 1 | r1 23.5 ms resistance |
| 11 | 4242 | r1 | 80 | 23.5 | physics_tail | 7.4 | 2.4 | 1 | r2 23.3 ms physics_tail |
| 11 | 4242 | r1 | 1082 | 18.9 | events | 11.5 | 2.0 | 1 | r2 17.4 ms events |
| 11 | 4242 | r2 | 80 | 23.3 | physics_tail | 7.7 | 2.4 | 1 | r1 23.5 ms physics_tail |
| 11 | 4242 | r2 | 1082 | 17.4 | events | 10.2 | 1.9 | 1 | r1 18.9 ms events |
| 12 | 67 | r1 | 999 | 20.4 | physics_tail | 7.1 | 2.3 | 1 | r2 28.9 ms physics_tail |
| 12 | 67 | r2 | 999 | 28.9 | physics_tail | 10.3 | 3.2 | 1 | r1 20.4 ms physics_tail |
| 12 | 67 | r2 | 2286 | 18.4 | resistance | 7.9 | 2.4 | 1 | no |
| 12 | 67 | r2 | 2412 | 17.5 | resistance | 7.3 | 2.2 | 1 | no |
| 12 | 1234 | r1 | 2235 | 19.7 | events | 10.6 | 1.9 | 1 | r2 23.4 ms events |
| 12 | 1234 | r2 | 163 | 26.0 | physics_tail | 10.2 | 2.8 | 1 | no |
| 12 | 1234 | r2 | 1204 | 18.1 | resistance | 6.7 | 2.2 | 1 | no |
| 12 | 1234 | r2 | 1917 | 17.7 | scenery | 5.3 | 2.9 | 1 | no |
| 12 | 1234 | r2 | 2014 | 18.5 | scenery | 4.1 | 2.7 | 1 | no |
| 12 | 1234 | r2 | 2235 | 23.4 | events | 12.7 | 2.1 | 1 | r1 19.7 ms events |
| 12 | 4242 | r1 | 614 | 20.1 | resistance | 12.7 | 1.5 | 1 | r2 18.5 ms resistance |
| 12 | 4242 | r1 | 1169 | 18.7 | events | 10.3 | 1.8 | 1 | r2 20.4 ms events |
| 12 | 4242 | r2 | 80 | 16.9 | physics_tail | 7.2 | 2.7 | 1 | no |
| 12 | 4242 | r2 | 410 | 17.3 | resistance | 6.6 | 3.9 | 1 | no |
| 12 | 4242 | r2 | 614 | 18.5 | resistance | 12.0 | 1.5 | 1 | r1 20.1 ms resistance |
| 12 | 4242 | r2 | 1169 | 20.4 | events | 10.5 | 1.9 | 1 | r1 18.7 ms events |
| 12 | 4242 | r2 | 2261 | 17.5 | events | 6.6 | 3.9 | 1 | no |
| 14 | 4242 | r1 | 967 | 18.5 | events | 11.1 | 1.7 | 1 | r2 19.0 ms events |
| 14 | 4242 | r1 | 1153 | 19.4 | events | 12.5 | 1.9 | 1 | r2 17.8 ms events |
| 14 | 4242 | r1 | 1190 | 18.7 | events | 12.1 | 1.7 | 1 | r2 17.7 ms events |
| 14 | 4242 | r2 | 967 | 19.0 | events | 11.3 | 1.8 | 1 | r1 18.5 ms events |
| 14 | 4242 | r2 | 1153 | 17.8 | events | 11.0 | 1.8 | 1 | r1 19.4 ms events |
| 14 | 4242 | r2 | 1190 | 17.7 | events | 11.1 | 1.7 | 1 | r1 18.7 ms events |

### The same frames, with the calls the headless laps name at their tick

| day | seed | tick | frame ms by run | bucket | calls of 2 ms or more at that tick (headless laps) |
|---|---:|---:|---|---|---|
| 3 | 67 | 1741 | r1 18.5, r2 19.5 | events | - |
| 3 | 1234 | 319 | r2 21.9 | physics_tail | - |
| 8 | 67 | 363 | r1 16.9, r2 16.9 | physics_tail | res.begin_step_of_task 3.4 step 5; res.begin_step_of_task 2.3 step 5 |
| 8 | 67 | 773 | r1 21.2, r2 20.2 | events | - |
| 8 | 1234 | 185 | r1 17.9, r2 22.4 | physics_tail | res.begin_step_of_task 3.0 step 5 |
| 8 | 1234 | 706 | r1 24.8, r2 21.8 | events | dir.lay_ahead 17.7 poster_crew; ahead.draw_what_comes_near 2.0 |
| 8 | 4242 | 158 | r1 19.4, r2 20.8 | physics_tail | res.begin_step_of_task 2.7 step 5 |
| 8 | 4242 | 736 | r1 24.1, r2 24.4 | events | dir.lay_ahead 14.8 poster_crew |
| 10 | 67 | 397 | r1 28.8, r2 32.0 | resistance | res.begin_step_of_task 22.5 step 9; res.begin_step_of_task 14.9 step 9; res.begin_step_of_task 14.8 step 9 |
| 10 | 67 | 810 | r1 17.4 | events | due.sited 9.1 cyclist from_bag=true; due.sited 9.2 cyclist from_bag=true |
| 10 | 67 | 847 | r1 17.5, r2 17.1 | events | due.sited 8.8 cyclist from_bag=true; due.sited 9.0 cyclist from_bag=true |
| 10 | 67 | 888 | r1 27.7, r2 25.0 | events | due.sited 19.5 cyclist from_bag=true; due.sited 18.8 cyclist from_bag=true |
| 10 | 67 | 968 | r1 26.0, r2 24.6 | events | due.sited 19.0 cyclist from_bag=true; due.sited 18.4 cyclist from_bag=true |
| 10 | 67 | 1155 | r1 19.6, r2 19.8 | events | dir.lay_ahead 18.4 poster_crew; dir.lay_ahead 12.2 poster_crew; dir.lay_ahead 12.5 poster_crew |
| 10 | 1234 | 185 | r1 49.3, r2 54.6 | resistance | res.begin_step_of_task 36.5 step 9; res.begin_step_of_task 33.2 step 9; ahead.draw_what_comes_near 2.3 |
| 10 | 4242 | 80 | r1 49.2, r2 50.8 | resistance | res.begin_step_of_task 32.8 step 9; ahead.draw_what_comes_near 2.3; res.begin_step_of_task 38.4 step 9 |
| 10 | 4242 | 985 | r1 16.8 | events | due.sited 10.3 cyclist from_bag=true; due.sited 8.5 cyclist from_bag=true |
| 10 | 4242 | 1084 | r2 16.8 | events | due.sited 13.1 cyclist from_bag=true; due.sited 14.5 cyclist from_bag=true |
| 10 | 4242 | 1121 | r1 19.4, r2 18.7 | events | dir.lay_ahead 11.4 poster_crew; dir.lay_ahead 12.1 poster_crew; dir.lay_ahead 12.6 poster_crew |
| 10 | 4242 | 1164 | r2 17.4 | events | due.sited 8.7 cyclist from_bag=true; due.sited 14.0 cyclist from_bag=true |
| 11 | 67 | 394 | r1 22.0, r2 24.6 | physics_tail | res.begin_step_of_task 8.8 step 11; res.begin_step_of_task 5.5 step 11 |
| 11 | 67 | 703 | r1 19.8, r2 21.8 | events | due.sited 11.0 cyclist from_bag=true |
| 11 | 1234 | 187 | r1 23.5, r2 29.0 | resistance | res.begin_step_of_task 7.9 step 11 |
| 11 | 4242 | 80 | r1 23.5, r2 23.3 | physics_tail | ahead.draw_what_comes_near 2.1; ahead.draw_what_comes_near 2.2; res.begin_step_of_task 5.9 step 11 |
| 11 | 4242 | 1082 | r1 18.9, r2 17.4 | events | - |
| 12 | 67 | 999 | r1 20.4, r2 28.9 | physics_tail | res.begin_step_of_task 4.0 step 13; ahead.draw_what_comes_near 2.3 |
| 12 | 67 | 2286 | r2 18.4 | resistance | res.happenings_tick 9.4 |
| 12 | 67 | 2412 | r2 17.5 | resistance | res.happenings_tick 9.8 |
| 12 | 1234 | 163 | r2 26.0 | physics_tail | - |
| 12 | 1234 | 1204 | r2 18.1 | resistance | ahead.draw_what_comes_near 2.1; res.happenings_tick 6.1; ahead.draw_what_comes_near 2.4 |
| 12 | 1234 | 1917 | r2 17.7 | scenery | - |
| 12 | 1234 | 2014 | r2 18.5 | scenery | ahead.draw_what_comes_near 2.1; ahead.draw_what_comes_near 2.0; ahead.draw_what_comes_near 2.3 |
| 12 | 1234 | 2235 | r1 19.7, r2 23.4 | events | dir.lay_ahead 13.8 poster_crew; dir.lay_ahead 13.9 poster_crew |
| 12 | 4242 | 80 | r2 16.9 | physics_tail | - |
| 12 | 4242 | 410 | r2 17.3 | resistance | ahead.draw_what_comes_near 2.3; res.happenings_tick 6.8; ahead.draw_what_comes_near 2.4 |
| 12 | 4242 | 614 | r1 20.1, r2 18.5 | resistance | res.happenings_tick 12.4; res.happenings_tick 11.9 |
| 12 | 4242 | 1169 | r1 18.7, r2 20.4 | events | dir.lay_ahead 12.6 poster_crew; dir.lay_ahead 10.1 poster_crew |
| 12 | 4242 | 2261 | r2 17.5 | events | due.send_what_waited 6.0; due.sited 3.3 cyclist from_bag=true |
| 14 | 4242 | 967 | r1 18.5, r2 19.0 | events | dir.lay_ahead 11.5 poster_crew; dir.lay_ahead 13.6 poster_crew; dir.lay_ahead 11.7 poster_crew |
| 14 | 4242 | 1153 | r1 19.4, r2 17.8 | events | due.sited 9.9 cyclist from_bag=true; due.sited 9.8 cyclist from_bag=true |
| 14 | 4242 | 1190 | r1 18.7, r2 17.7 | events | due.send_what_waited 2.7; due.sited 14.7 cyclist from_bag=true; due.sited 9.7 cyclist from_bag=true |
