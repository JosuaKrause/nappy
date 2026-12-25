# Whoever walks or drives keeps to a plan until something unexpected happens

**What the player gets:** less lag from the crowd, which is the largest part of a frame on the phone: a walker's or a car's way is worked out once and followed.

**The player's words:** "most of the time a movement path doesn't change. you can compute it once. you only need to recompute it if something unexpected happens" (inbox #2819 in spotted-otter).

**A design comes first.** It is a change of structure, so it is designed by the debate of two planners (**orchestrating**, "How a design is made") before anything is built, on measured figures: what each part of the crowd's step costs a tick and how often its answer differs from the tick before. That measurement is running (branch `investigate-what-a-step-of-the-crowd-asks-again`), and the design comes after it.

**What has to hold:** the fairness contracts (cars and crosswalks, warnings), nobody walks through anybody, the sleep and meter figures, and determinism.

**Proposed, not asked for** (open to the player's overturn), for the design to weigh:

- Each walker and car carries a plan: along this lane, at this speed, to this place (the next junction's edge, the back of the queue it joins, its door), worked out once with everything known ahead: the ground, bodies, closures, pockets and the light's cycle, which is a clock. A tick only moves it along the plan.
- The plan is worked out anew only when a listed thing happens: its end is reached; the car or walker in front changes its own plan (stops, turns, leaves); a light turns against it; a body is put down, moved or taken away on its way; she comes within a radius; a horn, a chase or a hold. Who depends on whom is told by an event and never asked every tick.
- Open for the design: what a stop costs in a queue, where each one behind wakes (a wave, spread over ticks); and whether near her everybody goes on as today and only whoever is out of view or far walks on a plan, which may be the first and cheapest step.
