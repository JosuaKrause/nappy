# A mouse runs from where it waits

**What a player sees:** a mouse sits in an alley. As she comes near it is suddenly at the wall behind it, and runs from there.

**Seen** in city 7, day 11, after 83.4 s: from (4080, 5472) to (4080, 5431), 41 px in one step. 31 times in 50 cities, always 41 px. The old game does the same in all 10 played in both.

**The cause:** the mouse waits where it was put, up to 48 px from the wall, while its run is laid across the alley from wall to wall (`across_its_alley()`, `game/crates/an-event/src/the_event/event.rs`). With its first step it is on that run, at its beginning.

**Smallest mend** (the assistant's proposal): the mouse is put at the beginning of its run as it comes into the world. The other way is to begin the run where it waits, which makes the run shorter.

**Done when** no mouse jumps in the picture.
