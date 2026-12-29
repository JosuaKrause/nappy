# Rules the events lack

- **The chasers** (`game/crates/an-event/src/that_chase/pursuit/tests.rs`, review of #2991): the half-speed case in `one_that_slides_along_a_wall_by_a_sliver_looks_for_a_way_round` cannot fail until its `-0.9` is `-0.5`, and nothing holds that he faces her for a moment when he lets go in the middle of his way round.
- **The log's word for a torn poster's marble**, `pursuit` or `no-pursuit` (`game/crates/the-event-manager/src/manager/posters.rs`, review of #2993).
- **The raid's distance from her door** (`game/crates/resistance/src/happenings/raid/tests.rs`, review of #2999): every test walks her straight down from it, so a distance measured down the map alone passes. A test walks her along her own street.
