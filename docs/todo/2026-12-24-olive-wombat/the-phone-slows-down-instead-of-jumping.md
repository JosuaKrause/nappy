# A phone that falls behind slows down for a moment and does not jump

**What the player gets:** when a frame takes long, she is not thrown half a block ahead: the world moves on by a small step.

**The player's words:** "In the middle I was basically jumping half a block." (inbox #2808 in grassy-pelican).

**Proposed, not asked for** (open to the player's overturn):

- At most two steps of the simulation run in one frame, in place of up to eight; below fifteen frames a second the world slows down.
- Whatever promises her a time in seconds (a warning, the day's clock) runs on the world's time, so nothing gets harder than it is.
- The frame record keeps the title's opening shot too, marked as such, so that the next record shows the intro.

**Being built** (branch `fix-the-phone-catches-up-in-small-steps`).
