# The design of the camera that keeps in view what matters

**What the player gets:** nothing to play yet: a short design, written into the repository, of what the camera follows, how far and how fast it moves, and what it never does (it never zooms out).

**It covers:** whether both sidewalks still show in full while she walks along a street across the screen, which stays today's 192 under the plan Q, and whether the camera needs to move toward the street's middle there at all, which it may not do where that puts her own sidewalk under the thumbs on the controls (the bounds are section 3.9 of `docs/todo/2026-12-14-sandy-penguin/plan.md`); the alley she steers toward, where the camera moves up and may drop the far side of the street; the other side and the cars coming when she is about to cross; what is after her or warns her, which comes first; the red arrow's goal when it is near; and slow, even moves with no swimming, against the camera's present smoothing and limits (**godot**).

**The player's words it rests on:** "we can move the camera smartly and keep things in view that matter" · "when the player steers towards an alley it can move up and won't have to show the other side of the street anymore" (inbox #2336 in amber-lemur).

**What is judged:** the design against the code and the street sizes of the entry golden-pelican, by the reviewer.
