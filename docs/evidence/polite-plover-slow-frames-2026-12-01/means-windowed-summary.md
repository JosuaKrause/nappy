#### day 3, seed 4242 (windowed, load per core 0.476)

- the day's unit draws before the clock: 58 draws, 448 ms in all, the largest 33 ms
- crowd.pockets_refresh at the day's first ticks: 68.5 ms

| lap | runs | mean us | largest us |
|---|---:|---:|---:|
| crowd.tick | 1200 | 6480.1 | 68623 |
| crowd.step_the_agents | 1200 | 5564.4 | 24240 |
| crowd.agent_step.0 | 237800 | 19.8 | 252 |
| crowd.agent_step.1 | 40426 | 40.5 | 638 |
| events.tick | 1200 | 1343.0 | 2992 |
| crowd.advance_the_world | 1200 | 733.1 | 68599 |
| crowd.space_out_the_traffic | 1200 | 502.9 | 694 |
| events.step_the_encounters | 1200 | 486.4 | 701 |
| unit_draw.draw_alone | 316 | 1718.9 | 33395 |
| events.step_what_is_ahead | 1189 | 402.0 | 1802 |
| events.instance_step | 43665 | 10.4 | 88 |
| events.stream_around | 1189 | 355.6 | 852 |
| crowd.resolve_the_queues | 1200 | 226.7 | 352 |
| crowd.give_way_at_junctions | 1200 | 212.6 | 285 |
| crowd.course_keepers_gather | 1200 | 161.1 | 212 |
| crowd.meet_the_player | 1200 | 129.2 | 381 |
| events.summon_what_has_been_sighted | 1189 | 119.1 | 266 |
| events.warn_ground_and_doors | 1200 | 101.8 | 134 |
| events.set_off_watch | 1189 | 101.0 | 161 |
| events.watch_the_encounters | 1189 | 76.3 | 131 |
| crowd.pockets_refresh | 1200 | 59.1 | 68521 |
| events.step_the_repeats | 1200 | 46.8 | 101 |
| crowd.index_the_queues | 1200 | 18.6 | 51 |
| crowd.keep_room_for_the_turning | 1200 | 18.2 | 28 |
| crowd.book_the_turns | 1200 | 10.3 | 16 |
| resistance.start_the_day | 1 | 705.0 | 705 |

One agent in sixteen is timed inside its step; mean us a step by part:

| part of the step | runs | mean us |
|---|---:|---:|
| CarStrategy.begin_frame | 4634 | 11.1 |
| CarStrategy.begin_frame_held | 432 | 15.4 |
| CarStrategy.commit_and_after_the_step | 4634 | 0.9 |
| CarStrategy.divert | 4634 | 7.3 |
| CarStrategy.end_the_frame | 4634 | 8.7 |
| CarStrategy.give_way_on_the_step | 4634 | 2.9 |
| CarStrategy.keep_out_of_a_body | 4634 | 1.8 |
| CarStrategy.left_the_field_and_recycle | 4634 | 2.8 |
| CarStrategy.look_ahead | 4634 | 6.6 |
| CarStrategy.propose | 4634 | 1.4 |
| CarStrategy.stretch_check | 4634 | 0.5 |
| WalkerStrategy.begin_frame | 29800 | 0.7 |
| WalkerStrategy.commit_and_after_the_step | 29800 | 2.8 |
| WalkerStrategy.divert | 29800 | 0.5 |
| WalkerStrategy.end_the_frame | 29800 | 4.5 |
| WalkerStrategy.give_way_on_the_step | 29800 | 2.1 |
| WalkerStrategy.keep_out_of_a_body | 29800 | 1.1 |
| WalkerStrategy.left_the_field_and_recycle | 29800 | 1.9 |
| WalkerStrategy.look_ahead | 29800 | 5.3 |
| WalkerStrategy.propose | 29800 | 1.4 |
| WalkerStrategy.stretch_check | 29800 | 0.4 |

#### day 1, seed 4242 (windowed, load per core 0.464)

- the day's unit draws before the clock: 60 draws, 589 ms in all, the largest 51 ms
- crowd.pockets_refresh at the day's first ticks: 70.4 ms
- resistance.start_the_day at the day's first ticks: 66.8 ms
- unit_draw.draw_alone 23.8 ms at rel 479 (record tick 469) unit street:(90, 154, 8, 6) kind 0 bounds (256.0, 192.0) placed 2

