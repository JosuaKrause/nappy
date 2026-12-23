# The biker's place is chosen at the badge

**What it is:** the biker's badge goes up with his direction fixed, and his street and sidewalk are to be fixed then too and kept when she turns; only how far along is found when the badge ends. The same holds for the charging dog, whose line is to be kept from its half-second badge on (`EventsAhead._warn_down_her_heading()`, `PendingWarning.along_her_heading()`).

**Where:**
- `src/events/simulation/pending_warning.gd`: `down_her_line()` and `_down_her_line()` (the search sideways and further down her line), `_is_a_place()`, `_comes_from()` and `_is_on_her_side()`, and `further_along_the_line()`, which already finds the point again on a kept line for a pursuer sent from out of her sight.
- `src/events/simulation/events_ahead.gd`: `_warn_down_her_line()` (the `where` it hands the badge, asked again when the badge ends) and `_route_down_her_line()` (the route cut by `Navigator.trim()`).
- `EventDirector.due()` and the siting beside it (`src/events/simulation/event_director.gd`), which sweep the spots she could reach while the badge is up and ask each for a place (`_has_a_route_while_its_badge_is_up()`); a kept sidewalk changes what that check has to ask.

**The check:**
- A place chosen at the badge is kept when she turns: a test that puts the warning up, turns her through the other three directions, and ends the badge, and finds the same street and sidewalk each time.
- He is still created wholly out of sight, on the frame the badge ends, with the badge-to-reach time unchanged.
- His badge does not come down with nothing after it once his place is kept.

**What may not change:** the badge-to-reach time the fairness contract holds (`Tuning.OFFSCREEN_WARNING_MIN`, and `EventDef.warning_time()` measured from the badge), the badge's length (`Tuning.WARNING_ALONE_MAX`), and that he is created out of sight. Nothing drawn is refused or withdrawn for him (gray-bunny).

**Open for the builder to read first:** `tools/decisions.sh --in all "down her line"`, M207, M226, tawny-goose and merry-owl.

**What is judged:** by the player, in play: that the biker's place does not swing round when she turns away from the warning.
