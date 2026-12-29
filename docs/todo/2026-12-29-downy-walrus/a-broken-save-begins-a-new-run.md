# A broken save begins a new run

**What is seen:** a save whose day is 1e18 never comes to a title, and one with 1e18 nerves (what a lost day costs one of) ends the program for want of memory. A played time of 1e300 stops a build that checks for overflow. No game writes such a number; only a damaged or hand-edited save can hold one. Every other nonsense tried, 15 texts and 43 of 46 values, begins a new run or plays on.

**Where:** the reading of a run's head, `game/crates/facts/src/run/header.rs`, which takes any whole number. Found by the review of pull request #3081, an old run taken up by the new page.

**Done when** each number of a save is held to what the game can write as it is read, and such a save comes to a title.