| lap | runs | mean us | largest us |
|---|---:|---:|---:|
| crowd.tick | 900 | 5215.6 | 70525 |
| crowd.step_the_agents | 900 | 4474.3 | 17906 |
| crowd.agent_step.0 | 177600 | 18.4 | 271 |
| events.tick | 900 | 1405.4 | 25756 |
| unit_draw.draw_alone | 324 | 2240.4 | 50690 |
| crowd.advance_the_world | 900 | 574.1 | 70501 |
| crowd.agent_step.1 | 14178 | 36.4 | 477 |
| events.step_what_is_ahead | 888 | 476.9 | 24823 |
| events.step_the_encounters | 900 | 462.8 | 687 |
| events.stream_around | 888 | 356.1 | 1334 |
| crowd.space_out_the_traffic | 900 | 298.8 | 685 |
| crowd.course_keepers_gather | 900 | 176.7 | 273 |
| crowd.resolve_the_queues | 900 | 162.4 | 384 |
| events.summon_what_has_been_sighted | 888 | 121.9 | 383 |
| crowd.meet_the_player | 900 | 113.7 | 377 |
| events.warn_ground_and_doors | 900 | 107.4 | 169 |
| crowd.give_way_at_junctions | 900 | 105.1 | 258 |
| events.set_off_watch | 888 | 103.1 | 282 |
| crowd.pockets_refresh | 900 | 80.2 | 70416 |
| events.watch_the_encounters | 888 | 78.3 | 164 |
| resistance.start_the_day | 1 | 66764.0 | 66764 |
| events.step_the_repeats | 900 | 50.0 | 110 |
| events.place_what_is_owed_ahead | 888 | 13.0 | 1472 |
| crowd.car_free_start | 900 | 10.9 | 243 |

One agent in sixteen is timed inside its step; mean us a step by part:

| part of the step | runs | mean us |
|---|---:|---:|

#### day 14, seed 4242 (windowed, load per core 0.699)

- the day's unit draws before the clock: 24 draws, 192 ms in all, the largest 65 ms
- crowd.pockets_refresh at the day's first ticks: 71.9 ms
- events.site_what_is_on_her_way 30.7 ms at rel 978 (record tick 968)

| lap | runs | mean us | largest us |
|---|---:|---:|---:|
| crowd.tick | 1800 | 3366.6 | 71973 |
| crowd.step_the_agents | 1800 | 2330.3 | 9355 |
| events.tick | 1800 | 1879.3 | 32392 |
| crowd.agent_step.0 | 125160 | 22.6 | 299 |
| crowd.advance_the_world | 1800 | 965.5 | 71949 |
| events.step_the_encounters | 1800 | 686.5 | 1912 |
| crowd.agent_step.1 | 28608 | 39.5 | 748 |
| events.step_what_is_ahead | 1788 | 521.5 | 31094 |
| events.stream_around | 1788 | 383.5 | 1487 |
| crowd.hold_walkers_at_doors | 1800 | 348.3 | 447 |
| crowd.space_out_the_traffic | 1800 | 337.7 | 451 |
| crowd.course_keepers_gather | 1800 | 225.8 | 331 |
| unit_draw.draw_alone | 352 | 1055.9 | 64966 |
| events.warn_ground_and_doors | 1800 | 178.4 | 382 |
| events.watch_the_encounters | 1788 | 152.3 | 296 |
| events.summon_what_has_been_sighted | 1788 | 147.0 | 269 |
| crowd.give_way_at_junctions | 1800 | 128.6 | 190 |
| events.set_off_watch | 1788 | 117.9 | 167 |
| crowd.resolve_the_queues | 1800 | 112.5 | 174 |
| events.step_the_repeats | 1800 | 63.3 | 133 |
| crowd.stop_for_gates | 1800 | 62.6 | 86 |
| crowd.meet_the_player | 1800 | 57.7 | 393 |
| events.place_what_is_owed_ahead | 1788 | 51.7 | 14461 |
| crowd.pockets_refresh | 1800 | 42.1 | 71869 |
| events.site_what_is_on_her_way | 1788 | 26.9 | 30702 |
| crowd.index_the_queues | 1800 | 12.3 | 19 |
| resistance.start_the_day | 1 | 88.0 | 88 |

