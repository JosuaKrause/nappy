# The place is chosen at the badge, and the way to her is open

**What it is:** a row with a badge, the biker and the charging dog, fixes its street and sidewalk when the badge goes up (half b); and whichever of the last list below a closure can strand is asked for every candidate place whether the way from it to her is open (half a). The rows down her sidewalk and the charging dog are asked that already (`SpawnSiting.comes_to_her()`).

**Where:**
- `src/events/simulation/pending_warning.gd`: `down_her_line()` and `_down_her_line()` (the search sideways and further down her line), `_is_a_place()` and `_comes_from()` (what a place must satisfy: a ground the row stands on, wholly out of her sight, open to it, its way to her open), and the doc comment saying `direction` is fixed when the warning goes up. The part of the search that picks the street and sidewalk becomes separate from the part that picks how far along it.
- `src/events/simulation/events_ahead.gd`: `_warn_down_her_line()` (the `where` it hands the badge, asked again when the badge ends) and `_route_down_her_line()` (the route cut by `Navigator.trim()`).
- **The charging dog:** `EventsAhead._warn_down_her_heading()` and `PendingWarning.along_her_heading()`, which steps down her heading to the first place open to it and out of sight, and takes it where its way to her is open; and `PendingWarning.tick()`, which asks `_where` again when the half second ends. Half (b) keeps the bearing as it already does and the ground it found, and finds only the point again.
- **Read, and in wherever the builder finds a closure can strand them** (the README's last bullet of the reading): `EventsAhead._warn_in_its_lane()` with `EventDirector.leg_in_the_lane()` (the convoy and the column), `EventSpawner._summon_the_sighted_row()` with `PendingWarning.on_its_route()` (the fire engine), `WarningBoard.send_from_out_of_sight()` with `EventsAhead.send_a_pursuer()` and `ResistanceDirector._send_at_her()` (the pursuers). The builder reads each far enough to say whether a closure can strand it and reports, before building, which are in; each one a closure can strand is built with the others (the README's reading of the player's words), and none is asked of the player.
- The row `_cyclist()` in `src/events/data/event_catalogue.gd`.
- `EventDirector.due()` and the siting beside it (`src/events/simulation/event_director.gd`), which already ask for a route and sweep the spots she could reach while the badge is up (tawny-goose).

**What "its way to her is open" is asked of:** the day's ground and closures as the navigator knows them (`Navigator.is_open_way()`, what `SpawnSiting.comes_to_her()` asks as far as her level); never a second geometry of the streets built for this. Nothing beyond a closed-off street is looked at.

**Proposed, not asked for:** the player named no mechanism, and the plainer build is the alternative this proposal replaces: the whole place chosen at the warning and moved along the sidewalk only as she walks, which keeps a point where a place that is too near would show. The proposal: at the warning the search runs as today and also returns the street and sidewalk it found (the piece of ground, not the point), which the warning keeps with the direction it already keeps. When the badge ends, the point is found on that sidewalk again, as far along it as is just out of sight from where she then stands, and the thing is created there at once. If that sidewalk has no such point then (she has walked on until it is all in sight, or it ends), the warning is withdrawn as it is today where its ground has no place. Where the plainer build is the better one, the builder says so and why.

**The check:**
- A place chosen at the badge is kept when she turns: a test that puts the warning up, turns her through the other three directions, and ends the badge, and finds the same street and sidewalk each time.
- He is still created wholly out of sight, on the frame the badge ends, with the badge-to-reach time unchanged.
- The charging dog's place is kept from its half-second badge on.

**What may not change:** the badge-to-reach time the fairness contract holds (`Tuning.OFFSCREEN_WARNING_MIN`, and `EventDef.warning_time()` measured from the badge), the badge's length (`Tuning.WARNING_ALONE_MAX`), and that he is created out of sight. Nothing drawn is refused or withdrawn for him (gray-bunny).

**Open for the builder to read first:** `tools/decisions.sh --in all "down her line"`, M207, M226 and tawny-goose; the check tawny-goose added (`EventDirector._has_a_route_while_its_badge_is_up()`) sweeps the spots she could reach and asks each of them for a place his way to her is open from; reuse it before writing another.

**What is judged:** by the player, in play: that nothing placed ahead of her turns round at a closed street, and that a badged row's place does not swing round when she turns away from the warning.
