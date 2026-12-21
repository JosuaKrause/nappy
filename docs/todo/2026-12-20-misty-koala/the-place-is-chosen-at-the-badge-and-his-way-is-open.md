# The place is chosen at the badge, and his way to her is open

**What it is:** the siting of a row that comes down her sidewalk (`cyclist`; the loose dog for the first half only) asks, for every candidate place, whether the way from it to her is open, and for the biker fixes his street and sidewalk when the badge goes up.

**Where:**
- `src/events/simulation/pending_warning.gd`: `down_her_line()` and `_down_her_line()` (the search sideways and further down her line), `_may_stand()` (what a place must satisfy: open to the row, a ground it stands on, wholly out of her sight), and the doc comment saying `direction` is fixed when the warning goes up. The new rule is one more thing a candidate must pass, and the part of the search that picks the street and sidewalk is separate from the part that picks how far along it.
- `src/events/simulation/events_ahead.gd`: `_warn_down_her_line()` (the `where` it hands the badge, asked again when the badge ends), `_send_down_her_line()` (the loose dog, created at once on the director's route) and `_route_down_her_line()` (the route cut by `Navigator.trim()`).
- The row `_cyclist()` in `src/events/data/event_catalogue.gd`, and `EventDef.comes_down_her_line()` for the loose dog.
- `EventDirector.due()` and the siting beside it (`src/events/simulation/event_director.gd`), which already ask for a route and sweep the spots she could reach while the badge is up (tawny-goose).

**What "his way to her is open" is asked of:** the route he is created on (`PendingWarning.route_down_her_line()`, cut by `Navigator.trim()`) and the closures of the day, which the navigator already knows; never a second geometry of the streets built for this. A candidate whose trimmed route is cut before it reaches her, or has fewer than two points, is not a candidate, and nothing beyond a closed-off street is looked at.

**What is chosen when, the filer's proposal for the plainer build** (the player named no mechanism): at the warning the search runs as today and also returns the street and sidewalk it found (the piece of ground, not the point), which the warning keeps with the direction it already keeps. When the badge ends, the point is found on that sidewalk again, as far along it as is just out of sight from where she then stands, and the thing is created there at once. If that sidewalk has no such point then (she has walked on until it is all in sight, or it ends), the warning is withdrawn as it is today where its ground has no place. Where it is the better build to keep a whole place chosen at the warning and move it along the sidewalk only, the builder says so and why.

**The check:**
- A closure between a candidate place and her refuses that candidate: a test on a city with a closed-off street across the sidewalk, the candidate beyond it never chosen, one before it chosen.
- A place chosen at the badge is kept when she turns: a test that puts the warning up, turns her through the other three directions, and ends the badge, and finds the same street and sidewalk each time.
- He is still created wholly out of sight, on the frame the badge ends, with the badge-to-reach time unchanged.
- The loose dog's place is open to her by the same check, and it is still created at once.

**What may not change:** the badge-to-reach time the fairness contract holds (`Tuning.OFFSCREEN_WARNING_MIN`, and `EventDef.warning_time()` measured from the badge), the badge's length (`Tuning.WARNING_ALONE_MAX`), and that he is created out of sight. Nothing drawn is refused or withdrawn for him (gray-bunny).

**Open for the builder to read first:** `tools/decisions.sh --in all "down her line"`, M207, M226 and tawny-goose; the check tawny-goose added (`EventDirector._has_a_route_while_its_badge_is_up()`) sweeps the spots she could reach and may already carry most of the open-way question; reuse it before writing another.

**What is judged:** by the player, in play: that the biker no longer turns round at a closed street, and that his place does not swing round when she turns away from the warning.
