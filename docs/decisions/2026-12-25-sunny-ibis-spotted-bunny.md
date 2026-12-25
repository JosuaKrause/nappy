# sunny-ibis — The hint to turn back asks each body's box first · 2026-12-25

For the lag on the player's phone, "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again" (inbox #2808 in grassy-pelican). A cheap saving beside the entry's plan for the crowd; nothing seen or thought changes.

**What the hint cost.** `EventManager.bodies_on()`, the one question of which bodies lie in the narrow rectangle in front of her, was most of it: on day 1 with the cars in, natively, 280 of the hint's 350 us a tick, the closed tiles 9 and `WayBack.walked()` 16. It asked each of about 36 events whether it is gone and whether it is solid and only then for its box, and the box's reach was worked out through the row's pieces each time.

**What it is.** The box is asked first and the other two only of a body whose box lies on the rectangle. An event works out what its box is made from once, as it is set up and again when it is stood somewhere else: a parked vehicle's own rectangle, or its row's `solid_reach()`. The box follows where the body stands as before, so a body that moves, one whose guard walks off its barrier, one that opens, is put down or goes away is right on that tick. The turn-back hint is the only caller of `bodies_on()`; the other hints that ask an event its box get the cheaper box with the same value.

**What was measured**, on one PC, nothing on a phone:

- Time: the web export with the game's engine in headless Chrome, draw calls dropped, the way of the player's two frame records replayed, main's question and the new one taking turns of 24 ticks in both orders inside one run, two runs of each way, the machine's load 7 to 21 on 24 threads. The hint's `asks()` took 385 to 556 us a tick as on main and 95 to 143 us with the change, 0.29 to 0.41 ms a tick less.
- Same as before: natively, every tick of both ways on day 1 and of one on day 9, every event's box against the box worked out as main does, and the answer against main's loop over her rectangle and one at each body. 163,000 boxes and 331,000 rectangles, none different.

**Rejected.** A list of the events near her, kept from tick to tick: an event moves, so the list would need a bound on how far, and the box is cheap enough to ask of every one. A distance from her past which nothing is asked, as the measurement's prototype had: a number picked, and it saves less, since every body within it is still asked in full. A spatial hash (**events**, "Things deliberately not done").

**Left as it is.** The box is smaller than the solid pieces of three rows, on main too: a burnt-out car's ends stick about 4 px out of it, the reversing lorry's body reaches further along the street than it, and the repair van's box holds only the first of its two pieces. A press against such a part asks no thought to turn back. A car that drives has a box that is the one point it stands on. Each was seen on a drawn map in a suite's rig; whether play meets it was not looked into.

**Held by** `tests/test_event_manager.gd`: every row of the catalogue, cold and hot, is answered for over the whole ground its row says, on a street of each way and after a move, and along a walk of day 9 the answer is what asking every event in turn gives. It goes red with the reach a tenth short and with the box not worked out again on a move.
