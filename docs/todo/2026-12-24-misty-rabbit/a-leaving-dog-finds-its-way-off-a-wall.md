# A dog that leaves finds its way off a wall

**What happens:** it runs at a wall nearly square on and slides along it by a fraction of a pixel a tick until the 6 s limit ends it. `EventDeparture.leave()` (`src/events/simulation/behaviours/event_departure.gd`) looks for a way out only when a step is exactly zero, so it never looks.

**How often:** of 1,560 chases, 19 stuck for over a second, 8 of them for 5 to 6 s.

**Where:** seed 4242 at (6485, 4785) with her at (6416, 4447); at (6274, 1660); at (6479, 4162). Seed 1 at (4746, 417) with her at (4816, 222); at (4451, 6094); at (4168, 3206); at (6486, 6397).

**Proposed, not asked for:** a step that makes too little ground counts as no step, by the measure the chase has for this (`EventPursuit.MAKES_GROUND`, a quarter of the step).

**Built when:** none of those places holds a leaving dog, and no departure that goes well today changes.
