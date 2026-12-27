# The whole of day 1

**Step 3 of the plan** ([plan.md](plan.md), sections 4, 5, 8 and 9).

**What the player gets:** all of day 1: its events, the baby, the way home, the menus. They judge whether it feels like the game, and whether it is still smooth.

**What it is:** the day's plan and what is drawn at dawn, the live events and their looks, what is sent to her, the hints, the screens and the day's beginning and end.

**What of the pictures loaded on demand belongs here:** the start downloads no sheet that the first day cannot draw. **What may not happen:** a picture that pops in during play, or a day that starts before its pictures are there.

**Done when:**
- day 1 plays from any seed;
- its plan, its steps and its whole walk agree with the old game's recordings (section 8, rungs 3, 4 and 6 for these parts);
- the start is measured again with people and events in it, and the phone's speed again;
- the player has played it.

## Left by a review

**Found by a review, not the player's words** (review 6518556581 of pull request #2959, the first look at the new game): the days are not all as long, 210 s up to day 5 and 180 s from day 6 on (`tuning::day_length`), and no test holds that the length is that of the day being played. With `config.day_length_for(1)` in `Day::dawn` (`game/crates/the-game/src/day.rs`) every test passes, and dusk would come 30 s late from day 6 on. The page plays day 1 alone, so nobody can meet it there.