One agent in sixteen is timed inside its step; mean us a step by part:

| part of the step | runs | mean us |
|---|---:|---:|

#### day 8, seed 4242 (windowed, load per core 0.668)

- the day's unit draws before the clock: 75 draws, 788 ms in all, the largest 55 ms
- crowd.pockets_refresh at the day's first ticks: 85.7 ms
- resistance.place_contact at the day's first ticks: 159.8 ms
- resistance.start_the_day at the day's first ticks: 211.1 ms
- events.site_what_is_on_her_way 51.9 ms at rel 748 (record tick 738)

| lap | runs | mean us | largest us |
|---|---:|---:|---:|
| crowd.tick | 1500 | 2172.4 | 85842 |
| events.tick | 1500 | 1988.1 | 54022 |
| crowd.step_the_agents | 1500 | 1612.1 | 6261 |
| crowd.agent_step.0 | 62454 | 26.2 | 336 |
| events.step_the_encounters | 1500 | 723.3 | 1341 |
| unit_draw.draw_alone | 320 | 2884.6 | 55326 |
| events.step_what_is_ahead | 1487 | 563.8 | 52364 |
| events.instance_step | 77565 | 10.3 | 695 |
| crowd.advance_the_world | 1500 | 508.7 | 85815 |
| events.stream_around | 1487 | 447.2 | 1158 |
| crowd.agent_step.1 | 11896 | 54.9 | 750 |
| crowd.course_keepers_gather | 1500 | 258.4 | 343 |
| events.warn_ground_and_doors | 1500 | 180.5 | 238 |
| crowd.space_out_the_traffic | 1500 | 178.6 | 310 |
| events.summon_what_has_been_sighted | 1487 | 166.4 | 438 |
| resistance.start_the_day | 1 | 211108.0 | 211108 |
| events.watch_the_encounters | 1487 | 136.2 | 270 |
| events.set_off_watch | 1487 | 135.3 | 268 |
| resistance.place_contact | 2 | 85758.0 | 159824 |
| crowd.give_way_at_junctions | 1500 | 77.0 | 128 |
| events.step_the_repeats | 1500 | 72.5 | 154 |
| crowd.resolve_the_queues | 1500 | 64.6 | 115 |
| crowd.pockets_refresh | 1500 | 59.3 | 85707 |
| events.site_what_is_on_her_way | 1487 | 46.9 | 51912 |
| crowd.meet_the_player | 1500 | 40.4 | 400 |
| crowd.keep_room_for_the_turning | 1500 | 10.5 | 28 |
| resistance.begin_step_after_mark | 1 | 12496.0 | 12496 |

One agent in sixteen is timed inside its step; mean us a step by part:

| part of the step | runs | mean us |
|---|---:|---:|
| CarStrategy.begin_frame | 1232 | 16.4 |
| CarStrategy.begin_frame_held | 256 | 22.5 |
| CarStrategy.commit_and_after_the_step | 1232 | 1.1 |
| CarStrategy.divert | 1232 | 5.2 |
| CarStrategy.end_the_frame | 1232 | 14.0 |
| CarStrategy.give_way_on_the_step | 1232 | 4.0 |
| CarStrategy.keep_out_of_a_body | 1232 | 3.0 |
| CarStrategy.left_the_field_and_recycle | 1232 | 4.2 |
| CarStrategy.look_ahead | 1232 | 11.6 |
| CarStrategy.propose | 1232 | 1.9 |
| CarStrategy.stretch_check | 1232 | 0.6 |
| WalkerStrategy.begin_frame | 7440 | 0.9 |
| WalkerStrategy.commit_and_after_the_step | 7440 | 3.6 |
| WalkerStrategy.divert | 7440 | 0.6 |
| WalkerStrategy.end_the_frame | 7440 | 5.7 |
| WalkerStrategy.give_way_on_the_step | 7440 | 3.0 |
| WalkerStrategy.keep_out_of_a_body | 7440 | 1.6 |
| WalkerStrategy.left_the_field_and_recycle | 7440 | 2.5 |
| WalkerStrategy.look_ahead | 7440 | 6.8 |
| WalkerStrategy.propose | 7440 | 1.8 |
| WalkerStrategy.stretch_check | 7440 | 0.6 |

