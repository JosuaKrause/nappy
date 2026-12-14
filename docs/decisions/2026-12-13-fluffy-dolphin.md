# fluffy-dolphin — The crossing warning is called off in one place · 2026-12-13

The whole entry "The crossing warning's second call-off can never run", found by the work that moved the door-crossing tests onto drawn streets (gentle-otter-busy-dolphin). Not the player's request, and nothing in play changes.

**Built.** When she walks under a checkpoint's raised boom without being inspected, the guard raises his hand and she has a moment to walk back, which calls the warning off. `CheckpointController.watch_the_door_lines()` did that in two places; the second, and the helper only it called (`_crossing_is_on()`), are gone. The one left is in `_run_the_crossing_warning()`, and `tests/test_resistance_crossing.gd` fails nine checks with it turned off.

**Why nothing reached the second.** While a crossing warns her, her side of its line at the end of a frame is the side she crossed to, since the first call-off fires on any other. So a crossing of that line on the next frame puts her on another side, which the first has already answered before the second is asked. Each case the entry named comes to the same:
- The line crossed exactly: a side of zero differs from either side, so the first fires.
- Another body of the same street door: a door's bodies stand on one line, so crossing one is crossing all of them.
- A warning that starts on the frame starts after the place the second stood, and one that runs out on it is already cleared.
- Two doors at once: a door on another line is kept as a held crossing, which neither call-off touches.
- She is put down somewhere else (an inspection's release, a day's start): no warning is pending there, since being held for an inspection calls it off first.

**Unreachable in play, not by every call.** Put down with `teleport_to()` on the far side of the line while a crossing warns her, then walked back over it, she did reach the second call-off; without it that walk back is kept as a held crossing and the warning runs on. No path in the game does this. A new caller of `teleport_to()` or `reset_at()` calls a pending crossing off first.

**Rejected:** keeping the second as a guard against two bodies of one door standing a fraction of a pixel apart. They stand on the centers of tiles, so two lines are the same or at least half a tile apart.
