# The fields that are decisions, and the ones that are not

Read this before adding a row, or before changing a row's `spawn_mode`, `on_her_way`, `lethal`,
`pavement_side`, `departs_at` or `flock`, or what `event_rules::role_for()` answers
(`game/crates/rows/src/`).

**`spawn_mode` is a decision.** `SpawnMode::Map` is the default and is right for anything the player could plan
around: it is a place, and finding out it is there is what walking a street is for.
`SpawnMode::AheadOfPlayer` is for the small number whose entire content is *the moment it happens to you* —
three seconds of cat is not a place. `SpawnMode::TowardPlayer` (`cyclist`, `loose_dog`) is sited on her line
coming at her: traffic she answers with a route, not an ambush. Neither director-sited mode may
obstruct.

**`OnHerWay` is a decision about *when* a place is chosen.** A `Map` row, a one-shot
(day 3's fire) or recurring (the poster crews), never mobile, placed by her walk rather than at
dawn; `EventDef::validate()` faults any other combination.

**`lethal` is a decision, and a row that ends the day (`LethalSpec::ends_the_day()`) decides where the thing goes as well as what it does.**

**The role is not a decision.** `role_for()` reads it off the def: scenery, ambient
and director-sited rows get none; a one-shot is a **set piece**, sited on her way, since something
she must meet exists wherever she goes (`docs/CITY.md`, "A set piece has to be met"), and
`EventDef::validate()` faults a one-shot without `on_her_way`; a row that ends the day, a `walk_through_cost()`
at or over `event_rules::WALL_WORTH_OF_COST` (a share of the meter), or a reach that leaves no
line past it along a sidewalk makes a **wall** (zero copies on any cell a route runs along);
anything else is **friction** (weighted onto the corridor). The role of a row with a pacing route
(`RouteSpec::pacing()`) depends on where its beat runs, so the crate `street-judge` decides it where a
candidate is judged, and the beat exists. A row that wants a role its data does not imply needs a
change to `role_for()`, not a new field.

**A row's weight on a kind of ground is one number, set on the row.** `EventDraft::weighed_on()`
writes it beside the row's `weight` in the catalogue, as a multiple of it, where the row is rare on a
ground or never stands there though its tiles lie there; every other ground its `placement` lists
weighs one (`EventDef::weight_on()`, which a unit's bag fill reads, `dawn-draws/src/fills.rs`). It is no table
beside the catalogue, and `EventDef::validate()` faults a weight on ground the row cannot stand on.

**What a row takes of a street is not a decision either.** `EventDef::takes_of_a_street()` reads it
off the row's ground (a section where it stands on the carriageway, else one sidewalk location),
and a street draws a row only while it has that much room left (`dawn-draws/src/room.rs`). Nothing a street draws
takes the whole street: the rows that drive a street's length, the police patrol and the military
convoy, are sent ahead of her by the director (`EventDef::is_sent_ahead()`) and drawn by no unit.

**`obstructs_within()` is not a decision.** If it stands still and it is drawn, it is solid at half
its silhouette.

**`pavement_side` usually is not one either** — `Pavement::Any` is right for most rows. `Parked` is for a vehicle or a
skip standing on a sidewalk, which it stands across so that she cannot pass; a kerb (`AtTheKerb`) is for a
small thing at the road's edge that leaves her the lane beside it; a wall (`AgainstTheBuilding`) is for what
belongs to a frontage, a lorry backing in or a poster crew.

**A row standing still on a sidewalk leaves her no lane of it, or says that it does.** Where its body stands across
the sidewalk, and the strip it leaves on either side, is `SidewalkStance`'s for every street width, never worked out
again beside it. `EventDef::validate()` faults an object or a vehicle that leaves 28px on one kind of street and
does not set `leaves_a_lane`, and one that sets it and leaves less; change the body or the lane it
wants, not the check. `rows/tests/catalogue_rules.rs` asks that of every row, `seals/src/sites/tests/shut.rs`
holds the widest strip the bodies leave her, and `the-game/src/play/tests/shut_sidewalks.rs` walks her at the row on every
line of the sidewalk.

**`departs_at` is only a decision for a stationary event with a `duration`.** Anything mobile
already leaves at its own speed, and anything without a duration never ends.

**A flock (`FlockSpec::of(count, spread)`) changes what a row *is* rather than what it does.** Reach
for it only when the event genuinely is a number of creatures, and set its spread out of the outer
radius rather than on top of it.
