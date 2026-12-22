# Step 4: whoever walks or comes after her among the events keeps his seconds in every direction

**Parked while the share of the speeds is 1**, as [README.md](README.md) says.

**What the player gets:** a chase, a walker of a route, a departure and a guard's notice take the same seconds up and down the screen as sideways, and what comes from off screen is timed by the screen's edge as it is walked, so from above it comes later than today: at a share of 0.643 and 130 px a second in 2.15 s where it takes 1.38, and in 2.46 from the side. The day-3 dog leaves her the same three times to answer from every side.

**Waits on:** nothing. Not on golden-pelican's steps I, J or K: whichever lands second merges main.

**In the plan:** [plan.md](plan.md), section 3, "Step 4", with sections 2.2 and 2.3. It says how to cut the step if one review cannot read it: by who moves, never by share, since a chaser's ranges never land before his steps.

**Also in this step, which `tools/check_ground_lengths.py` does not point to:** `WalkSiting._just_ahead_on_her_path()`, which finds the ground just ahead of her to lay an event on, holds how far down her route a place lies against `JUST_AHEAD`, a radius on the screen, and once this step counts that way as it is walked the two are no longer the same kind of length.

**What a person judges:** the day-3 dog with `--up-the-screen 0.643 0.643`, then any day at any pair without `--invincible`.
