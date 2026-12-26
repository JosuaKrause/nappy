# sunny-ibis — The hint to turn back keeps each body's size and asks its box first · 2026-12-25

For the lag on the player's phone, "The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again" (inbox #2808 in grassy-pelican). A cheap saving beside the entry's plan for the crowd; nothing seen or thought changes.

**What the hint cost.** `EventManager.bodies_on()`, the one question of which bodies lie in the narrow rectangle in front of her, was most of it: on day 1 with the cars in, natively, 280 of the hint's 350 us a tick, the closed tiles 9 and `WayBack.walked()` 16. It asked each of about 36 events whether it is gone and whether it is solid and only then for its box, and the box's size was worked out through the row's pieces on each call.

**What it is.** The size is kept, which is most of the saving: the row's body keeps `solid_reach()` as it is made, and a stance keeps a parked vehicle's rectangle once it is asked for. Neither value ever changes once made (an event stood somewhere else is given a new stance), so nothing has to be measured again. The box is then asked first, since it leaves few to ask the other two questions of. It follows where the body stands, so a body that moves, one that opens, is put down or goes away, and a barrier whose guard has walked off, are right on that tick. The turn-back hint is the only caller of `bodies_on()`; whoever else asks an event its box, the other hints and the dawn's planning among them, gets the same value for less.

**What was measured**, on one PC, nothing on a phone:

- Time: the web export with the game's engine in headless Chrome, draw calls dropped, the way of the player's two frame records replayed (the harness of `docs/evidence/sunny-ibis-phone-time-2026-12-25/`). One build held main's code and this one behind a switch read by `solid_reach()`, `parked_ground()` and `bodies_on()`, which the replay turned over every 24 ticks in the order main, this, this, main, leaving out each turn's first 6 ticks and counting while all 34 cars are in. The hint's `asks()`, us a tick, the machine's load 6 to 9 on 24 threads:

| Run | As on main | With the change | Less |
|---|---|---|---|
| way a, 1 | 397 | 194 | 204 |
| way b, 1 | 409 | 197 | 212 |
| way a, 2 | 346 | 163 | 183 |
| way b, 2 | 339 | 153 | 186 |

- Same as before: natively, every event's box against the box worked out anew from its pieces, and the answer against main's loop over her rectangle and one at each body, on 2148 of 2150 and 1917 of 1918 ticks of the two ways on day 1, and on 909 of the 2150 of one on day 9, where the day is lost part way. 163,000 boxes and 331,000 rectangles, none different.

**Rejected.** The two sizes kept on the event: faster (0.29 to 0.41 ms a tick less on the same harness, at a load of 7 to 21), since the box then costs fewer calls, and rejected as copies of what a row and a stance answer, right only while whoever changes a stance also measures again. Only the order of the questions, the size still worked out on each call: it leaves most of the cost. A list of the events near her, kept from tick to tick: an event moves, so the list would need a bound on how far. A distance from her past which nothing is asked, as the measurement's prototype had: a number picked, and every body within it is still asked in full. A spatial hash (**events**, "Things deliberately not done").

**Left as it is**, each on main too. The box is smaller than the solid pieces of four rows: the people beside the car accident's cars reach up to about 49 px out of it, a burnt-out car's ends stick about 4 px out of it, the reversing lorry's body reaches further along the street than it, and the repair van's box holds only the first of its two pieces. And once a roadblock's guard has gone after her, the box is still round the barrier but `holds_off()` asks the pieces where the guard is, so a press against the barrier asks no thought to turn back. A car that drives has a box that is the one point it stands on. Each was seen on a drawn map in a suite's rig; whether play meets it was not looked into.

**Held by** `tests/test_event_manager.gd`. For every row of the catalogue, cold and hot, on a street of each way and after a move, the box `bodies_on()` answers from is the one worked out anew from the row's and the stance's pieces (which holds the kept sizes, not that the box covers a body: the four rows above reach out of it). A roadblock whose guard has left is answered where its barrier stands and not where he is. Along a walk of day 9 the answer is what asking every event in turn gives. It goes red with the box taken from the event's own place, with a reach a tenth short and with a parked rectangle 4 px short on each side.
