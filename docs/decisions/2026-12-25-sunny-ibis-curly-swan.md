# sunny-ibis — Only the planned events near her are asked whether they stream in · 2026-12-25


For the lag on the player's phone, "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again" (inbox #2808 in grassy-pelican), and on the player's idea that what seldom changes is worked out once, said there of movement paths (inbox #2819 in spotted-otter). A cheap saving beside the entry's plan for the crowd; nothing seen changes.

**What it is.** `EventStreaming.stream_around()` asked every plan of the day on every physics tick whether it streams in or out. It asks a pick (`PlansWithinReach`): every plan whose event is in the world, and every plan within the stream radius and 128 px of where the pick was made. The pick is made again on the first ask from more than 128 px off, so it is checked against where she is before anything is asked, and no run, door, checkpoint, new day or developer jump can outrun it. A distance to a point or a route changes by no more than she moves, and the pick asks the plan the very function the tick asks, so a body of several tiles changes nothing.

**Who moves a plan.** After a walk has started, a plan's place is written in three places. Her walk's siting of a beat or a place (`WalkSiting`) is followed by `move_the_body()`, or the plan is new and is added; both reach the pick. The fire lit at dusk on a day she never met it (`light_what_she_never_met()`) stands the plan with no `move_the_body()`, and then streams it in, out and spends it in the same call, so nothing is left to ask. The place an explosion last came (`came_at()`) belongs to a plan whose distance is infinite. A thing the director sends ahead of her and a truck called to a fire are events with no plan. An event entering the world from outside the tick's own ask (a repeat's clock, a task's place) tells the pick too.

**What was measured**, both on one PC, headless, the way of the player's frame records replayed in the real main scene, nothing on a phone:

- Same as before: on days 3 (two ways), 9 and 13, invincible, what everybody does and what is drawn over them was the same number on every tick as main's.
- Time: the pick and asking every plan taking turns of 24 ticks inside one run of day 1, the machine's load 10 to 12 on 24 threads. `stream_around()` took 0.60 to 0.76 ms a tick asking all of about 420 plans and 0.16 to 0.19 ms asking about 38 of them, 0.44 to 0.57 ms less (4 runs, two of each of two ways).

**Rejected.** Asking every plan that has ever been streamed in as well: it grows through the day and the saving goes with it, and only a plan with a live event needs asking for that reason. Picking again whenever a plan streams in for the first time: the tick's own ask brings in only plans the pick holds. The reach and the stream-out hysteresis as the bound: a plan not in the world only ever comes in at the reach, so the wider bound asks more for nothing. A spatial hash: a list made by one look at every plan about once a second is enough.

**Held by** `tests/test_event_streaming.gd`, every tick against the rule worked out over every plan; it goes red with the bound smaller, and with the pick not told of a move, of an event coming in on a clock, or of a walk forgotten and filled again.
