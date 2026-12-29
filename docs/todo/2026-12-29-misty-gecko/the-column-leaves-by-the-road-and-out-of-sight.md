# The column leaves by the road and out of sight

**Seen** in city 4242, run seed 2, day 13. She walks after the column from (4924, 5568); a truck ends its way at (4976, 7088), at the city's south edge.

- **In the old game** it turns on the next step, leaves the road about 40 steps later and is taken away at step 532, 234 px from her. It heads east.
- **In the game in Rust** it does the same, heading west, and disappears 173 to 228 px from her.

**What is known:** the truck begins to leave where its way ends, at the edge of the city. **What is not:** whether it happens at the road's north end and in other cities. The old game's test of what is sent never watched the column.

**Done when** a truck of the column stays on the road, does not turn on the spot and is gone only where she cannot see it, and the test kept for it runs: `a_truck_of_the_column_keeps_to_the_road_at_the_citys_edge` (`game/crates/the-game/src/play/tests/sent_rows.rs`), which is ignored today since it fails.
