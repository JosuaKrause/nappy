# A bumped figure walks back without cutting the road's corner

**Seen** (the review of pull request #2726, https://github.com/JosuaKrause/nappy/pull/2726#discussion_r5038012768, which asked for no change): a figure of an event that she bumped, such as the man with the dog, walks straight back to his way. When his way has just gone onto a crosswalk and he stands beside it on the sidewalk, that line can cut the corner of the road for a tick or two, a few pixels deep.

**The cause:** the walk back (`EventBump.steps_back()`, `src/events/simulation/behaviours/event_bump.gd`) asks only whether the ground can be walked on, not whether it is road, which the step aside does ask.

**Built when:** he walks back without touching more road than his way or his own place is, or it is decided to leave it, and `docs/EVENTS.md`, which says he never steps off the curb, says what is so.
