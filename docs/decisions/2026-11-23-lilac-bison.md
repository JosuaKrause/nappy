# lilac-bison — Nothing keeps the live events' list across frames, so no test holds its identity · 2026-12-13

The whole entry "Nothing asserts that the array the event manager's instances() handed out is the one a retirement changes", found by a review of minty-quail's work. Not the player's request.

**What the entry rested on is not so.** It asked for a test that a retirement changes the very array `EventManager.instances()` handed out before it, because the screen-edge badge (the small picture at the screen's edge that points at a thing off screen) was said to hold that array across frames. It does not: `DangerEdge._measure()` asks for the list every frame. No class under `src/` keeps it in a member, the excitement halo does not read it, and every other reader walks it within one call; the two that change the world while they walk it (`EventsAhead`, `EventManager._step_events()`) walk a copy.

**Built.** The three comments that named the badge and the halo as holders, on the list in `EventWorld` and at the retirement in `EventStreaming`, say what is true: one list, handed out by reference, changed in place, asked for afresh by every reader.

**Rejected: the test.** With no reader holding the array, a retirement that handed out a fresh one would change nothing in the game, so a test of the array's identity would restate how `keep_only()` is written. What a reader can see, that a retired event leaves the list and the others stay, is held by `tests/test_event_manager.gd`. A later class that wants to keep the list between frames brings the test with it.
