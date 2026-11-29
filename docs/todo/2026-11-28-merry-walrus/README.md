priority: now

# merry-walrus — The game is laggy again · filed 2026-11-28

**The ask** (speckled-elk #1811): "it is now very laggy we need to sort that out".

**Read as:** `main` plays with visible lag that the player did not see before, and the lag is found and fixed, not only measured.

**Then** (speckled-elk #1811): "it's also laggy on the laptop so you can measure yourself actually". Then: "not web export", and "normal game". **Read as:** the lag shows in the desktop build on a laptop (the game run natively, as `tools/run.sh` runs it), so the desktop build is measured here, on this machine, without waiting on a frame record from the player.

**Related entries,** each about a cost measured before: silver-finch (the frames that carry the physics tick take 17 ms, not 10), frosty-raven (the crowd tick costs 29 percent more than before the refactor), plush-puffin (streaming's lookup costs more than before the refactor), polite-plover, misty-raven, downy-hare and tall-raven (the convoy's siting costs several frames each time the director sites it). This entry is the player's report of what they feel; those are measurements of parts.

**Proposed, not asked for:** the band `now` is the default for a note from playing (**playtest-feedback**), not the player's word; how the lag is measured and the bar it is fixed to are in the item, marked there.

**What the frame record names now** (headless, `--route` walk, seeds 12345 and 777, days 1, 8 and 12; the record's own header says what a headless run cannot show: no render, no draw):

- **`physics_rest` was mostly the measuring rig.** The `--route` walker's own planning and steering (`RouteRig._physics_process()`) has its own bucket, `rig`, zero in play. Every worst `physics_rest` frame of a route walk (84 to 123 ms on the day's first tick, 34 to 73 ms at each new leg) is the rig; `physics_rest` falls from a mean of 0.28 ms to 0.09 to 0.11 ms once the rig is taken out, and the rig's own mean is 0.05 to 0.20 ms. Of the frames over 16.7 ms, a third to a half are the rig's (day 8, seed 777: 11 recorded, 7 without the rig). A comparison of two trees' `physics_rest` is a comparison of their rigs, so a measuring walk reads `frame_usec` less `rig_usec`.
- **The engine's own tail of a physics step is small.** `physics_tail` (the deferred calls the physics callbacks queued and the physics server's step) has a mean of 0.04 ms and no frame over 3 ms.
- **The resistance places a task in the tick that touches its mark.** `resistance` holds 65 ms on day 8 (the mark's touch: `ResistanceDirector._on_contact_completed()` places the task it unlocks, 60 ms of it in `_place_contact()`: the day's fire fronts `_fronts_a_fire_catches_on()` about 37 ms, `_pick_reachable()` about 21 ms, the way confirmation about 5 ms twice), 37 ms on day 12, 19 ms on the tick after the first mark placement, and a first contact placed at the dawn takes about 107 ms (the way confirmation draws the ground along the way, 89 ms). These are the game's own hitches, one or two a day, in a physics callback.
- **The first frame of the debug readout is 66 to 74 ms** (`process_rest`), which the 8 catch-up physics ticks behind it follow (a 39 ms crowd tick and 22 ms of events on day 1). It exists only where the readout is up, as in a `--frame-record` run, and starts every measured walk with a hitch of its own.
- **What stays unnamed:** `events` holds frames of 20 to 62 ms with no mark in them (8.97 s on day 8, seed 777; 4.8 s and 6.5 s on day 12), inside `EventManager._physics_process()`; `crowd` holds the catch-up ticks' 15 to 39 ms. Both are named a bucket only.

**Items.** `find-and-fix.md`, `place-the-task-in-pieces.md`, `name-the-events-spikes.md`.
