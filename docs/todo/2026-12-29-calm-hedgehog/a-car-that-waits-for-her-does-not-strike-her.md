# A car that waits for her does not strike her

**Seen** on a map of nothing but streets, not in a city yet, with the event `police_patrol`:

| Street | She stands at | The car, when it first strikes | Step |
|---|---|---|---|
| up the screen | (1296, 1098) | (1338.1, 1056.2) | 184 |
| across the screen | (1654, 1320) | (1711.9, 1353.6) | 171 |

**What is known:** the car does not touch her. It comes on at under a pixel a second for the rest of the time watched, and its strike reaches her all that while. **Read in the code, not tried:** the strike reaches past the touch by a tenth of a second of the car's travel (`STRIKE_LEAD`, `game/crates/an-event/src/that_drive_or_leave/car_driving.rs`), reckoned at its full speed however slowly it goes, and it is off only while the car counts as standing. A car that creeps does not. It counts only while the tile under her own middle is road, wherever the stroller is. In both cases of the table she stands exactly on the curb's line, which counts as road; standing behind it she is not struck, and further out on the road was not tried. **What is not known:** whether it happens on a generated city's streets, and why the car never comes to a full stand.

**First:** look for it in a real city, on the days that have a patrol car. What is found there says how urgent this is.

**Done when** a car that waits for her does not strike her, and the test kept for it runs: `a_waiting_patrol_car_does_not_strike_her_over_the_curb` (`game/crates/the-game/tests/curbs/event_car_past_the_curb.rs`), which is ignored today since it fails.
