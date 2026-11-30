priority: next

# gentle-heron — Day 12 asks whether the day leaves room for day 11's added mast · filed 2026-11-29

**Found** by the review of the tutorial-ground pull request, which confirmed it on origin/main (a8db2bde0): in `tests/test_resistance_reach_relocated.gd`, the loudspeaker mast put up near her day-11 task's mark when none stands near it is silenced and recorded as a scar, and the next days' masts are planned from the scar; the check that it stands again on day 12 fails "and the next day stands it again, silenced" on 5 of 18 seeds (2, 4, 6, 10 and 12 of 4242, 90210, 1234567 and 1 to 15). The day-14 check in the same case asks `_the_day_leaves_no_room_for(foot)` and accepts the mast absent when the night's closures, holds or district doors leave it no room; the day-12 check does not ask, so a day that leaves no room fails it. The builder measured 4 of 18 on a slightly different set of seeds, each a day that left no room.

**Proposed, not asked for:** filing it, and the band `next`, are the filer's. **Read as:** either the day-12 check should ask what the day-14 one asks, or day 12's planning should keep the scarred mast's foot clear. The mast standing again at its own foot is the player's design, so which of the two is a design question, not a re-pin.

**Items.** `ask-the-room-or-keep-the-foot-clear.md`.
