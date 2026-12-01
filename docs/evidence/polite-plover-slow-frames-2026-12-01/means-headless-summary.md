#### day 3, seed 4242 (headless, load per core 0.653)

- the day's unit draws before the clock: 60 draws, 553 ms in all, the largest 40 ms
- crowd.pockets_refresh at the day's first ticks: 82.7 ms

| lap | runs | mean us | largest us |
|---|---:|---:|---:|
| crowd.tick | 1200 | 7673.1 | 82831 |
| crowd.step_the_agents | 1200 | 6659.5 | 32020 |
| crowd.agent_step.0 | 237800 | 23.6 | 1133 |
| crowd.agent_step.1 | 40426 | 48.6 | 1533 |
| events.tick | 1200 | 1491.8 | 4023 |
| crowd.advance_the_world | 1200 | 825.3 | 82806 |
| unit_draw.draw_alone | 316 | 2110.3 | 40341 |
| crowd.space_out_the_traffic | 1200 | 555.1 | 1520 |
| events.step_the_encounters | 1200 | 553.6 | 1724 |
| events.instance_step | 43665 | 11.9 | 174 |
| events.step_what_is_ahead | 1189 | 428.3 | 1834 |
| events.stream_around | 1189 | 375.5 | 910 |
| crowd.give_way_at_junctions | 1200 | 251.4 | 642 |
| crowd.resolve_the_queues | 1200 | 230.8 | 659 |
| crowd.course_keepers_gather | 1200 | 188.5 | 759 |
| crowd.meet_the_player | 1200 | 141.9 | 421 |
| events.summon_what_has_been_sighted | 1189 | 132.3 | 378 |
| events.warn_ground_and_doors | 1200 | 120.4 | 345 |
| events.set_off_watch | 1189 | 113.8 | 273 |
| events.watch_the_encounters | 1189 | 82.9 | 242 |
| crowd.pockets_refresh | 1200 | 70.9 | 82713 |
| events.step_the_repeats | 1200 | 50.6 | 187 |
| crowd.index_the_queues | 1200 | 21.6 | 78 |
| crowd.keep_room_for_the_turning | 1200 | 19.7 | 147 |
| crowd.book_the_turns | 1200 | 12.2 | 51 |
| crowd.stop_for_gates | 1200 | 10.9 | 32 |
| resistance.start_the_day | 1 | 904.0 | 904 |

One agent in sixteen is timed inside its step; mean us a step by part:

| part of the step | runs | mean us |
|---|---:|---:|
| CarStrategy.begin_frame | 4634 | 13.4 |
| CarStrategy.begin_frame_held | 432 | 17.9 |
| CarStrategy.commit_and_after_the_step | 4634 | 1.0 |
| CarStrategy.divert | 4634 | 8.8 |
| CarStrategy.end_the_frame | 4634 | 10.3 |
| CarStrategy.give_way_on_the_step | 4634 | 3.5 |
| CarStrategy.keep_out_of_a_body | 4634 | 2.3 |
| CarStrategy.left_the_field_and_recycle | 4634 | 3.5 |
| CarStrategy.look_ahead | 4634 | 8.2 |
| CarStrategy.propose | 4634 | 1.7 |
| CarStrategy.stretch_check | 4634 | 0.6 |
| WalkerStrategy.begin_frame | 29800 | 0.8 |
| WalkerStrategy.commit_and_after_the_step | 29800 | 3.3 |
| WalkerStrategy.divert | 29800 | 0.6 |
| WalkerStrategy.end_the_frame | 29800 | 5.4 |
| WalkerStrategy.give_way_on_the_step | 29800 | 2.6 |
| WalkerStrategy.keep_out_of_a_body | 29800 | 1.3 |
| WalkerStrategy.left_the_field_and_recycle | 29800 | 2.3 |
| WalkerStrategy.look_ahead | 29800 | 6.5 |
| WalkerStrategy.propose | 29800 | 1.7 |
| WalkerStrategy.stretch_check | 29800 | 0.5 |

