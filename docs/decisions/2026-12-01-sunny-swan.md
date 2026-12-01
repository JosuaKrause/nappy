# sunny-swan — Two runs of one day part from the first frame · 2026-12-01 · not from an entry

Found in the reviews of the pull request that put a golden walk on the route rig (day 8, run seed
777, the suite's real-frames loop): two unchanged runs differed by 0.78 px on her very first
callback, every moving event instance sat about 1 px off its other-run place, and the runs parted
for good near callback 525 (12 px, then 28 px: one turned a tick before the other). The suspects
were the harness's first-frame delta and the wall-clock-budgeted scenery queue.

## What was found

There were two causes, and neither was the scenery queue.

**1. The first frame of a stretch of real frames is a wall-clock catch-up (harness only).** The
suite's loop holds the engine to one tick a frame (`Engine.max_physics_steps_per_frame = 1`), but
it sets that after the city is built, inside a frame that was begun under the engine's ordinary
cap. That frame catches up with as many ticks as the wall clock says it is late, so the first
sample of one run stood one tick (her first accelerating step, 0.78 px, then full speed) further on
than the other's. Measured with a probe printing `Engine.get_physics_frames()` at each sample:
the two runs' counters started one apart. The fix is the harness's: set the pace before anything
is built and let the frame already under way go by (`await process_frame`), as
`tests/test_repeatable_day.gd` does. `_real_frames()` in `tests/test_route_rig.gd` has the
same two lines; the three golden walks, which had started one tick (12.3 px, the same route) earlier, are re-recorded, and
three unchanged runs then agree with them and with each other. The walk's 400-tick cut is no longer needed (two runs of 700 ticks gave
the same samples on all three days); it is left as it is.

**2. The camera's own place is read by the director that sends a thing in just out of her sight
(game, bounded).** `EventManager` tells `VisibleView` at the top of each tick where her camera looks
from (`Stroller.view_centre_of()`, the camera's `get_screen_center_position()`), and the loose dog
and the cyclist are created just beyond that view. A drawn camera is eased
(`position_smoothing_enabled`) and, under physics interpolation, sits between two ticks by the
frame's fraction, so its place at the top of a tick is a fact of the frame's wall-clock timing:
the view differed between two runs by up to 1.4 px (11 px on the first ticks of a run), and the
dog stood 0.2 to 1.1 px differently each time. That is the first thing the two walks disagreed on
once cause 1 was out of the way (callback 156, the first dog sent in), and everything after it
followed from a tick-granular decision made on a 1 px different event.

Isolating it, with the same probe: smoothing off alone, or physics interpolation off alone on the
camera, left the runs parting at callback 156; both off made 700 callbacks identical across two runs, and
the shipped fix again across two more.

## What was decided

**A played game follows frame timing in more than a starting pixel, and this record does not settle whether that is allowed.** The dawn's plan, a unit's draw and the streaming read her position only, so which events a street holds, and where, is the seed's (a street holds the same events whatever her path, inbox #1268 in olive-ferret). But several yes-or-no decisions read the drawn camera's view: the fire counted as seen (which summons the fire engine), a vehicle stopping and its men's raised hands, a charger's warning, the checkpoint guard stepping out, a pursuer setting off from out of sight, the director sending or holding a row (where no start is out of the view the marble is spent and the next row comes, so which row comes next can change), lesson 3's dog walker, day 13's task guard, the chalk mark noticed and the poster crews. Near the view's edge each can flip on a different tick under different frame timing. On the measured walk (day 8, 700 ticks) no arrival or removal tick moved under the drawn camera, so only pixels moved there; nothing in the code holds a played game to that, and a slow machine widens the gap (speckled-elk #1811). Her own movement under real frame deltas is timing-dependent by design.

The queue entry misty-penguin (game decisions read the camera's steady per-tick place, the picture keeps its easing) files the alternative: those decisions read the camera's own smoothed place on each tick, which pops nothing into the picture, unlike her unsmoothed place; the player decides.

**A run that draws nothing has no picture to agree with, so its camera looks from the tick's own
place.** `Stroller.use_a_steady_camera()` switches the camera's smoothing and its physics
interpolation off; `main` hands it the answer of `RunConfig` (`--steady-camera`, a debug build's flag) or
the platform (no screen drawn), so a window can ask for the camera a headless run plays.
`SceneRecipeRuntime` asks for the eased camera back, since a scene's observations count what is in the
picture (`_in_the_picture()`) and `task-09-crossing`'s crowd observation at tick 385 reads the
eased view (it fails under the steady one).

**The test** (`tests/test_repeatable_day.gd`): day 8 walked twice in one process by the route rig
on real frames, 200 ticks, her place and the sum of every live event's place compared per tick; it
fails before the fix at tick 156, the first thing sent in, and holds that something was sent in so
it cannot pass over a still street. It combines the camera, the director and the rig on purpose:
no one of the three shows that the three agree.

## Rejected

- Widening the golden's tolerance: it hides the cause and moves with the machine's load.
- Making the scenery queue's budget deterministic in headless: the queue was never in the way;
  scenery draws, it moves no event.
- Fixing the physics delta from the first frame in the game: the physics delta was always fixed;
  the first frame's number of ticks was the harness's.
- Reading her unsmoothed tick place in every run: pops a sent-in thing into the picture (the camera's own per-tick place is not rejected: misty-penguin files it, once the unexplained point below is measured).

## Left open

- With interpolation off alone (smoothing on), two runs still parted at callback 156. Nothing here explains it; misty-penguin's first item measures it.
- A windowed run is not repeatable and is not claimed to be.
