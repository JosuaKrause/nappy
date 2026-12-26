# A free step is carried round a body

**Step 10 of the plan** (section 3.3). **She sees:** a chaser who runs at her past a mailbox goes round it as she does, and is never stopped by it.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak).

**What it is:** `Navigator.step()` stays as it is, since a route's walk ends when a step comes back other than asked and the officers' way asks whether a whole leg comes back whole. A new `Navigator.step_round()` takes that step and carries it round a body: it ends on the body's rounded rim, never on its road face from the sidewalk, a step dead on goes toward the houses, and it is never longer than the step asked for. Only those who steer freely call it: `EventPursuit`, `EventGrab`, `EventDeparture`, `RoadblockFarGuard`, and `Navigator.reaches()`.

**Files:** `src/world/navigator.gd`, `event_pursuit.gd`, `event_grab.gd`, `event_departure.gd`, `roadblock_far_guard.gd`. **Waits for:** nothing. **events**, **designing-classes** and **godot** govern the files.

**Checks:** a chaser run straight at each kind from the road, from the houses and along the curb passes it and never stands in it or, coming along the sidewalk, on the road; a chase down a side with a spot ends with the gap of the chase with none, to 10 px (a start value); `Navigator.step()` answers every step as on main.
