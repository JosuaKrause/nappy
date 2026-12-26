# A figure on a route steps aside at a body

**Step 9 of the plan** (section 3.3). **She sees:** a dog walker or a patrol on a side with a mailbox or a hydrant walks round it, and is never inside it.

**The player's words:** "we need to be careful about placing them" (inbox #2445 in plush-yak).

**What it is:** `EventRouteWalk._keep_to()`, the one place every route is walked, moves the point the route has reached toward the houses by what the owner answers for that place and the figure's radius, rising over 24 px along before the foot and falling after it. The route itself is not changed, so its length, its beat and every rule that reads it stay. Only a leg that runs along a side is moved.

**Files:** `event_route_walk.gd`, `event_behaviours.gd`. **Waits for:** nothing. **events**, **city** and **godot** govern the files.

**Checks:** a patrol made by `PlanBuilder`, a dog walker sent by the director and one that takes a further leg each pass each kind, reach the end of their route and are never in a foot.
