# The army's column comes when she is one street away from the main road

The column of day 13 rolls once she is within 480 px of the middle of the main road, or 100 seconds into the day (`WITHIN` in `game/crates/resistance/src/happenings/column.rs`). On the smaller blocks the middle of the next street was 448 px off, so somebody who walked along it set the column off. It is 608 px off on the blocks of today, so she meets the column only as she turns toward the main road, or late.

**To do:** the distance reaches the next street's middle again, and is taken from the blocks, so that it follows them if they change again. First look at what she sees of it from there, over several cities: a column that has rolled by before she comes is worse than one that comes late. What it costs her stays as it is (**events**, **balance**).
