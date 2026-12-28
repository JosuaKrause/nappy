# Nappy — Events

An **event** is anything in the world that pushes the excitement meter. Events are data
(`EventDef` rows, each written through an `EventDraft`) plus the abilities a row's data ask for
(`game/crates/an-event`).

## Where events are defined

Defs are constructed in code, in `game/crates/rows/src/catalogue_rows.rs`, not kept in data
files. They are reviewable in a diff, they can be validated on load, and the fairness
contract can be asserted over the whole catalogue in a test. Nothing here needs an editor
to tune, and a catalogue that lives in one file is easier to balance than forty resources.

## EventDef fields

**A row is written through an `EventDraft` and never changed after it is built.** The catalogue
says one statement per thing the row is (`row.look(...)`, `row.body(...)`, `row.field(...)`,
`row.drawn(weight, most)`), then `build()` hands back the `EventDef`. A part is a value nothing
changes, so a row and every copy of it share the parts they have in common. A copy of a row (its
heated shape, the one sent ahead, the one warned first, the one for a later day) is the row's
`redraft()`, the parts it differs in written over it and built again. The table below says what
each setting of the row means; a part a row says nothing of holds that part's plain default.

| Field | Meaning |
| --- | --- |
| `id` | Unique string key |
| `kind` | `EventKind::Recurring`, `EventKind::OneShot`, `EventKind::Scripted`, `EventKind::Ambient` |
| `first_day` | Earliest day it can appear (1-based) |
| `last_day` | Latest day it can appear (`0` = never expires) |
| `weight` | How often the row is drawn against the others: in a unit's bag (`Fills`), in the moments (`owed::owe_the_moments()`) and in her route's bag (`Director`) |
| `weight_on()` | A row's weight on one kind of ground (`placement_ground::Kind`), as a multiple of its `weight`: written by `EventDraft::weighed_on()` in the catalogue where the row is rare there or never stands there though its tiles lie there; one elsewhere on ground its `placement` lists, nothing on ground it does not. A copy redrafted from the row keeps it |
| `max_per_day` | Cap on simultaneous instances |
| `placement` | Which tile types it may spawn on |
| `field()` | A `FieldSpec` (`game/crates/rows/src/field_spec.rs`), written once by `EventDraft::field()` and never changed (a refinement returns a new value; the row's copies share it): **the noise the row adds**, as one value. It is made by `FieldSpec::of(peak, inner, outer)` and refined by `with_a_core(rate, reach)`, `pulsing_every(seconds)`, `swelling_by(multiplier)`, `through_walls()`, `as_one_barrier()` and `from_its_centre()`, and asked as `peak()`, `core_within()`, `heard_within()`, `core_rate()`, `core_reach()`, `pulses_every()`, `passes_walls()`, `counts_as_one_barrier()` and `is_priced_from_its_centre()` (the row answers the first five and `pulses_every()` itself). **This document's prose calls its settings by their quantities**: the *peak* (also *intensity*), the excitement per second at the centre; the *inner radius* and the *outer radius*, the falloff geometry in px; the *core rate* and *core reach*, a louder inner part of the same field, both `0` for every row but `leaf_blower`, the same curve over the shorter band from the inner radius to the core reach, the row's price being **the larger** of the core and the field (see "The emission model"); the *falloff*, the drop between the two radii, `peak * (1 - t²)`, the one curve every row shares and every number in this document was measured at; the *pulse period*, seconds per intensity cycle (`0` = constant); the *swell*, the multiplier the peak reaches at the end of the row's duration; whether the field passes through walls (something outside the walls of the world she is in: no wall stops its field, and the world shows it as it comes (`Told::BangOutside`; the building lights every window), the explosion outside the building alone (`EventCatalogue::explosion_outside()`)); whether it counts as one barrier (a piece of the region boundary, a street being held: the three that are (`checkpoint_hut`, `checkpoint_gate`, `roadblock`) charge the meter as **one** source, the strongest at her position, rather than as their sum, and everything else in the catalogue still sums; see "Checkpoints"); and whether the field is priced from the row's centre rather than its body (`fire_truck`) |
| `duration` | Seconds active (`0` = whole day) |
| `warning()` | A `WarningSpec` (`game/crates/rows/src/warning_spec.rs`), written once by `EventDraft::warning()` and never changed (a refinement returns a new value; the row's copies share it): **what the row does before it acts**, as one value. It is made by `WarningSpec::lasting(seconds)`, and a row that sets none has `warning_spec::DEFAULT_SECONDS` (2.5s, announced), and refined by `holding_still()`, `unannounced()`, `warned_first()`, `badged_for(seconds)`, `cut_to(seconds)` and `from_the_moment_she_sees_it(seconds, near)`, and asked as `telegraphs_for()`, `holds_still()`, `telegraphs_its_coming()`, `is_warned_first()` and `badge_notice()` (the row answers the first three itself). **The telegraph** is the seconds of visible warning before full intensity. **Holding still** is a row that stays put until its telegraph is over, then goes: the default is off, which is right when the telegraph *is* the approach, and on when it is a posture — see the cat, below. **Announced** is whether its coming is told at the screen edge: the rule is in "What telegraphs", and a row that does not telegraph its coming is outside the badge and warning-first placement. **Warned first** is a row that only ever enters the world under a warning that runs before it exists ("Everything arrives from off screen"). **The badge notice** is the seconds of notice from off screen before it can be seen: its badge alone for a row warned of first, the closing lead of a row created at once from beyond the edge of the view (`EventDef::warned_for()`). **From the moment she sees it** is a warning whose clock starts once the whole of the thing is in the picture, and which ends early where it comes near her; the thing makes no noise until then (`game/crates/an-event/src/the_event/seen_warning.rs`): the dog of day 1's lesson (3), and no row of the catalogue |
| `thought()` | A `ThoughtSpec` (`game/crates/rows/src/thought_spec.rs`), written once by `EventDraft::thought()` and never changed: **which thought about a thing she has seen the row may raise**, as one value, and every row declares one (`EventDef::validate()` refuses a row that does not): to avoid (`to_avoid()`, with the answer true of it, `crossed_for()`), or none (a harmless thing among them), and a row that raises a thought also says what she calls the thing (`called()`: the key of her name for it and, where it is loud, of the sound it makes; `EventDef::validate()` refuses a row that raises one with no name). `SeenThings` names a thing only by the cases its row declares ("What each thought teaches" has the table of every row's declaration). `EventDef::thought()` hands it on, to a live event through its row (`ThoughtSpec::raises()` asks whether it raises any), and `picture_tables::thought_picture_of()` gives the pictures a thought about it shows |
| `repeat_every` | Whether a planned row comes again, a fresh instance each time, on its plan's own clock (`EventManager`): seconds from one coming to the next, `0` for every row that comes once. A plan may carry its own period (`EventPlan::comes_again_every()`), as each of the building's vents does; the explosion outside comes every `event_catalogue::FINALE_EXPLOSION_INTERVAL`, but not while she is on the ground its plan stays off (`EventPlan::stay_off()`: the first one due there waits for her to leave it, a later one is left out). Only a `SpawnMode::Map` row has a plan to repeat on. A plan can also come again with no clock, each time she steps onto a piece of ground (`EventPlan::come_whenever_she_steps_on()`): the `masked_pursuer` |
| `route()` | A `RouteSpec` (`game/crates/rows/src/route_spec.rs`), written once by `EventDraft::route()` and never changed (a refinement returns a new value; the row's copies share it): **how the row travels**, as one value. It is made by `RouteSpec::none()` (the row stays where it is placed) or `RouteSpec::at(speed, kind)` (a route walked at that many px/s), and refined by `up_to_tiles(count)`, `pacing()` and `parking_where_it_arrives()`. **A route is one thing**, so a speed on a row that does not move and a stop at the end of a route that does not exist cannot be written. The row answers `moves()` itself; the part answers `speed()` (0 for a row that stays put), `kind()`, `tiles()`, `paces_a_beat()` and `parks_where_it_arrives()`. *Its kind* says how the scheduler builds the route at the row's tile (`PlanBuilder::build()`): `route_spec::Kind::AlongStreet`, or `route_spec::Kind::AcrossItsAlley`, the dash the instance builds itself from the alley it landed in (`alley_mouse`); `tiles()` is the most tiles an `route_spec::Kind::AlongStreet` route runs, 24 unless written. *Pacing* walks the route and turns round at the ends, for ever: the difference between a journey and a **beat** — see `homeless_yeller`. *Parking where it arrives* stops the row where its route ends and keeps it there for the rest of the day, a decision about cost rather than motion — see `fire_truck` |
| `flock()` | A `FlockSpec` (`game/crates/rows/src/flock_spec.rs`), written once by `EventDraft::flock()` and never changed: **how many creatures the row is and how far they spread**, as one value. It is made by `FlockSpec::none()` (one body) or `FlockSpec::of(count, spread)` (that many creatures wheeling inside that many px of the row's middle, the ground they stand on and the air they wheel in, well inside the field they emit over). The row answers `is_a_flock()`; the part answers `count()` and `spread()` — see `pigeon_flock` |
| `spawn_mode` | `SpawnMode::Map` (sited when the day is planned) or `SpawnMode::AheadOfPlayer` (sited in front of her, while she walks) — see "Where an event happens" |
| `on_her_way` | An `OnHerWay`, or null: the day plans the row and leaves where it stands to the walk she takes, a tile of its own ground ahead of her once her heading is clear (day 3's fire, `poster_crew`). `on_her_way.pastes_a_front()` sites it in front of a blank ground-floor cell of a building's front, facing the wall (`poster_crew`) — see "Where an event happens" |
| `from_day_after` | A `DaySwitch` for a row whose siting and notice change once its first appearance is over: `spawn_mode_on(day)` answers the row's own `spawn_mode` through `after_day()` and the switch's own past it, and the notice follows the same day. Null (the default) means the row is the same every day. `charging_dog` is the one row that carries it: `SpawnMode::AheadOfPlayer` with no notice on `RUN_TAUGHT_DAY`, then `SpawnMode::Map` with a 130px notice (its one radius, inside its 150px field — see "Every charger that does not arrive charging warns first"), so a `SpawnMode::Map` placement waits for her instead of announcing itself the moment it streams in. A placement past the switch is handed a copy carrying the later notice (`EventDef::for_day()`) |
| `departs_at` | How fast it removes itself when it is over (px/s). **Nothing vanishes while you are looking at it** — see "Going away". Anything that moves along a route leaves at its own route speed and needs no value here |
| `pursuit` | A `PursuitSpec`, or null for a row that does not pursue: it comes after **her** rather than along a path, at its `speed`, strictly between a walk and a run — the one thing running is the answer to, see `refusal_of_pursuit()` (`game/crates/rows/src/event_refusal.rs`). Its fields: |
| `pursuit.start()` | How its chase begins. `Start::Notices` (the default): one that waits for her (`notice`) warns inside its one radius and charges if she is still inside once `PursuitSpec::warns_for()` has run; one with no notice closes on her through its telegraph and lunges at its stand-off (the day-3 dog). `Start::SetsOffBesideHer`: put down inside its own stand-off to charge her (the men an investigating vehicle lets out, `EventCatalogue::man_out_of()`), so it never lunges early, never backs off, holds its ground and charges when its notice has run its whole length, owed the badge's `tuning::OFFSCREEN_WARNING_MIN` rather than an approach's `PURSUIT_MIN_NOTICE`. `Start::ChargesAtOnce`: charges from its first frame because its warning came before it was set on her (`door_guard`, after the hut guard's raised hand for the warning every charger keeps, `ChargerTiming::warning()`, "Checkpoints"); its `telegraphs_for()` is 0 and it owes no notice of its own. `Start::ArrivesChasing`: warned of by its badge alone and created already chasing her (the robber and the guard a done task sends) |
| `pursuit.warns_for()` | How long a pursuer that waits for her warns before it charges, in seconds: from the frame it notices her inside its one radius (along a clear line, its warning in her view), back outside it before this has run it stops warning and waits again, still inside it charges (the event's own notice time, `Core::notice_time()`). `event_catalogue::CHARGER_WARNING` (1.75s), played through the run's `ChargerTiming`, for the waiting dog, the alley robber and the hunting roadblock's guard — see "Every charger that does not arrive charging warns first" |
| `pursuit.stands_for_its_notice()` | Whether a pursuer that noticed her **stands still for its notice**, turned to the one it is after in its alert pose, instead of closing on her (woolly-penguin #748). Only the closing stops: one set off beside her lunges as it would, and one that waited for her charges on its warning's clock, as every waiting charger does. Read only on an instance that waited for her or set off beside her, so the day-3 dog, whose telegraph is its approach, still comes. `charging_dog`, the roadblock's hunting copy and the men an investigating vehicle lets out stand, and day 13's task guard stands for the second his task gives him in her sight; `alley_robbery` does not |
| `pursuit.walk_speed()` | How fast it walks at her through its notice, when that is slower than its chase: the alley robber's 40px/s, so his alert walk is seen. `0` closes at `speed` |
| `pursuit.least_gap()` | How near her a man may be put down, in px, or `0` for one who may get out anywhere: set on the man a vehicle lets out when the vehicle's hunt says so (`HuntSpec::keeping_his_least_gap()`, the unmarked van's), at `pursuit::least_gap_beside_her()` of his `standoff_reach()`, 139px for a lunge of 38px. The vehicle that investigates (`that_chase/investigation.rs`) does not stop while a place he may get out is nearer her; `refusal_of_pursuit()` refuses a smaller gap, and a notice that ends before she can be running away |
| `pursuit.lunge_reach()` | Where its lunge is measured from when that is **not** its catch. `0` — every pursuer but the alley robber and the man who comes at her from his row — means the catch, and `standoff_reach()` is what every stand-off caller asks. The alley robber catches at 26px but lunges from 38px, so his stand-off is 143px and the room between his lunge and his catch is 117px. `EventDef::validate()` refuses a `PursuitSpec::lunge_reach()` inside the row's own catch (`lunge_is_inside_the_catch()`), since that stand-off would leave her less than `PURSUIT_REACTION` of his approach |
| `lethal()` on a pursuer | How close the man has to get to catch her, when that is **not** the field's own core: `LethalSpec::within(reach)`. Unset, the catch is the inner radius, and `lethal_reach()` is what every caller asks. It exists for a pursuer whose killer is not what the field is drawn around: the roadblock's guard catches at a man's reach, not at his band's core — see "The heat" |
| `pursuit.stop_excitement()` | A catch that is a **stop** rather than the end of the day, in meter points: the man an investigating patrol car lets out, who stops her for `event_catalogue::OFFICER_STOP_EXCITEMENT` and walks back. `0`, every other pursuer, is a catch that is what lethal says — see "The heat" |
| `pursuit.leaves_its_body_standing()` | Whether the row's body is a **fixture of the street** the man leaves standing rather than his own bulk. Every other pursuer's body comes down the frame it starts hunting; a roadblock's barrier is pinned where it was built (`that_chase/barrier_post.rs`), so the street stays shut behind the man who left it. The roadblock carries it on its hunt's pursuit (`hunts.pursuit()`, read by `EventDef::leaves_its_body()`) |
| `pursuit.is_drawn_over_the_street()` | Whether the man is drawn over the street's other figures while he stands for his notice, on the warning layer, and with them again once he charges: the roadblock's guard at his post |
| `notice` | A `NoticeSpec`, or null for a row with no wait. Null is a row that is a **moment** from the frame it exists; with one it is a **place** until she walks up to it. `notice.within()` is how close she has to come, along a clear line for a pursuer (the event's own sight line, `EventState::clear_line_to()` to its abilities); for a pursuer it is its **one radius**, and for anything else its telegraph and whatever follows are measured from when it notices. A row that waits without pursuing runs its own event once it notices instead of chasing her — `alley_mouse`, `pigeon_flock`. `notice.is_quiet()`: whether the wait and the notice emit `WARNS_AT` (0.15, `the_event/noise.rs`) of peak, as an ordinary telegraph does, rather than the full rate a waiting pursuer carries — `pigeon_flock`, since birds pecking are nearly nothing and the event is them going up. |
| `hunts` | A `HuntSpec`: how the row answers to the resistance, and a row answers exactly when it holds one (`answers_to_heat()`; null on every other row). It carries its rung, `HuntSpec::pressing()` for `Rung::Presses` (more of them, more expensive, and past half way the patrol car stops near her and lets one man on foot out, whose catch costs her) and `letting_out(men)` or `pursuing(chase)` for `Rung::Hunts` (it stops being a place and starts being a hunter), see "The heat". How it hunts: a vehicle that lets men out (`lets_out()`: the patrol car one, the two vans two) or a man who pursues her himself (`pursuit()`, the roadblock's guard, whose `ends_the_day()` makes the copy lethal). `at_heat()` attaches it to the copy at its rung's threshold, noticing her at the rung's distance (`event_def::HEAT_INVESTIGATE_WITHIN` or `event_def::HEAT_HUNTS_WITHIN`), a pursuit at `tuning::PURSUER_SPEED` |
| `hunting` | The `HuntSpec` a heated copy carries, attached by `at_heat()`, or null. `investigates()` (it lets men out) and `lets_out()` read it |
| `body()` | A `BodySpec` (`game/crates/rows/src/body_spec.rs`), written once by `EventDraft::body()` and never changed (a refinement returns a new value; the row's copies share it): **what the row is on the ground**, as one value. It is made by `BodySpec::none()` (nothing on the ground), `footprint(shape)` (a shape drawn and cast as a shadow with nothing solid under it) or `solid(shape)`, and refined by `reshaped(shape)`, `spanning(span)`, `in_pieces()`, `once_it_starts()`, `while_lowered()`, `walked_through()`, `walked_round()`, `unmet()`, `parked()`, `going_on()`, `walked_into()` (whoever walks and is bumped into like a walker of the crowd, "Solid things are solid"), `as_a_spread()`, `along_its_street()`, `across_its_street()` and `parked_along_its_street()`. **The body is the shape**: its `ground_shape()` is a `GroundShape` (`game/crates/base/src/ground_shape.rs`, a point or a segment, independent of the picture) that its shadow and, when it is solid, its collision body are both derived from, and the ground it closes (`obstructs_within()`, the row answers it too) is that shape's reach, never a second number chosen to match it. **A thing that stands still is solid at the width it is drawn** — see "Solid things are solid". *Whether it takes its length from the street it stands on* (`spanning()`: `Span::KerbAndRoad`, the roadblock, half the street less a sidewalk's either way; `Span::WholeStreet`, the closing roadblock and the wide seal scenes, half the street; `Span::Road`, the boom, half the road): the row as the catalogue holds it is written for the widest street, so what is asked of it before it stands anywhere (a placement's room, a rule's clearance) is the conservative reading, and **a plan holds the row fitted to the street it stands on** (`EventDef::on_the_street_at()`, `EventPlan` fits it where it is made and wherever its place moves, from the row it was made with, so a plan moved back to the widest street holds the catalogue's own row), one copy per street width; on the game's own streets every row is its own fit. `none()` is a row with no picture on the ground (`Look::None`). *When it is solid to her* (`solid_from()`): always, every row but two; `once_it_starts()`, the body arrives at the end of the row's own notice rather than with the instance and is withheld while she stands in the footprint, for a row that turns on where she may already be — `basement_steam` is the only one — see "Solid things are solid"; `while_lowered()`, a **boom**, a bar across a door's carriageway that the cars raise and lower, solid to her only while it is down, and never an inspection — `checkpoint_gate` is the one row, see "Checkpoints". *What its figure is to a crowd walker that meets it standing still*, declared by every row (`validate()` refuses a body that does not say): `walked_through()`, a person or an animal, which a walker may walk through while it stands; `walked_round()`, an object or a vehicle, which a walker walks round (inbox #905 in freckled-moose); `unmet()`, no picture on the ground — `Look::None`, the fire on a facade, a crater, a steam vent — walked through like a person. A figure under way is given way to whatever it is — see `docs/MECHANICS.md`, "The crowd gives way to event figures". *Whether its figure, once it stands, stands there for good*, declared by every row (`validate()` refuses a body that does not say): `parked()`, a crowd car standing behind it in its lane turns round as at a blocked street (inbox #909 in freckled-moose) — a row that never moves, or one whose route parks where it arrives (`parking_where_it_arrives()`, which requires it); `going_on()`, a car behind it waits for it to move — anything that drives on, leaves, chases her or wheels as a flock (`validate()` refuses `parked()` for a row that moves any other way). The instance says when it has parked (`MoveProposal::has_parked()`): from the start for a row that never moves, and only once it has stopped where it arrives for one that drives. See `docs/MECHANICS.md`, "The crowd gives way to event figures". *How it lies on its street*, one choice, so two cannot be written (`lies()`): as it faces (nothing said); `as_a_spread()`, drawn as a **spread** laid along its street's axis, segments or one scene fitted across the body's reach (`construction`, `burnt_shell`, `market_stall`, `roadblock`, `barricade`, `scaffolding`, `collapsed_frontage`, `cafe_tables`, and the wide seal scenes `fallen_tree`, `car_accident`, `burst_water_main`, `works_fence`), which the row answers as `takes_no_corner()`, kept by every copy, and which is never offered a corner (`RowGround::offers_for()`); `along_its_street()`, standing along its street like a spread without being drawn as one, `protest` and `firefight`, whose drawn box and body's spine follow the street's axis (`event_boxes::drawn_box_of()`, `BodyStance::spine_along()`) and which never ask a spread's corner question; `across_its_street()`, a stationary body lying across its street rather than along it: the vehicle `burnt_out_car`, where `moving_van` stands along its street, and the boom `checkpoint_gate`'s arm; `parked_along_its_street()`, a vehicle parked on the sidewalk beside its street (`Pavement::Parked`) and headed the way the lane beside it goes, its body unchanged by it: `delivery_van`, `ice_cream_van`, `repair_van`, `moving_van` and `night_raid` — see "A parked vehicle heads with its lane" |
| `pavement_side` | Which part of a sidewalk it wants (`Pavement`): `Pavement::Any`, `Pavement::AtTheKerb`, `Pavement::AgainstTheBuilding`, `Pavement::AtTheFront`, or `Pavement::Parked`, which a vehicle standing on a sidewalk carries. Where the body then stands across it is `SidewalkStance`'s ("Where a body stands across its sidewalk") |
| `leaves_a_lane()` | That it leaves her a lane of its sidewalk on purpose. Every other row that stands still on a sidewalk as an object or a vehicle leaves her none, and `validate()` refuses a row whose body says the other thing |
| `lethal()` | A `LethalSpec` (`game/crates/rows/src/lethal_spec.rs`), written once by `EventDraft::lethal()` and never changed: **whether contact ends the day, and from how close**, as one value. It is made by `LethalSpec::none()` (contact costs points and nothing more), `at_its_core()` (contact with the core of its field ends the day immediately) and `within(reach)` (ends the day within a reach of its own, where that is not the field's core), and asked as `ends_the_day()` and `reach_from(core)`. The row answers `ends_the_day()` and `lethal_reach()`, the distance its catch is measured from, which is what every caller asks. A pursuer's catch is the row's own: a hunting copy takes it from the hunt (`HuntSpec::pursuing(chase, catches)`) |
| `vehicle` | A `VehicleSpec`, or null: a **car that drives**, solid at its own `shape` in every state and lethal only in front of it while it drives its route — `police_patrol` and every copy of it, `fire_truck`, and `abduction`, the unmarked van, with its escape copy. `field().is_priced_from_its_centre()` prices its field from its centre rather than its body (`fire_truck`), a setting of the field and not of the vehicle — see "Solid things are solid" |
| `aftermath` | An `Aftermath`, empty on most rows, never null: the rows this one brings after it — `scar_id()`, left at its position for the rest of the run (a fire's `burnt_shell`); `leaves_behind()`, spawned where it goes off, the moment its telegraph is over (the escape's explosion's `lane_crater`); `calls_in()`, called in the moment she first sees it (the burning building's `fire_truck`). `EventCatalogue::without_its_aftermath()` takes all three off for the escape |
| `take()` | A `TakeSpec` (`game/crates/rows/src/take_spec.rs`), or null, on the pursuit of the man a van lets out when he takes a passer-by instead of coming for her (`PursuitSpec::after_a_passer_by()`, `HuntSpec::taking_a_passer_by()`; `abduction`'s cold hunt): how near a passer-by must stand to the door he gets out at for the van to stop at all (`stops_within()`), how near him one must stand, as he gets out, for him to choose it, look at it through his raised-hand second and then run at it, and how far from him the one he runs at may get before they are no longer his (`grabs_within()`), how fast he runs at one (`runs_at()`, the top of the band every pursuer on foot is held to, `tuning::pursuit_speed_ceiling()`; `EventDef::validate()` refuses a pace outside the band), how near he must come to grab it (`contact()`) and how long he runs before he walks back with nobody (`gives_up_after()`). He is the other kind's man in everything else, so the two cannot be told apart until he is out, and then by the one he looks at; `that_chase/grab.rs` runs his errand and asks the crowd through `PassersBy`, which the crowd answers (`PassersBy::walker_near()` for the van's stop and his choice: a walker on a sidewalk or a crossing, whole in her view; `walker_still_near()` for the one he is already after; `give_up_the_walker()`), so he runs at the nearest walker in her view (and keeps running at that one, in her view or out of it, across a road tile on its way over the street, whoever stands nearer him, until he takes it, it is farther than `grabs_within()` from him or his time is up), grabs the one he reaches and walks back with them, at his own departure pace (`departure_speed()`) |
| `counts_charges_as` | The name its charges are counted under when that is not its own id: `task_guard` on day 13's task guard sent from out of her view (`EventCatalogue::task_guard_sent()`). `""` for every other row |
| `role` | The part the row plays in a system beside the catalogue, which that system finds it by rather than by its id (`Role`): `Role::Scenery` (`pigeon_flock`, exempt from the cost rule's wall and friction placement) and `Role::Mast` (`loudspeaker`, which the masts' sites, the day's masts and the resistance's mast task ask for, `EventCatalogue::mast()`). `NONE` for every other row |
| `hold()` | A `HoldSpec` (`game/crates/rows/src/hold_spec.rs`), written once by `EventDraft::hold()` and never changed: **whether the row holds her when she comes to it**, as one value. It is made by `HoldSpec::none()` (holds nobody) and `HoldSpec::for_seconds(seconds)` (her movement input is locked that long), and refined by `from(past_its_edge)` (how close she has to come to the row's own solid edge) and `again()` (armed again once she is released and outside `detain_distance()`, rather than spent after one conversation: only the region-door row that inspects her, `checkpoint_hut` — see "Checkpoints"), and asked as `detains_her()`, `detains_for()`, `past_its_edge()` and `detains_again()` (the row answers the first, second and fourth, and `detain_distance()`) |
| `look()` | A `LookSpec` (`game/crates/rows/src/look_spec.rs`), written once by `EventDraft::look()` and never changed (a refinement returns a new value; the row's copies share it): **how the row is drawn and what its drawing owes**, as one value. It is made by `LookSpec::none()` (no picture of its own) or `LookSpec::of(picture)`, and refined by `warning_as(picture)`, `casting_no_shadow()`, `trailing(reach)`, `maybe_a_pelican()`, `guarded_on(sides)` and `in_variants(count)`. **One picture per row, and no two rows share one** — see "The visual vocabulary", point 6. The part answers `picture()`; `warning_picture()` (the picture a row standing in its warning is drawn in, whose size, `event_boxes::warning_picture_size()`, decides whether that warning would stand in her view: `WarningPicture::GuardAlert` by default, `DogAlert` for `charging_dog`, `RobberAlert` for `alley_robbery`); `casts_a_shadow()` (whether `Stage::body_shadow()` puts anything down: yes for every row but `burst_water_main`, whose crater is sunk into the road, `burning_building` and `burnt_shell`, drawn on the building they stand against, the two whose figures each put down their own, `squirrels` and `schoolchildren`, and `repair_van`, whose contact shadows under the van, the frame and each cone are in its pictures); `trails_behind()` (how far behind its body it draws something it trails, 0 for most rows: `loose_dog`'s dragged leash, `event_catalogue::LOOSE_LEAD_REACH`, `schoolchildren` strung out behind their leader, `event_catalogue::SCHOOLCHILDREN_TRAIL`, and `street_chase`'s policeman running after the robber the same way, `event_catalogue::CHASE_TRAIL`, each along the ground the one ahead ran, `the_event/trail.rs`, `event_pictures::lies_where_it_ran()`, so it may lie any way round: the leash has a box of its own about the dog's feet, `event_pictures::drawn_round_its_feet()`, and for the figures the row's whole box grows by the reach, `event_pictures::trails_along_its_heading()`; everything it can put on the screen includes it, `event_boxes::footprint_of()`, and it is out of her sight only once its place is that much further than `tuning::OUT_OF_SIGHT` from her, `EventDef::out_of_sight_beyond()`); `may_be_drawn_as_a_pelican()` (a rider on it may be drawn as the pelican, `EventsAtHand::rolls_a_pelican()`: `cyclist`, only the picture changes) and `guard_sides()` (which sides of a roadblock's band a guard stands on, `-1` and `+1`, both by default; the region wall's road body posts none and each alley mouth one, `barriers::place_hard_on()` and the alley wall of `game/crates/closures-and-regions/src/day/walls.rs`) and `variant_at(tile)` (which of its pictures of the same thing a thing of it standing on that tile is drawn in: 0 for a row drawn as one thing; `delivery_van`'s three bodies, `repair_van`'s three crews and `burnt_out_car`'s four wrecks, set by `in_variants()`, are read off the tile with a hash that spreads neighbouring tiles; a live event holds its answer (`Core`, `the_event/core.rs`), so a row keeps one look and one badge silhouette whatever it is drawn in). The row forwards `picture()`; the looks (`game/crates/event-looks`, the family picked by `picture_tables::look_family()`) are handed what is to be seen of a live event (`EventSeen`), its row among it, with the rest of what a picture needs of its field and its route |
| `noun` / `noun_plural` | What the run log calls one of it and several (`noun_for()`; the poster-tear and vehicle notes of `the-event-manager/src/sent_to_her/`): `policeman_giving_chase` and `guardsman_giving_chase`; empty for any other row |
| `act_tag` | Narrative act a **scripted** row belongs to, written with its day by `EventDraft::scripted_on(day, act)`: the one thing asking it is `EventDef::own_first_day()` (a scripted row's own first day is the first day of its act). A row of any other kind writes no act, since nothing asks it one, and `from_day(first)` takes none. `game/crates/rows/tests/catalogue_rules.rs` holds a scripted row's act against the day it fires on |

There is no `impulse` field. A "sharp spike" is just a short `duration` at a high peak
— which is exactly what a cat crossing the road *is* — and expressing it that way keeps the
entire excitement model a pure query with nothing pushing values at the baby.

### Kinds

- **`EventKind::Ambient`** — part of the map, standing where its own source puts it rather than drawn from a
  bag: permanently (playground, busy road), or from dawn until she comes (the squirrels on the lawn
  of a park she has not used).
- **`EventKind::Recurring`** — can be rolled on any eligible day, possibly many times in a run.
- **`EventKind::OneShot`** — fires on exactly one day in the run, then never again (burning building).
- **`EventKind::Scripted`** — the scheduler is told exactly which day it fires (story beats).

## Where an event happens

`kind` says *when* an event may happen. `spawn_mode` says **where**, and there are three answers.

**`SpawnMode::Map`, which is nearly everything.** The scheduler puts it on a tile when the day is planned,
and `EventManager` puts it in the world when the player comes within `EVENT_STREAM_RADIUS` of it
— of the nearest point of its *route*, for a mobile one, so a mover is in the world before it
sets off down the street she is on. It goes away again when she leaves, and once it has run
its course its plan is **spent**: walking back past it does not start it over. The one plan put in
the world early and kept there is the one a task rides (`PlanToday::keep_in_the_world()`): day 8's burnt
shell, whose mark she may read from across the city and walk away from again.

An event that is somewhere is half of what makes a route a decision. It can be routed around,
and finding out it is there is what walking a street is for.

**`SpawnMode::AheadOfPlayer`, which is the cat and the day-3 charging dog.** No tile. The day owes it to her
(`owed::owe_the_moments()`, `game/crates/dawn-phases/src/owed.rs`), and `Director`
(`game/crates/the-event-manager/src/sent_to_her/director.rs`) sites it while she is walking. A
crossing row — the cat — is sited across her line, `AHEAD_LEAD_DISTANCE` in front of her.
A pursuer — `charging_dog`, on `tuning::RUN_TAUGHT_DAY` — is sited down her line instead, outside the
view along the heading she is actually walking (`offscreen::boundary()`), so it has an
offscreen approach to close before it reaches its stand-off; see "Everything arrives from off
screen" below.

**`charging_dog` is sited on her exact heading only on `tuning::RUN_TAUGHT_DAY`.** The row recurs
after the teaching day — *"the tutorial dog may appear later but not as tutorial"* — and the same
placement that makes day 3's dog unavoidable would make every later one an ambush guaranteed to meet
her wherever she happened to be walking. `EventDef::spawn_mode_on(day)` answers `SpawnMode::AheadOfPlayer` up
to and including `RUN_TAUGHT_DAY` and `SpawnMode::Map` every day after, so past the teaching day the row is
placed on a tile the way `alley_robbery` is and met by routing into it rather than sited by the
director at all — see `DaySwitch`.

That is a real distinction and not a placement trick. A café spilling across a pavement is a
*place*. A cat bolting is not: you cannot plan around three seconds, and a cat sited on a tile at
dawn is a cat that bolts across an empty road two blocks away — an event the player has no way of
ever meeting. It only exists as an interruption, so it is authored as one.

**And a `SpawnMode::Map` placement's own dog waits for her.** *(2026-09-13, PLAYTEST-68: "The waiting is
good. But we can sprinkle the day 3 charging dog in every now and then, too.")* Day 3's dog does not
wait for her (`EventDef::waits_for_her()` false) — the lesson depends on it charging the moment it streams in, and
`game/crates/an-event/src/that_chase/tests/walked.rs` walks its timing — but a row placed on a tile past the teaching day would otherwise
begin its charge the instant it streams into `tuning::EVENT_STREAM_RADIUS` (900px), past the edge of
the view, rather than when she comes inside its own field. `EventDef::notice_on(day)` is the
same day-keyed switch answered a second way: no notice through `RUN_TAUGHT_DAY`, past it 130px drawn at
the run's charger reach (`ChargerTiming`, 162.5px as shipped) — inside its own outer radius, twenty
pixels further, an "on sight" band before it decides — so a dog she can see is a dog
she can route around, `alley_robbery`'s shape. Nothing mutates the shared def:
`EventDef::for_day()` hands a `SpawnMode::Map` placement past the switch a copy carrying the day's own
answer, the way `EventCatalogue::heated()` hands a placement a copy carrying a heat level's.

**And a flock is a place for the same reason, with the same wait.** *(2026-09-13, PLAYTEST-69:
"pigeons pop in on screen — they should exist before they are visible.")* `AHEAD_LEAD_DISTANCE`
(248px) is inside the 320px half-view sideways, which a cat can afford — its whole content is the
three seconds it is there — and eleven birds cannot: a flock is a *patch of pavement*, and a patch
of pavement that was not there a second ago is not one anybody can plan around. `pigeon_flock` is
`SpawnMode::Map`-placed on sidewalk, square and park, so the birds are pecking about from the moment the day
streams them in, and a `EventDef::notice_within()` of 150px — inside their own 168px field, more than twice the
62px wheel — is when they go up. The telegraph is then paid in geometry exactly as the robber's is:
1.7s of a flock on the ground about to go, starting when she is near rather than at dawn.

**And a flock's wait is quiet, which is the one place the waiting rule flips.** A pursuer that
waits emits at full strength undamped — a man standing in an alley has started, and what has not
started is the lunge — but birds pecking on a pavement are nearly nothing and the event *is* them
going up. `NoticeSpec::is_quiet()` is that distinction as a field: with it, the wait and the
notice both emit `WARNS_AT` (0.15, `the_event/noise.rs`) of its peak the way an ordinary telegraph
does. Without it a flock nobody had walked up to yet would charge its full rate all morning, which
is a place that cannot be walked past rather than one that can be walked around.

**And the day-3 shape does not retire.** Past the teaching day, `Director` now and then still
sends the same unmodified def off her heading — `queue::CHARGING_DOG_SPRINKLE_CHANCE`, rolled once a
day in `Queue::owe_the_dog_again()` — already noticing her, no tip, unguaranteed. The
lesson's dog and the later dogs are one animal; the guarantee and the tip are the whole of what
`RUN_TAUGHT_DAY` still buys.

Three rules on it, in the order they matter:

1. **The clock runs on walking, not on wall time.** A player who stops in a park to let the
   meter recover is not owed a cat for waiting, and must not come back to the pavement and be
   handed four of them.
2. **The lead is a reaction window stated as a distance.** `AHEAD_LEAD_DISTANCE` is two seconds
   at `WALK_SPEED`, and the run starts a street's width off to one side — so she is outside its
   outer radius for the whole time it is telegraphing. That is the telegraph fairness contract
   holding for an event that arrives without warning, which is the only way one is allowed to.
3. **It may not obstruct.** An `SpawnMode::AheadOfPlayer` event has no tile, so the day's route rules never
   see it and nothing checks that what it blocks leaves a route to a park. `EventDef::validate()` refuses one that does. Emitting is fine,
   and so is being lethal — it is in front of her and gone in three seconds, so it can never seal a
   street.

**`SpawnMode::TowardPlayer`, which is the cyclist, the loose dog, the schoolchildren and the street chase.** Also no tile, also sited by
`EventDirector` while she walks — but *down* her own line instead of across it, outside the view
along her heading (`offscreen::boundary()`) and coming the other way, so she meets it by
continuing to walk rather than by being crossed. It is neither of the other two: `SpawnMode::Map` sites it at
dawn, on a street the day has no way of knowing she will ever walk, so a bike sited that way is a
bike she may never see; and an `SpawnMode::AheadOfPlayer` crossing is gone in three seconds and asks her to
react, not to plan. A bike on her own pavement is a road, and the answer to a road is a route
decision — cross to the other side, or turn — made with the warning its screen-edge badge gives
before it exists (see "Everything arrives from off screen"). The loose dog does not telegraph
(see "What telegraphs") and is created at once just off screen down her sidewalk, with no badge, and
so are the schoolchildren and the street chase.
**A loose dog she turns away from still arrives, or is retired**, and so does a pack of schoolchildren
or a street chase.
She may turn round or run after it is sent (`RUN_SPEED` 227 against its 164): a dog behind her that is
closing — even at 40px/s on a walker going away — runs on and passes her, and one that is out of her
sight (`EventDef::out_of_sight_beyond()`: more than `tuning::OUT_OF_SIGHT` from her, and as much again
as what it trails, so a pack's last child is out of sight too) and has not closed for two seconds is
finished where it stands, rather than run its whole route unseen (`the_event/unreachable.rs`).

**And it comes down her own pavement, not the one across the carriageway.** *(2026-09-07: "also
biker should be on the same side of the road not the other side".)* Sited along her literal heading,
a lead past the edge of the view drifts across the road from a heading only a little off the
corridor's own axis, landing the row on the far sidewalk, where it reads as scenery rather than as a lane she
has to answer for. Where she is standing on a plain sidewalk edge, `sited::find()`
straightens the siting heading onto the corridor's own axis (`sited::onto_her_side()`) before it asks
`sited::toward_her_on_foot()` — `CityMap::sidewalk_inward()` names which side of the corridor she is on, and zeroing the heading's component on that axis keeps
the row on her side for its whole approach. **A preference, not a requirement**: off a plain
sidewalk edge — the carriageway, a junction, open ground — or heading straight across the street
with no along-corridor component to send it down, the literal heading is used exactly as before.

It does not adjust to her the way a pursuer does. The pursuer (`EventDef::pursues()`) closes on her or stands warning her,
charges her and gives up if she runs; `SpawnMode::TowardPlayer` is traffic, not an ambush — it travels the straight line it was
sited on, at its route's own speed, whether or not she is in it. The same two rules bind it as bind
`SpawnMode::AheadOfPlayer`: the clock only runs while she is walking, and `EventDef::validate()` refuses one
whose `obstructs_within()` is nonzero, or whose outer radius reaches the closest it is ever created,
`offscreen::min_boundary()` (the view's half height, 180px, for a row warned of first) — a
field that wide would already be on her the moment it existed, which is the one thing "she gets close
and it arrives" cannot mean.

**A `SpawnMode::TowardPlayer` row whose `placement` names `ROAD` runs down the carriageway instead of her
pavement.** The patrol the director sends ahead of her is the one row that does (see "The dog
walker, the patrol and the convoy are sent ahead of her"; the return leg's patrols are the same
copy, owed by `Queue::owe_the_return()` in acts III and IV), sited `SpawnMode::TowardPlayer` by
`in_the_lane::toward_her()` rather than `sited::toward_her_on_foot()` — the same "straighten onto the corridor's
own axis" idea, but the lane it straightens onto is `CrowdLanes::road_lane()`'s own carriageway lane,
driving opposite her heading so it meets her, on tiles `CityMap::is_driveable_at()` actually calls a
road, and its place is in that lane just out of sight up the road (`warnings::in_its_lane()`,
against the camera's whole view, as the convoy's is), so nothing it draws is in view on its first
frame. Empty wherever there is no carriageway to
drive on — a park, a square, a precinct — and the marble then waits for room, as every sent row's
does (see "The dog walker, the patrol and the convoy are sent ahead of her"). It is created at once rather than warned first, for the reason "Everything arrives
from off screen" gives: nothing announces a patrol at the edge of the screen. The copy this hands
out is its own copy, redrafted from the row (`EventDef::as_sent_ahead()`), never the shared, cached row every `SpawnMode::Map`
placement of `police_patrol` reads (`EventCatalogue::heated()`): only its `spawn_mode` differs, so
the row's cost and picture are the row's own.

### What she meets on her route is drawn from a marble bag

*(olive-koala, statement 2: "events should use the marble bag approach as well. that way we can
control what the player sees on their route".)* The dawn decides how many director-sited
events the day owes her: `placement_density::moments_on()` of them, a number an act of the declared
table. **Which row
each of them is** is drawn from a bag when it is handed out: the director's queue
(`sent_to_her/queue.rs`) fills a `MarbleBag` at
dawn with every row it sites that day — recurring, available, `SpawnMode::AheadOfPlayer` or `SpawnMode::TowardPlayer`,
or sent ahead of her (the dog walker, the patrol and the convoy, below) —
`queue::ROUTE_BAG_MARBLES_PER_WEIGHT` marbles per unit of weight, so over any stretch the length of a
bag in which nothing waits for room the mix she meets is the rows' own rather than a roll's
streaks. A row sent ahead of her that has no room waits (below) and comes after the marbles handed
out meanwhile, which can carry it past its bag's end, so where one waits the mix is the bag's over
the stretch that holds them all, not over the bag's length. A row with a share of its own (`queue::CHARGING_DOG_SHARE`) has that share of the bag instead,
as near as whole marbles come: day 3's `charging_dog` is two marbles in sixteen (inbox #566 in [feathery-stork](playtests/2026-10-04-feathery-stork.md): "I'd say we could do 2 dogs -- we don't need the charging dog
that often", then "16 is fine" to a bag of 16), three in day 3's bag of 26 with the dog walker in it,
set in the bag because the dawn's count of the moments it owes reads the row's weight too. The bag has its own
stream and draws nothing from the director's; the director's own draws still follow from which row
each handout is — a crossing spends one on the side it comes from, the convoy one on the end it
comes from each time it is sited, the dog walker one on the point of its bark it is created at
(`EventDef::age_at_a_point_of_its_beat()`), and the patrol, a loose dog or a cyclist none — so the same
seed and the same walk are the same day. A row met `max_per_day` times that day has its further
marbles spent unmet. **A row whose copy today shares its vehicles between two errands**
(`EventDef::comes_for_her_one_in()` above 1: the unmarked van from the hunting rung, one in two) has a
second bag of its own, of that many marbles, one of them "for her", drawn each time one of its marbles is
handed out (`Queue::of_its_kind()`): the marble that says "for her" hands out the row as it is
at the heat, the others its cold copy, whose man takes a passer-by. Its own stream, off the route bag's
seed, so it draws nothing from the director's; each run of that many vans drawn in turn (the first two of the day, the next two, and so on: the bag refills when it runs empty) holds exactly one that comes for her, so no more than two that come for her, and fewer than twice that many of the cold kind, come in a row; a van that waits for room is met after vans drawn later. The
escape's van shares nothing (`EventCatalogue::escape_van()`). A row owed as itself — a sprinkled dog, a forced row — is not a marble; the
return's patrols are rigged marbles (below).

**The bag is a queue of bags, and a bag can be rigged** (`MarbleBag::rig()`, inbox #561 in [coral-bunny](playtests/2026-10-04-coral-bunny.md): "create a
new marble bag with x holdings place the ensured item in the bag fill the remaining x-1 items by
*drawing* from the currently active bag"). A rigged bag of `x` marbles holds what is ensured and
`x - 1` taken from the bag she was drawing from; it is drawn first, and that bag then carries on with
the rest. `Director::rig_her_route()` moves that many of the owed events to the head of the
list, so the ensured marble is one of the next `x` events handed out on her route. A moment's marble
is met as it is handed out; a place's is handed to her walk, and the place is met once her walk
finds it a site, which can be after an event behind it, or never; and a row sent ahead of her
that has no room when its marble is drawn waits for a later turn that has some (below), so it too
can be met after an event behind it, or never. **Where a place is laid is a setting of the rig**
(`Director::rig_her_route()`, `is_just_ahead`): past the streaming band on her branch
(`Siting::lay_ahead()`), or, for the man shouting and the van, on her path just ahead of her, out of
her view and where her view reaches it as she walks past (`Siting::lay_just_ahead()`). Either way the place takes one of the events the
bag owes her route, so while the day still owes her at least two events a mark makes the day no
denser (with fewer left, the owed list is topped up to the rig's size). The rigged row's ground is
read as the mark rigs her route (`Siting::prepare()`). The row prepared is the one her route's bag
would make for the id at the day's heat (`Queue::route_row()`), the very object the rigging then
keeps: day 11's mast is offered sidewalk and square (`Queue::with_ground()`), a copy of its own that
the director makes once for the run. Under `--force` nothing is rigged. These rigs
stand:

- **On day one, two of the first three marbles drawn are dog walkers**
  (`queue::DAY_ONE_DOG_WALKERS` within `DAY_ONE_DOG_WALKERS_WITHIN`): the dog-walker decision
  is to be made at least twice on day one (PLAYTEST-05 6), and a rigged bag of the dog walker that
  the director sends ahead of her makes it wherever she has a sidewalk ahead of her. Three handouts
  are at most three of the director's longest waits of walking (`AHEAD_INTERVAL`). A dog walker
  drawn where she has none (a park, a square) waits for room, and is met after an event behind it
  or, if she never has room that day, not at all. That a rigged marble that waits is met later or
  never is a narrowing the player has accepted for a place's marble (inbox #650 in [mossy-beaver](playtests/2026-10-10-mossy-beaver.md));
  for a row sent ahead of her it is the orchestrator's reading of the player's answer on the board
  to sent-ahead-pace, "yes, that's correct" (inbox #1460 in silky-lemur), given to the board's proposal that the
  three come in place of some of what the director sends, at its unchanged clock: pace kept over
  the rig's order. **On a day that walks the tutorial route the two are the first two marbles**
  (`DAY_ONE_DOG_WALKERS` within itself), and neither waits on the clock: the first is sent toward
  her on lesson (3)'s street on her way to the park and the second on that street again on her walk
  home ("The lessons on the tutorial route", below).

- **On day 3, the street chase's marble is one of the next four after the lesson**
  (`queue::CHASE_WITHIN`, `Queue::rig_the_chase()`): the robber chased by the police is a story
  beat of act I (minty-hedgehog 13), and a beat left to a weight is not one. Keyed on the row being
  among the day's route rows, it is rigged before the lesson's bag of one, which then goes in front
  of it, and the lesson moves 1 and the rig's size of what she is owed to the head of the list
  (`teach_the_run()`'s `behind`), so nothing owed as itself comes between them. The rig is only as
  large as what the day owes beyond the lesson's marble, so no day is topped up for it: a day 3
  owing more than five moments, as a real one does, has the chase among the four after the lesson;
  one owing two to four has it among everything owed after the lesson; one owing only the lesson has
  no rig and no chase, and a teaching day owes exactly its one guaranteed dog however few moments it
  has (`sent_to_her/queue/tests.rs`). The chase is not
  sent ahead of her (`EventDef::is_sent_ahead()`), so it never waits behind another event: where she
  has no sidewalk ahead its marble keeps the head of the queue and is asked again a second later
  (`Queue::ask_again_after()`), and nothing is handed out until she has. Its ordinary marble (weight 0.5)
  adds no meeting: once the chase is met the cap skips it without spending a handout, and taken into
  the rig's bag it stands in place of a random marble, one of the two chases then skipped.

- **After day 6's mark, a second man shouting's marble is one of the next two**
  (`resistance_steps::TASK_CONTACT_WITHIN_THE_NEXT`, laid just ahead of her,
  `resistance_steps::Step::lays_its_rigged_row_just_ahead()`; [olive-koala](playtests/2026-09-27-olive-koala.md) 2: "the
  yeller is guaranteed to encounter a yeller in the next three events"; inbox #1520 in [breezy-magpie](playtests/2026-11-17-breezy-magpie.md):
  "the draw doesn't have to happen at the point where she touches the mark. the bag gets the biased
  bag in front (via the chained bags mechanism) and the next draw (whenever that happens) will
  guarantee the shouting man"; and, of where that draw is taken, inbox #1549: "you would draw only
  for the path and only just ahead"). Reading the mark rigs her route's bag with him; when his
  marble is handed out, 11 to 26 walking seconds after the one before (`queue::AHEAD_INTERVAL`,
  9 to 16 on the way home, `queue::RETURN_PATROL_INTERVAL`), he goes on the list of what her walk lays, and the next look lays him
  on the first free location of his own ground on her branch within
  `siting::JUST_AHEAD` (the stream radius, 900px) down it and straight from her, straight ahead
  of her (ahead along her heading, within one tile less than the widest street, 248px, of her line of travel) and with none of what he draws in the camera's view, under every rule a unit's own man
  shouting is under. The ground there has drawn, so he takes a location a drawn unit left empty, and
  he is in the world on the frame he is laid. Straight ahead, because the view is wider than it is
  tall: without it, the nearest place out of view is often up a fork or round a turn of her branch
  she does not take. So keeping on her way brings him into her view. He is
  a look-alike the day's any-instance contact follows her onto, besides the one her reading the mark
  spawns near it.
- **After day 11's mark, a second loudspeaker mast's marble is one of the next two**
  (`resistance_steps::MAST_WITHIN_THE_NEXT`), put on her route the same way on the sidewalk or square, besides
  the mast near the mark the task points at first (inbox #561 in [coral-bunny](playtests/2026-10-04-coral-bunny.md): "let it point to the closest one
  first").
  It is a mast like the one the task asks for (`SendAsk::AMast`), named by its foot. Like every mast it
  is put down wherever a site's own rules, door clearance, the unused calm, spacing and a way out
  allow on her branch; it waits only when none does.
- **After day 7's mark, a second `delivery_van`'s marble is one of the next two**
  (`resistance_steps::VAN_WITHIN_THE_NEXT`), laid just ahead
  of her as day 6's man shouting is (inbox #586 in [olive-hedgehog](playtests/2026-10-05-olive-hedgehog.md): "each olive badger rigged bag should be 2 or 3";
  inbox #650 in [mossy-beaver](playtests/2026-10-10-mossy-beaver.md): "I guess that leaves only the van?"; inbox #1520 in [breezy-magpie](playtests/2026-11-17-breezy-magpie.md) and inbox
  #1549, whose questions asked of the man shouting and the van together), besides the van near the
  mark the task rides, which stays the task. It stands under every rule a unit's own van is under: a
  van leaves no line past it on the sidewalk it stands on, so it is never put on a sidewalk a route
  runs along, and her path reaches the far sidewalk of her street for it, where that sidewalk is in her view as she
  walks past: the view ends 180 px above and below her, so on a street that runs along the screen the far sidewalk can lie
  past it, and the van waits for a place she sees.
- **Each of the return leg's patrols** — see "The return owes her patrols" below.

**Day 3's lesson is a rigged bag of one**, and it stays the first thing she meets (inbox #561 in [coral-bunny](playtests/2026-10-04-coral-bunny.md):
"keep it first"; inbox #566 in [feathery-stork](playtests/2026-10-04-feathery-stork.md): "the first dog is a rigged bag with only one entry that is separate
from anything that comes after" · "the lesson is not paid for. why would it be? that's not how the
marble bag works"). A bag holding only the dog goes in front at dawn and takes nothing from the bag
behind it, so the ordinary bag keeps both its dog marbles and the lesson is on top of them; the
first of the events the dawn owes her route is drawn from it, at `LESSON_DELAY`.

**A marble may itself be a bag**: drawing it draws from it, and the bag marble goes straight back
into the bag it was drawn from (inbox #561 in [coral-bunny](playtests/2026-10-04-coral-bunny.md): "this makes it very unlikely that two events from the
inner bag happen right after each other"). An inner bag of n marbles is spent after n draws (the
player: "The inner bag becomes empty after n draws"), and the draw that empties it takes the bag
marble out for good, out of every queued bag and the ordinary set, so it gives exactly n events
and a bag marble left last in its bag drains its inner bag and stops. A rig that takes from a bag
holding one draws from its inner bag and leaves the bag marble where it is, so a rigged bag of x
still gives its ensured marble within x draws. Nothing on her route uses one today.

### The dog walker, the patrol and the convoy are sent ahead of her

*(inbox #1460 in silky-lemur: "neither of these should be drawn at the beginning. they all should be drawn when the
player is close by to guarantee an encounter", "just spawn in the car just ahead of the player? then
you guarantee an encounter", "the same for the dog walker and the convoy".)* **No unit draws any of
the three on an ordinary day**: each is sent ahead of her (`EventDraft::sent_ahead()`, a
`SentAhead`), so it is drawn by no unit (`EventDef::is_drawn_by_units()`), counts among the moments the dawn owes her
(`DawnMoments`) and is a marble of her route's bag, handed out on the director's clock and put in
the world just ahead of her on the street she is walking, as the copy the director sends
(`EventDef::as_sent_ahead()`). An encounter is guaranteed the way a cyclist's is: it is created on her
own street, coming her way, on a route that runs past where she is. The catalogue rows stay `SpawnMode::Map`,
for what else places them: day 13's column and the raid make their own, and a scene recipe lays a
dog walker at a tile.

- **The dog walker** is sent down her own sidewalk toward her, created at once just out of sight
  with no badge (`telegraphs_its_coming()` false on the copy: 32px/s is slower than a walk and it never ends the
  day, so the rule in "What telegraphs" gives it none), as the loose dog is; its route runs back down
  her line and past her by the same distance. **It is created on the route the director sited it on**
  (`EventsAhead._send_down_her_line()`), against the camera's whole view, never sited a second time:
  a handout the director has spent always exists. With the camera leading her as in play, a second
  siting, from where the camera has moved by then, finds no room for a share of them, most of all on
  day 11, so the route it was sited on is what every sent one is created on (the record
  grassy-beaver-golden-puffin has the counts). **It is created past its telegraph, at a point of its
  bark drawn on the director's stream** (`EventDef::age_at_a_point_of_its_beat()`): it is the row she would
  come upon, put just ahead of her, so the point of its bark that reaches her is as free as it is for
  one she walks up to, and a pass costs the row's price in `docs/COSTS.md` (its pass averaged over the
  bark) on every street. Where it is created is the edge of the view, nearer her walking north than
  south and furthest walking east or west, so a bark fixed by that distance would price it by the way
  the street runs. The loose dog's beat is fixed instead, at the loud of it on her, which is what its
  own line in that table prices. **On day 1's tutorial route it is the one handout while the route
  is held** ("The lessons on the tutorial route", below).
- **The police patrol** is sent down the carriageway lane that drives toward her
  (`_toward_her_on_the_road()`, above), created at once and standing, in its lane just out of sight
  up the road (`PendingWarning.in_its_lane()`, against the camera's whole view, its caret and the
  camera's lead included), its route along the lane past her by as far.
- **The military convoy** is warned of first, in the lane beside her, as day 13's column is: its
  badge alone for a second (the copy's `telegraphs_for()` cut to `tuning::WARNING_ALONE_MAX`), pointing
  level with her along the road and just out of sight up it (`PendingWarning.in_its_lane()`), then
  created there with its telegraph spent, driving down the lane past her and through the next
  junction box by the first way out of it that goes on, crossing that box from just short of it
  where she stands in it or has walked back past it (`EventDirector._short_of_her_box()`), and
  setting off a tile or two further up its lane (`EventDirector.SETS_OFF_BACK`) where its leg
  cannot be driven from that place, an explosion's crater at it or within a tile of it leaving the
  truck no room to pull out round the hole. Standing
  in a junction box, on a corner or a crossing, her lane is the street along her heading. **Where
  that lane has no room**, a crater or a seal in her street, it comes down the crossing street at the
  first box wholly ahead of her, within her view (`EventDirector._across_the_next_box()`), and turns
  there into her street toward her (`EventDirector._round_the_corner_toward()`), setting off at least
  a tile short of that box. It goes no other way: a truck crossing that box would go on down the
  crossing street's far arm, where her walk may have turned while its badge was up, and come up it
  behind her, and for the same reason no truck comes down the crossing street at a box she stands
  in. **It comes toward her**, as the patrol does,
  never from behind her ("just spawn in the car just ahead of the player", inbox #1460 in silky-lemur): a truck
  from behind her, faster than her walk, would stay loud beside her for as long as she could see
  it. **Its badge goes up only where the truck can come from wherever she is when it is created**
  (`EventDirector._holds_while_its_badge_is_up()`): her place is asked every half tile of a run's
  length either way along her street and, for a truck down the crossing street, along that street
  too, across her own, so a badge never comes down with nothing behind it (minty-dolphin #852).
  **A convoy she follows stays loud while she can see it**, as the dog walker and the patrol do,
  so following it can end the day; stepping away is the lesson, as with the fire engine (the
  player's answer, inbox #1460 in silky-lemur). It is given a further leg while she is within
  `tuning::OUT_OF_SIGHT`, and a row given none ends its route and leaves quiet, which is not what
  was asked.

The patrol's and the convoy's first leg is built in one place (`EventDirector.leg_in_the_lane()`),
as the row is sited and, for the convoy, again from where she is when its warning ends. **Nothing is
sent on a leg it could not go on from**: the leg is sent only where a car may drive it
(`WayOn::driven()`: round anything standing in its own lane by the street's other lane, out a tile
before it and back a tile after, where that lane is free, and then carriageway every half tile, no
precinct's paving and no street a calm zone absorbed, and nothing on it that stops the row), and
where it has a next leg from its end (`WayOn::next_leg()`). Of a junction box's ways out a leg takes
the first whose own next leg can be driven too, so a body across the street past the box, put down
after the walk's through roads were worked out (the escape's seals stand only as they stream in),
turns it at that box rather than sending it up to the body.
**The convoy's hold asks this of every place she may stand while its badge is up, and asks it as one
sweep** (`WayOn.begin_a_sweep()`): what a leg asked of the same ground and the same way out of a box
finds is worked out once (a way out's next leg, a tile or a stretch of a lane found whole, the
stretch of a turn the navigator keeps), and the placed plans a route could be near are chosen once for
the ground the sweep's routes lie in (`NearbyPlans`), so a siting costs a few milliseconds where
asking every spot cold cost several frames, with the same answers.
Otherwise the row has no room and waits. The return's patrols are the same sent copy and are sited
the same way.

**Once one exists its route is worked out as it goes** *(inbox #1460 in silky-lemur: "the route only matters
*after* it was spawned", "and then only if the player follows them around", "so the route can be
ad-hoc")*. At the end of each leg, while she is within `tuning::OUT_OF_SIGHT` of it, it is given
another from where it stands (`EventRouteWalk`, asking the walk's `WayOn`), and goes on, still the
event it was: it emits, carries its cue and, for the patrol, strikes as a car does. **A car drives
from junction box to junction box**: straight through the next box where the street beyond it is a
through road (`ThroughRoads`: a stretch a car can drive into and go on from without turning round,
worked out once a walk from the map, the day's closures and the bodies standing at dawn), otherwise
round the corner in that box onto the crossing street, the turn that leads away from her first, a
quarter turn on the circle of ground the crowd's cars take there (`CarTurn.into_an_arm()`). So it never comes to a precinct's
paving, a closed street, a street a calm zone absorbed or the map's edge, and never turns round. A
turn that would newly put her in front of the patrol's nose within its warning is refused like a
step into her, and the car stands at the corner until she is off it (`references/event-cars.md`'s
fifth trap, in the events skill). **The dog walker walks straight on** down the street it is on, a
street and a box at a time, as far as its ground lets it. A further leg keeps out of a region door's
clear ground and every field a placed plan keeps clear (`EventDirector.clear_to_go_on()`), and not
the 64px from a placed plan the start keeps, which would refuse a dog walker its walk past a café's
tables. **Where it has no further leg, or she is out of sight, it ends its route**, and leaves by
legs of the same, held to her sight ("Going away"); one she has left behind is past
`tuning::OUT_OF_SIGHT` and gone on the first tick of its departure. **Only a row the director sends
goes on**: going on is told to the instance by whoever sends it (`EventInstance.go_on_by()`), never
read off its row, since day 13's column and a scene recipe's dog walker are copies of the same
rows and end their routes where they end.

**A sent row has no room**, and is not put in the world, where there is no ground for it (no
sidewalk for the dog walker; no carriageway for a car, on a precinct, in a park or a square, or no
first leg a car may drive and go on from, above), where
its first leg runs through a region door's clear ground, where it starts within
`EventScheduler.EVENT_SPACING_ANY` of a placed plan (lesson (3)'s dog walker going to the park excepted, "The
tutorial route"), or where any point of its first leg is inside a
field a plan keeps clear (`EventPlan::keeps_its_field_clear()`): nothing else happens inside a lethal
event's field, for a row sent ahead of her as for any placement. The same is asked again of the leg
a row is created on (`EventDirector.clear_to_send()`), since she has walked on since it was sited.
**A marble with no room never holds the route** (calm-pelican-6): its slot and its marble are spent,
and it waits on the director's list until it has room. It does not spend the clock's turn, since
nothing was sent on it: the turn is asked again a second later (`EventDirector.SENT_RETRY`), of the
next marble, so a row that waits costs her nothing she would meet on her walk, and the marbles behind
it are handed out on the clock meanwhile. **What waited takes the clock's turn**: at each
turn the first row on the list with room is sent, ahead of the next marble, and the next wait is
rolled (`EventDirector._send_what_waited()`), so nothing is sent closer to the last thing than the
clock allows (sent-ahead-pace: in place of, at the same clock), and a walk off the streets ends in
what waited coming one a turn. A row that never finds room that day is not met. **Once one exists it walks or
drives its legs** while she can see it, and a player who walks away leaves it to reach a leg's end
out of her sight and go, the way every route that runs out leaves.

**How often**: the dawn's count of moments is unchanged, and the director's clock binds
(`AHEAD_INTERVAL`, one handout every 11 to 26 seconds of walking), so the three come in place of
some of the cats, loose dogs and cyclists she met, by their share of the bag (two marbles per unit
of weight). That is the reading the player chose on the board (sent-ahead-pace: in place of, at the
same clock); the other, the three on top of what she meets, would be a faster clock, that one
constant. A row's `max_per_day` bounds what the director hands out of it, the return's patrols
included, and **a row's count for the day is taken when its marble is drawn**, as a place's is: a
sent row that waits for room has been counted already, so a convoy that waits is the day's one
convoy (`max_per_day` 1) whether or not it is ever sent.

### The return owes her patrols

**The streets that go quiet from act III on get something back, on the walk home.** The crowd
table empties them on purpose — see `docs/MECHANICS.md`, "the cruellest number in the game" — and
the return phase (`DayPhase.RETURNING`, entered the moment the baby falls asleep) is the one
stretch of a day nothing in the catalogue was ever pacing for. `EventDirector.RETURN_PATROLS_PER_ACT`
(`[0, 0, 2, 3]`, one entry per act) is how many `EventDirector.owe_the_return()` owes the moment
`EventBus.return_phase_started` fires, at the day's own heat — the patrol the director sends ahead
of her (`EventDef::as_sent_ahead()`), already a marble of her route's bag from its first day. **Each is a rigged bag** in her route's bag (inbox
#561 in [coral-bunny](playtests/2026-10-04-coral-bunny.md): "they will need rigged bags"): the patrol and `EventDirector.RETURN_PATROL_WITHIN_THE_NEXT` less one
drawn from the bag she was drawing from, the next rigged once that bag is handed out, so each one's
marble is drawn within its own bag's events rather than behind the dozens the dawn owes her route,
which the pacing never reaches. A patrol with no room when its marble is drawn waits for a later
turn that has some, as every sent row does, so it is met later than its bag, or not at all, and two
can be met on two turns running. From then on the queue
rolls `EventDirector.RETURN_PATROL_INTERVAL` (9–16s) instead of `EventDirector.AHEAD_INTERVAL` (11–26s) for the
rest of the day, so the extra rows have a real chance of landing inside a 33–47s leg rather than
after she is already home. Acts I and II carry nothing, so the teaching days and the return she
learns the mechanic on stay exactly as they were measured.

It is owed exactly once a day — a baby that wakes and settles again does not owe a second batch —
and the rows already owed stay owed if the phase drops back to `WALKING`. `--force` leaves the
forced queue alone: there is no ordinary queue under it for this to add to or re-pace.

### What telegraphs

**A thing telegraphs its coming only if it goes fast, comes toward her, and carries a heavy penalty:
it can end the day or hit her hard.** *(PLAYTEST-145: "telegraphing is for things that go fast
*and* are dangerous" · "go fast and towards the player" · "cars don't go towards the player -- they
don't need telegraphing" · "loose dog, cat don't need telegraphing"; inbox #598: "the telegraphing
rule was about heavy penalty not *only* lethal" · "fire truck has heavy penalty".)* **A thing that
does not telegraph its coming is outside the screen-edge badge and warning-first placement**:
nothing announces it before she can see it, and it is met as it comes. Its in-world telegraph still
meets the contract below; only the loose dog and the dog walker the director sends ahead of her,
each created down her line with that telegraph already spent, have none. `EventDef::telegraphs_its_coming()` carries it. **A heavy hit is a quarter of the meter or
more in one pass** at a walk (`docs/COSTS.md`): the fire engine's 28 points and the convoy's 30 are,
the loose dog's 24 is not. Applied to every row by its numbers:

- **Telegraph**: the cyclist (165px/s, down her line, ends the day), the fire engine (190px/s, down
  its street to her, 28 points), day 13's column, the convoy the director sends and the escape's
  trucks (152px/s, down the road she is on, 23 points), and every pursuer — the day-3 dog and the dogs after it, the waiting robber and
  guard, the resistance's sent robber and guard, a torn poster's policeman or guardsman, the masked
  man, and what hunts at heat (175.5px/s, at her, ends the day); and the men a vehicle lets out
  at heat (175.5px/s, at her: out of a patrol car a stop of `event_catalogue::OFFICER_STOP_EXCITEMENT`, 40
  points; out of a hunting van, the end of the day).
- **Do not**: the loose dog (164px/s at her, 20 points) and the cat (240px/s, across her line, about
  free) — the player's own — then the schoolchildren (152px/s down her sidewalk at her, 11 points), the street chase (182px/s
  down her sidewalk at her, about 6 points),
  `alley_mouse` (200px/s, across its alley, not at her),
  `pigeon_flock` (goes up where she walks in, a 45-point heavy hit but never coming toward her), the
  dog walker the director sends (32px/s, slower than a walk, never ending the day) and `police_patrol` (74px/s, slower than a walk, about 3
  points a pass; it ends the day only as a car does, in front of it on the carriageway, warned the
  way a car warns — see "Solid things are solid"). The loose dog, the schoolchildren and the street chase are created at once just off screen down her own sidewalk, a
  pass costing what it would under a warning; the cat crouches and crosses her line as it always has.
- **Stand still, so nothing comes**: the reversing lorry, the cold raid, the firefight.
  There is no coming to telegraph, and they keep their in-world telegraph before full strength, which
  the contract below holds.

| Row | Speed (px/s) | Toward her | Worst penalty | Warns of coming | Reason |
| --- | --- | --- | --- | --- | --- |
| `cyclist` (including pelican) | 165 | Down her line | Ends the day | Yes | Fast, approaching, lethal |
| `fire_truck` | 190 | Along its street to her | Ends the day in front of it on the carriageway while it drives; 28% a pass | Yes | Fast, approaching, lethal; a heavy hit |
| `military_convoy`, sent, the day-13 column or the escape's | 152 | Along her road | 23% a pass | Yes | Fast, approaching, close to a heavy hit; the walk past it is quicker than when it was given its badge, and it keeps it |
| `charging_dog` | 175.5 | Yes | Ends the day | Yes | Fast, approaching, lethal |
| Sent robber and van guard, a torn poster's policeman or guardsman | 175.5 | Yes | Ends the day | Yes | Already pursuing after the badge |
| Waiting robber, door guard, hunting roadblock | 175.5 | Once charged | Ends the day | Yes, its warning in the world | Pursuit approaches her |
| `masked_pursuer`, sent by her step onto the door to the escape's right stairs | 175.5 | Down the stairs after her | Ends the day | Yes, his badge before he exists | Fast, approaching, lethal |
| `finale_explosion`, set off by a place on the escape's streets | 0 | Its noise is on her the moment it goes off | 24 a second for 1.2s | Yes, its badge before it exists | Comes all at once, so the badge is its only notice; the player's explicit ask (minty-lemur #785) |
| The men a hunting van lets out — the raid's two, and the unmarked van's one when that van comes for her (the cold van's man takes a passer-by and never ends the day) | 175.5 | After their raised hand, once out | Ends the day, for the men who come for her | Yes, in her view | Pursuit approaches her |
| The man an investigating patrol car lets out | 175.5 | After his raised hand, once out | A 40-point stop | Yes, in her view | Pursuit approaches her; his catch is a cost |
| `loose_dog` | 164 | Down her sidewalk | 20% a pass | No | Below the heavy-hit line; the player's explicit exception |
| `schoolchildren` | 152 | Down her sidewalk | 11% a pass | No | Below the heavy-hit line: fast and toward her, but a pass is not a heavy hit |
| `street_chase` | 182 | Down her sidewalk | 6% a pass | No | Below the heavy-hit line: fast and toward her, a pass about a third of a loose dog's, and never lethal |
| `cat_dash` | 240 | Across her line | About free | No | Crosses rather than approaches; the player's explicit exception |
| `alley_mouse` | 200 | Across its alley | 13% walked through | No | Crosses rather than approaches; keeps its in-world crouch |
| `pigeon_flock` | Stationary | No | 45% walked through | No | Heavy hit, but she approaches it; keeps its in-world wait |
| `dog_walker`, as the director sends it | 32 | Down her sidewalk | Under a heavy hit | No | Slower than a walk and never lethal; created past its telegraph, outside its own field |
| `police_patrol`, as the director sends it (the return's among them) and the investigating one | 74 | Along her road | About 3% a pass; ends the day in front of it on the carriageway while it drives | No | Slower than a walk; its strike is a car's, warned by its horn |
| Reversing lorry, cold raid, firefight | 0 | No | Ends the day | In-world telegraph only | They stand; their fairness contract remains |

### Every charger that does not arrive charging warns first

**There are two kinds of charge, by where the charger starts, and every charger is exactly one of
them** (velvet-marten #699, #705; calm-kestrel #559; busy-quail #569; bouncy-owl #1774):

- **Off screen**: the charger is warned of by its screen-edge badge before it exists, then enters
  her view already charging, always, never standing or walking (kind 3 below). It has no neutral
  stage and no warning in view, so the three stages a charger in view shows are not its
  (velvet-marten #705).
- **On screen**: the charger is already in the world and **never shows a badge**, wherever its
  charge begins. It gives its warning in her view when she comes too close, and then charges under
  its kind's rule (kinds 1 and 2 below, and the door guard): neutral, then a warning, then a
  charge (velvet-marten #699).

**An event that does not arrive already charging always shows a warning before it charges, and
one that never charges needs none** (inbox #764 in minty-lemur). Every charger is one of three kinds, and the kind
sets what the warning is:

1. **A charger that waits somewhere has one radius, and warns inside it on a clock.** *(Inbox
   #788 in minty-lemur, the player: "We should do one radius and warn inside it for 2s. If the player leaves the
   radius nothing happens and the warning stops. If they stay within the charge starts"; the radius
   "the bigger of the two" it had before a charge radius was split off from its warning.)* When she
   comes inside its radius (`EventDef::notice_within()`, along a clear line, its warning in her view; below)
   it turns to her in its warning picture and warns for its row's `PursuitSpec::warns_for()`
   (`EventInstance.warns_by_radius()`, the instance's private `_notice_time()`). Back outside the radius before that has
   run, it stops warning and waits again, in its waiting picture, and can warn again from the
   start. Still inside when it has run, it charges, along a clear line: behind a wall it goes on
   warning until the line clears or she leaves. The robber walks at her at his `PursuitSpec::walk_speed()`
   (40px/s) while he warns, and holds at his 143px stand-off; the others stand still. **The masked
   man in the escape's stairwell does not wait for her**: her step onto the door to his stairs sends
   him, and he comes running, warned by his badge alone (below).

   **Baiting is the answer the warning offers**: she steps in, waits for the hand to go up, and
   steps back out, or stands until it charges and runs. Walked on the real instance at 60Hz
   (`tests/probes/charger_warning.gd`, her reaction 0.3s, her speed changing at
   `tuning::quickness()`), with the warning and radii the game ships (`event_catalogue::CHARGER_WARNING`,
   1.75s, shorter than the 2s the player found too long, and every charger's radius a quarter
   wider than it is written, `event_catalogue::CHARGER_REACH`, past the 180px the player found way
   too small, curly-moose #803). "Seen late" is a walker he first sees just outside his
   stand-off, deep inside his radius (round an alley's mouth, from behind a wall), who turns back
   as he warns:

   | Charger | Radius | Warning | Turns back as it warns | Seen late, turns back | Stands in it | Stands, runs 0.3s after its charge | Walks on in |
   | --- | --- | --- | --- | --- | --- | --- | --- |
   | the waiting dog (day 4 on) | 162.5px | 1.75s | never charged, out 1.05s early | never charged, out 0.95s early | caught | gets away, closest 88px | caught |
   | the roadblock's guard, a day's and the escape's | 225px from the band | 1.75s | never charged, out 1.05s early | never charged, out 0.68s early | caught | gets away, closest 104px | caught |
   | the alley robber | 225px | 1.75s | never charged, out 0.90s early | never charged, out 0.65s early | caught | gets away, closest 80px | caught |

   **The walker seen late is what binds the pair**, since a shorter warning or a wider radius leaves
   her less time to cross more of his radius: walked over every warning from 1s to 2s and radii from
   1.05 to 1.4 times the written ones, a pair either keeps every walk above or leaves the roadblock's guard or
   the robber charging her as she runs back out from a late sighting (she still gets away running).
   The shipped warning keeps every walk above at these radii with at least 0.65s to spare, the
   robber's late sighting being the tightest; 1.5s keeps them all by 0.40s.

   **A runner seen late gets out too, or outruns it.** The same late sighting made running in, her
   run kept through her 0.3s reaction before she turns, is not charged at the shipped pair, by 0.37s at
   the least. With a shorter warning she is charged and gets away. No pair in
   the range catches her in either late walk. `--chargers` (or a release page's
   `?debug=1&chargers=W,R`) plays any other pair (`ChargerTiming`; the player chooses after
   playing, minty-dolphin #834).

   **It warns only once its warning would stand in her view** (`EventInstance._would_stand_in_her_view()`):
   it notices her inside its radius along a clear line and only with the whole of its warning
   picture in sight that frame (`VisibleView.sees_all()` on what `EventManager` tells it she sees,
   `WhereSheIs.view()`): inside the camera's view and, in the joystick scheme, under neither bottom
   corner its steering ring and Run disc cover, since those corners are not in sight (feathery-lynx
   #581). That holds on a day as in the escape, and the warning's clock starts from the frame its
   whole warning picture is in sight. An instance stepped with no view handed to it (a rig that
   steps an `EventInstance` directly) notices her by its radius alone.
2. **A charger that exists only to charge her but does not arrive charging** — the man an
   investigating patrol car or a hunting van lets out, and day 13's task guard set on her in her
   sight — charges whatever she does, and first shows that he is about to: he stands with his hand
   raised for the off-screen badge's heads-up, `tuning::WARNING_ALONE_MAX` (1.0s), then charges.
   **A vehicle stops for her only where it and its men would stand whole in her view**
   (`EventInvestigation`, `EventInstance._would_stand_in_her_view()`), at every place a man may get
   out (its door on her side, the door on the other side and its own place,
   `EventInstance.where_its_officer_may_get_out()`), in sight as a waiting charger's warning is
   (a covered corner left out), and only on a frame she is within its notice
   along a clear line, so the man always raises his hand where she can see it, close to her, and his
   charge, wherever it begins, carries no badge.
   **A door's crossing warns on a clock** *(inbox #788 in minty-lemur, the player: "The actual crossing will
   start the timer and if the player goes back no charge happens but if they stay crossed the
   charge will start. Warning starts when the player is crossing")*: the frame she walks across a
   door's line (under a raised boom), the guard at the hut across the road
   from her raises his hand (`CheckpointController._start_the_crossing_warning()`);
   where that hand would not be all in her sight, under a corner the joystick's controls cover or
   past the view's edge, the nearer hut's guard raises his instead (`_hut_that_warns()`), since the
   warning starts with the crossing and cannot wait for him to come into sight. Back
   across the line before the warning every charger keeps (`ChargerTiming::warning()`, 1.75s) has run, it is called off and nobody
   comes; still across, a `door_guard` steps out of that hut and charges at once
   (`Start::ChargesAtOnce`).
3. **A charger that arrives already charging** — the guardsman or policeman a torn poster sends,
   the robber or van guard a task sends, a chaser sent down her heading such as the day-3 dog, and
   the masked man her step onto the door to his stairs sends — is warned of by its screen-edge badge
   alone ("Everything arrives from off screen").

| Charger | Kind | Waiting | Warning | Charging |
| --- | --- | --- | --- | --- |
| `charging_dog` placed on the map (past `RUN_TAUGHT_DAY`) | 1 | Sitting | Standing still, warning, for 1.75s while she is inside its 162.5px radius | Gallop |
| `alley_robbery`, and the chalk-mark guard drawn from it | 1 | Hood up, hands in his coat | Walking at her at 40px/s with both hands out, holding at his 143px stand-off, for 1.75s while she is inside his 225px radius | Lunge |
| `roadblock`'s hunting guard | 1 | Posted at the band, standing | Standing at his post with his hand raised, for 1.75s while she is inside 225px of the band | Lunge |
| Day 13's task guard once the task sets him on her (`EventInstance.notice_her_at()`) | 2 in her sight, 3 off the view | Hood up | With all of his warning picture in her sight, standing in his alert for 1.0s; wholly off the camera's view, taken out unseen and sent as a task's robber is, the badge alone for 1.0s (`EventCatalogue::task_guard_sent()`); between the two, still waiting until he is one or the other | Lunge, or arriving charging |
| The man out of an investigating patrol car, a hunting van or the unmarked van | 2 | None: he gets out | Standing where he got out, the guard's hand raised (the policeman's raised palm only for the unmarked van's man on day 8, who takes a passer-by and never her), for 1.0s | Lunge |
| `door_guard` | Warned at the door | The huts' guards standing at their posts | From her crossing, for 1.75s while she stays across: the guard at the hut across the road, hand raised, or the nearer hut's where that hand would not be all in her sight | Steps out of that hut and charges at once |
| `masked_pursuer`, sent by her step onto the door to the escape's right stairs | 3, on his line | None: not in the world until that step (`EventPlan::come_whenever_she_steps_on()`) | His badge alone, on the door's side of the screen, for 0.22s, inside the door's fade to black | Runs his line down the stairs from the tick he exists |
| The day-3 dog and the dogs sprinkled after it, sent down her heading | 3 | None | Its half-second badge, then its approach | Gallop |
| `robber_giving_chase`, `van_guard_giving_chase`, `policeman_giving_chase`, `guardsman_giving_chase` | 3 | None | Its badge alone | From the first frame |

**Day 13's task guard is set on her from wherever he stands**, often a city away, so a radius he has
to be inside would leave him nothing to do: his warning is a second, raised with all of it in her
sight or a badge once he is wholly off the camera's view, and while he is between the two, under a
covered corner or half past the view's edge, the done task's order waits *(inbox #764 in minty-lemur, the player: "yes, we can do a 1s on screen and 1s off-screen warning if they
were not visible")*. **The masked man has to be run from** *(inbox #764 in minty-lemur, the player: "player should
have to run to the door")*, down the escape's right stairs to the lobby's door (the masked_pursuer row
below). **Her step onto the door to his stairs sends him** (`EventPlan::come_whenever_she_steps_on()`,
`SetOffWatch`): he is not in the world until then. His badge goes up on that tick, and 0.22s later
(`event_catalogue::MASKED_PURSUER_BADGE_ALONE`), while the door's picture is black, he comes, already running, from the first
steps of the top flight and out of her sight. She is put down on the landing in the middle of them and cannot set off
until their picture is there, and he is in her view as it is. The fairness contract counts his badge's time and how far from her he starts
(`EventDef::warning_time()`, `event_catalogue::MASKED_PURSUER_STARTS_WITHIN`, which
`tests/test_building_plan.gd` holds to the building).
**At a door the crossing is the warning's start** *(inbox #788 in minty-lemur)*: going back across within 1.75s is
the answer that brings nobody. Staying across, what she does through it decides it: the guard steps
out of the hut whose guard warned her, the one across the road, about 80px across from the near
lane, unless its guard's hand was hidden from her and the nearer hut's warned instead,
16px to 48px across, and walking on is caught, standing is caught, and going on at a run escapes
(`tests/test_checkpoints.gd`).

**The contract, as walked** (`tests/test_events_pursuit.gd`, `_test_every_waiting_charger_warns_by_radius`,
for every kind-1 row from the catalogue): walking in, she is warned for the whole of its warning,
nothing lethal in it, and then charged and caught; standing just inside its radius is charged once
the warning has run, and caught; baiting it — standing in it and running 0.3s after the charge —
gets away; running the moment it charges shakes it off; walking away once it charges is caught;
**walking or running away from a warning is never charged**, and it waits again; **running inside
its radius while it warns and then standing is charged and caught**, since running counts toward
shaking a waiting charger off only once it has charged, so the answer to a warning is leaving the
radius, not running on the spot. A kind-2 man is
walked in `tests/test_pursuer_on_foot.gd`: walking away from him is caught, running shakes him off.
The door guard is walked at the door in `tests/test_checkpoints.gd`.

### Everything arrives from off screen

**A row that arrives from off screen under the screen-edge badge is warned of before it exists, for
at most a second, and is then created just off screen where the warning points** (where there is no place
then, the badge stays up for at most as long once more). *(PLAYTEST-145:
"how offscreen warnings and placements should work is that the warning appears by itself with a
reasonable position and when the time is right the object is spawned in at that location just
offscreen"; calm-kestrel, inbox #559: "it should *always* show the warning for x seconds (never
longer than 2s) without placing anything then place the object immediately off screen so it will
immediately start coming on the screen turning off the warning. the warnings right now are way too
long and they jump around wildly"; busy-quail, inbox #569: "1s warning should be enough -- there is
enough screen space to cross -- let's apply that to the others as well".)* Every such row is one
`EventDef::warns_before_it_exists()` answers true for: `cyclist`, the `SpawnMode::TowardPlayer` row on foot
the director sites down her line that telegraphs; `charging_dog` when the director sends it at her down
her heading (on `RUN_TAUGHT_DAY`, and now and then later); `fire_truck`, the moment
`burning_building` is seen; the resistance's own `robber_giving_chase` and `van_guard_giving_chase`,
the moment she has done a task; the pursuer on foot a torn poster sends, `policeman_giving_chase` or
from day 9 `guardsman_giving_chase`, the moment the tear draws its pursuit marble; day 13's
column of `military_convoy` trucks (`ResistanceHappenings`); a convoy the director sends ahead
of her, in the lane beside her; the masked man on the escape's stairs, the moment she steps onto the
door to them (`SetOffWatch`), who is created at the top of them, out of her sight,
rather than where a siting finds a place, and whose badge is up alone for 0.22s, inside the door's fade to black; and an explosion on the escape's streets, the moment she comes within about 1045px of it
(`SetOffWatch`: far enough that her view, led as far as it goes, cannot come to it in its badge), which goes off where it stands once its
second's badge has run, only with it and its crater out of her sight, its badge never cut short,
since it comes all at once and the badge is the whole of its notice
(`EventDef::comes_all_at_once()`). The fire engine, the resistance's two, the pursuer on foot, the masked man and
the explosion are made warned first by `WarningSpec::warned_first()` on their rows; the dog, the column and the sent convoy are copies made so
(`EventSpawner.as_warned()`, which everything put up as a warning goes through, and
`EventDef::as_sent_ahead()`). When one is sent, nothing is put in the world. A
`PendingWarning` is put up instead (`EventManager.warn_first()`), and `DangerEdge` draws its badge
from that frame, pointing at the place the thing will come from.

- **The badge is up alone for at most a second**, `tuning::WARNING_ALONE_MAX`: the row's own
  `EventDef::warned_for()`, which is a non-pursuer's `telegraphs_for()` (a second for the cyclist, the
  fire engine, the column's 4.43s cut to it on the copy) and a pursuer's
  badge notice (`WarningSpec::badge_notice()`) — the day-3 dog's half second, which is not lengthened to the ceiling, and the
  resistance's two read the dog's. `EventDef::validate()` refuses a longer one. **Where there is no
  place when that time is up, it stays up while the place is asked again, for at most as long once
  more** (below), so no badge is up alone for more than two seconds, "never longer than 2s".
- **The badge holds still.** Its place is fixed against her when it goes up and moves only with her
  own walking: never re-planned while it is up, so it neither jumps between pieces of ground nor
  slides along a road, and walking on neither brings the thing sooner nor leaves it behind. The cyclist's and the
  day-3 dog's stays on the line the thing will come down (`PendingWarning.keep_to_the_line()`): it moves along that
  line with her, and where she turns off it, it goes on pointing at the street it is coming down.
- **Then the thing is created just off screen, where its ground now has a place for it**, asked
  once more from where she is by then. A non-pursuer is created with its telegraph already spent
  (`EventManager.spawn_warned()`), since the warning was the telegraph: a lethal row is lethal
  from its first frame, and a loud one is at its own intensity (a pulsing one on the point of its
  beat that has it reach her at its loudest, `EventSpawner.age_when_warned()`). **A pursuer is
  created with its telegraph still to run**, since a pursuer's telegraph is its approach, the sight
  of it closing that she is owed. It keeps the badge it had until it has come into view
  (`EventInstance.was_warned_of()`), which for a thing created just off screen is as soon as it
  moves.
- **Where its ground has no place for it when the second is up, the place is asked again each tile she walks, for at
  most a second more**, and then the warning is withdrawn (`PendingWarning.tick()`): the badge
  goes down, nothing comes, and the run log says so. **The fire engine and a pursuer sent from out of
  her sight keep the place their badge chose, so theirs comes down with nobody only in the rare case** (their
  bullets below), and then they are owed. **A cyclist the director sends is not given a badge that would be
  withdrawn for want of a place**: his line, chosen as his badge goes up, is asked to have a place on it wherever she
  goes along it meanwhile (`PendingWarning._has_a_start_wherever_she_goes()`: one past the furthest her view can come
  down it, her running that way for the badge's time and the camera's lead swinging with her, and the way back from
  there open), so near the map's edge or a sidewalk barred across he waits for room, as a sent row with none
  does, before any badge goes up (minty-dolphin #852). What she does off that line takes nothing from it, so a side
  street she could turn into holds nobody back. The region doors' clear ground is asked for each half tile she may go along it
  too (`EventDirector._passes_the_doors_while_its_badge_is_up()`), since the arrival asks it, so a stretch of street
  near a door can be without a cyclist for as long as she walks it; what is placed near his route is not asked.
- **The warning time is the row's own number.** Nothing about where the thing is created is derived
  from its telegraph, its field or its speed *(PLAYTEST-145: "I don't like that the warning is tied
  to the size of the field or the speed.")*; the fairness contract holds the whole warning, from the
  badge to the earliest the thing can reach her — see "Telegraph contract".

**Just off screen is outside the camera's whole view, for everything the thing can draw** — never
at the edge of the screen. *(Amendment 6 of M226, the player: "objects don't spawn \"at the edge of
the screen\" they spawn *offscreen*" · "I don't want any pop in".)* `SpawnSiting::just_out_of_sight()`
places it, along the way it comes, at the nearest point where its footprint
(`EventFootprints.footprint_of()`: every view of its picture — a cyclist coming down the screen draws
his front, not the side view on his badge — its shadow, the long one of a man drawn from a model included,
its bob, the dog ahead of the man who walks it, the loose dog's lead and the halo's rim) is wholly outside the camera's view, 640x360 of world about where the camera is drawing from,
her look-ahead in it. **The whole view, whatever the input scheme**: a corner the joystick's controls
cover is out of sight for the badge and every "has she seen it" (`VisibleView`), but a thing placed
under it would still be drawn there, so placement never counts it. The dog sent at her is put down by a size of its own
(`event_pictures::CHARGING_DOG_ARRIVES_AS`), which keeps the timing of day 3, and is drawn within it: 4px behind its place
and its long shadow drawn in, less and less over its first 32px. And **never nearer her than the
view's half height** (`offscreen::min_boundary()`, 180px), the worst case `EventDef::validate()`
checks a field against. So nothing of it is drawn on the frame it exists, and it comes into view the
moment it moves toward her. `tests/test_no_pop_in.gd` holds this over every bearing, camera lead,
scheme and a turned window, on open ground and real cities.

**The place makes sense for the thing.** *(PLAYTEST-145: "the spawn point follows her but must keep
making sense. the firetruck needs to stay on the road traveling to the fire. the biker needs to stay
on the sidewalk".)* Each kind of row has its own ground:

- **The cyclist, on a sidewalk or a square** (`PendingWarning.down_her_line()`; the loose dog and the
  schoolchildren and the street chase, which do not telegraph, are created at once on the same ground,
  and the pack's children trail behind their leader and the policeman behind the robber, further out
  of sight still).
  The direction it comes from is chosen when the warning goes up — her heading, straightened onto the
  corridor of the pavement she is on (see "Where an event happens") — and kept, so a badge that said
  *from there* keeps saying it and crossing the street or turning is an answer to it. **So are the street and the
  sidewalk the cyclist comes down** (`PendingWarning.kept_down_her_line()`; *"the general location / direction should be
  locked in"* and *"the placement shouldn't jump around because she chose a different direction"*, inbox #2481 in
  cozy-puffin): when his second is up only how far along that sidewalk he starts is found, just out of sight from where
  she then stands. She turns into the next street or crosses the road, and he rides down the one he was announced on, past
  the corner she left, and is gone; his badge points down that street until he comes into sight, and where she has gone
  too far to see him, until he has ridden it. Where something has shut that sidewalk between them while his badge was
  up, there is no place on it, and he does not come down another: the place is asked again as above, and then his badge
  comes down. The place is
  just off screen that way, moved sideways onto the nearest tile of the row's own `placement` within
  a street's width — and where there is none level with it, the carriageway of a cross street being
  ahead, further down her line, never nearer, so there it comes into sight once it has crossed that
  street. **It is one its way to her is open from** (`SpawnSiting::comes_to_her()`; *"when placing
  something ahead of the player it should take possible paths into account"*, inbox #2481 in cozy-puffin):
  nothing solid stands on the line back until it is level with her, so it is never behind a barrier, a
  closed street or a man with a leaf blower, nor on a line that passes her view by, and takes the next such
  place where the nearest is not one; what closes the way behind her is not asked. **And it is on her side of
  the road**: only a place on her side is taken as soon as it is met, on the sidewalk she stands on
  (`StreetSection::is_on_the_sidewalk_of()`; the nearer one where she has stepped into the road), or in her street's road where his way down
  to her is paved, a square laid over the street being no carriageway. Every other place, the carriageway and the far
  sidewalk alike, is kept aside while the search goes on down her side, past a side street that opens on her side
  alone, and is the place only where her side has no ground for it at all as far as the search reaches (two streets'
  widths further on). Once her side has ground that is taken or that it cannot ride to her from, there is no place.
  Only where she is in no street (a square, a park, open ground) are there no sides, and
  nothing is kept aside. It is created on a route back down that line and on past her by the same distance, so a
  bike she stepped off the pavement for rides past on his own. The region doors are asked of that
  route again when it is created, the same refusal the director's siting makes.
- **The day-3 dog, down her heading on walkable ground** (`PendingWarning.kept_down_her_heading()`): just
  out of sight the way the director's site lies from her, or further that way to the first walkable
  point, **and only where its way straight to her from there is open** (`SpawnSiting::comes_to_her()`, what a row down
  her line is asked) **and that line runs on open past it for as far as her view can come while the badge is up**
  (`PendingWarning.reach_with_the_growth()` and a tile); with none, no badge goes up, and it is owed and asked again
  as she walks on. **The line its badge chose is kept** (`PendingWarning.kept_down_her_heading()`): when the half
  second ends only how far along that sidewalk it starts is found, just out of sight from where she then stands, so
  she cannot move it by turning, and the badge does not come down with no dog after it.
- **The fire engine, on the road on its way to the fire** (`PendingWarning.on_its_route()`). Its
  route is the fire's own street, from one end (a coin flip on the day's stream) to its stop before the fire, which the dawn
  keeps open for it (`FireStreets`; `docs/CITY.md`, "The streets kept open for the fire's engine"). **Where a fire burns elsewhere and its street is shut both ways, it comes round the corner of the next crossing**, from
  either side of it (`RoadToAStop`, `EventSpawner._roads_to()`). **It stays on a road all the way**: each of those roads
  ends the engine's own reach short of the first pedestrian street's paving on it (`RoadToAStop.short_of_paving()`), the
  box a precinct crosses a street in included. **A fire on or beside a pedestrian street has its engine where the road
  ends** (`RoadsToAFront.stops_for()`): it stops before the fire where a road leads there, else on the nearest street
  that runs up to a crossing beside the fire, short of the junction box and its crosswalks, no further from the fire than
  its own field is heard (340px), and parks there. **Before the fire is in the lane it comes down, its middle before the middle of what burns** (`BuildingFire.middle()`: the windows,
  doors and shops on fire, wherever on the front the fire's own tile is), moved along the block only as far as keeps all of it
  off the crossings at its ends; one that comes round a corner and is not straight by then stops where it is. It is created on that
  road up from its stop, level with her or further up
  it, the nearest such point out of sight; never past the fire, never between her and the fire
  unless she is past it herself, and no further than the road runs inside the map. Past the fire,
  it is created on the first stretch of its road she cannot see — a tile up from the fire, once the
  fire itself is out of view, where it arrives and parks unseen. **Its way there is open as the badge
  goes up** (`SpawnSiting.is_open_way()`), asked from as much further up the road as her view can come
  while the badge is up (`EventSpawner._on_its_road()`); where no road is, no badge goes up and
  the fire calls again while she keeps it in sight, a second later at the soonest and once she has walked a tile
  (`AskedAgain`), so a fire shut in on every side burns without its engine. Once the badge is up the engine comes, on that road,
  whatever has shut on it since.
- **Day 13's column, in its lane of the main road** (`PendingWarning.in_its_lane()`), level with her
  along the road and just off screen up it, held on the map where the road leaves it. The trucks,
  `tuning::COLUMN_SPACING` apart behind the first, are placed when the column arrives, from where
  she is standing then, and every one drives on to the end of the road.
- **The resistance's robber and guard, and a torn poster's pursuer on foot**, by the rules every
  start a pursuer is sent from is held to, each by its name (`SpawnSiting.Rule`: legal ground, out
  of sight, off the camera's whole view, clear of the region's wall and doors, a clear run at her,
  his own chase reaching her), one search answering a bearing list the caller draws
  (`SpawnSiting::start_out_of_sight()`) — see "The resistance's trap" and the poster tear's pursuer
  below. **With no start his way to her is open from, no badge goes up and he is owed**: asked again a
  second later at the soonest, once she has walked a tile, until the day ends
  (`WarningBoard.send_from_out_of_sight()`). **The start the badge chose is kept while it is one**
  (`SpawnSiting.still_stands()`): he is created there when its time is up, though she has turned away or something has shut since, and his chase takes its
  own short way round. **A place she can see by then, or from which his run at her now goes through the region's wall or a
  door, is no place**: the same search is asked again from where she is, his bearing first, and while it finds none the
  badge stays up for at most as long once more. Then it comes down and he is owed, which takes her running at the
  place his badge points at. **Every other place the resistance and the director's half of a day put something asks the
  same rules by the same names**: a contact, a guard, a mast's foot and the neighbor's start stand
  on legal ground she can walk onto today (`SpawnSiting.CONTACT_GROUND`: legal ground, open to the
  thing), a district door's crossing on legal ground with held ground allowed, and nothing is put
  down or taken away where any part of its drawing would be on the camera's whole view
  (`DRAWING_OFF_THE_VIEW`, so the raid of day 10 waits on the box of every van and the patrol car);
  a row placed down her line, along her heading, on its route or in its lane asks out of sight and
  open to the thing. Legal ground is on the map: a tile off it, which a scene recipe's exterior
  reads as an alley, is not ground.

**The day-3 dog keeps its gold timing, in the player's terms.** *(PLAYTEST-145: "the pursuit dog
timing from the day 3 lesson is the correct timing ... this is the gold timing with warning time and
onscreen pursuing time seen as correct"; inbox #598: "the chase is what happens on screen" · "off
screen doesn't count toward the timing it only counts towards the warning timing" · "0.53 is a good
warning time -- the chase on screen didn't change at all".)* The **warning** is the time from the
first warning she can see to the dog first visible — its half-second badge alone
(`WarningSpec::badge_notice()`), then created just off screen, so visible at once — and the **chase** is from
its lunge to the catch: 0.35s walking into it, 0.60s standing, 2.05s walking away, the lesson's own.
Its 4.5s approach (`telegraphs_for()`) is now spent in sight rather than partly off screen, which the
player accepted. `tests/test_events_pursuit.gd` fails if any of it moves;
`tools/test.sh probes/m207_warning_lead.gd` prints the breakdown, per answer, as she meets it.
**The notice is per row, `WarningSpec::badge_notice()`**, because two rows needed to move in opposite
directions on the same day *(2026-09-07: "pursuing dog is still too short notice", "while biker is
now too long notice")*: `tuning::OFFSCREEN_NOTICE` (0.2s) is the default, and `charging_dog` carries
0.5s, sized from playtest 20's measured chases, which is now its badge alone.

**A sent robber arrives already chasing.** *(Amendment 7 of M226, the player: "why would the robber
walk towards her when it spawns as pursuing robber? the proximity rule is only for standing
robbers".)* The resistance's `robber_giving_chase` and `van_guard_giving_chase`, and a torn poster's
`policeman_giving_chase` and `guardsman_giving_chase`, read the dog's own half-second badge, are
created just off screen with no closing-in telegraph (`Start::ArrivesChasing`) and chase from
their first frame. Running while they are still offscreen counts toward the
`PURSUIT_SHAKEN_OFF` timer, so a sustained run can shake them off before they become visible.
The tall-osprey floor — standing still, a robber lunges no sooner
than `tuning::PURSUIT_MIN_NOTICE` after he appears — is a standing robber's (`alley_robbery`, waiting
in his alley), not theirs.

**No pursuer gives up on a walker.** *(Amendment 8 of M226, the player: "pursuers should never (or a
long time) stop pursuing if she walks -- that will make it impossible to walk away".)* Every chase
lasts `tuning::PURSUIT_TIME`, a long cap (30s) rather than an end a walk can outlast, so walking away
loses by construction from any start; running ends it, at `tuning::PURSUIT_SHAKEN_OFF`'s rate. The cap
is the last end of any chase, but for one something shut has stopped (below).

**A chase never stands running against something shut.** *("I saw a dog stuck behind a barrier trying to run to me",
inbox #2666 in fluffy-panda.)* A chaser that has made no ground for half a second (`Navigator.LOOKS_ROUND_AFTER`)
looks for a way round (`ChaseWay`) and takes it only where it is short, at most twice the way straight to her and at most
six tiles longer (`EventPursuit.ROUND_AT_MOST_TIMES`, `ROUND_AT_MOST_LONGER`), and she sees the whole of it from where
she stands: one that left her view and came back from another side would come at her with no warning, which the fairness
contract does not allow. **A man a vehicle let out takes one up to twice that long**
(`EventPursuit.OUT_OF_A_VEHICLE_TIMES`), seen whole the same: he stands in her view, and what keeps him from her is as a
rule the van he got out of, whose way round is just past the short one. Once on it, it lets go where she has walked on until the way is neither. With no such way it
stops after about a second, faces her over what is shut for a moment, the dog in its alert pose without a bark, and turns away; its
noise and its caret are over with its chase, and she has not outrun it (`EventInstance.Figure.is_shut_off()`). **The two
guards who walk round buildings from the first keep their own rule** and come however far it is: the roadblock's posted
guard and day 13's task guard once set on her. A dog that waits on the map notices her only along a clear line, so it takes
up no chase from behind a barrier. The one that stands on purpose is a held lunge: within its stand-off with a wall
between them and such a short way round open, it waits for the line to clear (`docs/MECHANICS.md`).

**One kind of thing that comes from off screen is not warned first:**

- **A patrol sent toward her on the road** (the director's, the return leg's among them) **is created at once**, in its lane just out of sight up the road, and telegraphs on its way in (1.97s) with no badge:
  the badge goes only to something lethal or faster than a walk, and a patrol is neither
  (slower than a walk, never lethal at any heat — its strike is a car's, in front of it on the
  carriageway, and warned as a car warns, "Solid things are solid"). It does not telegraph its
  coming ("What telegraphs"), and its in-world approach still meets the telegraph contract.

**The escape's `military_convoy` trucks are not placed on the map**: they are sent ahead of her by
the director like a day's convoy (the escape's section below), so they are warned of first and
created just out of sight, and the fairness contract checks them like every row. They telegraph:
152px/s down the road she is on, about 23 points in a pass.

**The margin applies to what travels toward her, not to a crossing.** `cat_dash` keeps
`AHEAD_LEAD_DISTANCE` / `EventDef::ahead_of_player_lead()`: a crossing row's whole content is a
three-second interruption she reacts to as it happens, not an approach she watches close, so there
is no "closing speed" for the margin to be stated over. **Chosen as the smaller reading of a
silence** — the instruction named "events that go towards the player", not every director-sited
row, and a crossing already pays its own fairness in the reaction-window rule above rather than in
an offscreen phase. The other way out of the same trade is to stop being director-sited at all,
which is `pigeon_flock`'s: a row on a tile is streamed in from `EVENT_STREAM_RADIUS` and is never
sited against the view in the first place.

**The screen-edge badge is what makes the offscreen phase worth anything.** For a warned row it *is*
the warning: up for the whole of it, since there is nothing in the world to see yet. Once the thing
exists just off screen, `EventDef::announces_its_coming()` keeps announcing it the way it announces
anything lethal or faster than a walk that is out of sight and closing, until she can see it.

## Solid things are solid

`obstructs_within()` is not a number to reach for when a particular event wants to block a pavement.
It is derived, by one line:

> **Anything that stands still is solid at the width it is drawn.**

**The body is the row's own `GroundShape` (`src/ground_shape.gd`) — a point or a segment, in the
object's own ground frame — and `obstructs_within()` is its `reach()`: the furthest any point of the
shape lies from its own centre.** A row that obstructs holds `BodySpec::solid(shape)`, whose
reach is the shape's, so a body whose radius disagrees with its shape cannot be written. A row drawn as a spread — a
roadblock, a protest rank — reduces to a segment (a capsule) of a fixed 24px rounding
(`ground_shape::BAND_RADIUS`), so a band-shaped picture stands on a band-shaped body rather than the
disc every shape used to collide as; a narrower row, or a point-drawn one, stays a plain circle.
The width it is drawn is the whole of it either way — the number is half the silhouette, not a
balance value — and `SpreadLook._draw_spread` draws a blocking object at exactly the width its
shape reaches, for the same reason in the other direction: a body that disagrees with the picture
is a lie about where she can walk, whichever way it lies. On the screen a spread is drawn in
slices, one per segment, each a node standing at its own feet along the row's solid footprint
(`SpreadLook.Slice`, `DrawLayer.slice_feet()`), so a spread running away from the camera sorts
slice by slice against her; the shadow goes down with the first slice, and the slices stand ahead of the instance in the tree, so its caret is
drawn over its own picture. The protest's
rank and the firefight are drawn the same way, one slice a figure at its own feet, the protest's back rank up the screen
of its front one.

**A row may be solid in parts, and one is.** `BodySpec::in_pieces()` declares a list of pieces — each an
ground of its own on each kind of street (`BodyPiece`) — and a live event puts
down one collision shape (its body, `EventBody`), one shadow patch (its look) and one entry in the
per-tile solid record (`EventSpawner.footprint_of()`) per piece.
Every other row declares none, which means one piece at the origin carrying `shape`: exactly the
single body they always had. **The pieces live inside `shape` and never past it**, which
`EventDef::validate()` refuses, and that is what keeps every planner reading one disc:
`obstructs_within()` stays the ground a row *closes*, `EventDef::solid_reach()` is how far it is
actually *solid*, and the two are the same number for all but the crash.

**The crash is the row it exists for.** *(2026-09-12: "a car crash right now has a full bounding box
even though there are gaps in the sprite. the bounding box should only be the crashed cars but it
should emanate an excitement field that prevents the player from walking past it".)* `car_accident`
draws two cars locked across the road, their drivers arguing beside them and an onlooker on each
sidewalk, and it closes the whole street, 240px or 288px; its bodies are the two cars, each on the ground its
model stands on (`car_crash::cars()`), which shut the road, so both sidewalks are ground she can walk. **Whoever stands
beside them is solid too** (`BodySpec::with_people_beside()`): she walks round him, and so does the crowd, since he takes the
tile under his feet. The onlooker takes his sidewalk's lane along the houses and leaves the one along the curb, never in a way she has to go in or
out by (`docs/CITY.md`, "Sealing the tree"), and what is
asked of the crash's own reach knows nothing of him.
What stands in the gaps instead is a field — `event_catalogue::CAR_ACCIDENT_INTENSITY`, stated over the scene's own band so the whole footprint is charged
at the full rate and the shoulder outside it is short. **It is the one seal that emits at all**, and
it is the one place `docs/CITY.md`'s *a closure is silent* does not hold; squeezing past costs more
than half the meter, and the same on every street, since she walks across the band and not along it;
`tests/test_seals.gd` walks both rather than asserting the number.

**A body is solid to everything that moves as well as to her, and both come from one layout.**
A `BodyStance` (`BodyStance::of()` for a body built at a point, `of_plan()` for a planned one) is how
a body stands on its street, derived once, and lays its pieces out (`pieces()` where it stands,
`pieces_at()` round another point: one `StandingPiece` per `BodySpec::pieces()` entry, which is one
piece carrying `shape` for every row but the crash, at the place and along the axis the instance
itself draws them). The row's solid footprint (`EventFootprints.solid_footprint_of()`, a
`Footprint`) is built from the stance's `pieces_at()` and builds the instance's physics body
(`Footprint.body()`), and `EventSpawner.footprint_of()` rasterises the stance's `pieces()` at
the placement into `CityMap.obstructed_tiles` (`StandingPiece::tiles()`), so the body that stops her and
the record that stops everything else cannot disagree. The walk's ground (`WalkGround.solids_of()`)
and the developer's route rig ask the same `pieces()`. The walkers and the cars read that record — a walker steps
into the other lane of its footway to get past a café and a car turns at the last junction rather
than driving through a stall — and so does every event figure that moves, through the navigator
it moves by (see "Every mover is stopped by what stops her" below). It is taken from the day's **plan** rather than from the live
instances, since the crowd is steered across the whole map while an instance only exists within
`tuning::EVENT_STREAM_RADIUS` of the player. A piece stands on the tiles whose **middle** it covers
(`GroundShape::tiles_under()`), since every lane is travelled down its own centre line: a van
parked on a street running up stands between the sidewalk's two tiles and takes both. Beside it the record
holds the sidewalk lanes shut to the crowd's walkers, each whose line lies in a strip the body leaves free
narrower than she is wide (`BodyStance::lanes_beside_it_she_cannot_pass()`, from `SidewalkStance`; see
docs/MECHANICS.md), and the car lanes it shuts (`ShutLanes`). The exemptions
below are the rows the record leaves out, plus one the crowd has its own answer for already: a
door body holds walkers at the gatehouse and cars at the boom. A hard seal's and a region wall's bodies
are in the record like any other, because they are what a walker walks up to; a car is turned a
junction earlier by the segment being held. See docs/MECHANICS.md, "The crowd goes round a seal".

**Every mover is stopped by what stops her.** A figure walks, runs or drives only through the
`Navigator` it is handed (`src/world/navigator.gd`), which asks the map's one blocked record through
the figure's own `Mover`: a figure on foot is stopped by a building, a precinct's post, a closure, a
soft seal and a stationary body (`CityMap.passable()`), a car that drives by all but the soft seal,
which takes only the pavement. Every step is swept, so a long frame cannot carry anything through a
wall a tile thick, and keeps the figure's body clear of what it walks toward. So a cat's crossing,
a bike or a dog coming down her line and a car sent at her are cut, before they are accepted, to
the ground they can run on (`Navigator::trim()`), and a crossing never starts or ends inside a lot; a
route a solid was put across since ends where the solid stands, and the figure leaves from there; a
departure that meets a solid ahead leaves by a way out of her sight (`Navigator::way_out()`): at once
where no step is left to it, and after `Navigator.LOOKS_ROUND_AFTER` where it only slides along the
solid without making ground (`Navigator.makes_ground()`, a quarter of its step), as at a wall met
nearly square-on; a man walking back to his vehicle goes round what was put across his trail
(`Navigator::path()`); and a pursuer's notice, lunge and catch are along a line a figure on foot
could walk (`CityMap.clear_line()`), which sees out of a band he stands in and never hides her behind
the tile she stands on. One exception: the flock's birds, since they fly (their flock's own ground
point leaves as everything does). Day 12's cordon officers and escorts (`ParkCordon`) walk through
the navigator too, and their walks are laid round the day's bodies before they set off
(`Navigator::path()`), since the close is timed and each taper paced over the walk he will take: a
way round a body is part of the walk the deadline is solved over, not a delay added to it. Where a
solid cuts the sidewalk and the street from the park's edge outward, a taper cuts along the park's
own edge row ahead of his tape. A stretch any officer still has to step on goes up only once nobody
does, while its taper walks on: a taper never waits for a taper, and an escort never waits for a
taper, so no wait cycle can form, though a taper does stand for an escort beside the stretch he is
about to tape, as for her and the park's people. A taper's round ends outside the park, and an
officer whose walk cannot be laid again for half a second walks the rest of it straight, which the
run log notes.

**The catalogue is not the only thing carrying this datum.** A building's collision is a rectangle
built from `shape.collision_shape()` on `GroundShape::rect(footprint * 0.5)` — `src/city/building.gd`
— the one caller of `GroundShape`'s rectangle kind, since nothing else has a footprint that is not
already a point or a band; and the crowd's walkers and cars each carry a ground shape of their own
(`CrowdAgent.shape()`) read for the room they take beside others, and not for the long shadow rendered from
their models (docs/GRAPHICS.md, "The long shadows"), though neither has a body — a car's lethality is the
front half of the ground it stands on (`VehicleFootprint::front_covers()`), which `will_be_lethal()` reads apart
from its noise, on the player's own *"lethal != noise"*.

**Four exemptions, each for its own reason.**

- **Anything mobile**, but a car. A moving wall on a two-tile pavement pins her against a
  building, which is a different game from being priced out of a street. **Whoever walks and is no
  danger to touch is bumped into instead**, as a walker of the crowd is (`BodySpec::walked_into()`,
  `EventBump`; inbox #2669 in fluffy-panda): the neighbor, the man who shouts, the dog walker, the
  schoolchildren, the robber and the policeman who run past, the talking mother once she has talked,
  and the unmarked van's man who is after a passer-by. The two are moved apart, and one contact
  startles once, at the crowd's cost ("The bump is a source, not a write" in
  [MECHANICS.md](MECHANICS.md)). **He steps aside no further than a walker of the crowd does**
  (`tuning::BUMP_STEP_ASIDE`) and never onto more of a road than his way is on, so never off the
  curb, the children behind going after him. He walks back to his way at the crowd's pace
  (`LaneMover.STEER_SPEED`), never in one tick, and where the ground beside his way ends, at a corner,
  a curb or a wall, his way waits while he does. At the bound, or once he has had to come back, he is
  moved no more until she is clear of him: only she is pushed, as where he has no ground to step
  onto, so nobody is ever held against a wall. An animal that runs is run past, and whoever ends the
  day by touching her, or stops her, does that and is not bumped. The patrol car is solid
  anyway, because it answers the pin itself — see "A car is solid and never drives into her" below.
- **`SpawnMode::AheadOfPlayer`**, refused outright by `validate()` — see rule 3 above.
- **Anything with nothing drawn in the world** (`LookSpec::is_drawn_in_the_world()`): a playground
  the park itself draws, a curfew announcement carried by a mast that is already solid on its own,
  the escape city's explosion, whose picture is drawn only in its badge
  (`LookSpec::drawn_only_in_its_badge()`), or a row whose picture is on the building it stands
  against rather than on the sidewalk — `burning_building`'s fire on the facade and
  the burnt building `burnt_shell` leaves, whose lot the building's own collision already closes.
- **A flock**, refused outright by `validate()` too. A flock's creatures (`flock().count()`) wheeling inside
  `flock().spread()` px have no one silhouette to be half of — each bird is an 18px picture with pavement
  between it and the next — and being walked into is the whole event, which a body would stop at
  the rim. `in_pieces()` is how a row declares several bodies, and a flock's are neither still nor
  in one place.

**And one row whose body arrives late rather than never.** `BodySpec::once_it_starts()` is not a
fifth exemption — the thing is solid, at exactly the width it is drawn — it is a statement about
*when*. Every other solid row is a **place**: it is on its tile before she is anywhere near it, so a
body from the instance's first frame is the honest picture and she can never be inside one. A vent
on a timer is the opposite, and the ground it closes is ground she may be walking down when it
fires; a body that appears around her is not something a telegraph can be an answer to, however long
the telegraph is. So the notice runs with no body and the body goes down at the end of it, and
the live event's body (`EventBody.come_down_clear_of_her()`) withholds it for as long as she is
inside the footprint — **a vent never turns on with her in it**. It is a precondition rather than a repair,
nothing is placed and then moved, and it fails in the safe direction, since withholding obstruction
can only leave more ground reachable. She pays the field the whole time, so standing in a vent to
hold it open is the most expensive way through it rather than a way past it. **A planner's own
per-tile record does not know about this and cannot**: the record is rasterised from the *plan*,
before any instance exists, so such a row reads as solid to the crowd and to route-clearing for the
whole of its life. `basement_steam` is placed indoors, where there is no lattice to clear.

**A car is solid and never drives into her.** *(azure-koala, inbox #601: "police cars don't have a
hitbox"; leafy-puffin, inbox #648, offered "solid in every state, lethal only in front while
driving": "yes to the police car hitbox".)* `police_patrol` and every copy of it — the return's
down the road, the raid's pacing at her door, the investigating one at heat — carry
`VehicleSpec`, as the fire engine and the unmarked van do (below), which makes them the only bodies that move.
**The patrol car's body is the ground its model stands on at its real size**: its entry in the one table of the vehicles'
sizes (`VehicleFootprint`, 85.5 by 41.8px of ground, which the screen shows shorter up it than across it), centred on the node
and lying along the car's heading, turning as it turns (`VehicleSpec::on_the_ground_of()`, `EventInstance.solid_axis()`). Its picture and its long shadow
([GRAPHICS.md](GRAPHICS.md), "The modelled police car") are laid by the same shape: the picture
is drawn over it — the bottom of each view on the body's southern edge, the crowd car's own
registration (`EventLook.body_anchor()`) — so where she is stopped is where the car is
drawn. She walks round it whether it drives or stands.

**It answers the pin the mobile exemption exists for, by never moving into her.** Each step, as
every event's is (`EventInstance.step()`), is proposed, checked and then committed, and a car's is
checked by its own checks, which take it back (`EventCarDriving.check()`): whatever part of it would
bring the body into contact with her or her pram — a step along its route, a turn onto a new
heading, its departure — is taken back, with the end of its route it would have reached there, and
the car stands where it was until she moves: it stops for her rather than
pushing her, so nothing ever carries her into a wall and she is never inside it. A pose that leaves
her no nearer is always allowed, so a car she has walked up against drives on along its flank or
away from her rather than wedging. **A car that has stood for her drives on only once she is out
of its way**: on its route it goes on standing while she is in its lane within its warning, so it
never pulls away into her with less than the full warning below, and a car standing for her is
harmless however she steps in front of it. **A car is created standing**, under the same rule, so
one created in her lane within its warning waits where it was created until she is out of its way
rather than driving off at her: being put into her path is not her stepping into its path. **A turn that would newly put her in front of it** within its
warning — the raid's pacing car reversing at the end of its beat with her standing behind it — is
refused the same way, and the car stands. **It never stands for good for somebody who only stands at the curb**: for her at
the very edge, whom it would touch on its lane's line, it keeps over toward the middle inside its own lane (the fire truck, which
nearly fills its lane, over the middle too, by what a car in the other lane leaves), and goes by at the
crowd's crawl (30px/s) where she could step into its side, then comes back to its line and its speed (`EventCarBerth`). With her
stroller out over the road in its way it waits. **It gives way where the crowd's cars do**: short of a
zebra she wants to cross at (`CrosswalkWish`, the crowd's own answer) on a street whose traffic gives way, and at a red light, where
`Crowd._give_way_at_junctions()` stops the crowd's cars (`EventCarDriving._room_to_its_line()`,
asking the same `GiveWay` rules the crowd's cars do).
For a zebra on the far side of a junction it holds at the junction's entry line, where a red light
stops it: nothing enters a box it cannot leave, and a patrol car standing in it holds up the crossing street (the crowd's cars stop short of a standing event car in their lane, `CarStrategy.road_before_a_figure()`). That is decided before its nose reaches the box, from `tuning::CAR_JUNCTION_SIGHT`
(200px) short of it, with her wanting to cross at either tile of that zebra — within
`GiveWay.CAR_ZEBRA_WAIT_RADIUS` along of it and half a street across from the car's lane — however
far that is in a straight line; only a car whose nose is already in the box, committed, stands
short of the zebra's paint instead. **And the investigating car never stops in a box**: one that
notices her with any part of its body on a junction's tiles drives on until it is clear of the box,
and stops there (`EventInvestigation._stands_in_a_junction()`).
**A car leaving does not vanish beside her**: an investigating car that stopped for her, once its
man is back in, drives on along its route the way it was going — standing first while she is in its
way, never turning round on the spot — and leaves where its route ends, as any patrol does; any car
leaving is gone only once she is out of sight of it. **It closes no ground**: `obstructs_within()` stays zero, so the
planners' disc, the crowd's per-tile record (which the crowd's walkers and cars read, and which is
built from the plan's stationary bodies) and the director's refusal of a director-sited body know
nothing of it — it drives down a carriageway she walks round it on, and the crowd's cars stop for it and its walkers go round it, as they did.

**It is lethal only in front of it while it drives.** A strike area ahead of its nose — across no
wider than the body and her together, the ground the body sweeps, and reaching
`EventCarDriving.PATROL_STRIKE_LEAD` (0.1s) of its travel past the point it would touch her or her pram —
ends the day while the car drives its route and she stands on the carriageway
(`EventInstance.is_lethal_at()`). Nothing behind it, nothing beside it, nothing while it stands — for her or otherwise —
is leaving, or stands for the man it let out: the heated copy that has noticed her stops on its
road rather than striking her. The strike reaches past the touch on purpose, because the car never
moves its body into her: a car driving its nose into her on the carriageway does not stand for her
but strikes, where a strike stated over the touch alone would be stopped short by the body — the
switched-off kill the constraint below refuses for a standing thing. **Its contract is
a crowd car's** ("The traffic fairness contract" in `docs/MECHANICS.md`): the painted carriageway
she chooses to step onto — with her on the sidewalk and her pram poking over the kerb, the car
stops for her — and the warning of a horn before the strike, in seconds of its own travel and
as long as the road she stands on asks for (`tuning::car_horn_time()`; 2.2s on a road of 96px, 2.9s on one of 128),
the exclamation mark over her head (`EventCarDriving.closes_on()`), which is longer than walking off
the carriageway with the doubled margin, which `tests/test_tuning_fairness.gd`'s traffic check holds — the
warning is stated in seconds of the car's own travel, so no row's numbers can break it. The doubled red caret is over the car whenever staying put in its lane
would end the day (`EventExcitement.will_be_lethal()`). The car does not end the day (`ends_the_day()` is false): what that decides —
a route wall, a field kept clear, the doubled telegraph margin — is about a place that ends the day,
and this is a car on a road. A loss to it names `police_patrol` as its cause.

**The fire engine is the same construction** *(calm-kestrel, inbox #558: "the fire truck has no
collision at all -- I can walk through it without it being lethal"; asked what touching it should
do: "Lethal driving, solid parked")*. `fire_truck` carries `VehicleSpec` with the ground its model stands on, 185px long and 56
wide (`VehicleFootprint`), as the camera shows it at each heading; its
picture is anchored over that body as the patrol car's is. **It turns a corner as a truck of that length does** (`LongTurn`): on over
the junction, out over the far lane and round with its back inside its front, no part of it over a sidewalk. **It goes among the
crowd's cars and through none**: it stands behind the one before it, waits at the junction's line for one in its way there, and has the
junction to itself while it drives through (`RoadShare`). Everybody else makes way for it: at the junctions it comes to the cars on
the other arms wait while those before it in its lane go first, no car is set down or turned into its road before it, and nobody
on foot sets out over that road; the lights keep their times. **While she stands it still it claims no junction**: the crossing
streets drive on and nobody on foot waits for it. **While it drives down its street to its
stop it is lethal only in front of it**, with a car's warning: the exclamation mark a horn
(2.2s of its travel on a road of 96px, 2.9s on one of 128) before the strike, on top of the one-second badge it already has from off screen
(M226; inbox #598, "fire truck has heavy penalty"), so it is warned of first and again in her lane.
That holds where it is created too. Just out of sight on any street — up a north-south one the
view's 180px half height plus the engine's own picture, across an east-west one its 320px half
width plus the picture — is nearer her than its warning reaches her (1.7s of its 190px/s past the
touch, which counts its body and hers), so with her in its lane there it waits, created standing
like any car, until she is out of its way; it then drives on to its stop before the fire, in the lane it comes down.
**Nothing of it reaches past where it stops**: its warning, its strike, its doubled caret and its standing
for her end at the touch it would make parked there (`EventCarDriving.route_left()`), so in its lane
beyond where its parked nose would touch her she gets no mark, is never
struck by an engine that parks short of her, and does not hold it off screen; nearer than that it
waits for her or strikes as any car does.
Beside it and behind it it is a solid body that never strikes her. **Once it has parked** before the
fire (its route parks where it arrives) it is not driving, so it ends nothing from any side,
and stays a solid body she walks round: it stands in the lane it came down, along the street, with the other lane open, so the route-redundancy guarantee (a closure
leaves distinct routes to a calm area) is untouched. **Its field is still priced from its centre**,
a point's (`FieldSpec::is_priced_from_its_centre()`), not from the body, as the patrol car's is too: the
body it is given to be solid is not a reason for the street beside it to cost more, so a pass costs
what this page and `docs/COSTS.md` say, and the day's own check for the fire's site, which closes
340px about the kerb as ground she will not walk through, covers the whole of it. A loss to it reads "The fire
engine never slowed down. I was in the road." and names `fire_truck` in the run log and the
page's loss event (`lost-hard-fail-fire-truck`).

**And one constraint that is not an exemption: a lethal radius and a solid body are the same
mechanism.** She is stopped with her centre `solid_reach() + PLAYER_BODY_RADIUS` from the
centre of the thing, so on a lethal event a body that reaches the inner radius means the
kill can *never fire*, however carelessly she walks into it — a difficulty setting nobody chose,
arriving silently, in the one place the game cannot afford one. `EventDef::validate()` refuses that
arrangement on load. It is why a lethal row with a body needs an inner radius past its `solid_reach()`
plus her 14px: a man's body reaches 11px, so a man-sized lethal row cored at 22 would hold the pram
three pixels *outside* the radius that takes the baby.

**It is a rule about a thing that stands still, so a pursuer is outside it rather than excepted
from it.** The inference only holds while the body and the thing that kills are the same point, and
a pursuer's never are: it comes to her, and every one of them either drops its body the frame it
starts hunting or — with `PursuitSpec::leaves_its_body_standing()`, which only `roadblock` sets — walks out of a
body it leaves standing where it was built. Either way the kill fires from ground the body does not
cover. That pairing is what `tests/test_heat.gd` holds, so the exemption cannot quietly become a
loophole for a pursuer that kept its body and carried it along.

### Checkpoints

A region door is solid, like anything else that stands still — `checkpoint_hut`,
`checkpoint_gate` at 32px — but it is not a closure. **The lawful way
through is an inspection at a gatehouse, and the toll is the same both ways.** She walks up to a
gatehouse, is held for `event_catalogue::CHECKPOINT_DETAIN_SECONDS`, and comes out the other side of the
crossing, on the same pavement lane she went in on: `EventManager` reflects her release position
through the crossing's own cross-street line, sets her down just clear of the body by
`CheckpointController.CHECKPOINT_RELEASE_MARGIN`, and teleports her there — see `Stroller.teleport_to()`. Walking
round a gatehouse into its own solid body does not open it; the lawful way through is the conversation.
Both rows set `detains_again()`, so the same body detains her again on the next approach, from either
side — unlike `chatting_mother`, who is spent after her one conversation.

**She is let out inside the door's own trigger, and a latch rather than distance is what keeps her
there.** The far side of a body she cannot walk through is a body's width away and the trigger
reaches further than that, so no release that leaves her at the door can land outside it — and one
that throws her past the door is a teleport further than the door is wide. `ReleaseLatch`
(`src/world/release_latch.gd`) is the flag instead: armed on the way out with the trigger's own
circle, it holds until she is measured outside that circle, so standing where she was let out costs
nothing however long she stands there and the toll comes back the moment she leaves and walks in
again. **It is armed for every redetaining body whose reach she lands in**, not only the one that
let her out: where two doors meet at a corner, the ground one gatehouse lets her out onto can be inside the
other door's reach, and one crossing has to be one toll. The building's own doors in the escape
scene reuse the same class.

**The hold starts a reach past the door body's own wall, not a radius from its middle.** Her centre
is stopped `obstructs_within() + PLAYER_BODY_RADIUS` from a body it cannot walk through, and further
when the pram's body is between her and it, so a trigger stated from the middle has to be wider
than whatever she is pushing that day — and when the pram moved, the gatehouse became a wall she could
stand against and never open. `EventDef::detain_distance()` is the same reach as a distance between
centres, which is what `validate()` checks against the inner radius and what the release has to
clear. **Only the nearest eligible body captures her**: each body reaches a reach past its own edge
and doors can stand close together — two meeting at a corner — so ground inside two triggers at once
exists, and two holds beginning together would end as two releases, the second sending her back
through the door the first had just let her out of.

**The boom never inspects her; it blocks her while it is down, and on the main road it is never
down.** *(2026-09-24, the player: "Boom
shouldn't inspect her. It should block her." · "I didn't say it should stay solid when it's
open".)* The gate over the road between a door's two gatehouses carries no field of its own — a car
passing under it costs her nothing — and no detention: it is `BodySpec::while_lowered()`, so its collision
body follows the arm the cars work (`Crowd._stop_for_gates()`: up once a car has waited at it
`Crowd.GATE_STOP_SECONDS`, 1.2s, down the moment no car is within a length of it). Lowered, it is a
wall across the carriageway; raised, it is ground she may walk under, and the price is the car that
raised it (on the main road no car raises it: the boom is up from the morning and never lowers
(`GateState::holds_cars()`, false there), so the crowd never holds a car at it) — she is on its carriageway, and the horn and the strike apply as on any street, under the
traffic fairness contract `tests/test_tuning_fairness.gd`'s traffic check states for every carriageway.

**And a gatehouse never takes her in from the carriageway its own door's boom spans.** A gatehouse's trigger
reaches a reach past its wall, which is further than the kerb, so without this the gatehouse beside the
boom would reach out into the road and inspect her there — the boom inspecting her in all but name.
`CheckpointController._on_a_booms_carriageway()` is the test, stated over the door's own geometry: on the
boom's cross-street line and no further across it than the boom's own body reaches, which is the
carriageway. So walking up the road to a lowered boom is walking into a wall, and walking under a
raised one skips the toll.

**The arm never comes down on her.** Its body goes down with it, so an arm lowered with her — or
the pram she is pushing — beneath it would put a solid body around her, which no warning can be an
answer to. `Crowd._stop_for_gates()` keeps a raised gate up for as long as any of her rig is under
it, as it already does for a car within a length; cars go on passing under it meanwhile. It is a
precondition rather than a repair, since the arm never moves while she is there. See
`docs/CITY.md`, "Regions and the wall".

**Walking under a raised boom is detected, not guessed.** Every physics frame
`CheckpointController.watch_the_door_lines()` asks whether she has crossed a door body's own cross-street
line — the one an inspection's release is reflected through — within that body's own reach along
it, since the last frame, with no `Stroller.teleport_to()` or `reset_at()` in between
(`Stroller.times_put_down()` counts them). The gatehouses and a lowered boom are solid and a
release is a teleport, so a crossing she walked is a crossing under a raised boom and nothing else;
nothing asks where the arm is. The run log's `checkpoint` line records each one
(`docs/TELEMETRY.md`), which is what a rig counts them on.

**And it sets a guard on her.** *(2026-09-24: "The guards should start pursuing her in that case" ·
"Or guards that pursue her should spawn at the huts" · "The day ends, not going through the
checkpoint is a clear unlawful thing here. She gets detained/imprisoned or whatever in that case.
This is independent of the resistance. She shouldn't do it. One guard is enough".)* **The crossing warns first, on a clock** *(inbox #788 in minty-lemur, the player: "The actual crossing will
start the timer and if the player goes back no charge happens but if they stay crossed the charge
will start. Warning starts when the player is crossing")*: the frame she walks across the line,
the guard drawn at the gatehouse across the road from her raises his hand
(`EventInstance.is_its_guard_warning()`, `CheckpointController.warn_at_the_doors()`). Where the far guard's raised hand would not be all in her sight
(`VisibleView.sees_all()` of it at `EventInstance.its_guards_feet()`), the nearer gatehouse's guard
raises his, so the warning is never a hand under a corner the joystick's controls cover. Back across the line before the warning every charger keeps (`ChargerTiming::warning()`, 1.75s)
has run, or held at a hut (gone through the lawful way), the crossing is called off and nobody
comes. **Still across once it has run, one `door_guard` steps out of the wall of that gatehouse,
on the side she crossed to, and charges at once** (`Start::ChargesAtOnce`): the
gatehouse whose guard raised his hand, wherever she has walked to through the warning, so the man
who warned her is the man who comes (`CheckpointController._crossing_hut`); the
guards drawn at the gatehouses stay at their posts, so the door stays manned. He is the roadblock's
hunting guard copied — the same man, 175.5px/s, a chase of `tuning::PURSUIT_TIME`, and a catch at
`MASKED_MAN_REACH` (28px). A catch is lethal on every day a door stands and at every heat
level, not a rung of the heat ladder, and the summary says she was taken in. **What she did
through the warning decides it**: walking on is caught, standing is caught, and going on at a run,
along the street or away across it, escapes (`tests/test_checkpoints.gd`). The far gatehouse,
about 80px across from the near lane, is *chosen while building, open to overturn*.
One at a time: a second walk under while he is after her sets nobody else on her. On day 9 a walk
under the named door's boom completes the task once it stands, the frame its warning has run with
her still across and he is set on her; a crossing she takes back within the warning counts for
nothing (`EventManager.door_crossed`), so the task is never done without its price. A crossing of
the named door made while another door's crossing is still warning her (two doors meeting at a
corner) is held with that one: it counts when that warning runs out and its guard comes, and not at
all if she goes back across and calls it off, or walks back across the named door first. **The rule,
once: a walked crossing counts only if she is still across that door's line when a guard is set on
her for it.** Only with a guard already after her, which is its
price, does a walk under count as it happens. He is the whole
of that price: the robber the
task sends (`robber_giving_chase`, "The resistance's trap" below) comes only after a crossing
inspected at a gatehouse. *(2026-10-04, the player, asked whether both should come at once:
"(a)" — under the boom only the guard, the robber only after an inspected crossing.)*
`tests/test_checkpoints.gd` walks the chase at the door's own geometry, since the catalogue's
pursuer rigs walk the director's.

**And a gatehouse's hold ends his chase.** *(2026-09-24, the player, on whether the chase should survive a
voluntary trip through a checkpoint: "we can try b. if she voluntarily goes to a hut the whole
pursuit has been accomplished".)* The moment any checkpoint gatehouse starts holding her for
its inspection — the one he stepped out of included — `CheckpointController._end_the_guard_for_a_hold()`
ends his chase through `EventInstance.give_up_the_chase()`, the same state, the same drawing and the
same telemetry line as running him out of `tuning::PURSUIT_SHAKEN_OFF`; no catch can land during the
hold or after it. The roadblock's hunting guard and the escape's masked pursuer are
never the one guard this reaches, so a hold does not touch either — and neither is the robber a
done task sends after her: a gatehouse is no hiding place from him, and stepping back into one with
him after her holds her where he catches her. *(2026-10-04, the player: "you shouldn't try to cheat
it by going back in the hut -- that should be fatal by the robber".)* **The guard the walk under the district
door's boom sets is one a hut does end**, and no robber is sent in his place. *(2026-10-10, the
player, asked whether the hut should stop ending that chase or send the robber instead: "Let's not
send the robber in that case and stop the chase. It's a fair cheat getting through the barrier is
hard enough. Well earned if the player pulls it off.")*

**The boundary's structures charge as one source, never their sum.** *(2026-09-20, the player:
"since two gates can be adjacent to each other their influence shouldn't add up" · "otherwise
going into a hut at a corner with two huts double counts the influence".)* The field's
one-barrier flag (`FieldSpec::as_one_barrier()`, asked as `counts_as_one_barrier()`) is the flag, and three rows carry it: `checkpoint_hut`, `checkpoint_gate`
and `roadblock` — a door, and the body the region wall stands as. One street
being held is one source however many bodies hold it, so a wall's three barriers across a street
read one barrier's rate rather than three, and a corner where a wall meets a door reads one barrier
rather than five. **And that one source's own rate is set against a door having company**
*(2026-09-20: "guard posts should emit less excitement by themselves, too" · "since there can be
other obstacles around")*: a hold is spent standing still, where `Baby.EXCITEMENT_DECAY_IDLE` is
zero and nothing is earned back, so what the strongest barrier charges per second is most of what
standing in a door costs. The rates are in [COSTS.md](COSTS.md). `EventSources.sources_at()` keeps the strongest of them at her position and drops
the rest from the pairs entirely, so what lands on the bar is attributed to the body that was the
maximum, and the halo's colour — traced from that same sum — follows without a second rule.
`ExcitementSource.is_outranked()`, told once a frame by `EventManager` through `set_outranked()` from
`EventSources.strongest_barrier_at()`, is how the caret and the halo's own rim selection learn the
same answer, so a corner draws one mark on the barrier that is charging her rather than
five promising the cost over again. Everything else in the catalogue still sums.

**The hold charges its toll and nothing else.** She is inside the gatehouse, not on the pavement, so
while a hold is running the meter sums that hold's own flat `tuning::CHAT_EXCITEMENT` and no other
event field and no crowd body — `CheckpointController.door_holding_her_at()`, asked by the events'
set (`EventSources.holds_her_alone()`), whose own pairs are then the whole of
`WorldContext.excitement_sources_at()` (`ExcitementSources.all_at()`, the one place the door rule is
stated). With `EXCITEMENT_DECAY_IDLE` at zero for a player held still, the
crossing therefore costs exactly the toll wherever the door happens to stand, which is what "the
same cost each time" has to mean. `chatting_mother` keeps the ordinary sum: her conversation is in
the street with both of them drawn.

**The release owns both halves of coming back: she is moved, then shown, on one physics frame.**
A hold's own seconds run down in its event's step and the teleport is the controller's
(`CheckpointController.check_detentions()`), both on the events' physics tick
(`EventManager._physics_process()`), the step first; showing her where the clock ran out without
moving her would put her back on the screen at the place she went in. Going in is the controller's too
(`CheckpointController.check_detentions()` hides her and turns the camera to the door), on the same
physics frame the hold starts, so no drawn frame catches her outside.

**The guard goes inside with her; the door does not.** `EventInstance.is_its_guard_inside()` takes
the guard out of a gatehouse's drawing for the hold, and the gatehouse, the boom and their shadows stay exactly
where they are — a structure that blinks out for two seconds reads as the door having been removed
rather than as her having passed through it.

**The boom hangs from a point midway between its own two posts, not from one of them.** A gate
stands on the carriageway's centre line, level with the gatehouses on either pavement, so a picture hung
by the near post alone puts its whole arm to one side of where the body is — along a kerb, with the
lanes it exists to bar open underneath it. Anchored between the posts, each post lands just outside
a kerb and the striped arm crosses the lanes. `tests/test_checkpoints.gd` measures that reach off the
opaque pixels of the lowered boom a real gate draws, because a headless draw pass makes no pixels
to look at but the picture it paints is the whole of what the player sees.

### Which way a spread lies

`_draw_spread` lays its segments along local X by default — the right way to
block a north-south street, where the traffic runs along Y and a barrier across it has to span X.
On an east-west street the same default would lie parallel to the traffic and block nothing, so
`BodyStance::lies_vertically_at()` rotates the lay onto local Y whenever the tile it is asked
about sits on a corridor running that way. **It is a property of the street, decided in `setup()`
and held by the live event's body (`EventBody.runs_vertically()`), and never a field a row sets** — two rows on the same street face the same way for the
same reason, and `StreetSection::offset_at()` answers it for a `ROAD` or `CROSSING` tile exactly as it
answers it for a `SIDEWALK` one, with no second lookup for either. A junction (both of a tile's
coordinates inside a corridor band) and ground off any corridor at all (a square, a park, a
courtyard) both keep the default lay along local X: neither has one street to be wrong about.

The fallen tree has one complete street scene picture,
fitted to the obstructed span. On the screen it is cut into slices, one a tile of its run, each
a node standing at its own feet and drawing the part of the picture over its own band
(`SpreadLook._wide_scene_band()`), so a scene lying across an east-west street, its length running
down the screen, sorts against her
band by band; the shadow goes down whole with the first (`SpreadLook._draw_wide_scene()`). An upright part
standing over a nearer band's ground, a tree's crown, sorts with the band its
screen rows fall in. On an east–west street, its vertical
image (and its shadow, for the fallen tree, which draws one — see
`look()` above) is centred on the event's ground point; the bottom-centred anchor
used for an upright person would shift the whole scene onto the northern pavement. The car accident is drawn from its
models, the two cars and each person a node at its own feet (`CrashLook`), and the burst water main from its own,
each of its parts a node too (`StreetLoopLook`).

### Which lane of the pavement

A corridor is sidewalk | road | sidewalk, so a pavement tile has a kerb on one side and a frontage
on the other, and `CityMap.pavement_inward()` says which. `pavement_side` is how a row that only
makes sense against one of them asks for it.

- **`Pavement::Parked`** — `delivery_van`, `ice_cream_van`, `repair_van` and `night_raid`, and the soft seals'
  `moving_van`. It is put on the sidewalk's tile beside the road. On a `ROAD` tile a parked van would stand in a
  traffic lane on a carriageway nobody walks: a blockage for the crowd's cars (they brake short of an event figure and
  turn round at one that has parked), so it would close a lane to traffic and test no route. On the sidewalk she is
  actually using it takes the whole of it, so the answer is the other side of the street.
- **`Pavement::AtTheKerb`** — `food_cart`, on the middle of the tile against the curb. Its 14px body there leaves 34px to the
  frontage, so the answer at a cart is the lane beside it, and the row says so (`leaves_a_lane()`).
- **`Pavement::AgainstTheBuilding`** — `reversing_lorry`. The truck backs into a building, which needs a
  wall. The placement also turns it to face out of that wall, so the
  box end is buried in the frontage, with no gap behind it, and the cab is on the pavement. It asks for a frontage **east
  or west** of it, because the silhouettes that back into things are drawn side-on and a sprite
  cannot face north — half the pavements in the city are still eligible. `poster_crew` asks for the same lane
  and leaves her the other one, and says so.

### Where a body stands across its sidewalk

**One function says it**: `SidewalkStance::of(row, street, offset)` (`src/events/data/sidewalk_stance.gd`), for a
street of any width, with the strip it leaves free on either side. The body that collides (`BodyStance`), the row's
role (`EventDef::shuts_its_sidewalk()`), the row's own check on load (`SidewalkStance::refusal_of()`, asked by `EventDef::validate()`) and the room
kept round her (`EventDef::stands_off_its_tile_by()`) all ask it, and so do the sidewalk lanes the crowd's walkers
keep off beside a body (`SidewalkStance::lanes_she_cannot_pass()`): a lane whose line lies in a strip under her 28px.

| The row wants | On a street running up the screen | On a street running across it |
|---|---|---|
| `Pavement::Parked` | the middle of the body on the middle of the sidewalk | low on its sidewalk: 6.5px free between it and the curb on the upper one, 12.5px between it and the houses on the lower one *(inbox #2554 in fluffy-koala)*, and the rest behind it, up the screen, which a vehicle hides and is solid over; a body deeper than the sidewalk stands on its middle |
| `Pavement::AgainstTheBuilding`, leaving no lane | on its tile by the wall, or further out where that would leave her room at the curb. The truck backing in is solid from the houses to the curb | it is never put there |
| `Pavement::AtTheKerb`, `Pavement::AtTheFront`, or against the building and leaving a lane | the middle of its tile | the middle of its tile |
| `Pavement::Any` | the middle of the sidewalk | the middle of the sidewalk |

**A vehicle that parks covers the ground its model covers** (`VehicleFootprint`), a rectangle as long and as wide as
the vehicle is seen on the street it stands on: 53 to 55px wide on a street running up, which leaves about 13px on each
side of it, and 34 to 35px deep on one running across. The strip behind it there, up the screen, is hidden by the
vehicle and is part of its body (`SidewalkStance::hidden_behind()`), so nothing beside a parked vehicle is as wide as
she is (28px, `sidewalk_stance::HER_WIDTH`).

**What shuts a street from house to house in one piece covers all of its width** (`StreetLoop`, the burst water main
and the fence round street works):
its body is a rectangle as wide as the street it stands on, whatever that is (`BodySpec::filling_a_street()`), and as long
as the ground its model shuts there, from the outer foot of one row of barricades or of mesh to the outer foot of the other. Its place
is the middle of that ground.

**What fills a sidewalk covers all of it, from the houses to the curb** (`SidewalkFilling`: the restaurant's tables, the
dumpster, the scaffolding, the dug-up sidewalk and the market stall): its body is a rectangle as wide as the sidewalk it
stands on and as long as its model is on that street, so no strip is left at either side (inbox #2736 in amber-marten). It
is drawn from the one picture its model has for the sidewalk it stands on, one of four (`BodyStance::sidewalk_place()`).

- **The market stall has a front**: its seller looks along the sidewalk to the junction that is nearer
  (`PlanBuilder.parked_heading()`), and out of an alley in whose mouth it stands, where it is as wide as the alley.
- **Half of the dug-up sidewalks have two people at work** (`SiteCrew`), by the place a site is at, on a clock of the
  site's own: no two sites are in step, and a paused game holds them still.
- **The restaurant's guests and waiter and the stall's seller move** (`SidewalkPeople`), in a round of eight seconds on a
  clock of the place's own as well: they talk, eat, drink, wait and sell on their spot and no two of a restaurant do the same
  at once. It says nothing about her and changes nothing the thing does.
- **What leans on a house stands only where one is**: the scaffolding everywhere, and on the upper sidewalk of a street
  running across the dumpster with its chute.
- **A chute hangs from a window that is there**, on the first floor over the ground, over no way in and behind no fire
  escape. The standing houses say which those are (`Building.windows_to_hang_from()`, `FrontPlaces`), and the dumpster is
  moved along its street to the nearest one, 96px at most (`SealPlanner._hang_the_chutes()`). Where none is near, on a
  house of one floor among others, the dumpster stands without a chute.
- **None of them but the market stall passes its house's corner** (inbox #2847 in gentle-sparrow): neither its ground nor
  what is drawn of it goes into the sidewalk of the crossing street, the strip the roof hides included; flush is the most.
  The stall keeps off the corner tile alone (`SidewalkFilling::keeps_to_its_house()`). A tile that would
  take it past is never offered (`RowGround.ends_at_its_corners()`), and a soft seal's body steps along its street to a
  site where it ends at the corner or before. How far a thing reaches each way is `SidewalkFilling::reach_along_its_street()`:
  on a street running across, the picture's own ends, 80px to either side of the restaurant's middle; on one running up,
  what stands high is drawn up the screen past its ground, so it reaches further toward the top (the restaurant's planter
  65px above its middle, its ground 44px below it) and stands further from a corner below a crossing than above one. The
  soft edge of a picture, half opaque or less, and its long shadow are not counted. A parked vehicle keeps a rule of its
  own, which only leaves her the crossing street's sidewalk to walk (`RowGround::keeps_the_corner_open()`).
- **How long a thing is carries its noise no further.** The restaurant's and the stall's noise is priced from the middle of
  the thing (`EventDef::datum()`), so it reaches 64px along the street from there and no more: she hears them passing on the
  road beside them, and not from before their ends.

**The rules of the dawn ask a plan which ground it shuts** (`EventPlan::shut_ground()`, `ShutGround`): a vehicle's is its
rectangle where it will stand, everything else's the disc of `obstructs_within()`. No rule reads a vehicle's length as
a circle.

**A row that stands still on a sidewalk as an object or a vehicle shuts it, or says that it leaves her a lane**, on
both kinds of street. `EventDef::validate()` refuses the row in between on load, and with it a vehicle parked along a
sidewalk that does not stand as `Pavement::Parked`. A person may leave a strip she fits through where what he charges for
keeps her off it (the man with the leaf blower, whose noise reaches the far lane).
`tests/test_sidewalk_is_shut.gd` walks her real body at every such row, every seal, a region's wall and a door's
huts, on both kinds of street and both sidewalks.

**A body put on a road's tile stands on the line of the traffic lane that tile lies in** (`BodyStance`), which is
where the cars of that lane drive, and on the road's middle tile where there is one it stands on that tile. One put
anywhere but the middle of a tile, a door's boom on the middle of its road, stays where it was put.

### A parked vehicle heads with its lane

*(inbox #2332 in pebbly-otter: "cars should always be parked alongside the travel direction")* A vehicle that
parks (`EventDef::is_parked_along_its_street()`) heads the way the traffic of the lane beside its
sidewalk goes (`CrowdLanes::way_beside()`): right on the sidewalk south of a street running across
the screen and left on the one north of it, up on the sidewalk east of a street running up and down
on the one west of it. One rule decides it, `PlanBuilder.parked_heading()`, asked wherever such a
vehicle is placed: for a plan when it is sited (`PlanBuilder.park_along()`, from what `build()`
sites and for the soft seals' vans, which `SealPlanner` places by itself, so a pair's two point
opposite ways) and for an event placed with no plan (`PlanBuilder.unplanned_heading()`, which
`EventSpawner.spawn()` and the director's draw of a place ask: day 7's task van, the raid's vans at
her door). The heading follows from where it stands, so it spends no draw and a
seed's day is the same day. **Only the heading turns**: the body keeps its shape, and the ground
left beside the vehicle is the same on both kinds of street. The riot van's men get out beside the
body, never inside it (`EventInstance._places_round_its_body()`): on a street running across first
before the sliding door on her side, on one running up first at the back doors. The door is not drawn
opening.

A vehicle that drives in and stops (`fire_truck`, `police_patrol`, `abduction`) keeps the heading it
drove with, which is its lane's. Three stand otherwise: `reversing_lorry` backs out of a building
across the sidewalk, the two cars of `car_accident` lie as they struck, and `burnt_out_car` lies
across its street to close it.

## Going away

An event that ends where it stands blinks out in front of her, which for the shortest-lived rows in
the game is where they always are. The rule:

> **Nothing vanishes while you are looking at it.**

**The one exception is a figure going in at a door, drawn as going in.** A figure given a door
(`EventInstance.go_in_at()`, today the morning neighbor at the power station's front door) walks
to the door's pavement, steps into the doorway and is gone there, in her view if she is looking:
the door explains it, and it is what the player asked the neighbor to do (minty-hedgehog #449). Only
the step into the doorway is a blink-free ending; a figure that comes to the end of any other route
still leaves as below, and no event is gone on a tile that is not a door. **The same figure is
hidden inside a checkpoint hut for its hold**, as a walker is (`WalkerStrategy.WALKER_DOOR_HOLD_SECONDS`),
and drawn again on the hut's far side, in her view if she is looking: it queues as a walker does, so
it vanishes into the hut as a walker does, and that is the one other vanishing in her view.

An event that is over enters a **leaving** phase: it stops emitting, it cannot end the day, it
carries no cue, and it moves until it is more than `tuning::OUT_OF_SIGHT` from the player — which is
past the far corner of a 640x360 view with the camera's leads and an explosion's shake on top of it,
and derived from them — and as much
again as what it trails behind it (`EventDef::out_of_sight_beyond()`: the loose dog's 26px lead, the
schoolchildren's 56px of pack, the 64px the policeman runs behind the robber), since a figure drawn that far behind a row leaving away from her is
that much nearer her. Then it is deleted, out of shot, where a deletion is what it looks like from the inside and nothing at all
from the outside.

Four things worth keeping straight:

- **It is over the moment it starts leaving.** A cat that trailed its field behind it for the two
  seconds it took to reach the kerb would be a worse bug than vanishing.
- **Anything that moves along a route leaves at its own route speed and needs no data.** The cat runs on the way it was
  going; the dog walker carries on down the street. `departs_at` is for the rest — a flock, which
  has to fly, and a pursuer that has lost interest and trots off. **A row the director sent ahead of
  her leaves by legs of its route worked out as it goes** (`EventDeparture`, `WayOn.leg_to_leave_by()`):
  a car through roads from junction box to junction box, turning at a box as a live one does, the
  dog walker straight on, each leg asked of nothing about the day since it is over; and it is held
  to her sight, since she may be walking beside it. Only where it has no leg does it fall to a way
  out planned over the ground it may stand on, which for the dog walker is the ordinary case (it
  turns and walks off) and for a car only a body put down on its road after the leg was built.
- **Three things never leave**, and each would break something that reads the finishing position:
  an event with an `aftermath.leaves_behind()` stops **where the thing it leaves belongs** (the escape's
  explosion left its crater where it went off, and goes no further); anything with no departure
  speed is simply over, which is right for a café that closes; and a row with
  A row whose route parks where it arrives (`RouteSpec::parks_where_it_arrives()`) **parks and stays**, which is the fire engine at its fire.
  Parking is not an ending: it still emits, still carries its cue, and is still the same event —
  the standing field is the whole point of it.
- **One thing leaves and is not deleted: the guard who set off from a barrier**
  (`PursuitSpec::leaves_its_body_standing()`). A roadblock has no departure speed, so he leaves at his chasing
  pace, over walkable ground by the way `leave_along()` plans on from its end
  (`EventDeparture.way_out_from()`), never in a straight line away from her, which from
  anywhere not level with the band along its street crosses the roofs beside it, and never through
  the tiles under his own band, so he goes round it by the open ground. The barrier is its own nodes (its slices, `SpreadLook.Slice`) and costs nothing while he goes, as a
  roadblock's band never costs anything (its peak is 0: the guard is the danger, not the
  concrete). He is in her view as he goes, so he is held to the rule above and not to `EventDeparture.LEAVING_GIVES_UP`'s
  clock (`EventDeparture._must_clear_sight`, as for a car): the instance goes back to being only the
  barrier — waiting, solid and silent — once he is out of her sight, or after
  the backstop when there is no player to be out of sight of. The exception to "it is over the
  moment it starts leaving" is the barrier, not the man. **Once he has left, the barrier raises no
  exclamation mark over her head**: it waits for nobody, since he never notices her or charges
  again, and `WarningBoard.warn_about_the_ground_she_is_on()` passes over a spent guard. The guard
  at the far post walks off with him, on every day as in the escape
  (`RoadblockFarGuard`; inbox #788 in minty-lemur: "Days too").

**Streaming never ends a departure she could be watching.** A plan is streamed out by how far she is
from its *route* (`tuning::EVENT_STREAM_RADIUS` and its hysteresis), but a car that has run out of
route carries on past its end, so a car she follows out of its street is a long way from the route
while she walks a few paces behind it. An instance stays in the world while it is within
`tuning::OUT_OF_SIGHT` of her, and what it trails behind it (`EventDef::out_of_sight_beyond()`,
`EventManager.stream_around()`), however far its route is; past that,
streaming may take it, out of her view. An instance that is leaving and is streamed out anyway,
beyond her sight, is over: its plan is spent (`EventStreaming.stream_out()`), as one that finished is,
so an ended departure is not rebuilt (a person streamed out mid-`leave_along` does not stand in
day 12's closed park again); only the guard walking away from a barrier comes back, as the barrier.
`tests/test_patrol_vanish.gd` holds it, with the patrol's other departures: the end of its route and
the investigating car driving on once its man is back in or has been shaken off by her running.

## The three views and the placement order

**Read this before changing where any event is placed.** It is the player's design for placing
the city's events. The numbered list at the end says where the code does not follow it yet.
Nothing in that list is fixed here.

### The design

**The safe routes are established at dawn, before the day starts.** Nothing during the walk can
close one, so nothing checks during the walk whether she can still get through. A live
reachability check is ruled out (gray-dolphin #1173).

**There are three views on events in the city: on the route, route-adjacent, and off the route**
(inbox #1185 in gentle-owl).
- **On the route** is the ground the safe routes run along. *Read as* (the orchestrator's, open to
  correction): a street a route runs along, both its sidewalks. The player's example of a restaurant
  on one side, with the side across drawn from a subset (inbox #1185 in gentle-owl), is about the street, so the
  route's whole street is on the route, and the rules keep the route's own sidewalk open.
- **Route-adjacent**: the player said "the off route events need to be route adjacent. anything deep
  wouldn't be reachable at all" (gray-dolphin #1173). *Read as* (the orchestrator's, open to
  correction): off the routes, on a street touching one (gray-dolphin #1173), which is a street one
  of whose two junctions is on the corridor's list (`Corridor::route_junctions()`): a box a route crosses, a
  junction only a park cut crosses included, or the far end of a street a route runs along, which the
  route may leave short of.
- **Off the route** is the third view (inbox #1185 in gentle-owl).
- `Corridor::view_of()` is the one place the view of a street is decided, and each location is told
  its view once, at dawn (`DayLocations`).

**Placement is by construction, not by rules checked after placing.** Nothing tries an event in a
spot and then checks what kind it is (inbox #1185 in gentle-owl).
- **Each view has its own bag.** A unit of locations (a street, a junction box, an alley, a park
  or a square) draws from the bag of its view.
- **A view's bag holds every event possible in that view**, each as many times as its weight.
  Empty is one of them (inbox #1185 in gentle-owl).
- **The event drawn is the event that appears there**, with no rejection (inbox #1185 in gentle-owl).

**A marble is drawn before it has a place** (inbox #1466 in silky-lemur): "don't immediately tie a draw to a
position. like if you always draw the top left first there will be a bias for that position. what
you should do instead is do the draw and then depending on what it is place it in the street and
draw more".
- **Each marble takes a share of the street**: "if the draw takes up the whole street you're done.
  if it takes an entire segment you need to do at least two more draws and when everything is drawn
  you can place them in the street" (inbox #1466 in silky-lemur).
- **A small marble is followed by small ones**: "if you draw a marble that is smaller than a segment
  you need to draw another one (with a filter to only include also small marbles)" (inbox #1466 in silky-lemur).
- **A unit whose locations are in different views draws from the bag of the most permissive one**:
  "the more permissive (in terms of traversability) view gets priority", on the route before
  route-adjacent before off the route; or that view decides which marbles are valid, "whichever is
  easier to implement"; a capabilities approach is "overkill" (inbox #1466 in silky-lemur).
- *Read as* (the designer's, open to correction): the street's rows are a set, laid out again each
  time a marble is added, largest first, and the layout made when the last marble was drawn is
  what stands, so whether the street can hold a row beside what it has drawn is known as the row
  comes up. The share a row takes is read off its ground, two of the player's three sizes: a
  section where it stands on the carriageway (a roadblock); else one sidewalk location, however it
  travels along it. Nothing a street draws takes the whole street: the rows that would, the police
  patrol and the military convoy, the director sends ahead of her ("The dog walker, the patrol and
  the convoy are sent ahead of her"). The empty marble is the smallest. A mixed unit draws from the bag
  of its most permissive view, since a marble has no location to pick a bag by.

**A location is part of a street** (inbox #1185 in gentle-owl):
- A street is split along its length into **three sections**.
- An event that spans the street, such as a roadblock across its middle, takes a **whole section**.
- Otherwise a section holds **two locations, one per sidewalk**, so a street has up to **six
  locations**.

**A route stays open by construction.** Once one location's event is drawn, the other locations
of the same street draw from their bag with the events that drawn event makes invalid left out. The
bag itself is unchanged; the invalid events are only not considered in the draw. Which events make
which others invalid on the same street is what today's placement rules decide; they keep applying,
used when a street's other locations draw (inbox #1185 in gentle-owl). The player's example: across the street
from a drawn restaurant, the draw is most likely "empty", and could be a yeller with a low chance on
later days (inbox #1185 in gentle-owl).

**The roadblock phase at dawn** comes after the routes are established. It goes through the
route-adjacent locations and places roadblocks there, evenly spaced out: each roadblock placed is
biased toward the route-adjacent location farthest from the roadblocks already placed, a bias and
not a strict rule. Those locations are then assigned, so no draw happens for them during the walk
(inbox #1185 in gentle-owl).
- *Read as* (the orchestrator's, open to correction): the roadblock phase is day 13's. It stops once
  every route tile has a roadblock within 1,408px along her paths, the measure day 13's task searches
  with, or once no section still offered would bring one within 1,408px of a route tile that has
  none, or once 25 stand. Shown the count full coverage gave, 15 to 25, the player called it good
  and said only a playtest can tell (inbox #1185 in gentle-owl), so where full coverage cannot be reached the count
  stops rather than running on, and 25, the top of that count, is the cap. On days 7 to 12 a
  roadblock is an ordinary event of the route-adjacent bag.
- *Read as* (the orchestrator's, open to correction): the spacing between two of a row
  (`EVENT_SPACING_SAME`, 256px) is one of the rules that make events invalid ("what your current
  rules accomplish. the same applies still", inbox #1185 in gentle-owl). So once a roadblock is placed, no section
  whose roadblock would stand within 256px of it is offered one, and the bias ranks the rest.
- `RoadblockPhase` places them, in the sections of the day's locations (`DayLocations`). Every
  route-adjacent section whose roadblock today's rules leave valid
  (`RuledRoadblockGround`), and that no fixed part on its sidewalk has closed, is
  in each draw, weighted by the bias; the stop is asked
  before each draw and never narrows it, so a section close by nothing new is drawn like any other
  while another could still cover a route tile.

**The city's fixed parts have phases of their own**, at dawn or at the start of the run: the
region wall, its doors, the closures, the seals, the masts and the ambient rows (inbox #1185 in gentle-owl).
- A mast's location is known from the start of the run. On a day without masts, nothing has been
  chosen for it yet, so it draws from its view's bag like any other location; it does not take the
  "empty" event. On a day with one, the mast stands on the tiles inside its location where it fits.
- A wall makes its location unavailable throughout.
- Scars are cosmetic, not events. What the code calls a scar, the burnt shell a fire leaves, is a
  regular event under the design (inbox #1185 in gentle-owl).

**Then the pass for regular events** places the events that can be placed in route-adjacent
locations. It never overwrites a roadblock already placed (inbox #1185 in gentle-owl).

*Read as* (the orchestrator's, open to correction): the draws happen during the walk. The player
said the roadblocks' "locations are already assigned during gameplay so no drawing will happen for
them in the first place" (inbox #1185 in gentle-owl), and that the placeholders "get filled in with non-blocking
events from the bag" "when the player walks" (gray-dolphin #1173).

**Day 13's task** looks for a roadblock close by along her paths. Close by is 784px, then 1,232px,
then 1,408px of her paths from where she reads the chalk mark (inbox #1185 in gentle-owl).
- **Only if none is close by**, it swaps one off-screen route-adjacent event for a roadblock, in
  that event's place (gray-dolphin #1177, inbox #1185 in gentle-owl). The roadblock replaces the content of that
  event's whole section (inbox #1185 in gentle-owl).
- The event it takes is route-adjacent, since "anything deep wouldn't be reachable at all"
  (gray-dolphin #1173).
- It never takes the guard houses or the district barriers (gray-dolphin #1173).
- *Read as* (the orchestrator's, open to correction): the section it takes is the nearest along her
  paths, with no cap on how far, and a section whose locations are not yet drawn takes the
  roadblock like any other. `ResistanceDirector._section_to_swap()` chooses it from the day's
  locations (`DayLocations.nearest_section_in()`), and the guard houses and barriers stand on streets
  none of whose sections is open.
- *Read as* (the orchestrator's, open to correction): a section holding one of the city's fixed
  parts is not taken: the region wall, its doors, the seals (the soft ones included, which stand on
  streets no hold closes), the masts and the ambient rows, which the player gave phases of their own
  (inbox #1185 in gentle-owl; `EventPlan::is_a_fixed_part()`). The burnt shell is a regular event ("your scars are
  just regular events", inbox #1185 in gentle-owl), so its section may be taken.

**The order, as the player gave it** (inbox #1185 in gentle-owl):
1. The routes are established.
2. Roadblocks are placed first, in route-adjacent locations, spread out across the city.
3. The pass for regular events, which never overwrites a roadblock already placed.
4. During gameplay, day 13's task searches for a roadblock close by along her paths, and swaps only
   if it finds none.

The city's fixed parts have their own phases, above.

### The lessons on the tutorial route

**On a day whose spec walks a tutorial route (`DaySpec::walks_the_tutorial()`: day 1 and day 2), the
route's lessons are placed at dawn on the way to its park, and placement off the route is ordinary**
(gentle-owl #1253). `DawnTutorial` runs after the fixed parts and day 13's roadblocks and before
the scripted rows, handed the route in the dawn's context (`DawnContext.tutorial_route()`, from
`DayStreets.tutorial_route()`). The progression is the player's, numbered as the code numbers it: (1) get to the
park, (2) a truck across her whole sidewalk, so that it is plain at once that she has to cross (grassy-pelican #2812),
(3) a noise with little room, (4) crossing the road with cars, (6) timing the yeller, then the park (gentle-owl #1253;
minty-dolphin #834 puts the yeller last). Crossing with no cars about, which comes before crossing with cars, is (2)'s
too: the first van's crossing has none. **(5) is the build's own and no lesson of the player's**: the crossing at the
far end of (4)'s street, where no van says to. Day 2 adds its own (the last bullet). No lesson of day 1 is a noise that
stands still: what noise costs is taught by the dog walker and the yeller.

- **The line.** `TutorialRoute` lays the sidewalk she walks along each lesson street, and the day's
  tree grows the park's branch along it (`TutorialRoute::line_ground()`), so the sidewalk the tree
  walks, which no body may take (`RouteSidewalkRule`), is the line's, and the far one is where a
  lesson's row may stand. At lesson (4)'s junction the line changes side across that street; at
  lesson (5)'s, the far end of lesson (4)'s street, it crosses a carriageway again.
- **The streets are the layout's** (`tutorial_lessons::layout_for()`: data, one table per walk; the
  route answers a lesson's street only where its layout has it, so day 2's five streets never have
  day 1's lessons counted onto them). Day 1's layout, on its four streets: the moving van halfway along the first, the
  dog walker on the second, the delivery van's crossing at the start of the third and the yeller on the
  fourth. The route ends at the junction on the tutorial park's
  near corner; the street that goes on along the park is no part of it, and no field may reach calm
  ground she has not used (`UnusedCalmRule`), so it carries no lesson. **Each of the four stands on the sidewalk she comes
  onto its street by, and the line crosses the street there** (inbox #2578: the obstacle is on her side, so that she has
  to act; `tutorial_lessons::TAKES_THE_SIDEWALK_SHE_COMES_BY`): the moving van on her own front door's side, the dog walker
  on the side she turns onto, the delivery van on the side the dog walker sends her to, just past the box, and the yeller
  on the side that van sends her to, on the last street before the park. A player who keeps to one sidewalk meets
  the first van and the dog walker on it, and who never crosses for him may have the second van across the street. The
  dawn stands the layout's slots (`TutorialRoute::lesson_slots()`, `DawnTutorial`) and nothing of
  its own.
- **The rows.** (2) is the moving van with its ramp down, on the sidewalk she comes by: silent, solid from
  the houses to the curb, so the lesson is that a shut sidewalk is answered on the other one. Her thought there is
  "The sidewalk is blocked. I should cross the street." It is 220px long, and that thought waits until half of a body is
  in the picture, so it stands on the first street, which runs across the screen, and not on the third, which runs up or
  down: there she would stand at its ramp before the thought came. (4) is the delivery van, in any of its three
  vehicles, silent too, so the lesson is the crossing, and this one has cars ("cars only spawn on the second crossing tutorial or if she leaves the tutorial route", inbox #1253 in gentle-owl).
  On her way out none is about at the first van or while the dog walker is before her; who turns back from the second
  van's crosswalk once a car has been sent may see it drive on down the first van's street. **Before she is at the curb of
  the second van's street one has come toward that crosswalk in her picture**, one at a time for as long as she stands there
  and none once she has stepped off; if she turns back, another waits until she comes again (`CarFreeStart`; `docs/MECHANICS.md`, "The car-free start"), so she sees
  a car come before she has to cross. No other drives on that street until she is past it. (5) has nothing that sends her over, and the ordinary traffic comes in only as she reaches it, so on most days no car is in her
  picture there yet and it is one more crossing rather than a lesson of its own. (6) is the yeller, his beat on her sidewalk,
  for her to time her pass; whether timing it costs less than walking past untimed is not measured.
  His slot starts at the junction she comes onto his street at, lesson (5)'s crossing, so
  wherever he stands his beat reaches that crossing; kept off it, his beat leaves the sidewalk only at
  the far junction, where his field reaches the park she has not used, and he stands on almost no
  day. Which of the two to give up is the player's choice (the record grassy-beaver-golden-puffin
  counts each option measured). (3)'s dog walker is sent by the director (below). *Proposed, not
  asked for:* the rows and the streets (gentle-owl #1253, the orchestrator's sketch, which the
  player answered by lesson number).
- **Judged as every phase's rows are.** Each row is offered its slot tile by tile on its own ground
  for the day and asked of the day's rules; a slot no tile of which they allow stands nothing, and
  the run log says so. `tests/probes/grassy_beaver_lessons.gd` counts how often each lesson stands:
  the yeller is refused on some routes, by `UnusedCalmRule` (his field reaches a calm area she has
  not used from every tile of his slot) or `RouteLineRule`, so on those days day 1 teaches one lesson fewer; the two vans
  stand on every city it counts (the record sandy-walrus has the counts).
- **Nothing else on the route.** Every other location of the route's units past the first block,
  its lesson streets and their junction boxes, and of the streets the route leaves open and their far
  boxes (the street along its park, and on day 2 day 1's park street too), is drawn empty at dawn. *Proposed, not asked for:*
  the orchestrator's reading (gentle-owl #1253), open to the player's correction.
  **Once the lessons stand, no row drawn afterwards is loud on lesson (3)'s street or on the junction
  box at either end of it** (`TutorialRoute::quiet_ground()`, `QuietGroundRule`, told to the day's rules
  by the tutorial's phase, `StreetInvalidation.keep_quiet()`). Loud is over the walking decay at the
  top of the row's pulse (`EventDef::loud_within()`, 5.2 tiles for a leaf blower). A leaf blower drawn
  for a side street beside one of those boxes stands from the sixth tile of that street on or
  nowhere, so the player who answers the dog walker's thought by crossing is not met by a noise no
  thought named. The lessons stand first and may be loud there; the seals, the pigeons and what a
  phase before the tutorial stands are not judged. Day 2 has no lesson (3), so it is not changed.
  *Proposed, not asked for:* the ground is the narrowest that mends it, a reading of gentle-owl #1253
  (placement off the route happens normally), which it narrows, open to the player's overturn; whether
  the same ground covers the whole route past the first block is the player's question.
- **The director holds its bag on the route, and lesson (3)'s street sends the two dog walkers.**
  While she is on the route, or on ground that touches the tutorial park (the sidewalk along it, her
  last steps to the grass), and has not yet stood in the park, and on her walk home until
  the second dog walker has come, while she is on lesson (3)'s street or the route between it and
  the park, `EventDirector` hands out nothing but day one's two rigged dog walkers (PLAYTEST-05 6):
  the first toward her on lesson (3)'s street on her way out, the second on that street again on her
  walk home. **Going to the park he comes walking toward her down the street she has turned
  onto, on the sidewalk she took** (inbox #2662, inbox #2688 in azure-sparrow). He is sent once she has turned
  (`TutorialRoute::has_turned_onto_lesson()`: she is on the street, or walks down it from the junction's box), from the far end of
  the sidewalk nearer her, which is out of the picture she has there, and he walks from the tick he is there. If she changes sides
  after that he stays on his. He never stops. The start's 64px from a placed plan is not asked of him
  (`EventDirector.clear_to_go_on()`), since he has one place; walking home the send keeps `clear_to_send()`.
  **His dog is quiet at first** (inbox #2693 in azure-sparrow; `EventDef::as_coming_quietly()`, `EventSeenWarning`): it barks 2.5 s
  after she sees the whole of him, or once she is within 32 px, whichever comes first, and its first bark is at its loudest. Quiet, it makes no
  noise at all, so no rim stands round him. **It is never loud at whoever gets out of its way**: while she walks across his line
  within its noise it is as quiet as before, so crossing always costs less than walking on. The thought about him, "That dog is about to bark. I'll cross the street.", comes on the
  tick the whole of him is in the picture, and the crosswalk's thought does not follow it while she crosses as it says
  (`SeenThingWatcher.sent_her_across()`, on every day and for every thing to cross for). That leave is for one crossing:
  it ends once she is past him, has crossed once or is more than ten tiles (a crosswalk's reach) from where the thought went
  up. The catalogue's row has no such quiet, so the dog walker of the walk home
  and every dog walker of days 2 to 14 bark as before. *Proposed, not asked for,* open to the player's overturn: the two figures,
  that the first bark is at its loudest, that it is quiet again for whoever crosses late, and that the crosswalk's thought
  stays down on a crossing a thought sent her on, on every day. `tests/test_tutorial_dog_walkers.gd`
  walks the city suites' seeds and holds both met close enough to pass before her door. Off the
  route, and homeward of lesson (3)'s street, the bag runs at its ordinary pace. *Proposed, not
  asked for:* the hold and the second dog walker's street; the player's words name dawn placement
  only.
- **Day 2's lessons** are on the four remembered streets, laid as data beside day 1's, and teach more
  *(minty-dolphin #834, the player: "we can teach multiple things in a day if we make things
  progressively harder")*. On the street after the bend, the line's sidewalk, from its middle, stands
  `food_cart` (7): a pinch at the curb, not a wall, for her to squeeze past on the building side. On
  the street after it, the far sidewalk from the box she arrives by, stands `repair_van` (8): the
  crew's van and coned manhole shut the sidewalk she arrives toward, so she crosses with the cars
  driving, as (4) has her cross with none. The line changes side across that street at its start
  (`TutorialLessons.Lesson.CROSSING_IN_TRAFFIC`, which `TutorialRoute` reads as it reads (4)'s). The
  street at the park junction and the leg carry no row: the first is where the route's park is
  spoiled and in sight, the leg ends at the second park's corner, whose calm ground no field may
  reach. **The loud car accident** (the player moved it to day 2, minty-dolphin #834) is a seal, not a
  row of the table: the route names the mouth of the street straight on at the bend
  (`TutorialRoute::named_mouths()`) and `SealPlanner` stands `car_accident_seal` there where the
  other mouths take a rolled soft pair. It stands on the first tile in from the junction box whose
  centre is past the crash's field along the street (the fifth, 144px in, on a street running across), so the field reaches no
  tile of the box and she is charged only if she walks into the mouth toward it, no body covers a cell
  the walk carries, and the tile is the mouth half's last, which is the route's kept ground. A street
  tree across that tile, or any rule it asks, leaves the mouth a rolled soft pair and the run log says
  so; the picture is never swapped for a narrower one and never stepped past the tree. Its field
  closes the mouth, not bodies on both sidewalks: its pavements are gaps she can push through at the
  crash's price, as on any street it seals. *Proposed, not asked for:* the two rows, their streets, the
  bend and the crash's tile are the design's picks (design section 7; the record merry-lark-mossy-plover); the player's
  words name the car accident and "more lessons to place". `tests/probes/grassy_beaver_day_two.gd`
  counts how often each row and the crash stand.
- **Outside the bags, one day of fourteen**, the exception `DawnLesson` makes for the run lesson,
  made honestly: a lesson that comes only when the draw agrees is not a lesson. Nothing is drawn on
  a stream, so a retried day replays the same lessons.

### Where the code differs from the design

Each item quotes the code on this branch.

1. **Whether a row is valid at a location is asked of the dawn's plans, the location's own unit
   and the units touching it, not of the street's own draws alone.** Every day lays its locations
   out and groups them into units (`DayUnits`: a street, a junction box, an alley, a park or a
   square); two units touch when they share a junction box or border the same alley, park or
   square. Each unit draws all its locations in one go, on its own stream, from one fresh bag, of
   its most permissive view (`UnitDraw`, `MarbleDraw`, `DawnDraw`; a draw may be worked out ahead of its turn in
   steps and is used at its turn only where the unit reads what the draw read), as she comes near it
   (`EventsAhead`; the units round where she is put down, out to `EventsAhead._start_draw_ahead()` beyond
   the stream radius, draw as the day starts, before its clock runs), and before a unit
   draws, every undrawn touching unit of lower rank (a fixed rank, from the day's seed and the unit)
   draws first, so a unit's draw is the same whatever order the units are drawn in. **A beat her
   walk lays on her branch takes a location in the nearest unit on her way that has not drawn**
   (`WalkSiting`): that unit draws round it, its room starting without the location, and it and the
   units touching it are judged among the beat (`UnitDraw`, `PlacementUnit.beats()`, which its locations answer: the location says the beat stands on it); a row a mark
   rigs (day 6's man shouting, day 7's van) is laid, when its marble is handed out, the same way just
   ahead of her, on a location a drawn unit left empty (`WalkSiting.lay_just_ahead()`). So a unit a beat stands in or beside draws
   by her path, on purpose, as can a unit touching one whose draw that changed (a unit is judged among
   the draws of the touching units drawn before it), and every other unit draws the same whatever
   her path (inbox #1521 in [breezy-magpie](playtests/2026-11-17-breezy-magpie.md): "beats are marbles, yes"). A place the resistance sends her to lies inside the ground
   already drawn round her or has the units along a way from home and round it drawn first
   (`WayConfirmation`), so each is judged against what stands there and nothing a unit draws
   later stands inside it. The one place the resistance sends her to that is neither is day 8's burnt building on
   a day none of the sidewalk below its door can be reached: it stands where the run's fire
   burned, which passes unasked. The other siting that draws nothing is the fire lit at dusk on a
   won day, after which nothing draws. Today's placement rules are the invalidation,
   one class each (`StreetRule`: the calm she has not used, a door's clear ground, the ground a seal or
   the region wall's bodies take (`SharedGroundRule`), nobody standing where a parked vehicle is drawn over
   him (`InViewRule`, "Nobody stands where a parked vehicle covers them" below), the ground a tutorial
   route keeps quiet once its lessons stand (`QuietGroundRule`), the foot of a crossing's lamp kept clear of
   every standing body but a crowd in ranks, and a tree's pit of a roadblock's row (`FixtureGroundRule`, which the
   resistance's director asks too of the van it stands for day 7's task, with no plan to judge), her line from a
   route's junction box onto the sidewalks she walks, her walked sidewalk, a pacing beat's opening
   and a route's ground off the streets, and on a day's walk one sidewalk of every street of her
   routes kept open past the bodies drawn on it, on a day's walk the main road's carriageway kept
   free of every body that closes ground (`MainRoadOpenRule`: its cars run from the tunnel to the
   bridge unhindered, inbox #1186 in gentle-owl), as the road of a street kept open for the fire's
   engine is (`KeptRoadRule`), with the escape's one notice at a time and its
   walk kept open in place of that), composed per walk (`StreetInvalidation`)
   with a location's own ground (`LocationFit`), each asked against the dawn's plans and the draws
   of the unit and the units touching it; a row drawn takes the location of its unit that weighs
   it most and offers it, and a location the first tile no rule refuses
   (`RuledLocationGround.offer()`). Two things make that scope enough. A lethal row a unit draws
   is a wall or a pursuer, and neither keeps a field clear (`EventPlan::keeps_its_field_clear()`),
   so no drawn row has a field to reach ground the draw cannot see; a row that does keep one is
   never a unit's, it is the dawn's (which every unit's draw is judged among) or sited from her
   walk. And a drawn row's route stops at the far edge of the junction boxes at its own street's
   ends (`Location::run()`), so a pacing beat stays inside a street and its two boxes; the long
   routes, the dog walker's, the police patrol's and the military convoy's, are no unit's, since
   the director sends those rows ahead of her (inbox #1460 in silky-lemur). One case is left open and measured
   (`tests/probes/m129_zero_cost_line.gd`), the player's condition on it (inbox #1461 in silky-lemur): two rows
   in units at the two ends of one walked sidewalk, neither standing on that street, each reaching
   far into it from opposite sides, are not asked together whether it keeps a free line.
   - A row comes up and is refused before the next is drawn: `ViewBag.draw()` asks a marble's row
     only once it comes up. It draws exactly as weighing only the valid rows from the start would.
2. **Not every row is placed by a unit's draw.** A beat her walk lays is offered the free
   locations on her way and stands on the first tile of the first that the day's rules
   (`StreetInvalidation`) leave valid (`WalkSiting`, `LocationGround.offer_on()`). The scripted rows
   each draw one location at dawn, weighted
   by role, and are assigned it (`ScriptedPhase`); a one-shot is owed to her walk and sited on her
   way, never placed at dawn (`EventDef::validate()` refuses one that is not); an authored scene's row stands
   in the location its tile names, asked once (`EventScheduler.recipe_placement()`, on the one ground
   the scene makes for every row it places, `SceneRecipeRuntime`); the masts stand
   at the run's sites (`EventWorld.mast_sites()`, worked out once when the run's city is handed
   over) and each holds the location under it, so no draw happens there, and closes that sidewalk's
   section, so nothing that spans the street is drawn or stood over it
   (`StreetLocations.close_the_section_of()`), as any event a dawn phase puts on a sidewalk does.
   The ambient rows stand where their planners put them; a playground's ground is in no location,
   so it holds none, and a row that takes no ground (`EventDef::takes_its_ground()`: no body that
   closes ground and nothing charged, the squirrels) holds none wherever it stands. The spoilers
   in a park she used go through their own grid, a spoiler whose body would cover a tile a route
   runs along standing on the nearest tile of its cell that covers none, and the run's scars stand
   where they happened, each left out where a body of it would cover a route tile or the street she
   starts on (`RouteGroundRule`, the streets counted).
3. **Not every bag is a view's.**
   - **The walk's route bag** (`EventDirector._route`, a `MarbleBag`) hands out the places the day
     owes her walk, each laid ahead of her (`WalkSiting.lay_ahead()`).
   - **The escape's bag** is one bag for the whole walk (`WholeWalkBag`), not a view's: every
     street of the walk draws one marble from it, empty marbles among them, by the same unit draw
     as a day's, and a marble a street refuses stays in it.
4. **The roadblock phase judges a section's roadblock with today's placement rules**
   (`RuledRoadblockGround.offer()` asks `StreetInvalidation`, and takes only a tile with room all
   round), asked of the whole day rather than of a street's other draws. It passes over a section
   a sidewalk's event has closed (`RoadblockPhase`). Day 13's task roadblock, swapped into a section
   during the walk when none is close by, passes over a section holding a fixed part by its own
   check (`ResistanceDirector._section_to_swap()`) and replaces any other event the section holds,
   on its sidewalks too, as the swap is meant to.
5. **A unit's later draws are narrowed by its earlier ones and by the touching units' draws**
   (item 1): a row is left out of the draw where what it takes of the street does not fit the room
   left (`UnitRoom`) or where the unit's rows cannot be laid out with it (`MarbleDraw`). And by one
   rule the design does not name: **at most one of a row in a unit**, in place of daily caps, since
   a cap binds whoever draws last (`MarbleDraw.draw()`). *Proposed, not asked for: the player never
   set it.* *Read as* (the
   step's designer's, open to overturn): one per junction box, alley, park or square as well as one
   per street, so a square holds one street musician. Nothing asks the spacing between two of a row
   (`EVENT_SPACING_SAME`) of a drawn row; two of a row may stand in two touching units as near as
   the 64px between any two events allows.
6. **A row's own ground is still asked tile by tile inside the view.** A wall's own ground refuses
   only the cells a route runs along (`Corridor::carries_a_route()`, in `RowGround::offers_for_role()`), so on a
   route street a wall stands only on the sidewalk across from the route, and the ground beyond the
   streets is told its view by the grid's own depth (`Corridor::view_of_ground()`).

## Scheduling

```
EventScheduler.build_day(context):
    the context (DawnContext) holds the day's inputs and gives each phase its own stream off the
    day's seed
    the dawn's phases are the thirteen phase classes under src/events/model/dawn_phases/ (beside their
    base, DawnPhase, and RuledRoadblockGround), run in the order of EventScheduler._phases(); steps 2 to 9 below are the phases, step 2 being four of them, with
    DawnCalmKeptClean (which calm area the spoilers leave alone) between steps 2 and 3 and
    DawnRoadblockCount (the run-log count of route tiles day 13's roadblocks leave uncovered) after 9
    1. the day's locations (DayLocations, laid out by the context the first time a phase asks), each
       told its view; no phase does it
    2. add all AMBIENT events for the current act, the scars, the masts at the run's sites;
       the region wall's bodies (standing), the masts and the ambient rows that take their
       ground each hold the location under it; the seals stand, and hold none
       (DawnAmbient, DawnScars, DawnMasts, DawnWallBodies)
    3. day 13: the roadblock phase (DawnRoadblocks, which runs RoadblockPhase)
    4. the SCRIPTED events whose day == day_index, each drawing a location
       (DawnScripted, which runs ScriptedPhase)
    5. owe her walk the ONE_SHOT events not yet consumed this run, gated by
       first_day/last_day, each sited later on her way (DawnOneShots)
    6. spoil the parks she used  (docs/CITY.md) (DawnSpoilers)
    7. owe her the day's moments (the rows the director sites in front of her) (DawnMoments)
    8. prepare the draw of every open location, a unit at a time, and draw none: each street,
       junction box, alley, park or square draws as she comes near it (EventsAhead), on its own
       stream, from one fresh bag of its most permissive view, a marble drawn before it is placed
       and the unit's rows laid out together, at most one of a row in it (the designer's proposal, not
       asked for), after every touching
       unit of lower rank, so the day is what drawing every unit in rank order gives whatever her
       path (DawnDraw, which holds the day's UnitDraw in the context; the walk carries it, and it
       runs MarbleDraw)
    9. on the day the run is taught, a pursuit added where the day owes none (DawnLesson)
   The roadblock phase, the scripted rows and the draw are asked all the day's rules
   (StreetInvalidation), the route rules and the ground the seals and the wall's bodies take
   (SharedGroundRule) among them; the scars and the spoilers are asked,
   as each body is placed, whether it covers a tile a route runs along (RouteGroundRule,
   the streets counted) and whether her line and a way across the street survive it among
   what stands (RouteLineRule, WayAcrossRule); the region wall, the seals, the masts and the ambient rows stand by
   their own planners' guarantees. Nothing is checked or repaired after.
```

**Nobody stands where a parked vehicle covers them** (`InViewRule`). The camera looks down and up the
screen, so a vehicle standing further down the screen than somebody is drawn over him, the more so on a
street running up, where its picture reaches a long way. A place is refused where the vehicle's picture
would cover somebody who stands or sits there, and a vehicle's place is refused where it would cover
somebody already standing: the candidate gives way, never what stands, so a person looks past a seal's
vans and a row's vehicle looks past a person. **Whoever costs or warns may not be covered at all**: the
street musician, the man with the leaf blower, a poster crew, the food cart and its vendor, the guards of a
roadblock the day or the escape draws, a robber or a dog waiting, a protest, a firefight. The vehicles are
every parked van and truck, a burnt-out car and a crashed pair of cars. **Somebody who is only part of a
place may be covered up to half** (a stall's seller, a restaurant's guests and waiter, the workers at a
dig), since the place is what costs or warns and is judged by its own ground. Whoever walks is not judged.
The boxes are the pictures' own sizes (`PlacementPictures`, handed to the model as `DrawnBoxes`): a
vehicle's by what its picture holds where it stands, a person's by the size he is taken to be, a filled
sidewalk's people by what their pictures show, so where a picture reaches past the size somebody is taken
to be, up to a tenth of him can still be covered. **Not judged, and so what can be covered**: the guards of
the region wall's roadblocks, whom a seal's vehicle can cover wholly (the wall and the seals are each
placed by a planner of their own, and these guards are cold: they never notice her, catch her or cost her
anything); the guard at a checkpoint's hut; the region wall's doors; the crash's two drivers and two onlookers,
whom nothing covers since the street a crash shuts has no other event in it; and what is put down while she
walks by the resistance or a fire's engine. The truck crane of a shut street is not asked about as a vehicle
that could cover somebody: it is the closure's and no plan, and stands on closed ground where nobody is put.

**The day's density is the declared table** (`PlacementDensity`; "The density, and why it is a
declared table", below): for each view, kind of ground and act, how many events a unit's bag holds
for every hundred draw locations (a street's sidewalk locations, a junction box, a third of an
alley, a cell of a park or a square). A unit draws from one fresh bag of the fill of its view and
its kind of ground (`UnitFills.of()`): the cell's events in a hundred as row marbles and empty
marbles for the rest, so a day's count varies more from seed to seed than one bag for the whole
city would make it, and the empty marble takes one location of the unit's room. **No cell's last act
is under its first, but the cells do not climb act by act, and neither do the days**: five cells
are lower than the act before them (a junction box on her route from act II to III, and an alley
route-adjacent and an alley off the route each from act I to II and from act III to IV), a
route-adjacent junction box is the same in every act, and from day 9, the first day the region
wall stands, a unit draws about half its walls (`DaySpec::wall_row_share`). So late days are nastier
more than they are denser: on the table's acceptance run days 9 to 11 placed fewer events than
day 1, and day 14 placed only a little more than day 1, where the tree the cells were seeded from (main as it
stood on 2026-11-09) ramped more steeply (the ratios are in the record
`docs/decisions/2026-11-11-polite-tapir-coral-owl.md`). **The rows share a cell's events by
weight**: a row's own `weight`, times its weight on the unit's kind of ground (`EventDef::weight_on()`),
times what the view is to its role on the day (the role-by-view weights `EVENT_CORRIDOR_WEIGHT`,
`EVENT_WALL_RIM_WEIGHT` and `WALL_DEEP_WEIGHT`, which the day's ground hands the fill,
`RowGround.Weights`), times the draw locations its marble speaks for (two for a row that takes a
section, since a section is its two sidewalk locations; one for every other). Inside a unit a
row's share is scaled again by the largest weight among the locations it may stand on
(`RuledLocationGround.scale()`, `MarbleDraw`): a precinct's four times over, the street between two
strands of the routes six times over for a costly wall, an alley beside a sack pile five times over
for the mouse, which stands on the alley's tiles beside the pile where it can. *(The player: "yes"
to a weight per location that scales its view bag's weights, inbox #1185 in gentle-owl.)*

**And a row may be weighed on a kind of ground** (`EventDraft::weighed_on()`, written on the catalogue row
beside its `weight`): a row stands on a ground whose tiles its `placement` lists, at its own weight,
unless the catalogue sets it lower there. It does so where the row never stands though its tiles
lie there (a cafe, a market stall, a delivery van in a junction box, which the box's ground never
takes), where it is rare (a row beside the street musician on a square, who is most of what stands
on open ground), and where the one scaling pass found its share of a ground's events off by more
than a factor of two. `EventDef::validate()` refuses a weight on ground the row cannot stand on. *(The player:
"yes" to a group of locations per kind of ground, and to a weight per location scaling its view's
bag; inbox #1185 in gentle-owl.)*

A cell is **what the bag holds, not what the day places**: the day's rules leave out whatever
would close a route or reach calm ground nothing may reach (`StreetInvalidation`), and a row left
out of a draw makes empty likelier there, so the day places fewer events than its cells hold, and
fewest on her route, whose rules refuse the most. That gap is the player's own design, a refused
row out of the draw and the bag unchanged (inbox #1185 in gentle-owl), not a factor to correct.
Measure what a day *places*, over several seeds (`tests/probes/placement_cells.gd`, by cell). The
moments she is owed take no location: the day owes her `placement_density::moments_on()` of them, a
number an act, so a day's `plan` line reads as *n sited, m ahead*.

### Where in the city, and why

**The pool is narrower than "every tile of the right type" before a single weight is applied.**
Which tiles a row may stand on is the day's ground's answer (`RowGround`, `src/events/model/row_ground.gd`):
one object a walk, made at dawn by the dawn's context (`DawnContext.ground()`, with
`EventScheduler.row_ground()`), which scans the map once for each
question a row asks and keeps the answer, and is handed to every placement that asks: the dawn's
phases, and, with the walk (`WalkEvents.ground()`), whatever is sited while she walks, so nothing
scans the city for it again and both stand their rows on the same ground. A scene recipe makes the
same one object for its scene (`SceneRecipeRuntime`), hands it to each authored row's placement and
to its walk (`EventManager.start_recipe()`), and makes it where the install judges the map, so a
bounded scene's or a stretch's walk keeps the answers the install asked.
`RowGround.tiles_for()` refuses five kinds of ground outright, by construction rather than
as a check on what a roll came back with:

- a tile closed today (`CityMap.is_closed`);
- **a tile a standing street tree occupies or reaches over, or a crossing's lamp stands on** (`CityFixtures::refused_tiles()`, for a
  tree its own ground shape — the one the shadow is drawn from). *(2026-09-12, the player: "events
  can only be placed where no trees are (except for the fallen tree which must empty out one tree
  lot)".)* The trees are the city's and fixed for the run while the events are the day's, so the
  day is what yields, and a van, a café, a market stall, a yeller or a dog walker is never in or
  behind one. `docs/CITY.md`, "Street trees", is why they are rare enough for this to cost the day
  almost nothing;
- the street the front door opens onto (`ClosurePlanner.home_street()` — a notch with one exit is not
  a route decision, it is a tax);
- a tile whose street segment is **held** today (`CityMap.is_held_at`) — a hard seal's own segment,
  a region wall or door, or a segment bordering the home block, all in `CityMap.held_streets()`; a
  soft seal is not held, since its carriageway is still walkable and a café standing on it is the
  price of that route, standing two tiles or more from the seal's own two bodies ("Separation", below);
- a tile inside the home block's own lot (`CityMap::is_on_home_block`), the same exemption stated
  the other way round.

None of this is a weight: a closed or held street is not somewhere anyone can get to, or is already
standing for something else, or is a tree, so nothing about the role table below ever sees it.

**And one refusal is about what a candidate would *do* rather than about the ground it stands on**,
so it is asked of the placement instead of the pool: a row may not cut her line through a crossing
the day's routes depend on. `RouteLineRule` asks, before the row is accepted, whether the junction
box and the sidewalks she walks to it and from it still carry one free walk joining the far ends of
the route streets that meet there, the home street counting as one — with this row standing and everything already down standing
too — and re-rolls where it does not. `WayAcrossRule` asks beside it whether every sidewalk of those streets
still has a place against the buildings across the street, free and joined to that walk, that the row does not
take the last of (`docs/CITY.md`, "A way across the street stays at every junction her routes cross"). A junction is the only place a line may change pavement, so
this is the one refusal a street's far side cannot answer; see `docs/CITY.md`, "Her line is
followed through a route's junctions", for the rule and for the kinds of row that are outside it.

**The stretch between two junctions is asked the same way, of the sidewalk the route is walked
along.** `RouteSidewalkRule._leaves_the_routes_sidewalk_open` refuses a counted **standing** row whose
reach, together with everything already down, would leave no walk from one of that street's
junctions to the other along that band. The far side of a street is the answer to a van; nothing
answers a van on the side the route is drawn down. See `docs/CITY.md`, "Nothing takes the sidewalk a
route is walked along".

**A pacing row is answered in time rather than in width, and twice.** It is out of the rule above —
a beat takes its ground for part of a loop, so what a walk past one needs is a phase rather than a
lane. What it is asked instead is whether its beat passes a **way out**, of which there are two
kinds: a **junction box**, the ground every crosswalk in the city is painted on, which she leaves by
the zebra while he is at the far end of his loop; or a **side route** — ground off the street
opening off the sidewalk's own side, an alley mouth, a park or square edge, a courtyard — which she
leaves by without crossing anything. A beat with neither leaves her nothing but walking through him.
`StreetInvalidation._a_pacing_beat_walls_a_sidewalk` is that question, asked of the candidate in the
placement loop, and a beat that fails it is a wall and may not stand on the sidewalk a route walks.

**And a pacing row's opening is ground.** A pacing route (`RouteSpec::pacing()`) is a beat rather than a journey, so
what it denies is the ground the loop never leaves free and the rest is passed by waiting — which
makes the one end it is away from worth protecting. `PacingOpeningRule._leaves_a_pacing_beats_opening`
asks the rows reaching a route street that carries a pacing row whether a walk along that street
survives all of them together, and refuses the placement that would close it, in both directions:
the pacing row that would land in a closed street and the standing row that would close an opening.
**A body is counted as she meets it**, where it stands and with her own 14px beside it, as her walked sidewalk's
rule counts it (`RouteSidewalkRule.bodies_of()`): a delivery van across one sidewalk shuts that sidewalk, and with
the beat over the other one she has no way along the street, so the van is refused there.
See `docs/CITY.md`, "A pacing row is passed by waiting, or left at a crossing".

**A seal is checked the same way in a different place.** `SealPlanner` puts a body on the
off-tree streets it seals whether or not the scheduler would have offered that tile, so it never asks
`RowGround.tiles_for()` at all; `SealPlanner._seal_along_tile` applies the tree refusal at the one place
a seal's site is chosen, stepping along the street from its midpoint to the nearest cross-section
with no pit in it. The single exception in the whole game is `fallen_tree_seal`, which stands *on*
a pit and empties it — see `docs/CITY.md`, "What closes a street". See `docs/CITY.md`,
"Carve alleys" and "Place home", for why the home block's own ground never has an alley to be a
candidate in the first place.

A placement is a roll over every tile of the right type that survives the exclusions above, weighted
by whether the tile is in a precinct and by what the day is placing the thing **for** — its
**role**, in the vocabulary `docs/CITY.md` fixes — against the day's **corridor**, which is the ways
from the doorstep to the calm areas still worth reaching.

`EventScheduler.role_for` answers it off the def and nothing else has to be written per row:

| kind of row | role | where it may go |
| --- | --- | --- |
| a row that ends the day (`ends_the_day()`), or a walk-through cost of `WALL_WORTH_OF_COST` or more | **wall by cost** | never on ground a route runs along; `EVENT_WALL_RIM_WEIGHT` toward a turning off the corridor |
| a standing row that leaves no line past it along a sidewalk it may stand on, by cost (`cafe_tables`, `construction`, `market_stall`, `ice_cream_van`) | **wall by cost** | the same, which includes the far sidewalk of a route's own street |
| a standing row that leaves no line past it along a sidewalk it may stand on, by physical fit alone (`delivery_van` and `repair_van`) | **wall by fit** | never on ground a route runs along; otherwise weighted like friction — no pull toward a rim, since nothing about it is the noisy, seen-from-a-distance thing the rim exists for |
| a **pacing** row that leaves no line past it and whose beat passes no way off its sidewalk (`homeless_yeller`, where its beat is truncated short of one) | **wall** | the same, decided per placement rather than per row |
| a **pacing** row whose beat passes a junction's crosswalk or a side route (`homeless_yeller`, almost everywhere) | **friction** | `EVENT_CORRIDOR_WEIGHT` toward the corridor, the route's own sidewalk included |
| everything else placed on a tile, `food_cart` among them (a standing row at the kerb that leaves her the frontage lane) | **friction** | `EVENT_CORRIDOR_WEIGHT` toward the corridor |
| a `EventKind::OneShot` | **set piece** | one placement with no position (`OnHerWay`, which `EventDef::validate()` requires of a one-shot), put on a tile of its own ground ahead of her (a building face for day 3's fire) once her heading for the day is clear |
| `EventKind::Ambient`, `SpawnMode::AheadOfPlayer`, a scar, a park spoiler, `Role::Scenery` (`pigeon_flock`) | **none** | wherever its own rule says |

**The second row is a question about the ground, not about the price, and it is asked two ways.**
*(PLAYTEST-77: "how is market stall a friction? you can't walk through it"; "a wall is also when you
physically cannot walk through".)* A sidewalk is `StreetLattice::sidewalk()` tiles — two lanes, 72px across a street running across and
80px on one running up —
so the only line past a row standing in one of them is the other lane, a tile away; a row whose body
and charging disc (`EventDef::line_reach()`, "What a row denies is what it charges for" in
`docs/CITY.md`) reach that far leaves no line at all. A market stall costs 8.5 points to walk
through, well under `WALL_WORTH_OF_COST`, and denies 58px of the 64: cheap and impassable are not the
same question, and friction is the role aimed *at* the route, so a row aimed there has to be one she
can get past there.

**A silent, narrow body can still close a lane no cost ever priced.** *(PLAYTEST-94: "I still get
hard walls on the side of the sidewalk that is on the path -- how can this be so hard to do
correctly?")* `delivery_van` bills nothing (peak 0), so the cost clause reads nothing of it, but parked on its
sidewalk it leaves about 13px on each side on a street running up and 12.5px at most on one running across, narrower
than the 28px she needs. So
`EventDef::shuts_its_sidewalk()` reads the strips the row's own stance leaves ("Where a body stands across its
sidewalk") rather than a fixed threshold, and a row narrow enough to slip under the cost clause is still a wall
where its body alone leaves no strip that wide. The same reading is also why `poster_crew` stands
`Pavement::AgainstTheBuilding` rather than `Pavement::Any`: centered, an 11px body would leave `40 - 11 = 29px` on each side of
the 80px band of a street running up, the only kind it stands on, one more than the 28px she needs; on the middle of
the frontage lane's tile it spans 9-31px of the band from that edge and leaves 49px to the kerb, which the row says it
does (`leaves_a_lane()`).

**A pinned row is a sidewalk row, because a square has no sides.** `CityMap.pavement_inward`
answers nothing on a square, so `RowGround._wants_this_side()` refuses every square tile to a
row carrying `Pavement::Parked`, `Pavement::AtTheKerb` or `Pavement::AgainstTheBuilding` — which means a `placement` listing that
ground is listing ground the row can never be offered. `poster_crew_square` is the poster crew's
answer to it: the same event on the ground the pinned row cannot take, standing at the free-standing
advertising column a square has instead of a wall. *(2026-09-19: "we need a separate square poster
crew entity for this".)* `tests/test_events_placement.gd` holds the whole catalogue to it, so
the next row given a pavement side cannot quietly lose a kind of ground the same way.

Both readings are read off the row's own numbers rather than a list of ids, and asked of *a*
sidewalk rather than of the tile — the role is decided before a tile is chosen, so a row that may
stand on a sidewalk is judged on the narrowest ground it may be rolled onto.

**A pacing row is the one whose role is a fact about its placement.** *(PLAYTEST-77, 2026-09-19:
"yeller is something you can time. it stays on the route"; "if the yeller paces across a crosswalk
then there is a way to avoid them. if they stay on the segment for the whole time with no side
route then there is no way to avoid them. distinguish those cases when deciding whether the yeller
is a wall".)* A beat runs *along* a sidewalk and moves the row nowhere across it, so the width of
the line past a man walking one is the same at every phase of his loop — but the way past him was
never a wider sidewalk. It is somewhere his beat passes that she can **leave** by: a junction box,
where she takes the zebra while he is at the far end of his loop, or a side route off the sidewalk's
own side. So the same numbers are friction where the beat passes one and a wall where it passes
neither, and `StreetInvalidation._a_pacing_beat_walls_a_sidewalk` asks it of the candidate inside the
placement loop, where the beat exists. A junction box is where every crosswalk in the city is
painted, so *crosses a crosswalk* and *reaches a junction* are one question — and it is the crossing
this whole design counts on, since a mid-block crossing exists in play and is never planned around.
`homeless_yeller` drawn on a street paces as many tiles as the side of the block he walks along (ten on
a street running across, twelve on one running up), so its beat runs into
a junction unless a closure, a calm zone's absorbed corridor or the map's own margin cuts it short:
friction almost everywhere, a wall where the street gave it no way out. Drawn in a junction box, his
beat is the box itself, where the crosswalks are.

**A pacing wall is offered its ground at friction's weights and takes only the wall's refusal**, and
that is the one place the two halves of a role come apart: `RowGround::offers_for_role()` builds a pool per role
before any tile is rolled, and a beat does not exist until one is — so the tile it lands on was
offered as friction's and the corridor's own sidewalk is then refused it. What it lands on in
practice is the far side of a route street, which is where the rim weight would have sent it
anyway.

Two things about the mechanism rather than the table. It is **the same weighting the precinct
uses** — a tile is offered to the roll several times over — so every spacing rule downstream keeps
working unchanged and nothing can refuse a placement. And **exactly one of these is a rule rather
than a weight**: a wall never stands on ground a route runs along. That one can be absolute because
the rest of the city stays available to it, so it cannot starve a row of ground; everything else is
a weight for exactly the reason it could.

**And that rule is asked per sidewalk while the weights are asked per street**, which is the one
place the corridor's two grains differ on purpose. A price is stated over a street because a player
may be anywhere across it; where a thing may *stand* is narrower, and a branch runs along one
sidewalk of a street rather than down the middle of it — so the far side of a route's own street is
ground no route walks, and a wall may stand there. *(PLAYTEST-77: "the market stall should appear on
the other side of the street where for some reason no event was chosen".)*
`Corridor::carries_a_route` is the question — the kerb tint asks the wider, street-grained one
(`Corridor::depth() == 0`) instead, since the mark says *this street*, not *this sidewalk*.

**It is also where a very costly wall wants to be — a wall by cost, not a wall by fit.** The
**rim** — the ground `EVENT_WALL_RIM_WEIGHT` pulls a costly wall toward — has two members: a
turning off the corridor, one street out, and the far side of the street the route is already on.
The second is the nearer of the two and the one she can read without leaving her own line, so a
street with a route down one side of it is a street with the day's cafés and stalls down the
other. The **lethal** half of the band keeps its own gradient and is pulled past the rim by
`WALL_DEEP_WEIGHT`, so nothing that ends the day is drawn to the other side of her street in
particular.

**A wall by fit alone gets none of that pull.** *(2026-09-19, the player, asked whether
`delivery_van` should also be weighted toward junctions once it became a wall: "A. No (my
recommendation). -- do that")* The rim is for the big, noisy things meant to be seen from a
distance before she commits to a street; `delivery_van` is silent and a wall only because its own
body leaves no lane, which the
cost clause never sees (`EventScheduler._is_a_wall_by_cost` is the question the day's ground is
handed, and `RowGround._times_for_role()` asks it before choosing a `BlockerRole::Wall`'s weight). So a wall by fit keeps only the one consequence every wall
gets — zero copies of a route-carrying cell — and is weighted everywhere else exactly as friction
is, landing on the far side of a route street through `EVENT_CORRIDOR_WEIGHT` rather than through
the rim. A pacing wall's own reach is wide enough that it answers the cost question too, so its own
landing on the far side (above) is unchanged.

The role weighting moves *where* the events stand and never how many there are, since how many
events a bag holds is the declared table's to set (`PlacementDensity`): the count of lethal rows is
unaffected too —
the one the rule could have broken, since a lethal event must clear its whole outer radius of
everything else with no fallback, and refusing it a quarter of the city could have quietly stopped
placing it. What the weight does move is the split: costly rows land on the corridor far more often
than off it, and lethal rows land on the rim far more often than elsewhere, with the corridor's
share drifting down over the run as it fills up and the day's rules push the overflow outward. The measurement that established this is in `docs/DECISIONS.md` under M50.

**From the gatehouse day on, the bags hold only a share of their walls.** *(azure-puffin, point 4:
"when the guard houses are set up the city gets much harder to navigate let's loosen the density of
the hard blocking events in that case"; "fewer of all three", to a question that listed the
wall-type events.)* On a day the region wall stands (`DaySpec::region_wall_stands()`), every
wall-role row's weight in every view's bag is scaled by `DaySpec::wall_row_share`
(`day_spec::GATEHOUSE_DAY_WALL_ROW_SHARE`; `UnitFills`), so a unit draws one that much less often.
A fill's row marbles are measured against the walls weighed in full, so what a wall gives up goes
to empty and is not respent on friction: the day holds fewer walls. Only the bags' walls are scaled; a scripted
row, a one-shot and the spoilers in a park she used are placed for a reason that is not density. The
seals and the road closures are thinned from the same day: see `docs/CITY.md`, "How heavy" and
"Sealing the tree".

### A set piece happens where she is going

*(And so does a poster crew, which is not a set piece — see "The crews paste the walls she
passes" below.)*

An authored one-shot has to be **met**: one that fires on a street she never walks down is a
fairness contract and a silhouette spent on nothing. There are two ways of guaranteeing that, and
which one a row gets is `OnHerWay`.

**The fire is sited from the walk she is taking, on the path she is on.** `burning_building`, day
3's one-shot and the only set piece carrying the flag, is planned at dawn with **no position at
all**.
Once she has been walking `EventDirector.ON_HER_WAY_AFTER` seconds and is `ON_HER_WAY_BEYOND_HOME`
pixels clear of the doorstep — far enough in that a heading means something, and past the day's run
lesson — `EventDirector.site_what_is_on_her_way()` puts it on a building face **on the branch of the
day's `RouteTree` she is walking**, and nowhere else: *"valid spawn locations are only on the path"*
(PLAYTEST-119).

The window is the day's own route rather than a line from her. The route tree answers the cells of
every route through the cell she is standing on (`RouteTree::cells_ahead()`), in the direction that
agrees with the way she is travelling, and `WalkSiting.lay_ahead()` offers the free locations holding
tiles of the row's own ground on them (`SitedGround`) — a
building face for the fire and the poster crews, a mast's site for a mast. **It takes the nearest
free location on that route beyond the near end, a unit's that has not drawn before one a drawn
unit left empty**, so the unit draws round it, a location at a time, at most
`WalkSiting.LOCATIONS_A_LOOK` a look, read along the route through every corner and junction, which is how
much further she actually has to walk. **The near end is a distance across the block**, the streaming radius plus its hysteresis, because that is what
decides whether the placement is in the world at all: a site 1200px along a route that doubles back
can be 500px away as the crow flies, streamed in and so real and unmovable on the frame it was
placed. A straight line is never longer than the route to the same place, so clearing the streaming
band clears both ends at once.

Three consequences worth stating, because none of them is true of a rule stated as a straight line:

- **At a fork, either way out is a site**, since every route through her own cell is walked. Once
  she commits, her cell carries one of them and an unseen fire on the other moves onto the way she
  took.
- **Momentarily off the tree she waits.** A park cut, an alley, a thinned seal — there is no branch
  to be ahead on, so the attempt is refused and asked again a second later. Nothing is ever sited
  off the path to answer a wait.
- **The walk from the siting to the first sight is a walk of the route**, not of a line, so it is
  longer than the straight-line band suggests. `tools/test.sh probes/m179_fire_on_her_way.gd` prints
  what it comes to.

*"the fire should come first and be on your way **guaranteed** (a dynamic event dependent on the
route you chose that day)"* (PLAYTEST-117). Three things make that hold:

- **It is a place, sited late, not a moment with no place.** The tile, the role, the corridor's own
  questions, the doors, the protected calm and the body in the street are all exactly what dawn
  would have asked; the siting (`WalkSiting`, made by `SitingMaker`) is handed the day's rules,
  corridor and ground, so that one candidate is judged against the same ground as every other
  placement. What waits is only *which* of the legal locations it takes.
- **It may be moved until it is real, and never after.** If it has stopped being on the way she is
  walking — behind her past `ON_HER_WAY_BEHIND`, or off the branch she is now on — for
  `ON_HER_WAY_TURNED_AWAY` seconds of walking, it is sited again on the way she is going now. **The
  walk home changes nothing**: *"if they managed to avoid it thus far they should still have to try
  avoid it further. only once the event has actually taken place does it become fixed"*
  (PLAYTEST-120). Nothing in the rule asks which leg of the day she is on. The
  moment it streams in it has recorded its scar and moved its block along its arc, and from then on
  it stands where it burned for the rest of the run. That line is drawn at the streaming radius
  rather than at the screen edge, which is six seconds of walking earlier than she could have seen
  it.
- **Nothing is placed illegally to satisfy the guarantee.** No building face on the branch ahead of
  her (for another row, no tile of its own ground), a door's clear ground, calm she has not used, a
  site that would close her own way out — any of these and the siting is simply refused and asked
  again a second later, from wherever she has got to. A day she walks into a corner is a day it
  waits. One ask offers at most `WalkSiting.LOCATIONS_A_LOOK` locations, the nearest to walk to first; a
  beat none of them takes waits for the next look, from further along, and it never leaves the tree.
- **And a day she wins while it waited still burns.** *"I agree with the fire fix"* (PLAYTEST-121).
  The row runs on day 3 and no other day and is spent where it enters the world, so a won day on
  which every siting was refused would leave the run with no fire, no scar and no shell — and the
  shell is what the city remembering day 3 is made of. `EventManager.light_what_she_never_met()`
  lights it at the end of such a day, **off her path**: past the streaming band from where she
  finished, so it is nowhere she could have seen it happen, and off the ground the day's routes run
  along where there is any, by the same acceptance rules every other site is chosen by. It records
  what a fire records — the scar, the block's arc, the one-shot spent — and is taken back out of the
  world, since the day is over. Meeting it stays the strong guarantee; this is what the weak one
  owes. A **lost** day never lights one: a loss gives the whole attempt back (`RunCalendar.finish_day`)
  and the retry owes a fire again.

The fire engine is not part of this. It is never scheduled at all, and arrives only once the
building it answers has been seen (`Aftermath::calls_in()`,
`EventSpawner._summon_the_sighted_row()`) — which is why the fire being on her way is also the
engine being on her way.

**And a siting she did not choose owes her a way out of it.** She meets this one because the day put
it in front of her rather than because she picked the street, so the pair of them have to leave her
somewhere to go. Three things hold at the moment she first sees it, and all three are checked rather
than argued. She is **outside the inner radius where the field is at full strength, with the walk
out of the rest of it inside the 2.2s telegraph** — which is the contract's own worst case rather
than a hole in it: the fire stands on the route she is walking, so it can come into view from any
direction, and the view is 180px deep against the fire's 260px field, so an approach up or down the
screen has the outer edge of the field on her already. The engine is **warned first and created
just off screen on its road** (see "Everything arrives from off screen"), and its field reaches
548px ahead of it, further than the view reaches from her (180px up or down, 320px across), so
while she stands on its street **it is created with its field already on her**: what she is owed is
the warning before it exists, from the badge to the earliest it can reach her, at least the row's
own minimum (see "Telegraph contract"), from anywhere the sighting allows her to be, which is up to
the view's half diagonal up the street rather than directly under the fire. The same holds for day
13's column, whose 395px of forward reach is created about 180px up its lane plus its own picture.
**Nothing about the site is checked live**: the fire has no body and the engine parks on the
carriageway, so what it costs her street is the engine's field, and the site is whatever the day's
own placement rules accept on her way.

**A one-shot without the flag is refused** (`EventDef::validate()`): a set piece has to be met
wherever she goes (M50-the-city-points-somewhere), and one placed at dawn would be met only if she
walked there. Her walk lays it as a rigged marble: on a location of the next unit on her way that
has not drawn.

**The moment it becomes real is the moment of walking there.** `EventStreaming.stream_in()` is where
an event becomes real — where its scar is recorded and its block moves along its arc — so the
fire's own freedom to move stops on the same frame rather than when it finishes.

**Nothing lethal may be planned where a set piece stands**: she would meet a lethal field and a set
piece at once, which is exactly the sum the telegraph contract refuses. A siting made from her walk
is held to that from the other side — `StreetInvalidation.room_around` measures the candidate against
everything the day has already placed, so a tile inside a lethal field is not one it may take.

`max_per_day` is a cap on **instances**, so a one-shot is exempt from it in
`tests/test_events_scheduler.gd` and the real count is asserted in `tests/test_event_manager.gd`,
where an instance exists. And a **retried day plans none** of a spent one-shot, because the whole
group goes with it.


### The crews paste the walls she passes

A poster crew placed anywhere in the city is a crew she never meets, and a wall she never sees
changing. So `poster_crew` carries an `OnHerWay` with `OnHerWay::pastes_a_front()`. **A
unit that draws a crew keeps it with no position at the location it lays it on**
(`MarbleDraw.draw()`), so no
row drawn after it is spaced from a place it never stands at, and
`EventDirector.site_what_is_on_her_way()` sites it the way it sites the fire — on the branch
of the day's route tree she is walking, on the nearest free location beyond the streaming band,
moved while unreal, fixed once real — with three differences. **One at a time**: the next crew waits while another is sited and
not yet in the world, so the day's crews are spread along her walk rather than bunched in one band.
**At a front**: its ground is the frontage lane in front of a blank ground-floor cell
(`Pavement::AtTheFront`, narrowed to `PosterWalls.fronts()`), facing the wall, and the line rules
still apply to it, since a crew closes nothing. **Not a set piece**: it is not spent as a one-shot
and not lit at dusk if she never met it. Once in the world, `PosterWalls` has it paste the wall it
stands at, a sheet every `PosterWalls.PASTE_EVERY` seconds while she can see it (`VisibleView`, so
not while it is only under a corner the joystick scheme's controls cover), with its
brush raised on alternate frames (`poster_crew_back_b.svg`), and the wall keeps its sheets for the
rest of the run. How many sheets it pastes is the dawn's own rule for a worked wall
(`PosterWalls._sheets_for()`: two to four in acts II and III), so a crew in view for a few
seconds pastes a few of its wall's cells. Its field and its cost are unchanged. `tools/test.sh
probes/m180_crews_on_her_way.gd` walks the day's routes and prints how many crews were sited, met
and how much they pasted.

**A torn poster can send a pursuer on foot, at once.** *(Inbox #591 in
[olive-hedgehog](playtests/2026-10-05-olive-hedgehog.md): "the poster pursuit should not be placed!
it should happen instantly with the pursuer spawning off-screen! and it should be a proper pursuer
not a police car" · "the pursuer is not a scheduled event. it is instant! policemen get switched to
guardman on day 9".)* When the tear's marble says so (`docs/MECHANICS.md`, "Tearing a poster
down"), `EventManager.send_a_pursuer()` sends `policeman_giving_chase` through day 8 and
`guardsman_giving_chase` from day 9 (`EventCatalogue::on_foot_on()`) the moment the marble is drawn,
with no wait for her to walk on or for a street: warned first and placed as a task's robber is
("Everything arrives from off screen" above), just off screen above or below her by preference, with
a clear run at her and never through the region's wall or a door
(`EventsAhead._where_the_sent_pursuer_starts()`), and arriving already chasing. The task robber's
rules hold him whole: never a start anywhere on the camera's whole view, and never one whose run at
her goes through the region's wall or a door; while no start passes them he is owed, with no badge,
and asked again as she walks on. Which of above
and below is tried first is a hash of the run and the tear count. He is never the scheduler's and
never in the day's queue: he takes no turn in it, rolls no interval and draws from no stream, so a
day she tears a poster hands every director-sited row what it would have had anyway, and the tears'
bag and the event bags never cross. *Proposed, not asked for (sandy-ferret):* a pursuit marble
drawn while his badge is up or while he is still after her sends nobody more; nothing is sent during
the escape; and ordinary driving patrols stay cars — only a pursuit is on foot.

### Danger, and when it arrives

**Expensive** and **dangerous** are different axes: expensive is the meter moving, dangerous is
something that can take the day away that you can see coming and act on. A run whose every
lethal row started on day 8 would be half a run in which the only lethal thing in the game is a
car the player is never obliged to step in front of.

**The escalation is a change of kind, not of count.** Day 2 places about one more event than day
1, which no player could feel; what day 2 is, is *the day the streets acquire something that can
take the day off you*, and that is legible immediately. `tests/test_events_scheduler.gd` asserts
exactly this pair — day 1 has nothing lethal on it, day 2 does — so a rebalance cannot quietly
flatten it.

**A patrol is not act I's answer, and that is a standing decision.** Act I is a nice neighbourhood
and a police patrol on day 2 tells act II's story three days early. So act I's danger is the
neighbourhood's own — a kid on a bike and a lorry reversing across a pavement, which are what
somebody pushing a pram is actually frightened of. The two teach opposite lessons on purpose: the
cyclist comes *at* you and the answer is to get off the pavement; the lorry is static, and
the danger is walking up to it.

Patrols belong to acts III and IV, where the streets are deliberately empty and the threat should
follow rather than sit; that is queued in `docs/TODO.md`.

### The heat

**The city gets worse the further into the resistance you are.** The subquest is optional and it is
also the difficulty dial, so the price of pursuing it is that the place you are pushing a pram
through starts paying attention to you.

`run.resistance().progress()` is the number — an integer from 0 to `tuning::RESISTANCE_GOAL`, the
four completed tasks that qualify for the good ending — and `HuntSpec` (`answers_to_heat()`) is the whole of
how a row says whether it cares. `EventCatalogue::heated()` turns a row and a level into a **derived
copy** with its numbers moved, so nothing downstream of the day's plan has to know heat exists: an
`EventInstance` holds whichever copy the day handed it and reads the field's peak, its pursuit and the rest
exactly as it always has.

Three things about that shape are the design rather than the implementation:

- **It is a field, not a switch set per placement.** The same rule the blocking role follows —
  `EventScheduler.role_for` derives a role from the def, so no two placements of one row can
  disagree about what it is. Heat that could be set by hand would be a difficulty dial hidden inside
  the placement code, where nothing could see it.
- **Every shape is validated on load, not just the cold one.** Progress is a bounded integer, so the
  set of shapes is finite and `EventCatalogue::all()` runs the fairness contract over all of them. A
  row that *mutated* mid-run would be checked by `EventDef::validate()` in the shape it booted in —
  the harmless one — and the contract would simply not be stated about the dangerous one.
- **The heat is handed to the day, not a global it reads.** The day's `DawnContext` holds it, so
  planning a hot day is something a rig can do without a run having happened.

**The ladder has two rungs and only the top one hunts.** `Rung::Presses` never ends the day at any
level, and `tests/test_heat.gd` asserts that over the response rather than over the row that
currently carries it. The patrol that carries it is still a car at every level — lethal in front of
it while it drives its route, as a car is ("Solid things are solid") — and that strike is not a rung:
it is the same at every heat, and the investigating copy stops on its road near her rather than
striking her: what comes after her then is the man who gets out of it, **whose catch is a stop,
never the end of the day by itself**. *(Inbox #669 in [coral-lark](playtests/2026-10-11-coral-lark.md), the player: "we make it somewhat costly. once
the policeman reaches her they stop and walk back to the car" · "it needs to give a substantial cost
but not lethal directly" · "well if the excitement meter is already high it can be lethal".)* When
he reaches her — his catch's own 26px and clear line — he stands with her for
`tuning::OFFICER_STOP_SECONDS` (1s) while his own field lands `event_catalogue::OFFICER_STOP_EXCITEMENT` (40
points) on her, fading, and then walks back the way he came and gets in at the door he got out of
(`PursuitSpec::stop_excitement()`). Walking away the instant he reaches her takes little of it off: it is
a moment, not a place. The amber caret is over him from the moment he is about to stop her, with his stop counted whole (`EventExcitement._expected_catch_at()`). **The car is quiet until it has left her**: from the frame it stops for
her, through his notice, chase, stop and walk back, and on as it drives on — past her, or standing
at a line beside her — until it is outside its own field's reach of her, its field is off
(`EventInstance.is_quiet_for_its_man()`), so the encounter's cost is his: his notice, his chase and
his stop. While she stays within its resting reach, a car that stood for its man does not then
also cost her as a passing car. Once it has left her — measured at rest, while a moving car's field
reaches further ahead — it is an ordinary car, and one that then drives at her costs her as any car
does. Its strike and its horn are a driving car's and come back the moment it drives. While it is
quiet, its doubled caret, when it drives at her, stays at its smallest, since the mark swells with
a source's strength. *Chosen while building, open to overturn.* **The whole encounter never ends a calm day by itself**: standing still from an empty
meter through all of it, until the car has left her field, it lands under the whole meter with room
to spare — `tests/test_pursuer_on_foot.gd` holds it on a drawn lane to the cost that lane's geometry gives and
requires 10 points under the cap, and `tests/probes/gentle_otter_whole_encounter.gd` measures it over the real patrol
routes of eight generated cities — while on a meter already high it
carries her to the cap and past the push that ends it, the way any source does.

`abduction`, `night_raid` and `roadblock` all carry `Rung::Hunts`. Below its own threshold,
`event_def::HEAT_HUNTS_LEVEL`, each is untouched — population and intensity are `Rung::Presses`'s axes, not
this one's, so neither multiplies nor gets louder as the resistance progresses. At and above it,
`roadblock`'s derived copy gains a pursuit, its guard's one radius inside its own field and his
warning on a clock, and a chase-length `duration` in place of its static one, and it is
lethal: a closed street that costs nothing and takes nobody, cold, **gains** lethality,
because the top rung kills by the ladder's own design.
A pursuer is exempt from the rule that nothing else happens inside a lethal event's field — see "The
contract is per event" below.

**The two vans hunt on foot** (their `HuntSpec` lets men out): no vehicle chases her like a running man
*(azure-koala, finding 7: "police cars chasing the player behave like running people"; inbox #669 in [coral-lark](playtests/2026-10-11-coral-lark.md),
on the raid: "Van stops, men get out (Recommended)", and on the unmarked van: "Same as the
police")*. At and above its threshold the night raid's derived copy `investigates()`: the van stands where
it always stands, never lethal itself, and once she is within `event_def::HEAT_HUNTS_WITHIN`
(225px) of it along a clear line it lets two men out at its door on her side, the day's
pursuer on foot, who pursue her under the pursuit
contract. They are guardsmen on every day they can come: the van hunts only at `HEAT_HUNTS_LEVEL`, four tasks
done, and one task counts a day from day 6, so the first day a raid van's men get out is day 10, a day after guards
walk the city. **Their catch ends the day** *(inbox #669 in [coral-lark](playtests/2026-10-11-coral-lark.md), on the raid's men: "Ends the day (M56)")*.
A man who gives up or runs out his chase walks back the way he came and gets in, and the van stands
where it stood — never leaving while a man of its own is still out, whatever its `duration` says.

**The unmarked van drives, stops for her and lets one man out, whatever the heat** (inbox #2013 in
[downy-owl](playtests/2026-12-04-downy-owl.md): "someone getting out grabbing the person and taking them in"; inbox #2016: "they
should be indistinguishable from each to other to imply the same risk even if one of them is not a
danger to player"). It is a car that drives (`VehicleSpec::driving()`, never dangerous itself), sent
ahead of her and warned first in its lane like the army truck, created just out of view. Once she is
within its notice along a clear line, with it and the place its man gets out whole in her view and
that place no nearer her than `PursuitSpec.least_gap_beside_her()`, it stops, and one man gets out at
its door on her side and raises his hand for a second. **Below the resistance's `Rung::Hunts` rung that man's
errand is a passer-by** (`TakeSpec`, `EventGrab`) and never her: he looks for the nearest walker in her
view through `PassersBy`, which the crowd answers, runs at them (the one he runs at stays his, in her view or out of it, whoever stands nearer him, until he takes it, it is beyond his reach or his time is up), grabs the one he reaches and walks back to the
van with them, and the van drives off (it stops as the other kind does, and only where one stands on the street within reach of his door); he never ends
her day or stops her.
**From the rung one van in two sends the same man for her** under the pursuit contract, and his catch ends
the day; the other van of the two is the cold van, whose man takes a passer-by as below the rung. The
director draws which each van is from a bag of two marbles, one of them "for her"
(`HuntSpec::one_in()`, `EventDirector`'s kind bag, "What she meets on her route is drawn from a marble
bag"), so each two vans drawn in turn from the rung (the first two of the day, the next two, ...) hold one of each kind, and no more than two of one kind come in a row. The two are one picture and one raised hand, and neither raises the mark over her head or the doubled
red caret while his hand is up (`WarningSpec::by_the_raised_hand_alone()`, set by the van's own hunt, `HuntSpec::warning_by_his_raised_hand_alone()`), so the vans cannot be told apart until the man is out. **Once he is out, the way he looks says whom he is after**: from his first frame and all the while his hand is up he looks at them, her or the passer-by, and turns with them as they walk (`EventPursuit.face_the_one_he_is_after()`, `EventGrab.look_at_the_one_he_is_after()`), and then he runs the way he looked (the record snowy-koala). The passer-by is chosen as he gets out, the nearest one in her view and in his reach, and stays his; with nobody in reach he looks out from the van's door. His warning in that second is the raised hand, a picture, and the van stopping to let him out, a motion. The
escape's van always comes for her (`EventCatalogue::escape_van()`: the row at full heat with no rung,
so no heat moves it), and no van stands at dawn, on a day or in the escape.

**`night_raid`'s own threshold is a calendar fact rather than a design one.** The tasks before it
fall on days 6 to 9, so on day 10 — the only day the row ever appears — the most progress anybody
can hold is four, `event_def::HEAT_HUNTS_LEVEL` exactly: the raid hunts *only* a player who has
done every task on time, and a player one task behind meets the cold raid, still a closed block and
nothing more. Sharing the van's threshold rather than minting a third constant is what makes that
sentence true.

**`roadblock` does not chase with the body it already has — a band does not chase, a man does.** Its
solid picture is one barrier as long as its own sidewalk and the road, `_draw_spread` across its band
(`obstructs_within()` half the street less half a sidewalk, 84px on a street of 240px and 104 on one of 288,
`Span::KerbAndRoad`), standing half its run in from the frontage on the side of the carriageway lane it is placed
in, moved into the road by half of what the road is wider than a sidewalk (12px on a street running across, 24 on one
running up, `BodyStance::stands_without_a_map()`), so it covers its own
sidewalk and the road and leaves the far sidewalk whole, and nothing of the building behind it, and **a guard stands at it from the moment it is placed**, cold or
hunting: *"the guard needs to be at the barrier from the beginning, standing. only then does it
make sense for it to start pursuing."* There are two of them, one on each side of the band and
clear of its picture: *"have one guard on each side?"* Cold they are drawings and nothing else —
the body is the band's, and the band costs nothing.

When a heated copy notices her, **the guard on her side** is what sets off, from his own post —
*"only the guard on her side can chase since the other one will be blocked"* — and the other stays
standing at his. Two fields make that work and both are general rather than written for this row:

- **`PursuitSpec::leaves_its_body_standing()`.** Every other pursuer's obstruction comes down the frame it
  stops waiting, because a moving pursuer with a body is a wall. A barrier is not the man's own
  bulk: `EventBarrierPost` pins it at the place it was left and its look draws it there for the
  rest of the event's life, so **the sidewalk and road he abandoned stay shut behind him**. Nothing appears and nothing
  disappears. **The barrier is furniture, not part of the man**: each guard posted beside the band
  is a node of his own in the entity layer (`RoadblockLook.PostedGuard`) standing at his own feet
  (`EventFootprints.guard_post_offset()`), so whoever walks behind his feet is drawn behind him and
  whoever walks in front of them in front, with his shadow on the shadows' layer under everybody, and
  the band's segments are slices of their own at their own feet (`SpreadLook.Slice`), so none of
  them ever rides his stride bob or re-sorts with him, and the body is re-pinned through his
  departure too. The guard who sets off stands, as the event's own node, at the
  feet his posted node stood at. **It outlives the chase**: when the chase ends — she shook him off, or his chase
  ran out — he walks away at his chasing pace over walkable ground, and the instance goes back to
  being only the barrier, waiting and solid, with the post he left empty. **A warning that ends with her walking back out of his
  225px is not a chase**: he is back at the band, both guards posted and the body under him, and
  he can warn again (`EventPursuit`, `EventBarrierPost.back_at_the_band()`). **While he warns he is drawn above the
  street's other figures**, on the warning layer (`PursuitSpec::is_drawn_over_the_street()`,
  `DrawLayer.Layer.WARNING`): he sorts at his own feet, so a van
  parked in front of his post or another band nearer her would otherwise be drawn over the man
  whose raised hand is the warning; once he charges he sorts with them again. Once he has chased, he does not come back for her, and **the guard at the
  other post walks off with him**, on every day as in the escape, so the band stands unmanned
  (`RoadblockFarGuard`; inbox #771 in minty-lemur: "He leaves too"; inbox #788 in minty-lemur: "Days
  too"). That he does not come back is a choice open to overturn; the alternative is that the one
  who chased walks back to his post and the barrier is armed again.
  A barrier streamed out and in again comes back the same way: the plan carries the spent guard
  (`EventBarrierPost.save()`, the spent guard and the post he left). *("the guarded barriers disappear after shaking off the pursuer. that doesn't make sense.")*
- **`LethalSpec::within()` on the pursuer**, and `lethal_reach()` is what every caller asks. The field and the
  killer are no longer the same object — the field is a street being held and is cored on the band
  at an inner radius of 86, while what ends the day is a pair of arms at 28px, the same
  `event_catalogue::MASKED_MAN_REACH` the escape's own `masked_pursuer` catches at. One figure, one
  reach, stated once. **His stand-off is measured from that reach too** — every pursuer's is,
  `PursuitSpec.standoff(PursuitSpec::speed(), standoff_reach())` (`lethal_reach()` unless a row sets
  `PursuitSpec::lunge_reach()`, as the alley robber's does), the number `Tuning.validate_pursuit()`
  states the contract over — while his one radius stays measured from the band's centre, inside
  the field cored there. His post beside the band is nearer her than the centre, which costs her
  none of his warning: he charges once it has run with her still inside his radius, not at a
  distance from him.

`EventDef::validate()`'s rule that a lethal radius must not sit inside its own solid body is a rule
about **a thing that stands still**, and it is stated that way rather than excepted for this row:
the inference only holds while the body and the killer are the same point, and no pursuer's are —
each of them either drops its body or walks out of one it leaves standing.

**A hunting `roadblock` is briefly less dangerous than the encounter it is about to
become, and that is the escalation working rather than a bug.** `EventInstance.is_lethal_at()`
returns false for the whole time a row that waits for her (`EventDef::waits_for_her()`) is only `is_waiting()`, so a heated roadblock still manned can be brushed past for free until she
comes inside its own trigger — the same shape `alley_robbery` already has, now arriving in it
once it hunts. A heated raid's van is never lethal itself; its men are.

### The density, and why it is a declared table

The target is about **one event per block**, and it is set per location rather than as a number for
the day: the declared table (`placement_density::EVENTS_PER_HUNDRED`) says how many events a unit's
bag holds for every hundred draw locations, by view, kind of ground and act, so a bigger city lays
out more locations and draws more events, and the density holds. **Each number means one thing a
person can say out loud** ("so many events for every hundred sidewalk locations on a route street
in act II"), and no number exists to correct another. *(inbox #1268 in olive-ferret: "(b) also the
real test will come from playtests -- so it's not super important that the numbers are exactly the
same", to "Show parity once, then replace the tables with one declared table inside the
refactor".)*

**How the cells were set, once.** Each was seeded from what main placed on 2026-11-09 (planned as
the game plans a day; `docs/evidence/minty-quail-baseline-2026-11-09/`), every row its draw placed
counted over the draw locations open to it, at the full share of the walls, to two figures; a
view and ground with fewer than a hundred events in the sample takes its rate over every act. The
rows that tree's draw placed and the director now sends ahead of her (the dog walker, the police
patrol, the military convoy) are counted too, so that the city keeps about one event per block:
their share of a cell goes to the rows a unit still draws. Then one probe run
(`tests/probes/placement_cells.gd`): a view whose events per hundred draw locations came out more
than a tenth off the seed's had each of its cells scaled by its own ratio, at most fifty (a bag at
least half empty, so a refused street musician does not hand a park to the rows rare there), and
a row whose share of a ground's events, read against every row the seed counts, was off by more
than a factor of two had its weight there scaled once. Nothing is fitted after that run. The end
remeasure read what the table places since (the records minty-quail-striped-squirrel and
minty-quail-bouncy-bison), and the record silver-ferret judges the later acts on it, on how many
events a day places and what those events cost: what reads off there is a set of options for the
player, and a cell moves only by declaration, on the player's word, with playtest deciding which
deviations need fixing (inbox #1278 in olive-ferret). The procedure, the runs and the scripts of the
seeding are `docs/evidence/polite-tapir-declared-table-2026-11-16/`. The moments are a number an act
(`placement_density::MOMENTS_PER_ACT`), the moments a day of the act owed her on the same tree.

**No daily cap bounds a row the units draw**: a cap binds whoever draws last, so it would make what
a unit draws depend on the order the units are drawn in, and so on her path. In its place a unit
holds at most one of a row (`MarbleDraw`; the designer's proposal, not asked for by the player,
open to overturn), and the day places what its cells and weights give.
Repeats are fine — the same event several times over is what a street is — so density needs no new
catalogue rows. `max_per_day` still bounds what no unit draws: the moments she is owed
(`DawnMoments`), the director's marbles and the rows of a scene
recipe that no unit draws (`SceneRecipeRuntime`). The escape's streets are units, so none bounds
them. **So heat does not
bound a drawn row**: heat raises a row's `max_per_day` (`EventDef.heated()`), which a drawn row no
longer meets.

Two things a low cap did quietly, and who has them now:

- **Separation.** `EVENT_SPACING_ANY` (64px) between any two events at all is a rule of the day's
  ground (`RuledLocationGround.offer()`) and never bends: between two placed rows as
  `StreetInvalidation.room_around()` weighs them, and between a row and what stands before the
  first is placed, the seals and the region wall's bodies, as `SharedGroundRule` refuses it. A parked
  vehicle is longer than that, so both rules also ask the two grounds against each other where one of
  the two is a vehicle (`EventPlan::shares_ground_with()`): nothing stands in a parked vehicle. The masts
  ask it of the seals' vehicles too, which stand before them (`DawnMasts`). The row
  is the one that gives way: it takes another tile or another location, and a marble with neither is
  left out of the draw. A row that walks is a person setting out, refused only where it would set
  out inside what stands, within the body's reach and her own radius, since its route stops a tile
  short of a body in its way and a walker beside a body is a passer-by beside it. **So a walker has
  two readings, on purpose**: between two placed rows it is spaced by its whole route
  (`EventPlan::gap_to()`), so no two of the day's incidents meet anywhere one of them walks, while
  against what stands only where it sets out is asked, since its route already stops short of the
  body and the full 64px there, even asked of where it sets out alone, takes day 1's lesson of the man
  shouting from two more of the 144 tutorial cities; neither reading is to be made the other. **The 64px is a distance between places, not between bodies**, so a
  body wider than 32px either way (the protest's ranks, a roadblock's band) can still touch what
  stands just past it, a parked vehicle excepted. Between two of a kind, a drawn row has the
  one of a row per unit (the designer's proposal, not asked for); the rows placed by a phase of their own (the scripted rows, the roadblock
  phase) keep `EVENT_SPACING_SAME` (256px, most of a block's 320), which bends to the roomiest
  tile of a location.
- **Keeping a lethal field uncluttered.** See the telegraph contract below.

The one cap deliberately kept low is `cat_dash`. A cat is sited by the director while she walks and
`AHEAD_INTERVAL` spreads them over the day, so past a certain count there is nowhere left for one
to happen; the day owes her `placement_density::moments_on()` moments, the cat among them.

## Catalogue

### Act I — Normal life (days 1–3)

All implemented.

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `playground` | AMBIENT | 1 | Free — intensity 0. The swings and what else stands on a playground (`Playground`) are the park's own, drawn whether or not this row costs anything; a one-block park has no ground left to settle her on once anything standing in the middle of it costs, so nothing here does. |
| `squirrels` | AMBIENT | 1 | Free — intensity 0, no body to close ground with, nothing lethal: three squirrels on the lawn of each park she has not settled in this act, days 1 to 11, which makes a group a tell that a park is still clean *(minty-hedgehog 13)*. `DawnAmbient` stands one group a park on a tile drawn on its own stream from the park's open grass at least `SQUIRRELS_INSET_TILES` (3) inside every edge of its calm ground, and none where no tile is that far in. A park of one block has lawn there beside its playground, whose 3 by 3 tiles lie to one side of it, so it has a group as a large park does. **The park the opening shot shows, on the days it plays one (`DaySpec::opens_on_a_shot()`, day 1), reaches down to `SQUIRRELS_LEAST_INSET_TILES` (2, 80px from the edge, the least that keeps the group's 64px disc inside the calm ground) where nothing is open three in, so it always has its group** *(inbox #2088 in freckled-owl)*, and the city stands that park's people clear of the group (`EventManager.ambient_ground()`) while every other park's people stand as they did, and there as in every park the tile is one of the open lawn's, where no bench stands; a group three tiles in puts the whole of `EventScheduler.EVENT_SPACING_ANY` round it inside ground the unused-calm rule already refuses, so it refuses nothing, and taking no ground (`EventDef::takes_its_ground()`) it holds no location. A flock kept to the ground (`FlockSpec::on_the_ground()`): the animals forage inside 36px while they wait, notice her at 161px (1.3 s of her walk), sit up for 0.45s with no badge and no caret, stand for 0.2s and bolt at 229px/s, faster than her run, in a loose file behind the group's middle, away from her by the ordinary departure; at her walk they are running before she is among them. The picks (free, unused parks only, days 1 to 11, running off across the ground rather than up a tree, one group of three a park) are open to overturn. |
| `cat_dash` | RECURRING (`SpawnMode::AheadOfPlayer`) | 1 | Crouches, then bolts across the traffic. It does not telegraph its coming (see "What telegraphs"): no badge; its in-world telegraph still meets the fairness contract. Intensity 17, tiny radius, 1.8s duration — long enough to carry it the whole way across the street it starts at the edge of, and raised from 15 for a sharper startle spike once the barrier fields it used to be judged against went quiet. Its dash, driven straight at a standing player, still projects under `tuning::EXPECTED_IMPACT_POINTS`, so the crouch's own silhouette carries the warning rather than a caret. Sited at `EventDef::ahead_of_player_lead()` rather than the flat `AHEAD_LEAD_DISTANCE`, which prices in the ground she covers while it holds its crouch, so it crosses where she actually is by the time it moves rather than behind her. The tutorial obstacle. |
| `alley_mouse` | RECURRING | 1 | The cat's shape, `SpawnMode::Map`-placed on `ALLEY` tiles instead of director-sited — an alley she turns into is ground she is about to walk (no route goes through one, so she chose it), unlike a `ROAD` tile that could be anywhere in the city. Intensity 21 on a 60/15px field (the cat's 4:1 ratio) and half its cap (4), on top of the alley's own `Baby.EXCITEMENT_FROM_ALLEY` (+3.0/s) ambient dread. **Priced above the cat on each row's own ground**, which is not the same ground — *(2026-09-12: "alley mouse is a bit above charging cat"; "consider that the mouse is in the alley but the cat is usually not")*. A cat is met on a street that gives back 6.0/s; a mouse only ever in an alley, which gives back 3.5/s and is charging the dread as well, so the alley hands this row most of the gap before its intensity is touched. It walks to **+19.9 in an alley** against the cat's **+17.6 on a street**. The field is only 60px across, so the crossing is a second and a third and the spike has to be bought in intensity — there is no `impulse` field. No body, nothing lethal. Waits unclocked (a `EventDef::notice_within()` of 150px, and it does not pursue, `EventDef::pursues()`) until she is close, so a `SpawnMode::Map` placement streamed in from `EVENT_STREAM_RADIUS` does not telegraph and finish off screen before she arrives — see `EventDef::notice_within()` and `EventNoticeRun`. Its two-point dash is read off `CityMap::alley_lots()` and laid across whichever side of the alley is narrower — always the width, since she can only be walking the length — so it crosses her path rather than running down it (`EventInstance._alley_crossing_path()`). `EventDef::stands_only_in_alleys()`, stated over `def.ground_kinds() == [ALLEY]` and shared with `alley_robbery`, leaves it out of the route's bag (`EventDef::stands_off_the_route()`), since no route goes through an alley. It does not telegraph its coming (see "What telegraphs"): no badge; its in-world telegraph still meets the fairness contract. |
| `dog_walker` | RECURRING, sent ahead of her | 1 | Mobile along the sidewalk at 32px/s — slower than walking, so the ordinary band rule applies. Sent down her own sidewalk toward her by the director (see "The dog walker, the patrol and the convoy are sent ahead of her"), and two of the first three events handed out on day one. Intensity 33 on a tight radius, barking on a 3.5s pulse: it owns the pavement it is on, so walking straight through it is never the cheap option. **The measure is a pass, not standing beside it**: she and the dog walker going different ways at `tuning::WALK_SPEED`, the row moving as the game moves it. What a pass nets, and the walk-through cost that has to stay under `EventScheduler.WALL_WORTH_OF_COST` for this row to be met on her route, are its line in [COSTS.md](COSTS.md). Deliberately given no `obstructs_within()` — a moving wall on a two-tile pavement pins the player against a building. **Its thought** (the cloud about a thing seen) holds the dog alone, barking (`EventPictures.WALKED_DOG`), beside the three sound lines, since the dog makes the noise and the walker makes none; his screen-edge badge still draws the walker (inbox #2066 in velvet-kestrel). |
| `cafe_tables` | RECURRING | 1 | A restaurant's tables from the houses to the curb (`SidewalkFilling`), 158px along a street running across and 89px along one running up. The first thing in the game that is physically in the way on **day one**, and a **wall** by passability rather than by price: its tables take the whole width of the sidewalk they stand on, so it is what the far side of a day-one street carries and never what the route's own sidewalk does. Pleasant, which is worse: nothing about it looks like a hazard and it still costs the street. Stationary, so it can never pin anybody. The people at the tables are drawn as well as the tables, because the tables are what obstructs and the conversation is what it emits — a real source, derived from the body itself: inner radius 38px (touching the tables), outer radius 64px (past the kerb and well short of the far sidewalk), so it bills somebody at the tables and not somebody across the street. |
| `homeless_yeller` | RECURRING | 1 | Intensity 20 over a 210px field, yelling on a 5s **pulse**, and **pacing** a beat as long as the side of the block he walks along, ten tiles on a street running across and twelve on one running up (`RouteSpec::pacing()`, `up_to_a_side_of()`), as far as the ground a unit draws him on runs (`Location::run()`): the whole of it along a street's sidewalk unless a closure, a calm zone or the street's end cuts it short, one to five tiles inside a junction box, and one to three on a square's paving. A fixed source on a fixed patch is a line you draw once; a man walking up and down it is a timing problem on top of a routing one. Mobile, so he has no body. **The measure is a pass, not standing beside him**: she and he going different ways at `tuning::WALK_SPEED` while he paces. What a pass nets, and the walk-through cost that keeps him under `EventScheduler.WALL_WORTH_OF_COST`, are his line in [COSTS.md](COSTS.md). **Friction or a wall depending on where his beat runs**: the way past him is never a lane and always a crossing — a beat that reaches a junction box is one she can leave at the zebra there while he is at the far end of it, and he stays on the route like any other timing problem; a beat truncated short of a junction by a closure or a calm zone leaves no way off his sidewalk, and that placement is a wall. His silhouette is his own: an old man in a hood and a long dark coat, bearded, whose fist goes up beside his head and shakes while his noise is loud (`Rant`). One of him is also the resistance's first contact: the instance she actually hands the note to keeps shouting for `ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS` (2.5s) after the handover, still charging her the whole time, before he stops and walks off, the same departure any finished event takes (`EventInstance.leave_for_a_completed_task()`), while every other live one carries on. His pacing route never reaches its end and he carries no `duration`, so this is the only way he ever leaves — at `departs_at` (60px/s, faster than his 30px/s shuffle and well under her own walk), and not until she is `tuning::OUT_OF_SIGHT` of him: he does not pop out of existence mid-screen if she is standing right there watching. |
| `delivery_van` | RECURRING | 1 | Parked on the sidewalk, hazards going. Silent: standing in the way is its entire price, and `obstructs_within()` already charges it — see "Solid things are solid". On the sidewalk rather than on the carriageway (`Pavement::Parked`), and solid on the ground it covers at real size (`VehicleFootprint`), which leaves no strip of the sidewalk as wide as the pram — a **wall** by physical fit, silent or not, so the street it is on is one she walks the far side of. |
| `busker` | RECURRING | 2 | Park and square spoiler. Nothing about it is threatening; it is simply interesting, which is the whole problem. Solid at 11px, which is a man to walk around and not a park closed — see `DawnSpoilers.OBSTRUCTION_A_PARK_CAN_HOLD`. |
| `construction` | RECURRING | 2 | A dug-up sidewalk, a barrier round the hole, its spoil and its tools, from the houses to the curb (`SidewalkFilling`), 137px along a street running across and 105px along one running up; at half of the sites two people work in it (`SiteCrew`). It leaves no gap, which is what makes it a **wall** by passability although it is silent and cheap, since a band with no lane left is a band with no line along it. Since a street is sidewalk\|road\|sidewalk the road is always still there, so it costs time, never the day. Silent, like `delivery_van`: a hoarding is not a source. |
| `repair_van` | RECURRING | 2 | A utility crew at work on the sidewalk: their van, parked on it, with its work site behind it (an open manhole behind a yellow and red barrier, orange cones and somebody at work), from day 2 with no last day *(minty-hedgehog 13: "sewer/cable/electricity repair van with orange cones and manhole")*. **A wall by fit, and silent**, like `delivery_van`: `Pavement::Parked`, its body, the ground the van and its work site cover together (`VehicleFootprint`), leaves her no strip of 28px (`sidewalk_stance::HER_WIDTH`), and a row of cones on the road along its street side, one of them tipped over, stops her as the van does while the cars' lane stays open (`BodySpec::with_a_row_on_the_road()`); walking through it costs nothing; so the street it stands on is one she walks the far side of, and the day spreads it along streets as it spreads the parked van rather than pulling it to the junction rims. Peak 0 at the parked van's radii, a 1.3s warning, never in a junction box (weight 0 there). It is one of three crews, which of them read off its tile (`LookSpec::variant_at()`), so the same van is the same crew every time it streams in, and all three stand on one ground with one row of cones: the sewer crew (a gray-green van with a suction hose, a worker who climbs, works and looks round in the manhole), the cable crew (a white van with blue panels and a ladder, a drum on a stand and a worker on his knees feeding its cable down the hole) and the power crew (a yellow van with a ladder, a flash plate and a roll of cable, an opened street cabinet under a lamp, a small generator and a worker turning a wrench). Each is drawn from its model on every street (`VehicleKit`), and each worker works on a clock of his own (`VanCrewClock`), which takes the sewer crew's round at random and goes through the set round of each of the other two (`VehicleKit::worker_round()`). The badge and the thought show the sewer crew's side. Weight 1.0, cap 9. The picks (a silent wall by fit, no last day) are open to overturn. |
| `burning_building` | ONE_SHOT | 3 | Against the one face of a building the city actually draws, `Pavement::AtTheFront` — never `Pavement::AgainstTheBuilding`, the way `reversing_lorry` sites, since that catches only an east-or-west wall `building.gd` never puts a facade on — and never the power station's front, whose facade does not draw burnt and whose transformer yard has no wall. **On a street the dawn keeps open for its engine** (`FireStreets`), wherever her way ahead holds a free one no more than ten blocks further to walk to than the nearest front (`WalkSiting.A_KEPT_STREET_WITHIN`), so the engine comes straight along the house's own street. Where it holds none, **first a front the engine can drive to**: the engine stays on a road all the way, so of the places a look at her way offers, one whose street has road for it (`RoadsToAFront.is_short_of_road()`: no precinct's paving near, or 1372px of road on one side at least (`RoadsToAFront.ROOM_BUT_FOR_ITS_LENGTH` and the engine's own length), what the engine's warning takes wherever she sees the fire from) comes before one on a pedestrian street or cut off by one, which burns only where there is no other within a block's walk of it and a road ends within the engine's field of it (`WalkSiting`), so a way along a pedestrian street still has its fire. **Sited from the walk she is taking** (`OnHerWay`) rather than from a street chosen at dawn: on the branch of the day's route tree she is walking and never off it, off screen, in the nearest free location beyond the streaming band across the block. It may be moved while she has not reached it and never once it is real. `aftermath.calls_in()` calls `fire_truck` in the moment she first sees it. **The fire itself has no field and no obstacle — the truck it calls in is the danger, not the fire** (*"the fire goes on the building. the challenge is the fire truck not the fire"*, PLAYTEST-144, statement 12): `FireLook` paints the fire on the facade of the building it stands against, and the sidewalk in front stays clear. Every window of that facade burns, and its entrance, its shops and a place on its roof where the roof has room (`BuildingFire`), with dark smoke from the heads of the top floor's burning windows. The flames stay inside the facade: never on a neighbor's tile, and never on a column another building's roof covers; only smoke leans past its east end, by up to half a tile, the farthest from a door in the last column (*"the fire should be on the whole building not only the door"*, sandy-egret). Burns for the rest of the day; from the next morning on, the scar it leaves is the building itself drawn burnt (`CityFronts.mark_the_burnt_frontage()`, `Building.Condition.BURNT`): windows black and broken under soot, the door boarded, the parapet charred. The `burnt_shell` row at the scar has no body and no picture of its own on the sidewalk, only its faint 2.5/s field — *"the building is what needs to be burnt, not an object next to the building"*. |
| `fire_truck` | — | — | Never scheduled: a SCRIPTED def with no day, created only once `burning_building` has been seen. Drives an arterial at 190px/s with a 340px radius, warned of first — its badge goes up alone the moment the fire is seen, pointing up the fire's own street, or round the corner of the next crossing where a fire burns on a street shut both ways, for its one-second telegraph (and at most a second more where there is no place then), and it is then created just off screen on that road — and driving in its lane to its stop before the middle of what burns, or to the end of the road beside it where the fire is on a pedestrian street. Where every road to the fire is shut, no badge goes up and no engine comes while that is so. **It parks there for the rest of the day** (its route parks where it arrives): a standing 26/s field out to 340px beside a fire she was led to is what makes the pair a street to turn round on — *"a fire engine has a high cost"*, *"you're not supposed to go past it"* (PLAYTEST-119). It has a body, the patrol car's construction (see "A car is solid and never drives into her"): solid while it drives and once it has parked, lethal only in front of it while it drives its route, and harmless once parked. What it closes is still the ground its field covers rather than the road itself: the body closes none (`obstructs_within()` is zero). Its nose reaches 22px past the field's 70px inner radius, which takes nothing off the field she stands in there: against the nose it is still 98% of the whole. A loss to it names `fire_truck` as its cause. |

**And the rest of act I**, which is where its variety and its danger come from — a
neighbourhood's own rather than a patrol's.

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `loose_dog` | RECURRING (`SpawnMode::TowardPlayer`) | 1 | A dog whose owner has dropped the leash, sited on her own pavement when she gets close and running straight down it toward her. The counterpart to `dog_walker` and the reason both exist — that one is a **span** you decide whether to cross the street to avoid, this one is a **thing coming at you** that you cannot out-walk. 164px/s, faster than she can walk, but it does not telegraph its coming (see "What telegraphs"): no badge and no in-world telegraph to validate. Not lethal, which is what separates it from `charging_dog`: this one is answered by getting out of the way, not by running. Intensity 39, so that a real meeting lands as a startle against the fixed baseline. **The measure is a pass**, she and the dog going different ways at `tuning::WALK_SPEED`; what it nets at each sideways offset is its line in [COSTS.md](COSTS.md). `SpawnMode::TowardPlayer` never earns a `BlockerRole::Wall` role, so nothing here trades against `EventScheduler.WALL_WORTH_OF_COST`. 39 is the running rule's ceiling: past it, running past the dog costs less than walking past it, which nothing but `car_accident` is allowed to do — so **it is loud while it passes her because its telegraph is spent before it is met, not because it is louder**. It does not telegraph its coming (see "What telegraphs"): no badge and no warning; it is created at once just off screen down her sidewalk at its own intensity, on the point of its beat that has it reach her at its loudest. |
| `schoolchildren` | RECURRING (`SpawnMode::TowardPlayer`) | 2 | Five children running in a pack down her own sidewalk toward her, days 2 to 7 (gone with act III, when the streets keep a fifth of their people) *(minty-hedgehog 13: "group of school children running on the street")*. On the sidewalk and squares, never the carriageway, whose cars are lethal and know nothing of an event's figures. The loose dog's question with a wide body: something coming at her that she cannot out-walk (152px/s, faster than her walk, slower than her run and the dog), so no lane of her sidewalk is outside it, and the answers are routes — cross at the crosswalk before it arrives, turn off, or stand and take about half of what the dog costs. Intensity 24 over 34 to 120px: the inner radius is under the 36 or 40px between a sidewalk's two lanes, so the far lane is in the outer field only, and the outer is under the 180px at which a row sent down her line is created. **The measure is a pass**, its line in [COSTS.md](COSTS.md): about 11 points awake on its line, under the heavy-hit line, so it does not telegraph its coming (see "What telegraphs") and is created at once just off screen down her sidewalk, its telegraph spent. One field, one instance and five drawn figures (`FigureLook`), strung out along the ground the leader covered (`EventTrail`), up to `event_catalogue::SCHOOLCHILDREN_TRAIL` (56px) behind it, so it runs round a corner as the leader did and is one source to the baby; no solid body, as every mover. The halo goes round all five, each where it stands, with one outline round those that overlap, since the pack is one thing to her *(inbox #2737: "why is there only one kid with halo btw?")*; how strong it is stays the one field's. Weight 1.5 in her route's bag, half the loose dog's. |
| `street_chase` | RECURRING (`SpawnMode::TowardPlayer`) | 3 | A man running down her own sidewalk toward her with a snatched red handbag under one arm, glancing back, and a policeman running after him, on day 3 alone *(minty-hedgehog 13: "a robber being chased by the police (not lethal; should only happen in the first act; probably later in the act; is used to establish law enforcement as helpers which is then overturned in the next act)")*. On the sidewalk and squares, never the carriageway. **Not lethal and not a pursuer**: the policeman is after the robber, and both run past her. 182px/s, faster than her walk and than the men who chase her later (175.5), slower than her run. Intensity 20 over 26 to 110px, **centred on the robber**: what costs is the man running at her, and the policeman adds nothing, so the halo goes round the robber alone. **The measure is a pass**, its line in [COSTS.md](COSTS.md): about 6 points awake on its line, about a third of a loose dog's, under the heavy-hit line, so it does not telegraph its coming (see "What telegraphs") and is created at once just off screen down her sidewalk, its telegraph spent; a step across the street costs nothing. One field, one instance and two drawn figures (`FigureLook`): the robber in the alley robber's figure, running with the bag (`ModelledFigure.robber()`), and the policeman in the run of the policeman a torn poster sends (`ModelledFigure.policeman()`), so the figure she watches chase a thief on day 3 is the one that comes at her in act II. He runs `event_catalogue::CHASE_TRAIL` (64px) back along the ground the robber ran (`EventTrail`), so he follows him round a corner. **It comes by construction**: `EventDirector._rig_the_chase()` rigs her route's bag so its marble is among the next `EventDirector.CHASE_WITHIN` (4) handouts after day 3's lesson, one of the events the day already owes her (the rigs, under "What she meets on her route is drawn from a marble bag"); day 3's ordinary bag also holds a marble of it (weight 0.5), which adds no meeting, since at most one comes a day. The picks (day 3 alone and ensured, running at her and past rather than across, about 6 points, the existing policeman's pictures, one policeman on foot) are open to overturn. |
| `market_stall` | RECURRING | 1 | The second thing on day 1 she has to walk round, and it exists because one obstacle repeated eighteen times is a rule rather than a decision. A stall closed on all sides, its seller behind the counter looking along the sidewalk, from the houses to the curb (`SidewalkFilling`), 106px along a street running across and 34px along one running up. A **wall** by passability, like `cafe_tables`, and louder than it: a café you squeeze past is a nuisance, a market is a crowd. A real source too, heard as far as `cafe_tables` is (38px/64px from its middle). |
| `leaf_blower` | RECURRING | 1 | A man sweeping a leaf blower's tube, a pale puff of air at its mouth, over the sidewalk ahead of him, facing along his street (`docs/GRAPHICS.md`, "The man who shouts and the man with the leaf blower"), and a field with two parts: away from him it is the busker's exactly, so a park with a few of them spaced across it stays awake; inside the core's reach — a pavement's own width — it is a wall. One of them closes one side of a street and never the street. core rate 35: this is the row that anchors the wall side of `EventScheduler.WALL_WORTH_OF_COST`, as `dog_walker` anchors the friction side, so its walk-through cost sits over that line with a margin ([COSTS.md](COSTS.md) has both). |
| `pigeon_flock` | RECURRING | 1 | **A patch of pavement that goes up when she walks into it.** `SpawnMode::Map`-placed, so the birds are pecking about from the moment the day streams them in at `EVENT_STREAM_RADIUS` — a flock she can see from down the street is one she can price and route around, which is the whole difference between a place and a moment. `EventDef::notice_within()` 150px, inside its own 168px field and more than twice the 62px wheel, is the wait: unclocked and `NoticeSpec::is_quiet()` (a fraction of its rate while they peck), then a flock on the ground about to go, then up, then *away*. **What ends the wait is her arrival, not the clock**: `EventNoticeRun._flush_the_flock_if_she_is_among_them()` puts them up the moment she is inside the flock's spread plus her own body, because the birds are grounded for the whole telegraph and a clock cannot know when she reached them — under one alone they went up behind her. `telegraphs_for()` stays the backstop for a flock she came near and never reached, which is why it is not shortened. **Its peak is set by walking a real instance rather than read off the page**: flushing at the birds charges the burst while she is among them instead of behind her, which multiplied the line through the middle several times over, and going up on time was the request rather than costing more — so the rate came down to put that line back in proportion, above a loose dog's pass and well under half the meter. The rig has to put the instance in the tree, or `EventFlock.build()` never runs and `contribution_at()` answers off the def's modelled ring instead of eleven birds that fly away from her. The rim pays for the cut: a flock skirted 80px off the middle never fires the flush and so felt the rate and nothing else. It is **eleven birds**, each with its own heading, height and wingbeat, and each an emitter, so the middle of a flock stacks four or five fields and the rim stacks one — the only row in the game that is more than one source, and the one row exempt from a body for it. `Role::Scenery` is its role, so `EventScheduler.role_for` answers `NONE` for it rather than the `BlockerRole::Wall` its cost would otherwise earn — a flock is scenery, not a block, and it lands on a route corridor exactly as it lands anywhere else. It does not telegraph its coming (see "What telegraphs"): no badge; its in-world telegraph still meets the fairness contract. |
| `cyclist` **lethal** | RECURRING (`SpawnMode::TowardPlayer`) | 2 | **The first thing in the game that can end your day.** A kid on a bike on the pavement she is walking, bell going, coming toward her, down her own side of the road — sited when she gets close rather than on a street the day chose at dawn, so she answers it with a route decision (cross, or turn) instead of finding out too late it was never on her way. Everything about it is ordinary, which is the point: act I does not become sinister, it becomes a real street. His warning is the screen-edge badge, up alone for a second with nothing in the world before he is created just off screen and lethal from his first frame, then the 0.51s he takes to reach her walking into him from the closest he is created ("Telegraph contract"). Its lethal inner radius is 33px, under the 36 or 40px between a sidewalk's two lanes, so the far lane of her own sidewalk is outside it and inside his outer radius only. |
| `ice_cream_van` | RECURRING | 2 | The `busker` argument one size up: nothing about it is threatening, it is simply interesting. The widest ordinary radius in act I. `Pavement::Parked` on the sidewalk, and solid on the ground it covers at real size (`VehicleFootprint`), its seller at work in the window (`VanCrewClock`): a thing children cross a road to reach rather than a thing standing in one. A **wall** by passability — 189px of charging disc leaves no lane of a sidewalk free — so the street it is on is one she walks the far side of. |
| `food_cart` | RECURRING | 2 | A dark green cart at the kerb of her sidewalk, a steaming pan on its plank top and the vendor at it under a yellow and green striped umbrella, days 2 to 7 *(minty-hedgehog 13: "food cart")*. **A pinch, not a wall**: it takes the kerb lane of the sidewalk and leaves her the frontage lane, so it is **friction** and the day weights it onto the sidewalks her routes run along, where every other standing row on a sidewalk is a wall the day keeps off them. Friction by each of the three readings `EventScheduler.role_for()` makes, all off the row's own numbers: by fit, pinned `Pavement::AtTheKerb` on the middle of the tile against the curb, its 14px body (`obstructs_within()`, half the cart's 28px where it meets the ground) leaves 40px to the frontage on a street running across and 46 on one running up, over the 28px she needs (`sidewalk_stance::HER_WIDTH`), which the row says it does (`leaves_a_lane()`), and a body over 26px would be refused on load; by what it charges for, intensity 10 over 16 to 38px, its `line_reach()` stops short of the far lane, 36px away at the nearest, so the peak and the outer radius move together or not at all; by cost, walking through its middle costs a little more than walking round it, its line in [COSTS.md](COSTS.md), far under `EventScheduler.WALL_WORTH_OF_COST`. The vendor and the grill are heard at the cart and not across the street. **What it costs is the lane**: the walkers of the kerb lane step round it into hers (`WalkerStrategy._step_around_a_body()`), so the choice at a cart is to squeeze past with whoever is coming the other way, wait for the lane to clear, or cross; by act III the sidewalks are emptied and the cart is gone with them. Never in a junction box (weight 0 there), a one-second warning though the contract asks less of a stationary row, no caret and no badge: the umbrella is its own cue the length of a street. Drawn in its side picture on an east-west street and its end picture on a north-south one, so its long side lies along the kerb (`FigureLook`). Weight 1.2, cap 8. The picks (a pinch that is friction, at the kerb on sidewalks only, days 2 to 7, a still picture with no line of customers) are open to overturn. |
| `reversing_lorry` **lethal** | RECURRING | 3 | Act I's second lethal thing, teaching the opposite lesson to the cyclist. That one comes *at* you and the answer is to get off the pavement; this one is **stationary**, so only walking up to it ends the day. The beeper is the telegraph. It stands `Pavement::AgainstTheBuilding`, turned to face out of the frontage with its box in the wall, where the picture is cut, and its nose at the curb, so it is solid from the houses to the curb; the day's rules read a disc of 28px, inside the 46 that ends the day. |
| `charging_dog` **lethal** | RECURRING (`SpawnMode::AheadOfPlayer` on `RUN_TAUGHT_DAY`, `SpawnMode::Map` after) | `RUN_TAUGHT_DAY` | **The one thing running is the answer to**, and the day the run is taught. Warned of first: its badge is up alone for half a second (`WarningSpec::badge_notice()`), then it is created just off screen down her heading and spends `telegraphs_for()` 4.5s visibly closing at the stand-off, then chases at 175.5px/s for `tuning::PURSUIT_TIME` — the gold timing every pursuer sent from off screen is fitted to ("Everything arrives from off screen"); walking away, the whole approach is spent in sight, and walking straight away still loses inside the row's own budget. Its 150px field is **wider than the stand-off** — a narrower one is a field the pursuer is never inside, so the warning would emit nothing at her and the `!` over her head would never go up; `validate_pursuit` refuses that. `max_per_day` 3, because a street with three of them turns the run button from an answer into a second walk speed. It trots off at 110px/s rather than blinking out: a dog that gives up in front of her and is then not there says the chase was never real. No `last_day`: it recurs after `RUN_TAUGHT_DAY`, but only that one day sites it on her exact heading — past it, `spawn_mode_on()` answers `SpawnMode::Map` and the row is placed on a tile and met by routing into it, the way `alley_robbery` is, rather than sited by the director — see "Where an event happens" above. **It does not stop being director-sited, either.** Past `RUN_TAUGHT_DAY` a `SpawnMode::Map` placement waits for her — `DaySwitch` 130px, inside its own 150px outer radius — rather than announcing itself the moment it streams in, in **three stages**: sitting while it waits; once it notices her, it stands up, comes round to her as it does, and warns, head low, teeth bared and barking (`ChargingDogLook`), standing where it is while she stays inside that radius (`PursuitSpec::stands_for_its_notice()`: "Every charger that does not arrive charging warns first"), sitting again once she is back outside it, and charging if she is still inside once its 1.75s warning has run (`PursuitSpec::warns_for()`); then the gallop. And `EventDirector` now and then still sends the day-3 shape itself — warned first, off her heading, already noticing her, no tip, `EventDirector.CHARGING_DOG_SPRINKLE_CHANCE` of the days it is eligible — so the lesson's dog and the later dogs are one animal, and the guarantee plus the tip are the whole of the difference. The lesson's dog is handed out as `charging_dog_tutorial` (`EventCatalogue::lesson_of()`), the dog under an id of its own, so GoatCounter counts it apart; nothing about it differs from the dog's row but the id. See "Where an event happens" and `EventDef::notice_on()`. |
| `chatting_mother` | RECURRING | 1 | Another mother with a pram, pacing a beat of a block's side like `homeless_yeller`: the ten or twelve tiles along a street's sidewalk unless something cuts it short, one to five tiles inside a junction box (`Location::run()`). Her ambient field is person-scale (intensity 4.5, near a passer-by's 4.2) and tight (56/70px — the inner radius sits just outside her capture, which the catalogue's own check requires), so a normal pass costs a normal close pass. Entering `detain_distance()` (48px, more than half of either sidewalk's band, so neither lane of her own pavement walks past her while the far pavement still does) of an instance that has not chatted yet locks the player's movement input for `detains_for()` (5s) — the one mechanic in the catalogue that takes the controls away rather than costing a meter; the existing idle rules price the stop, so nothing new prices the time. While the conversation runs and the baby is **awake** it adds a flat `tuning::CHAT_EXCITEMENT` (25) over the whole capture; **asleep** it adds nothing, gated on the baby's own state read from `WhereSheIs.baby_is_awake()` rather than scaled through `SLEEPING_SENSITIVITY` — a *pure* time loss means exactly zero, not a smaller number. One conversation per instance: she is then spent as a detainer and departs like a `dog_walker`. **She raises no thought about a thing seen** (`ThoughtSpec::none()`): neither harmless line is true of her (her hold reaches 48px and costs a 5s stop, and her field is under the walking decay), and a passer-by is neither to avoid nor to point at (inbox #2066 in velvet-kestrel). |

### Act II — Something is off (days 4–7)

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `police_patrol` | RECURRING, sent ahead of her | 4 | Mobile, unhurried, along a corridor, sent down the carriageway lane that drives toward her by the director. Its field is light — the danger is that you start planning around it. It is a car: a solid body she walks round whether it drives or stands, and lethal only in front of it while it drives its route, with her on the carriageway, after a car's warning (see "Solid things are solid"). **Past `event_def::HEAT_INVESTIGATES_LEVEL` it investigates** (`EventDef::investigates()`, from its `HuntSpec`; [merry-stork](playtests/2026-10-10-merry-stork.md): "an investigating police car should not leave the street. it should stop if close to her and a policeman should emerge and pursue her"): it drives its route until she is within `event_def::HEAT_INVESTIGATE_WITHIN` of it along a clear line (150px written, drawn at the run's charger reach and never past its own 185px field: 185px as shipped), then stops where it is on its route — never inside a junction box: seen from inside one, it drives on until its body is clear and stops there if she is still within that reach along a clear line, and only where it and its men would stand whole in her view — and the day's pursuer on foot gets out at its door on her side (`EventsAhead.let_the_officers_out()`, "The pursuer on foot" below); it stands, quiet and striking nobody, while he is out. His catch is a stop that costs her 40 points and never ends the day by itself ("The heat" above); once he has stopped her, given up or run out his chase he walks back and gets in, and the car drives on along its route the way it was going, standing first while she is in its lane within the radius it stopped at (`EventCarDriving.stand_for_her()`). The car itself never pursues: it goes where its route goes, which is the carriageway wherever the route is drawn on it. In acts III and IV, extra patrols are also what the return leg owes — see "The return owes her patrols" above. It does not telegraph its coming (see "What telegraphs"): no badge; its in-world telegraph still meets the fairness contract. |
| `poster_crew` | RECURRING | 4 | Static, weak, and solid at 11px. Cosmetic dread; it is here so the walls change. **Sited from her walk** (`OnHerWay`, `OnHerWay::pastes_a_front()`): drawn at a sidewalk location like any recurring row and kept there with no position (`MarbleDraw.draw()`), then sited by her walk one crew at a time on the branch she is walking, in front of a blank ground-floor cell and facing it, where it pastes its wall while she can see it — see "The crews paste the walls she passes". The draw offers it by its `pavement_side`, `Pavement::AgainstTheBuilding`, the way `reversing_lorry` stands, on a north-south street with a real building on the far side, and judges it there as it judges any row; no row drawn after it is spaced from that place, since it never stands there. Centred (`Pavement::Any`, the default) it would leave under 28px on each side of the band and be a wall by physical fit; pinned at the frontage, it spans 5-27px of the band and leaves 37px to the kerb, so it stays friction. A sidewalk row only: a square has no frontage lane for a pinned body to stand in, and `poster_crew_square` below is the square's own crew. |
| `poster_crew_square` | RECURRING | 4 | The same crew on a square, pasting onto a free-standing advertising column — every number is `poster_crew`'s, because it is the same event on the ground a row pinned against a building cannot stand on. It takes no pavement side, so `EventInstance` centres its 11px body on the tile it is given, and its picture carries the column beside the worker. The density is the sidewalk row's own, split rather than added: about one poster crew in a hundred used to land on a square, which is the square share of the ground the roll draws from, so this row carries a hundredth of that row's weight and is a rare sight by measurement. |
| `loudspeaker` | SCRIPTED | 5 | **A mast on a street, with a field.** Six of them (`tuning::MAST_COUNT`), sited once by `MastSites.compute()` — junction corners, commercial squares, the main road, each snapped to her own sidewalk or a square's paving — and placed fresh every day from `tuning::MAST_FIRST_DAY` by `DawnMasts`, bypassing the ordinary roll: `scripted_day` stays 0, the seal pictures' own sentinel. `MastSites` also refuses a site near where a region door could ever stand (`tuning::CHECKPOINT_EVENT_GAP` of any boundary segment's own door position — the boundary is fixed at generation, so the refusal costs no day-to-day variety) and a tile one of the city's fixtures refuses, a crossing's lamp or a tree (`CityFixtures::refused_tiles()`); a site is skipped for the day rather than planted over them for the narrower case a day's own closures, region wall or checkpoints still catch — held ground among them — rare, since a closure is one street's own width against the whole city. It is skipped for the day too where a seal's parked vehicle stands on it (`EventPlan::shares_ground_with()`): the seals are put down before the masts, so the mast, which is second, gives way. Same field shape as `homeless_yeller` (inner 45px, outer 210px), so walking past a speaking mast on its own sidewalk costs what walking past him does — [COSTS.md](COSTS.md): both 40.0 to walk straight through. pulse period 22s, `telegraphs_for()` 3s, repeating: `EventLook.mast_is_telegraphing_now()` reads the mast's own `age`, which is the city's broadcast clock (`EventStreaming`'s own) rather than a clock of its own, so every mast telegraphs and speaks in the same phase. Solid at `event_catalogue::MAST_BODY` (6px), a pole rather than a body to edge past. **A mast she silenced stays silenced**: day 11's task sends her to the foot of one live mast, and reaching it silences it through `EventManager.silence_mast()` and leaves an `DawnMasts.SILENCED_MAST` scar at its foot, which `DawnMasts` reads on every later day to plan that mast already silenced — pole and horns standing, lamp out, no field. **Day 11 can put up one more**: when no live mast stands where her paths reach inside a `MarkReach.near()` (768px) circle round where she read the mark, `EventManager.queue_a_mast()` generates a seventh, as the next event the day's scheduler places (the player: "if there is a mast queued up that will be the next event to be generated"), with every rule a planned row is placed under except the three that keep a line along her routes (`StreetInvalidation.room_around()`'s spacing included, so never inside a lethal row's field; the route junctions, the route sidewalks and a pacing beat's opening are not asked of any mast, the fixed ones and the two day 11 adds alike, because a mast's field reaches the junction box at the end of its street — inbox #684 in [coral-lark](playtests/2026-10-11-coral-lark.md), "Exempt like fixed masts"), among ground where one of those paths first reaches its edge, out of her view, that a site would be offered on; the task sends her there (the player: "Now just add a new mast close by"). It is silenced, counted by day 14's sabotage and scarred like the others, and `DawnMasts` stands it again, silenced, from its scar on every later day; one never silenced is not planned again. |
| `curfew_announce` | SCRIPTED | 6 | What the masts carry on `DawnMasts.CURFEW_ANNOUNCE_DAY` on top of their ordinary broadcast — placed by `DawnMasts` at every mast site alongside that day's `loudspeaker` plan, `Look::None` so the mast's own picture (the pole, the lamp, the arcs) is what is seen. Same field shape as the ordinary broadcast, stronger (intensity 30 against 20), brief and fading (swell 0.2, `duration` 26s); for those seconds she meets both fields. The mechanical bite is in `tuning::day_length`, which shortens every day from 6 onward; this is the moment you are told. |
| `roadblock` **`hunts` on the `Rung::Hunts` rung** | RECURRING | 7 | **Silent, and physically holds a street**: the band has no field strength (peak 0), manned or not, since the guard is the danger and not the concrete *(inbox #788 in minty-lemur)*. **It is the open roadblock: it covers its own sidewalk and the road, and leaves the far sidewalk whole** *("okay let's use the one sidewalk has to be open and match the roadblocks size to one sidewalk + road", inbox #1465 in spry-plover; "there are two kinds of roadblocks. one that is open and one that is closing the street", inbox #1491 in silky-lemur, the closing kind being `closing_roadblock`, next)*: placed on a carriageway lane, its body stands on the kerb beside that lane (`EventDef::stands_at_its_kerb()`, `StreetLattice::curb_beside()`) moved toward the road by half of what the road is wider than a sidewalk, and reaches half the street less half a sidewalk either way across it (`Span::KerbAndRoad`, taken from the street the plan stands on by `EventDef::on_the_street_at()`: 84px on a street of 240px, 104 on one of 288), from the frontage on its own side to the far kerb, so the one way past is the far sidewalk, 72px or 80px, under the guard's eye. The body is drawn as one continuous barrier at the same width (the pieces of a kit, laid out over the ground it closes, `RoadblockPieces`; the police's until day 12 and the army's from day 13, `barrier_kit::force_on()`) rather than a row of blocks. Named `roadblock` rather than `checkpoint` because the region wall's own door structure — a gatehouse, a gate and guards you can pass at a price — took that word; the two rows mean different things about how a street is passed. **Two guards stand at it from the moment it is placed** (policemen through day 8 and guardsmen from day 9 and in the escape, `EventSurroundings.guards_walk_the_city()`; docs/GRAPHICS.md, "The modelled policeman" and "The modelled guard"), cold or hot, one on each side of the band and never over it: each clear of the barrier's picture and facing out from it (`EventFootprints.guard_post_offset()`); cold they are drawings with no field, body or cost of their own. Below `event_def::HEAT_HUNTS_LEVEL` that is all it ever does; at or above it **the guard on her side** is what sets off, from his own post, while the other stays at his, blocked by the band — noticing her within 225px of the band's centre, once his raised hand would stand in her view, standing at his post square-on with one hand raised (`PursuitSpec::stands_for_its_notice()`) for 1.75s (`PursuitSpec::warns_for()`) while she stays within that radius — back at the band and posted once she is outside it, and lunging if she is still within it once that has run — and then coming at 175.5px/s, running, his arm out only within his 38px lunge of her, turned to face where he is heading. The barrier he leaves stays drawn and stays solid where it was built (`PursuitSpec::leaves_its_body_standing()`), so its sidewalk and the road stay shut behind him; the catch is `LethalSpec::within()` on the pursuer 28px measured from **him**, a man's reach rather than a barricade's, and the band itself takes nobody. |
| `closing_roadblock` | RECURRING | 7 | **The closing kind of roadblock, beside `roadblock`** *("there are two kinds of roadblocks. one that is open and one that is closing the street", inbox #1491 in silky-lemur; "close the street fully", PLAYTEST-135 7)*: the same guards, hunt, silence and field as the open row, but its body stands on the **middle** of its street (`EventDef::stands_mid_street()`, `StreetLattice::street_middle_beside()`, placed on a carriageway lane like the open one) and its band reaches half the street either way (`Span::WholeStreet`: 120px on a street of 240px, 144 on one of 288), so it covers the whole street and both sidewalks. **It has a picture and a badge of its own** (`Look::ClosingRoadblock`): the open one's pieces laid from wall to wall at the width it collides at, and in a thought or a badge the road's piece with its sign, where the open one shows a sidewalk's (`barrier_kit::icon()`), so it says which kind is coming, whether she can get past it or has to go round, before either is in sight. Its two guards stand where the open one's do, in the road on either side of the band at the street's middle. Drawn half as often as the open row (weight 1.0 against 2.0); the units draw it by its weight alone, so no daily cap bounds how many a day stands. **It stands only off her routes' streets**: it has no marble in the bags of her routes' streets (`EventDef::stands_off_the_route()`, `UnitFills`), where `OneSidewalkOpenRule` would refuse every draw of it, so those bags place what they would without it; beside and off her routes `RouteSidewalkRule` and `RouteGroundRule` refuse it where it would cut a route ("Guarantees", `docs/CITY.md`), and it may stand on a street a seal or a closure already shuts. Day 13's roadblock phase, the task's swap, the escape's roadblock and the region wall stand the open row. |
| `checkpoint_hut` | SCRIPTED | 7 | `RegionPlanner`'s own structure, not a catalogue roll: two stand at every open region-boundary street crossing, one on each pavement, doorway facing the carriageway. Detains for `event_catalogue::CHECKPOINT_DETAIN_SECONDS` (2s) as she comes within `event_catalogue::CHECKPOINT_DETAIN_REACH` (48px) of its own solid edge — 80px from its centre, inside inner radius 84px — and `detains_again()`, so the same gatehouse tolls her again on a later approach from either side. A small peak (4.0) over a tight 84/98px band is "a bit of excitement" on top of the flat `tuning::CHAT_EXCITEMENT` the detention charges, and it is deliberately not what makes the row expensive: it is one of the three **detainers** exempt from "nothing is cheaper to walk through than around", priced by its capture instead. Low because a door is several bodies and a hold earns no decay — see "Checkpoints" and the one-barrier note above. |
| `checkpoint_gate` | SCRIPTED | 7 | The boom over the road between a door's two gatehouses. No field of its own — a car passing under it costs her nothing — and **never an inspection**: `BodySpec::while_lowered()`, so it is solid to her while the arm is down and ground she may walk under while a car holds it up, and it does not come down while any of her rig is beneath it. A gatehouse beside it does not take her in from the carriageway it spans. **Its body is the arm**: a capsule laid across the street (`BodySpec::across_its_street()`, a spine reaching to either side of its ground point as far as half the road less its rounding, `event_catalogue::CHECKPOINT_BOOM_RADIUS` 12px, `Span::Road`: reach 48px on a road of 96px, 64px on one of 128), flat along its length over every point she can press it at between the two gatehouses' bodies, so pushing into it off its middle stops her flat instead of sliding her round its end into a gatehouse's hold. **Its shadow is the body's band while the arm is down** (along the arm, across the carriageway) **and the 32px oval it has always cast while the arm is up** (`CheckpointLook`), since a band across an empty carriageway under a raised pole would be the shadow of nothing. The lay across the street holds on a street only: a boom on open ground with no street lies along its facing, so a rig stands it on `tests/east_west_street.gd` or `tests/north_south_street.gd`. Drawn raised or lowered from the shared `GateState` `Crowd` keeps current. |
| `door_guard` **lethal** | SCRIPTED | 9 | The guard a door sets on her when she walks across its line rather than through a gatehouse — under a raised boom — placed by `EventManager` alone, one at a time, stepping out of the wall of the gatehouse whose guard warned her — across the road from her, or the nearer one where that guard's raised hand would be hidden from her — on the side she crossed to, once she has stayed across for the warning every charger keeps (`ChargerTiming::warning()`, 1.75s) while the guard there raised his hand. The roadblock's hunting guard copied: running from his first frame, charging at once (`Start::ChargesAtOnce`, no notice of his own: the hut's guard's raised hand was his warning), 175.5px/s, a `tuning::PURSUIT_TIME` chase, a 28px catch (`MASKED_MAN_REACH`), and `masked_pursuer`'s field (18 over 28–120px). Lethal on every day and at every heat, not through `hunts`. See "Checkpoints". The guards standing at the gatehouses are his neutral stage and the one whose hand goes up from her crossing his warning, since he is not in the world until it has run. His badge is the side view, the one picture of the man no other look stands for. |

### Act III — Disappearances (days 8–11)

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `abduction` **`hunts` on the `Rung::Hunts` rung** | RECURRING | 8 | An unmarked van that **drives**: a car (`VehicleSpec::driving()`, never dangerous itself) at 175.5px/s, a pace among the crowd's cars' and faster than her walk so that turning round and walking away does not leave it behind, sent ahead of her down her own lane, warned first (its badge for a second) and created just out of view, never standing at dawn. Its telegraph, `event_catalogue::VAN_TELEGRAPH`, is 4.4s, over the 3.1s `Tuning.validate_event()` asks of a row at this speed and field. Once she is within its notice along a clear line, with it and its man's place whole in her view and no nearer her than his least gap, it stops and one man gets out and raises his hand for a second. Below `event_def::HEAT_HUNTS_LEVEL` his errand is a passer-by (`TakeSpec`, `EventGrab`): the van stops as the other kind does, on the first tick a walker on a sidewalk or a crossing, whole in her view, also stands within reach of his door (`EventInstance.has_someone_to_take()`, `TakeSpec::stops_within()`), the crowd hands him the walker he runs at through `PassersBy`, he grabs the one he reaches and walks them back to the van, and he is never dangerous to her (with nobody reached he walks back with nobody and the van drives off); from it one van in two (`HuntSpec::one_in()`, drawn from the director's kind bag) sends him for her and his catch ends the day ("The heat" above), the other takes a passer-by as below. Nothing about the van says which; its man, once out, looks at the one he is after. The escape's van always comes for her (`EventCatalogue::escape_van()`). |
| `alley_robbery` **lethal** | RECURRING | 8 | **A man who is worth crossing the road for, and who comes after you if you do not.** Three numbers for three sentences: intensity 16 over a **245px** field, twenty pixels past his notice, so the far end of an alley is already expensive and the meter tells her he is there before he has noticed her; lethal inside 26px with nothing between them, and the robbers sent from his row lunge from a 143px stand-off (`PursuitSpec::lunge_reach()` 38), 117px from the catch; and `EventDef::notice_within()` 225 (180 written, drawn at the run's charger reach, `ChargerTiming`), his one radius, inside which he turns to face her and walks at her slowly, at 40px/s (`PursuitSpec::walk_speed()`; *"we can increase the noticing if the robber starts walking slowly"*, inbox #761 in minty-lemur), holding at his stand-off, once his alert picture would stand in her view, and charges if she is still inside it once his 1.75s warning has run (`PursuitSpec::warns_for()`; inbox #788 in minty-lemur: one radius and a warning inside it), and then chases at 175.5px/s (walked with the real `EventInstance` in `tests/test_events_pursuit.gd`). **Walking or running away from his warning is safe**: at 124px/s she leaves his 40px/s walk, and once she is outside his radius he stops where he is and waits there *(inbox #764 in minty-lemur, the player: the robber walking slowly stops if she gets out of the radius)*, and warns again from there if she comes back. Walking away once he has lunged is caught; running shakes him off. His notice is twenty pixels inside his field at whatever reach the run draws it. The resistance never places his chalk-mark and task copies within his notice of her or in her view (brisk-wombat), and never moves a mark into an alley whose guard would stand within his notice of her (`ResistanceDirector._nearest_alley_among()`), so a moved mark always has its guard. **He catches her only by touching her** (*"Only if the Robert touches the player should it end instantly"*, freckled-goose): his catch needs a clear line to her, so from the alley he never takes her round the building's corner at the mouth. **He notices her and charges only along a clear line too** (*"yes noticing needs a clear line"*, leafy-puffin; *"obviously it needs a clear line"*, mossy-beaver): round the corner he has not seen her, and a late notice at the mouth, with her already near him, is answered by his warning's whole 1.75s to leave in. If his warning runs out with the alley's wall between them, he goes on warning until the line clears or she leaves his radius; where the wall keeps the line from clearing until she has walked out of it, he never charges and waits again. Walking past the mouth with him 20 to 90px inside the alley, she is never charged and he waits again, as `tests/test_events_pursuit.gd` prints. **Three pictures for his three stages**: hood up and hands in his coat while he waits, drawn facing her only along a clear line; both hands out of his coat while he walks at her through his warning — the one charger that moves while it warns *(inbox #748: "robber can walk towards her")*; and the sprint, with the lunge in the last 38px before her (docs/GRAPHICS.md, "The modelled robber"). The resistance's chalk-mark guard is this row, and day 13's roadblock-task guard is this row under an id of its own, `task_guard` (`EventCatalogue::task_guard()`, so GoatCounter tells them apart); both change with it. Every pursuer's notice, lunge and catch are the same (`docs/MECHANICS.md`, "Running that matters"). The alley is the warning and it is not the only one — a lethal thing that does nothing at all until it does everything is a thing with no telegraph. |
| `night_raid` **`hunts` on the `Rung::Hunts` rung** | SCRIPTED | 10 | Enormous, static, pulsing, and it shuts its sidewalk, solid on the ground it covers at real size (`VehicleFootprint`). Below `event_def::HEAT_HUNTS_LEVEL` that is all it ever does; at or above it, it **hunts on foot** (its `hunts` lets men out, inbox #669 in [coral-lark](playtests/2026-10-11-coral-lark.md): "Van stops, men get out (Recommended)"): the van stays where it stands, never lethal itself, and once she comes within 225px of it along a clear line (`event_def::HEAT_HUNTS_WITHIN` at the run's charger reach) it lets two men out at its door on her side — guardsmen on day 10 — who pursue her at 175.5px/s and whose catch ends the day, as M56 built the hunting raid (inbox #669 in [coral-lark](playtests/2026-10-11-coral-lark.md): "Ends the day (M56)"; "The heat" above). The tasks before it fall on days 6 to 9, so on day 10 the most progress anybody can hold is four, which is `HEAT_HUNTS_LEVEL`: the raid hunts only a player who has done every task on time. **The raid at her own building is this row too**: two vans on the far sidewalk of her street, parked with the lane beside it, `RAID_VAN_OFFSET_TILES` either side of her door, with a `police_patrol` pacing the carriageway between them, placed by `ResistanceHappenings` once she is out of sight of her door — always cold, since men sent after her from her own door would make the doorstep the one place she is hunted. Her own sidewalk stays open past the door both ways. |

### Act IV — Open conflict (days 12–14)

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `military_convoy` | RECURRING, sent ahead of her | 13 | Leaves nothing: nothing a convoy does during the walk closes a street. **A convoy on a day is sent ahead of her by the director**, warned of first in the lane beside her, toward her, and drives down the lane past her and through the next junction box by the first way out of it that goes on, which may be a turn, or, where that lane has no room, down the crossing street at the box ahead of her and round the corner toward her, then on from box to box while she can see it (see "The dog walker, the patrol and the convoy are sent ahead of her"). **The escape's trucks** are this row too: the bag's marbles for it are the director's, sent ahead of her as a day's convoy is (the escape's section). From day 13, the morning the army arrives, rather than with act IV: day 12 is the parks. **Day 13's column is this row too**: `ResistanceHappenings` sends `tuning::COLUMN_TRUCKS` (3) of them, `tuning::COLUMN_SPACING` (128px) apart in one lane of the main road, toward the point level with her once she is within `ResistanceHappenings.COLUMN_WITHIN` (480px) of it across, or at `ResistanceHappenings.COLUMN_BY` (100s) into the day wherever she is — warned of first, its badge up alone for a second, the row's 4.43s telegraph cut to `tuning::WARNING_ALONE_MAX` on the copy, pointing up the lane level with her, and the trucks then created just off screen up the road (or at the map's edge where the road runs out first) with their telegraph spent. Every truck drives on to the map's edge and leaves nothing. |
| `barricade` | — | — | Never scheduled directly by the ordinary catalogue roll — `scripted_day` 0 never equals a real day. It is placed fresh, without a scar, every morning from act IV onward as a **hard seal** on a street off the day's route tree (`SealPlanner`, `obstructs_within()` 62 repeated across the street's whole width so nothing gets past it, the outer two flush with the street's edges so no cart stands over the buildings either side) — see docs/CITY.md, "Sealing the tree". |
| `protest` | RECURRING | 12 | swell 1.9 over 150s: a protest you could have walked past when you saw it is not one you can walk past two minutes later. **Solid at 55px**, and `_draw_protest` draws two ranks across exactly that width — the clearest case in the catalogue of the picture deciding a gameplay number, because a body may not claim ground the drawing does not. Under its own inner radius on purpose — the loudest part of a protest is something you stand in rather than bump into. **A wide field at a moderate rate loses more of its price to the walking decay than any other row**, netted off as that is over the whole of a long crossing, which is why its intensity is set high against `EventScheduler.WALL_WORTH_OF_COST` rather than comfortably under it: a little more and `walk_through_cost()` crosses that line, `EventScheduler.role_for()` calls it a `BlockerRole::Wall` and it is pulled off every route the day carries — and a protest is where a resistance task sends her. [COSTS.md](COSTS.md) has where it actually sits. **A rank points at the resistance's own objective**, one of eight `protester_point_*` poses picked by whichever 45° bearing from the protest to the objective is nearest, whenever today's resistance step has a position and is not a chalk mark. *(2026-09-11, the player: "the mark is findable now -- I don't think we need pointing for that. but the other tasks are not as easy and need pointing.")* A mark step, or no step at all, draws the plain rank. `max_per_day` is 12: a protest obstructs nothing off its own tile and pursues nothing, so raising it never competes with anything else's own cap. |
| `firefight` | SCRIPTED | 13 | The worst thing in the catalogue. Extreme, lethal, 6.5s telegraph, and it shuts a junction. Solid at the width of its cover. Its picture is **people** doing this, not a street on fire — that is a burning building's picture, and the two rows are not the same event. |

The day-14 sabotage is not a catalogue row: it is run logic (`run.resistance().sabotage_went_through()`,
`run.sabotage_available()`), gated on the resistance goal rather than sited or scheduled like an
`EventDef`. `docs/NARRATIVE.md` and `docs/DESIGN.md` describe what completing it does.

### Seal pictures — off the day's route tree

Nine pictures so no single barrier is the city's signature (`docs/DECISIONS.md`, M64; the works fence
is act I's second picture solid all across, so a pedestrian street has two on days 1 to 3). Every row below
is `EventKind::Scripted` with `scripted_day` 0, so — like `barricade` above — the ordinary catalogue roll never
schedules one; `SealPlanner` places each fresh every morning on a street off the day's route tree,
reading `own_first_day()` (the first day of its act) for the first day it may. Eight of the nine are silent (peak 0): *"static
blockages in general shouldn't increase excitement."* `car_accident` is the one that is not, because
it is the one whose body cannot match its picture without leaving a way through — see "Solid things
are solid", and `docs/CITY.md`, "A closure is silent".

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `fallen_tree` | SCRIPTED | day 1 | Placed fresh every morning as a **hard seal**: a tapered trunk down kerb to kerb, branching roots at one end and an irregular crown at the other. `obstructs_within()` half the street it lies across, 120px of a 240px street and 144 of a 288px one, so `SealPlanner._hard_positions` places one body spanning it edge to edge. Each street axis has its own continuous scene, selected by `event_pictures::wide_scene_texture`. The picture spans equally to either side of the ground point across the street. On an east–west street its vertical extent is centred on that point too; on a north–south street its bottom edge meets the ground point. |
| `car_accident` | SCRIPTED | day 2 | A **hard seal**, sealing streets from day 2 (its picture's own first day, `SealPlanner.Candidate`; the row is act I's) so day 1 stays light (minty-dolphin #834): two cars nose to nose on the road, each lying along the street it drove on ("a vertical car crash is incorrect", PLAYTEST-50 5), steam rising off them, glass and the marks of their wheels on the road, their two drivers out of their cars and arguing beside them, and an onlooker on each sidewalk, one filming with a phone, one with a hand to the mouth. Everybody goes by one clock of the scene's own in a round of 9.8 seconds, and no two crashes go in step. The scene closes the whole street the way `fallen_tree` does, and is **solid only at the two cars and under each of the four people** (`car_crash::cars()`, `car_crash::people()`): the ground of the cars is 102 by 82px on a street running up and 126 by 66 on one running across, which leaves 13 and 15px of the road at each curb where she needs 28, and the onlookers stand on the side of the houses, so each sidewalk keeps a way past of 28px or more, on the curb's side ("the car crash single pedestrian lane on each side is fine", amber-lemur). What closes that is the field: `event_catalogue::CAR_ACCIDENT_INTENSITY`, the only seal that emits, at inner radius `ground_shape::BAND_RADIUS` over the scene's own band with a 72px shoulder. Squeezing past costs more than half the meter (`tests/test_seals.gd`). It seals no pedestrian street, where its walkable sidewalks would be a way through (`SealPlanner._closes_a_precinct()`). |
| `skip` / `scaffolding` | SCRIPTED | day 1 | A **soft seal**: a dumpster on one sidewalk facing a scaffold on the other — the two-obstacles-facing-each-other reading of a soft seal, drawn as two different pictures rather than one row twice. Each fills its sidewalk from the houses to the curb (`SidewalkFilling`). On a street running across the scaffold is always on the upper sidewalk, where the front it stands against shows, and the dumpster on the lower one (inbox #2752 in calm-gecko), but every second such street has a dumpster on both, the upper one with its chute below a window; on a street running up the scaffold is on the left. |
| `burst_water_main` | SCRIPTED | day 1 | A **hard seal**: a hole in the middle of the street, washed out by an old main that came apart at a joint and still shoots water into it, and a row of barricades from house to house on either side (`StreetLoop`). Solid from the one row to the other, a rectangle as wide as its street, 226px along a street running across and 146px along one running up. It stands before no house's door and across no alley's mouth where its street has another place for it (`docs/CITY.md`, "Sealing the tree"). |
| `works_fence` | SCRIPTED | day 1 | A **hard seal**, act I's second picture solid all across: a municipal works fence closing the street wall to wall while it is paved anew, two rows of steel mesh panels on concrete feet with orange banners and the plate STREET CLOSED, and between them the new stones, the bed of sand and the tools (`StreetLoop`). Solid from the one row to the other, a rectangle as wide as its street, 144px along a street running across and 93px along one running up. It stands before no house's door and across no alley's mouth where its street has another place for it, as the burst main does. Offered on pedestrian streets only (`SealPlanner.Candidate`'s `pedestrian_streets_only`), where with the burst main it is one of the two pictures a precinct has on days 1 to 3 (`SealPlanner._closes_a_precinct()`); every other street's draw is as it was. |
| `moving_van` | SCRIPTED | day 1 | A **soft seal**: a lorry parked on the sidewalk with its ramp down, the same body on each pavement (`Pavement::Parked`). Day 1's tutorial stands one alone, across her sidewalk, as the first thing she meets ("The lessons on the tutorial route"). It is drawn from its model (`VehicleKit`), cab, cargo box, open doors and ramp, and the ramp is part of the ground it covers, so it is the longest thing that parks: side on its nose points the way its lane goes, end on it is seen from its front where its lane goes down the screen and from its ramp where it goes up. The picture stays distinct from the reversing lorry. |
| `burnt_out_car` | SCRIPTED | day 4 | A **hard seal**, from act II onward: four burnt-out wrecks modelled on the crowd's car, in turn along the row so that no two neighbors are the same (`EventDef::in_a_row_from()`). They lie along the screen's vertical on every street, nose to tail across a street running across the screen and side by side across one running up, as many as fit, each touching the next (`StreetSpread::of_a_row()`): four and six on the game's streets, with what is left over, about 5px, at either wall. |
| `collapsed_frontage` | SCRIPTED | day 4 | A **hard seal**, from act II onward: the front of a house, or a wall of its side, that fell into the street and lies across it from house to house, with that house broken open beside it (`WallFall`; [VISUALS.md](VISUALS.md), "A fallen house front"). It stands only where a house can lose that wall (`CityFronts.falls()`): a street with no such place, or whose houses each lost a wall already, is shut by another quiet picture (`SealPlanner._instead_of_a_fall()`). Solid all across its street, 128px along one running across and 84px along one running up. |

### The story's own figure — the neighbor

One row the ordinary roll never reaches (`EventKind::Scripted`, `scripted_day` 0): the resistance places it.

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `neighbor` | SCRIPTED | day 1 | The neighbor down the hall, who works at the power station (`docs/NARRATIVE.md`, "What the tasks are for"): a figure in work clothes — steel-blue coveralls, a reflective band, a dark work cap — drawn in the passer-by's own five views and feet-passing frames. **Scenery, not a cost**: intensity 0 on a formal field drawn tight round the figure, mobile and therefore bodiless, walking at `event_catalogue::NEIGHBOR_WALK_SPEED` (46px/s, half hers). On every morning before day 10, `ResistanceHappenings` walks it out of her building beside her and along the walkers' way to the power station's front door (`StationWay`, laid at the dawn: one weighted search in which a carriageway tile costs 27 and any other walkable tile 1, so it keeps to sidewalks, crossings and open ground and crosses a street with no crossing at its fewest carriageway tiles; a figure on the carriageway holds the cars behind it, since only the crowd moves round an event figure), where it steps into the doorway and is gone (`EventInstance.go_in_at()`, "Going away"); it is sent outside the streaming (`EventManager.spawn_extra()`), so it is never unloaded on the way and she can cross its path anywhere along it. No guarantee of a way to the station is made for it, but no vehicle of a seal stands across that door (`docs/CITY.md`, "Sealing the tree"): ground that shuts on its way has it given a way again from where it stands, an A* guided by the dawn's search and bounded to `station_way::REPLAN_EXPANSIONS` tiles, at most eight times, and where none is found, or none reaches the door, it walks as far as the way reaches and leaves the ordinary way a route that ran out leaves. **A checkpoint's hut holds it as it holds a walker** (`EventDoorQueue` over the crowd's own `WalkerDoorHold`): it stops in the line behind the walkers already committed, is let in when it is at the front and nobody is inside, is not drawn for `WalkerStrategy.WALKER_DOOR_HOLD_SECONDS`, and comes out the far side; it is always held where a walker's answer is rolled, and never refuses a long line. Nothing points at it. **On day 10 it is walking home**: once her mark is touched, `ResistanceDirector._send_the_neighbor_home()` spawns `EventCatalogue::neighbor_heading_home()` — the same row with a route that parks where it arrives — on a sidewalk about `ResistanceDirector.NEIGHBOR_WALK_HOME_SECONDS` (55s) of its own walk from her door and off screen from her, and hands it the walk home over the day's open ground as its path; the red arrow rides it. Reached first, it runs, away from her, at `departs_at` `event_catalogue::NEIGHBOR_RUN_SPEED` (150px/s); reaching the door first, it stands there, the task is lost, and it is taken away with the raid once it is off screen. From day 11 it never appears. **He raises no thought about a thing seen** on any day (`ThoughtSpec::none()`): nothing points at him, and a passer-by is neither to avoid nor to point at (inbox #2066 in velvet-kestrel). |

### The resistance's trap — the robber and the guard sent after her

Two rows the ordinary roll never reaches (`EventKind::Scripted`, `scripted_day` 0): the resistance sets one
on her the moment she has done a task, never at dawn — every task but the roadblock, which keeps a
guard waiting at it, and the neighbor, which has neither (`ResistanceDirector._sets_a_trap_on_her()`).
The roadblock's waiting guard comes after her the moment she has done its task, from wherever he
stands, and he walks round buildings toward her: where no clear line runs to her he follows the
walk to her over the ground she can walk, refreshed as she moves, rather than the straight line
every other chase slides along walls until something shut stops it (`EventInstance.notice_her_at()`, `ChaseWay`), since he may
start a city away. The roadblock's posted guard is the one other pursuer who does from the first ("The escape —
the walk filled before she sets off"). His notice, stand-off and lunge are every pursuer's.

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `robber_giving_chase` **lethal** | SCRIPTED | day 6 | **The trap of every task but the van's, coming to her rather than waiting at it**: the man shouting's note, the burnt building's door, the district door, a mast's foot, the swing and the last night's front door. *(PLAYTEST-144, statement 15, the player: "After the man shouting, the robber, which is fine only if he starts off screen." [grassy-goose](playtests/2026-10-04-grassy-goose.md): "the robber should spawn in off-screen already pursuing when I touch the goal"; asked which tasks, "Every guarded target (Recommended)". The van's own task sends `van_guard_giving_chase` below instead; a roadblock keeps a waiting guard.)* The moment she has done one — handed the note over, reached the door, been let through the district door after its inspection, reached the mast's foot or the swing, handed the key over — `ResistanceDirector._set_the_trap_on_her()` sends him and he comes at her. Walked under the district door's raised boom, the door's own `door_guard` comes instead, and he does not ("Checkpoints" above). **Warned first, like everything that arrives from off screen** *(M226: the player's "A, remove the exemption")*: the screen-edge badge is up alone, with nothing in the world, for the day-3 dog's half second, pointing where he will come from, and he is then created just off screen that way from where she is by then, along the badge's own bearing where that still serves ("Everything arrives from off screen"). **He arrives already chasing** (`Start::ArrivesChasing`; the player: "the proximity rule is only for standing robbers"): no closing-in, his telegraph spent the moment he exists. **The alley robber, read off his row rather than copied**: the same body, 16 over his field as written, 26–200px (the waiting robber's is drawn at the run's charger reach, twenty pixels past his notice, which a man arriving already charging has none of), 175.5px/s, the 26px catch with the 143px lunge (`PursuitSpec::lunge_reach()` 38), lethal, the walk-off at 100px/s. **No trigger**, so he is never waiting. **The day-3 dog's badge and chase**, read off its row: the half-second badge, and a chase that does not give up on a walker (`tuning::PURSUIT_TIME`, a long cap). **Where he starts**: just off screen above or below her by preference — straight up or down first, then bearings within `ResistanceDirector.ARRIVAL_CONE` (30°) of either; on walkable ground a guard may stand on, with a straight walkable run at her, since he chases in a straight line, and never one that runs through the region's wall or a district door (`SpawnSiting.Rule.CLEAR_OF_THE_BOUNDARY`) — on day 9 she is let out 54px past the door's line, where a start straight above, below or beside her is often on its far side. **At a front door — the burnt building's, the station's — he comes from across the street first**: the nearest start below her, beyond her street, out of sight, from which his own chase, straight at her and sliding along walls, reaches her in no more ground than the start beside her would take (`SpawnSiting::across_the_street()`). *(2026-10-04, the player: "yes, to your proposal about front doors" — "at a front door, prefer a start on the far side of the street that's out of view and has a walkable way to you; if there's none, fall back to today's rule".)* Where no start above or below has a run at her, and a front door with no start across the street (`tests/probes/grassy_goose_target_traps.gd` and `tests/probes/m137_trap_arrival.gd` measure how often), he comes along her own street from just off screen to her side, about 340px off; where no start has one at all, he is owed and asked again as she walks on, never sent from behind something shut. **After the note, the man she just left keeps shouting, and charging her, for `ResistanceDirector.NOTE_HANDOVER_LINGER_SECONDS` (2.5s) after the handover (M205)**, so his field is still live while the robber comes whichever way she answers. What that leaves her, from just off screen above her and counted from the badge (`tools/test.sh probes/m207_warning_lead.gd`'s gold timing): standing still he catches her at about 1.8s — before the man would have stopped shouting on his own; walking into him at about 1.3s; walking directly away at about 5.0s (about 8.9s from beside her); running away the moment she is warned, he gives up within a second. Whether shouting-plus-chasing at once is more than a walker should answer is the question `docs/decisions/2026-09-13-M137.md` records, not settled here. His own look, `ROBBER_GIVING_CHASE`, draws the alley robber's own pictures (the sprint, the lunge, and the fast walk he leaves at) and is badged by the lunge's side view, since the alley robber's own badge is the lunge from the front diagonal — `door_guard`'s arrangement. `EventDef::validate()` refuses a pursuer with no trigger that the scheduler could place, so this shape exists only as a row nothing but a director spawns. |
| `van_guard_giving_chase` **lethal** | SCRIPTED | day 7 | **The trap of the van's own task**, on the same terms as `robber_giving_chase` above: the moment she hands the van's package over, `ResistanceDirector._set_the_trap_on_her()` warns of him first and then sends him from just off screen, already chasing, with the same no-trigger contract, the day-3 dog's half-second badge and a chase that does not give up on a walker. **The roadblock's own guard, read off his row rather than copied**: the same body, 18 over a 28–120px field (`door_guard`'s own numbers, `MASKED_MAN_REACH` — 28px — the catch), `tuning::PURSUER_SPEED` (175.5px/s, identical to the robber's own speed, so nothing about the chase itself differs), lethal. **The walk-off is the robber's**, 100px/s, rather than `door_guard`'s own (who never leaves his post): this guard, like the robber, is a stranger in the street with nowhere to be once he has lost her. His own look, `VAN_GUARD_GIVING_CHASE`, draws the same modelled guard as `door_guard` and `masked_pursuer`, badged by the lunge's back view, the one picture of the man neither of theirs already stands for. Caught, the loss line names what she was carrying rather than dwelling on it: "He caught me with the package. They took me in." |

### The pursuer on foot — a policeman, a guardsman from day 9

Two rows the ordinary roll never reaches (`EventKind::Scripted`, `scripted_day` 0), sent by
`EventManager.send_a_pursuer()` the moment a torn poster draws its pursuit marble ("A torn poster
can send a pursuer on foot, at once" above), and the same man gets out of an investigating police
vehicle that has stopped near her — one from a patrol car (`police_patrol` below), one from the unmarked van (`abduction` below), two from a
hunting raid van (`night_raid` below). **On the side toward the viewer he is there whole from one frame to the next, and gone the same way** (the record
snowy-koala): he is drawn at his full size from the frame he is put down at the door, he never grows out of it or shrinks
into it, and a passer-by he brings back goes in on the same frame he does; his shadow, his caret and his rim are gone
on that frame too (`EventLook.draw_body()`), while a rim he wears on his first frames eases in as every rim does. The
order at a door is `VehicleDoor`'s (docs/GRAPHICS.md, "The doors of the vehicles"): it opens, he is there, it shuts; and back, it
opens, he is in, it shuts, and the vehicle drives on. The game draws no door opening, so its man is there as it stops. **Out of a vehicle he is met in her view**, so he has no
badge and does not arrive chasing: `EventCatalogue::man_out_of()` is a derived copy of the day's
row that gets out beside her (`Start::SetsOffBesideHer`). He gets out at the door on her side, or
the other one, or the vehicle's own place: the first of those his straight way to her is open from; where none is, the first
his own chase comes round to her from; and only then the first he may stand on (`EventsAhead._where_he_gets_out()`). **He gets out to
charge her, so he first shows that he is about to** (inbox #764 in minty-lemur): he stands where he got out with
his hand raised (`PursuitSpec::stands_for_its_notice()`; the guard's, or the policeman's raised palm for the one man who
is a policeman out of a vehicle) for `tuning::WARNING_ALONE_MAX` (1.0s), the off-screen badge's own heads-up, never lunging
early, and then chases under the pursuit contract, which `EventCatalogue::all()` validates the copy
against on load. **Out of a patrol car his catch is a
stop, not the end of the day** (`PursuitSpec::stop_excitement()`, "The heat" above): 40 points on her, and
then he walks back the way he came and gets in at the door he got out of; the amber caret is over him from the moment he is about to stop her, hollow through his raised hand and filled while he runs, with his stop counted whole (`EventExcitement._expected_catch_at()`). Out of a hunting van, as
sent by a torn poster, his catch ends the day; a man who gives up walks back to his van the same
way. *Read as, open to correction:*
"close" in the player's words is the car's own notice reach, 150px along a clear line, and after
he is back in the car drives on along its route rather than standing for the rest of the day. Which of the two is the day's is
`EventCatalogue::on_foot_on()`: the policeman through day 8, the guardsman from day 9, the day the
region's doors and their guards first stand *(inbox #591: "policemen get switched to guardman on
day 9")*. **What a vehicle lets out in play is a guardsman, but for one man.** What a day sends is fixed at its
dawn from the tasks done before it, and one task counts a day from day 6, so at most two are done at day 8's dawn,
three at day 9's and four at day 10's. The patrol car investigates from `event_def::HEAT_INVESTIGATES_LEVEL` (three
tasks), so the man it lets out is a guardsman from day 9, the first day it can; the hunting vans' men come from
`event_def::HEAT_HUNTS_LEVEL` (four), day 10 at the earliest, and the roadblock's guard likewise. The one policeman a
vehicle lets out is the cold unmarked van's man on day 8, its first day (it takes a passer-by and is never
dangerous to her). The torn poster's pursuer is the policeman through day 8 and the guardsman from day 9, as the day
says.

| id | kind | from | Behaviour |
| --- | --- | --- | --- |
| `policeman_giving_chase` **lethal** | SCRIPTED | day 4 | **The task robber's chase in a uniform**: every number is `robber_giving_chase`'s — 16 over a 26–200px field, 175.5px/s, the 26px catch with the 143px lunge, the day-3 dog's half-second badge, arriving already chasing, a chase that does not give up on a walker within `tuning::PURSUIT_TIME` and that running shakes off, the walk-off at 100px/s. **His catch ends the day** *([merry-stork](playtests/2026-10-10-merry-stork.md), asked whether it ends the day or costs calm and ends the chase: "Ends the day (Recommended)")*: "The policeman caught up with me. They took me in." — as he is sent by a torn poster; out of a patrol car his catch is a stop, out of a hunting van it ends the day (above), and out of the unmarked van the day is lost to the van's own line (`abduction`, `HuntSpec::naming_its_mens_catch()`). His own look, `POLICEMAN_GIVING_CHASE`, draws the modelled policeman (`art/illustrated/policeman/`; docs/GRAPHICS.md, "The modelled policeman"): he runs while he is after her, his arm out only within his 38px lunge of her, and walks off once his chase is over, badged by his lunge. |
| `guardsman_giving_chase` **lethal** | SCRIPTED | day 9 | **The same pursuer once guards are in the city**: every number the policeman's, the checkpoint guard himself (`GUARDSMAN_GIVING_CHASE`, drawn as `door_guard` is), badged by the lunge's front diagonal, the one picture of the guard no other look stands for. "The guard caught up with me. They took me in." |

### The escape — the walk filled before she sets off

The city section's walk is drawn from the section's own bag (`DaySpec::bag`) and holds four rows,
planned and run by the day's `EventManager` like any walk (`start_day()` with the section's spec).
Three are rows a day uses: `military_convoy` is the army truck, traffic in the escape as on a day,
`abduction` is the unmarked van that comes for her (`EventCatalogue::escape_van()`), and `roadblock` at full heat (`EventCatalogue::escape_roadblock()`)
is the masked man on foot who leaves the post — the barrier he was standing at stays where it is and
stays shut. `finale_explosion` is the one row of the four that is `EventKind::Scripted` with `scripted_day` 0, the
same gate the seal pictures use, so the ordinary catalogue roll can never reach it. The building's own
rows (`masked_pursuer`, `basement_steam`, the stairwell's fire and the explosion outside) are that
kind too, and the building places them (`BuildingPlan`, its own placements), not the draw below.

**What stands on the city's streets is drawn from one marble bag.** *(Inbox #785 in minty-lemur:
"nobody ever asked for all four events on *every* street. that doesn't make any sense and cannot
feasibly work at all. that is why the density is so high that it's impossible to get anywhere. yes,
a marble bag is absolutely needed with empty events (nothing happening) as well. we need a fair
mix"; "frequency order is trucks > explosions > vans > barriers > empty". Of how many a street
holds, inbox #1185 in gentle-owl: "one per street. fill empty in if any segment or location in the
street has an event".)* Every open street of the walk is a unit of the day's draw (`UnitDraw`), and the city section's
spec sets three things about it: the whole walk draws from one bag (`DaySpec::walk_bag()`), a
street draws a set number of marbles, one in every bag but `C`, and so stands that many placed events at most
(`marbles_a_street()`), and every street is drawn before she sets off, in the order the walk names
its streets, each judged among everything drawn before it (`draws_before_she_sets_off()`). The bag is one of `day_spec::ESCAPE_BAGS`,
`day_spec::DEFAULT_ESCAPE_BAG` unless `--escape-bag` names another: 11 army trucks, 8 explosions, 3
vans, 2 roadblocks and 1 empty marble. **The order trucks, explosions, vans, barriers, empty is the
bag's counts, and the escape draws about two full bags** *(inbox #2030 in leafy-yak: "it's the bag count. I would
expect her to draw a couple of full bags during the entire escape", answering what the order of inbox #785 in
minty-lemur means)*: the whole walk draws from one bag that fills again where it holds nothing, and a plan of about
29 streets draws a marble for each street and one for every truck or van it owes on the way, 48 to 80 marbles over the
24 probe seeds (two and a half bags on the median seed, 1.9 to 3.2 over the spread), so every open street but
about one in ten stands its one event *(inbox #2015 in downy-owl: "escape feels really empty right
now -- we need more things and less spaced out")*. The bag's size is the orchestrator's pick, open to the
player: the order is kept strict, so the bag holds at least 3 vans, 2 roadblocks and 1 empty marble, with
explosions and trucks as the order and the trucks to explosions of the older bag `F` (36 to 26) allow, and the
size is the one whose plan draws it two and a half times; the vans and roadblocks a plan draws rise with the bags it
draws, to about seven vans owed and five roadblocks placed (the record striped-puffin has the figures). The
others are what `--escape-bag` plays: bag `A` is the 10, 8, 3, 2 and
9 the escape shipped with, `B` the player's order with the freed marbles spread over the other rows,
`D` the 14, 12, 3, 2 and 1 of the lilac-marten entry, `F` the 36, 26, 3, 2 and 1 whose plan draws less than one
bag, `G` the default with 2 vans and 1 roadblock (11, 8, 2, 1 and 1, which holds as many empty marbles as roadblocks), `C` the bag of `A` drawn twice a street, whose walk
ground keeps the plans of its trial layouts standing, so it stays sound and leaves less room. **A
truck's or a van's marble is the director's to send and is not one of the street's marbles**: the street owes every one it
draws (at most six, `MarbleDrawJob.OWED_A_UNIT_AT_MOST`, which binds about once a plan), laid nowhere in it, and draws on, so it
stands its one placed event whenever the bag holds a row that fits, the plan keeps the truck or van with no
place (`DaySpec::hands_the_director()`, `MarbleDraw`), and the event director, handed
`DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN`, owes her one for each, sent ahead of her as she
walks as a day's convoy is, at the escape's own pace (below); it sends nothing else of an ordinary
day's rows. The plan names
only the streets its two chains run along, so every truck's and van's marble is on a street of her routes (her
two ways out together; once she takes one exit the other chain's streets are off her walk, where
nothing stands and nothing vanishes); the barrier trucks that seal the
streets off her walk are the seals and stay placed. Any other row's marble
stands on the location of the street that takes it, under every placement rule below, the rest
of the street empty; an empty marble leaves the street with nothing. **A marble the street's
rules refuse stays in the bag**, and the street draws again among the marbles left
(`ViewBag.draw()`), so a danger one street cannot hold is met on a later one. The four rows are
in the player's order of how many. The empty marbles are counted apart: with a refused marble
staying in the bag, they are what leaves a street with nothing, and their count holds the share
of streets that stand nothing: with one empty marble a bag and two and a half bags drawn, about one street in ten. The bag has its own stream off the plan's
seed, so a lost section replans the same streets. `tests/probes/escape_winnable.gd` prints
what the plan stands and walks the game's own plan with the game's own walker (`RouteRig`,
`--start-escape city --route tunnel`). **That walker is a plain one**: it does not play the lure, so the
walks it loses are the walks into a posted roadblock band, whose guard charges a straight walker;
a player who lures the guard off, as the next section says, is
not the walker the probe measures. A posted roadblock band on its chain catches it, and the default bag stands 3.3 more roadblocks
and owes the director 4.5 more vans a plan than bag `F`, which draws less than one bag, so it
gets out of fewer walks (the record striped-puffin has the measured walks). **The draw is the day's own**: `EventScheduler.build_day()`
runs the same dawn phases for the escape as for a day, the phases that place the catalogue's
rows find none for a walk with a bag of its own (`DawnContext.catalogue_rows()`), and
`DawnDraw` draws the walk's streets (`DayLocations.along()`, `DayUnits`, `MarbleDraw`) with
every candidate asked of the same rules a day's is (`StreetInvalidation`). **The event director,
which sites the rows of a day's route bag ahead of her as she walks, is started for the walk like
any day's and sends what the spec lets it** (`DaySpec::director_sends()`): the building's section is
`DirectorSends.NOTHING`, so it has no route bag and owes nothing from the plan; the city's is
`DirectorSends.SENT_AHEAD_ROWS_OF_ITS_PLAN`, so its route bag holds the army trucks and vans its plan left
unplaced and nothing else, owed one marble each. Neither section rolls the day-one dog walkers or the
sprinkled charging dog, on day 1 (a direct boot) and on day 14 (a run's escape) alike, since the day's
number decides none of it. **The city hands the director its handouts at its own pace**
(`DaySpec::handout_wait_share()`, `day_spec::ESCAPE_HANDOUT_WAIT_SHARE` of `EventDirector.AHEAD_INTERVAL`'s
wait): the trucks are owed to one walk of about a minute, which a day's pace would leave mostly
unmet. The pace sets how many she meets; where one can come is the convoy's siting above: down the
lane beside her, or down the crossing street at the box ahead of her and round the corner toward
her, past an explosion's crater by the street's other lane, since the crater is one lane wide
(`lane_crater`), and through the box behind her by the way out that goes on, never into a sealed
street. **What she meets is not the order.** The player's order is the bag's counts (inbox #2030 in leafy-yak), and
under the default bag a walk hears more explosions than it meets trucks: owing more trucks or a shorter
handout wait does not change that, where a truck can come being the lanes'. The figures are the record
striped-puffin's. The trucks' noise is what a walk with more trucks costs: more walks end in crying and
fewer get out. Every other danger the escape holds is placed before she sets off.

**The escape's roadblock is passed by luring its guard off.** *(Inbox #771 in minty-lemur: "it should be in a way
that luring away the guard is enough. Right now there are for guards and the player adds
excitement by just being close. Luring away one guard (the challenge) is not enough to make the
obstacle survivable")* Four things make that true:

- **One roadblock a street**, so a crossing is one band and the one guard on her side of it: a
  street draws one marble and holds one of the escape's rows at most, and the notice spacing below
  keeps two bands off neighbouring streets' ends as well, since two notices need 450px. Two bands on a street would stand a couple of tiles apart on the same sidewalk, and luring
  the first one's guard off would leave the second one's posted in her way.
- **The band costs nothing, ever** *(inbox #788 in minty-lemur, asked whether the band should cost nothing in
  the escape manned or not: "No cost at all, ever"; then "band costing nothing should also apply
  to a normal day", "the challenge is the guard not the concrete")*: every roadblock's band, a
  day's as well, has no field strength (`EventCatalogue._roadblock()`'s peak 0) while its
  guards are posted, while he warns and charges, while he walks away, once he is gone and when it
  is streamed back in; and, as any barrier whose guard has gone, it raises no mark over her head
  once he has left. The guard is the danger, warning inside his one radius and charging if she is
  still inside once his warning has run ("Every charger that does not arrive charging warns first"). **And the guard at
  the far post leaves too** *(inbox #771 in minty-lemur, asked whether he should: "He leaves too")*: the frame
  his partner starts to walk away, he walks off from his own post the same way — over walkable
  ground away from her (`EventDeparture.way_out_from()`), at his partner's pace, standing, gone once he is past `tuning::OUT_OF_SIGHT` from her —
  so the band she walks past is unmanned and reads as the barrier it is. He does the same on every
  day *(inbox #788 in minty-lemur, asked whether he should: "Days too")*.
- **One guard at a time, wherever the bands stand.** No two of the escape's roadblocks stand where
  both guards can notice her: their notices, `EventDef::notice_within()` round each band, never overlap, so
  two bands are at least twice the guard's 225px radius, 450px, apart on one street or on two
  (`OneNoticeRule._keeps_its_notice_to_itself()`, a refusal at placement, which the city section's
  spec turns on: `DaySpec::notices_one_at_a_time()`). *(Inbox #771 in minty-lemur: "two
  roadblocks are right next to each other and the second guard is invisible (hidden) until it
  already charges")* Dealing with a band happens inside its guard's notice, so she meets one band
  and its guard at a time, across a junction or a corner as well as along a street, and no guard
  stands behind another band and the guard posted on its far side. **The spacing assumes she turns
  back from a charge**, the answer the lure asks for: a guard who charges is no longer held to his
  notice and comes for her for up to `tuning::PURSUIT_TIME` wherever she runs, so running on past
  his band towards the next one can bring the next guard's notice in with the first still behind
  her. That is the wrong answer to a charge and the spacing is not widened for it; it is a bound
  on two notices, not on a chase.
- **His warning starts with him on the screen**, as every waiting charger's does ("Every charger
  that does not arrive charging warns first"): he notices her only once the whole of his
  raised-hand picture at his post is inside the camera's view, and he charges only if she is still
  inside his radius once his 1.75s warning has run.

So walking straight past a posted band meets his charge and is caught along his street, in both
directions: the warning's 1.75s runs while she walks on, so he charges as she comes level with the
band, sets off round the end of his own band rather than sliding along it, and closes the gap at
51px/s more than her walk, so he reaches her 290 to 410px past the band on a straight street and 50 to 190 where she turns off it
(`tests/probes/escape_roadblock_cost.gd` prints where it catches each walk). **Turning the next corner gets her nothing**: once he is after
her, where no clear line runs to her he walks the way to her round buildings, as day 13's task guard
does (`PursuitSpec::walks_round_buildings()`, `ChaseWay`), so a walker who turns the corner past his
post where his street ends sooner is caught round it *(inbox #1534 in velvet-alpaca: asked whether
she may get away by turning the next corner, "sure, your pick", the pick being that he follows
her)*. His notice, warning, speed and give-up are the row's; only the way he heads changes. Walking
in until his hand goes up, standing
until he charges, running back until he gives up and then walking past costs what the run costs
and nothing more, awake or asleep. `tests/finale_rig.gd` (run by `test_finale_a.gd`, `_b.gd` and `_c.gd`) walks exactly that on every roadblock street of two seeds' plans,
in both directions (it requires every straight walk past a posted guard caught, the walk turning the
first corner it comes to once he charges), walks the turn on a hand-drawn street that ends at a
corner, round a building a chase straight at her loses her behind, and on seed 4216201080 booted from the building through `main.tscn`; it walks
her in at every band from all round it and requires his warning to start in her view and above the
street; `tests/probes/escape_roadblock_cost.gd` prints what each walk costs over more seeds, and
`tests/probes/escape_roadblock_spacing.gd` how many bands a plan stands and how near the nearest
two are.

**The escape offers its rows per street rather than per city, on the day's own ground** — a row
fits a location of the street on the day's answer for the row (`LocationFit`, over
`RowGround.tiles_for()`), since the chains already say which streets exist for it. *(Inbox #785 in
minty-lemur: "does the escape use the same placement rules as the regular game? it doesn't seem
like it does. it should, though.")* So every refusal a day makes of a tile holds here — a closed
tile, a held street, the home block, **a standing street tree's ground** (`docs/CITY.md`, "Street
trees"), the side of the sidewalk a row wants, a corner for a row with a spread, the power
station's front; all but the street the home's front door opens onto, a door the escape never
sets off from (`DaySpec::keeps_the_home_streets_clear()` off; `docs/CITY.md`, "The escape").

What is sited after dawn asks a ground under the same setting. A day's walk carries the day's
own, handed on from dawn (`WalkEvents.ground()`). A scene recipe's walk carries the ground its
rows were placed on. A walk that was handed none gets one `EventsAhead` makes under the walk's
spec (`_ground_of_the_walk()`). So a row placed while she walks keeps the rule the walk was
planned under.
Each candidate then meets the day's own spacing (`StreetInvalidation.room_around()`) and the escape's own refusals
below, and is never offered the ground she starts on.

**Three of a day's rules are not the escape's, each by the player's word** *(inbox #785 in minty-lemur, asked
which of them the escape keeps: "Don't apply" for the calm, "Keep the escape's rules" for the home's
streets and the caps)*, each a setting of the city section's spec
(`DaySpec::keeps_the_unused_calm_clean()` and `keeps_the_home_streets_clear()` turned off, and the walk's own bag, `walk_bag()`, filled):

- **The calm a day leaves alone** (`CalmAreas::unused_ground()`: nothing's field may reach a calm
  area she has not used yet). The escape is the climax and the chains pass a calm area at every
  stop, so the rule would clear the streets round every stop: about a third of the trucks, a sixth
  of the vans and over half the bursts would go.
- **The home's streets.** A day places nothing on the street the front door opens onto and holds
  the streets round the home block, because she sets off from that door. The escape sets off from
  the service exit on the side of the block (`docs/CITY.md`, "The escape"), and that exit opens onto
  one of the streets round the home block, so holding them would empty the street she starts on.
- **The bags and the day's own rows**: a day's unit draws from a fresh bag of its view's fill until
  its room is spoken for, no cap across the day, and the dawn owes her the day's moments at their
  caps; the escape's streets each draw one marble from the walk's one bag, no cap across the walk,
  and the catalogue's rows are not the escape's (above).

**And the ground she is put down on is refused to everything that could already be reaching her**
(`EventScheduler.clearance_around_her`), because *"the spawning shouldn't be a check. the pathing
should start from the position. then obstacles can never happen."* Two reaches, and the wider one
wins: a row with a body keeps her body plus its body clear, and a lethal row keeps its whole
**outer radius** clear — the radius `EventManager` raises the doubled exclamation mark over,
because it is what the telegraph contract promises her time to walk out of, and a lethal row
placed inside it has spent her notice before she has taken a step. Both carry half a tile on top, or
how far the row's body can stand from the middle of its tile where that is more
(`EventDef::stands_off_its_tile_by()`). Refused at
the candidate loop, never moved afterwards. A day keeps it too, from where she steps out of her door
("The contract is per event, and the player experiences the sum").

**And no street of the walk is closed by what stands on it.** *(Inbox #747: "roadblocks currently
are impossible to get past. one sidewalk must be open if they're en-route.")* On a day the
placement rules keep the bodies off the route; in the escape they stand on it, so each candidate is
refused when, with the seals and everything already planned whose reach touches the street, it
would leave neither sidewalk of a chain street walkable from end to end
(`WalkGround::leaves_a_sidewalk_open()`, which asks the day's own
`closes_a_walked_sidewalk_band()` of both bands), or when the ground around it would no longer join
up everything it joined without it (`WalkGround::keeps_the_walk_joined()`, the day's line rule at a
junction asked of a box round the placement, its whole rim the arms) — which is what keeps an alley's mouth
in the middle of a block open as well as the street it opens onto. The bodies are counted as they
stand for the whole walk and at the body they have: the roadblock's band
after its guard has gone, a burst at the crater it leaves, each recentred and laid along the street
the way a live event's body (`EventBody`) builds it, and the seals with them. **The ground a
deadly row's catch shuts where it holds its place is counted as ground she cannot cross**, as
well as the body under it (`walk_ground::held_by()`, `EventDef::catch_shuts_within()`), since a
sidewalk left open past a body but inside its catch is a walk that ends the section. A car that
drives, the escape's unmarked van included, moves and so closes no ground. A pursuer's post counts, since he notices her before she
could come within his catch, and the hunting roadblock's guard catches inside his band, so a
roadblock counts at its band. A refused candidate is never a fallback, so a street with no such
ground simply carries one fewer. The rule is one class
(`WalkGround`), stated over the walk it is handed (`RouteSource`), which any spec that keeps the
walk open (`DaySpec::keeps_her_walk_open()`, the city section's) has the judge ask; a day keeps its
routes through its corridor's own rules instead.

| id | kind | where | Behaviour |
| --- | --- | --- | --- |
| `finale_explosion` | SCRIPTED | the chains' carriageways, and once a beat indoors | The bang she hears and does not see *(minty-lemur #785, the player: explosions off screen with a warning sign showing the explosion; craters already there when she walks toward them)*. **Set off by a place, under its badge** (`EventDraft::set_off_within()`, `SetOffWatch`): the plan the escape's bag puts on the road is not in the world until she comes within about 1045px of it (`SetOffWatch`: out of her sight however far her view leads her, and as far again as the view can come in its badge; never less than `event_catalogue::FINALE_EXPLOSION_SET_OFF_WITHIN`, its field's 520px reach and as far again as she runs in its badge and its bang, so heading straight at it, at a walk or a run, she hears none of its bang); then its screen-edge badge goes up, the mushroom cloud (`art/events/explosion.svg`, `Look::Explosion`, drawn only in the badge, `LookSpec::drawn_only_in_its_badge()`), pointing at it for `tuning::WARNING_ALONE_MAX`, and once that has run it goes off there, its telegraph spent, **only while everything it puts on the screen there, the crater it leaves included, is out of her sight** (`EventFootprints.footprint_of()`). It comes all at once (`EventDef::comes_all_at_once()`), so the badge is the whole of its notice: its badge goes up only where her running for the whole of it cannot bring the place into her sight (`SetOffWatch`), so it never comes down without its bang, and it is badged though it is neither lethal nor fast, the player's explicit ask (`EventDef::announces_its_coming()`). Its fairness is its badge's: the flat second a warning first owes. **The crater comes as it goes off** (`Aftermath::then()`, `EventStreaming.set_off()`), on the tick its place was found out of her sight, so a crater she walks toward stands before she can see it; it is `lane_crater`, one lane of the street wide. **The sky lights up as it goes off** (`LookSpec::flashing_as_it_goes_off()`, `BlastLight`, `FlashRhythm`): the city's light lifted toward the blast's, with fainter far flashes between, never more than three in a second, and her view shaken a little by the share of its strength that lands on her (`ViewShake`). Peak 24 over a 300–520px band, for 1.2s. Not lethal: *the danger is always noise*. Craters stand from the section's start only as the escape's seals (`SealPlanner`); every other crater is an explosion's that went off earlier in her walk. **Indoors it is the explosion outside** (`EventCatalogue::explosion_outside()`): the same field without its crater, neither set off by a place nor warned first, coming every `event_catalogue::FINALE_EXPLOSION_INTERVAL` where she stands with its notice already over, no wall stopping it (the field passes walls), and every hallway window lit as it comes; none comes while she is on the right stairs with the masked man after her (`EventPlan::stay_off()`). |
| `lane_crater` | SCRIPTED | wherever a burst went off | What an explosion leaves in the road, for the rest of the sequence (`duration` 0): a hole one lane wide (`art/props/impact_crater_1x1.svg`, 32px). Silent and solid, with `barricade`'s own radii; `obstructs_within()` 16, half the picture, so the ground she cannot walk on is exactly the hole she can see. A burst stands on a road tile's centre, the middle of one lane, so the crater covers that lane's tile and no other: **the other lane stays a car's**, and a truck sent down her street drives round the hole by it (`WayOn::driven()`), where a crater across the whole road would refuse every truck for the streets either side of it *(minty-lemur #785: trucks first among what she meets in the escape; PLAYTEST-50 5: craters of 1x1, 2x2 and 3x3 tiles)*. She walks round it as round any body. |
| `impact_crater` | SCRIPTED | across the streets the escape seals | The 2x2 crater, for the rest of the sequence (`duration` 0): one of the escape's four seal pictures, where `SealPlanner._hard_positions` spaces three of them across a street, and no truck drives there. Silent and solid, with `barricade`'s own radii; `obstructs_within()` 32 against a 64px picture, so the ground she cannot walk on is exactly the hole she can see. No `aftermath.scar_id()`: the escape is the last thing in a run, so there is nothing for a scar to persist into. |
| `masked_pursuer` | SCRIPTED | the stairwell the fire did not close | A masked man running down the stairs after her *(inbox #2568 in frosty-elk, the player: "second you enter in the middle and the man chases from the top floor")*. **Mobile, not a pursuer (`EventDef::pursues()`)**: he runs a line (`InteriorMapPlan.run_down_the_stairs()`), from the top flight past the doorway she comes out of to the lobby's landing, and a flight leaves no room beside it, so the answer is speed: **she has to run to the lobby's door** *(inbox #764 in minty-lemur, the player: "player should have to run to the door")*. A pursuer would be shaken off by a third of a second of running (`tuning::PURSUIT_SHAKEN_OFF`), halfway down the first flight. He runs at the pace of everybody who chases her on foot (`tuning::PURSUER_SPEED`, 175.5px/s) against her walk of 124 and her run of 227; lethal within 23.5px of her (`EventDef::lethal_reach()`, `event_catalogue::MASKED_PURSUER_CATCH`, inside the 28px core his field shares with the roadblock's guard), wider than the 11.5px of play she has either side of a flight's middle, so nobody stands aside; no body, like everything mobile. **Her step onto the first floor's door to his stairs sends him** (`EventPlan::come_whenever_she_steps_on()`, `SetOffWatch`): his badge goes up on that tick, and 0.22s later (`event_catalogue::MASKED_PURSUER_BADGE_ALONE`), before the door has put her down where she would see him appear, he comes into the world on the first steps of the top flight (`BuildingPlan.PURSUER_STARTS_DOWN`), running. That door puts her down on the landing, 58px below its doorway (`InteriorMapPlan.comes_out_at()`), and as the picture of his stairs is there, before which she cannot set off (`Stroller.come_out_of_a_door()`), he is on the flight above her, in her view, about 165px away. The warning he owes is his badge's time and what he then runs, counted from the straight line between where he starts and where she is put down (`event_catalogue::MASKED_PURSUER_STARTS_WITHIN`, 264.5px, `EventDef::warning_time()`). **A runner who stands no longer than 0.6s first gets through on every stick from straight left to 80 degrees below it, and a walker gets away only by holding her way as the picture appears, by a few px**: docs/MECHANICS.md, "She has to run to the door", says how long that is and what sets it, `tests/probes/escape_stairwell_guard_trigger.gd` measures it and `tests/test_interior_masked_man.gd` holds both ends. **There is no waiting him out**: his line passes within his catch of the doorway and of every corner of its landing, and each step onto the door sends a fresh one from the top, the last one let go of out of her sight (`EventStreaming.let_go_of_the_last()`). His badge is up from the tick he comes until he is in her view (`BadgeModel`; `tests/test_interior_masked_man.gd`, `tests/test_badge_model.gd`). Drawn as the modelled guard, running from the tick he exists, turned to face where he is heading, the way a heated roadblock's guard charges in; his warning is his badge *(inbox #764 in minty-lemur, the player: an event that does not spawn already charging always needs a warning)*. His charging counter on the page is `masked-pursuer-*` (docs/TELEMETRY.md). |
| `basement_steam` | SCRIPTED | a fixed vent on the basement corridor | One blow of a vent that stands on a timer, and one sees at any moment which part of it it is at: wisps coming up while it warns, the cloud from wall to wall while it blows, and its last puffs, off the grate within a glance of the way being open and gone well before the next wisps, so that the bare grate is seen between two blows of every vent (`SteamLook`, from the time its vent rests, `EventPlan::rests_for()`). **It is a gate, not a lane to thread**: it stands on a cell where the basement corridor is **one tile wide** (`InteriorMap.BASEMENT_NARROWS` — the two jogs between its bands and one narrowing laid across the middle band), so her centre is held 30px out where the walls leave it 16px of play — there is no way past a vent that is blowing, and the answer is waiting rather than aiming. A vent in a two-row band leaves her the far row whichever row it stands on, which is why all three stand in the narrow stretches; each is a cell the walk to the exit cannot go round, checked by taking it out of the map. **The notice is what makes that fair, and `BodySpec::once_it_starts()` is what makes the notice worth anything**: the body goes down at the end of the telegraph rather than with the instance, and is withheld for as long as she is standing in the footprint, so a vent never closes around her. 25 over a 24–90px band, pulsing every 4s, for `event_catalogue::FINALE_STEAM_BLOWS_FOR`, which costs one blow 40 to 50 points awake (44, or 24 asleep) at the 30px a vent holds her out *(inbox #747: "steam should be 40 to 50")*; the pocket between two vents, shut at both ends, stays under the meter (`tests/test_interior.gd` measures both). The building places the vents themselves (`BuildingPlan`) — one plan on each narrow, each coming again on a period of its own out of `BuildingPlan.FINALE_STEAM_PERIODS` (`EventPlan::comes_again_every()`) — so each blow is one of these; between blows there is no instance at all, so a vent that is off costs nothing. **Its floor grate is there the whole time**, in the room's own picture (`BuildingRooms`), so the gate is in sight before it shuts and she times it from the corner rather than finding it by its notice. She walks over it between blows, and the cloud rises out of it. |

## Permanent marks

`aftermath.scar_id()` records an event's position in `run.attempt_spend().scars()`, and the scheduler places that
event again on every **later day of the run**. The building the day-3 fire caught is still
drawn burnt on that corner on day 12, never repaired. This is most of how the escalation is told — the city remembers, and
the route you memorised on day 2 stops existing.

## Keeping a late day walkable

From Act II several events physically close streets, and from Act IV the seals close every
street off the day's routes. Any combination that seals the home off from every park makes the day
unwinnable in a way the player cannot see coming, so **no body is placed that could close one of
the day's routes**, and the routes run to the calm. Nothing floods the city to see whether a route
is still open: a route cannot be closed to begin with (gray-dolphin #1173). Every placement a day
judges, at dawn or on her walk, is asked the day's route rules (`StreetInvalidation`) against
everything already down, the seals and the region wall's bodies included. On a street, her line is
followed from a route's junction box onto the sidewalks she walks to it and from it, flooded as one
piece of ground (`RouteLineRule`), the sidewalk she walks keeps a line with room for her
(`RouteSidewalkRule`), and nothing stands in the open end of a pacing beat (`PacingOpeningRule`).
Off the streets, on a park cut or a square, no obstructing body's disc and no counted
row's line reach covers a tile a route runs along (`RouteGroundRule`), which is stricter than asking
for a way round: a body or a cost never stands on a route tile there even where a detour exists.
And on a day's walk, a street of her routes never has both its sidewalks closed by bodies a draw
put on them (`OneSidewalkOpenRule`). Hard-fail events count
as bodies for both, by the ground their catch shuts where they hold their place: a firefight in
progress is not something you walk through to reach the park behind it. The hunting roadblock's
catch lies inside its band, so the one-sidewalk rule reads every row at `blocking_radius()` with no
exception for the roadblock (`docs/CITY.md`, "A street of her routes keeps one sidewalk past its
bodies"). The run's scars and the park spoilers are asked `RouteGroundRule` with a street's route tiles counted too,
and the street she starts on, every route's first stretch, which the tree does not carry, and the two line
questions (`RouteLineRule`, `WayAcrossRule`; inbox #2139 in curly-bison) among what is placed and stands:
a barricade the run left across a route's sidewalk or across her own street, or one that takes her line or a way
across the street, is not stood that day, and a spoiler whose body would is stood on the nearest tile of its own
cell of the park that it does not, and a cell with no such tile stands without one: a used park is shut by the
events placed in it (PLAYTEST-140 8), and where the two meet, a cell the rule leaves no tile loses its spoiler.
Everything placed in a park, a spoiler and a row a unit draws alike, is asked `ParkGroundRule` as well: her way
(`ParkLayout::HER_WAY`) past everything solid that stands there (the fountain, statue or bed in its middle, benches, trash cans, flower beds), clear of
a lamp's foot, and ground where no tree, fountain or statue hides somebody standing there. A drawn row takes another tile or
another part of the same park; a spoiler whose cell has no such ground stands on the nearest free ground of the park outside it that does, and with only hidden
ground left in the park it takes the tile hidden least. Two spoilers of one park stand 64 px apart or more (`EventScheduler.EVENT_SPACING_ANY`), so a
cell whose only free tiles lie beside a neighbor's thing goes without.
Nothing is dropped after planning, so the day is never illegal on the way. A walk's sitings (the dusk fire, day 6's
second man shouting and day 7's second van, day 11's added mast and the rest) and an authored scene's row are asked the same rules.
The escape's draw asks none of the route rules, since its walk grows no corridor
(`RouteSource.corridor()`), and its walk is kept open by its own rule (`WalkOpenRule`).
`tests/probes/walk_rows.gd` counts the route tiles home no longer reaches after the dawn and after
a walk, which the rules make none.

**On the three days the resistance sends her to one narrow place** — day 9's region door, day
12's swing, the power station's front door on the last night — the day's routes run to that place
too, so the same rule keeps one tile of it reached. `docs/CITY.md`, "Guarantees", has the whole of
it.

## The emission model

An event never pushes a value at the baby. Each frame the baby asks the world for the total
stimulus at its position, and the world sums `contribution_at()` over every live source — an
event's is the `ExcitementSource` it composes (`EventExcitement`), over the field the instance
states:

```gdscript
# EventInstance: the field alone, no wall asked
func field_at(world_position: Vector2, intensity_override: float, velocity_override: Vector2) -> float:
    ...  # finished or leaving: zero; a flock sums its birds
    var velocity := velocity_override if velocity_override != Vector2.INF else travel_velocity()
    return def.emission_at_distance(_field_distance(world_position, velocity), intensity)

# ExcitementSource: what she is charged, the wall asked only of a positive field
func contribution_at(at: Vector2) -> float:
    var field := _field(at)  # an event's is field_at(), cached on its age
    return 0.0 if field > 0.0 and _walled_off_now(body.global_position, at) else field
```

A source further from the point than `EventDef::silent_beyond()` answers zero before any of that is
read: the body's reach, plus the widest radius the field reads and one pixel more divided by
`1 − tuning::FIELD_ECCENTRICITY_MAX` (0.5, the most a moving field's forward stretch shrinks a
distance), so nothing it skips could have charged her. The radius is stretched, the body's reach is
not: the steam's `silent_beyond()` is 198px, not 212px. A flock and a guard leaving his barrier,
whose fields are not centred on the node, always work it out.

Because it is a pure query there is no ordering to get wrong, events compose by simple
addition, and an instance can be tested without a scene.

**Nothing reaches her through a building.** *(plaid-wombat, inbox #554: "Excitement should not go
through any wall but it's not straightforward. If the player is partially in a wall they should
not be protected so the blocking should happen in the middle of the wall (or one tile deep)"; and
inbox #568: "half a tile was only supposed to be done if the wall is only one tile wide otherwise it
should be one tile".)* A field is zero wherever the straight line from the source to her reaches a
tile (`tuning::WALL_SHIELD_DEPTH`) into a building thicker than one tile, or the middle of a wall
only one tile thick (`tuning::THIN_WALL_SHIELD_DEPTH`, half a tile), measured from the nearest open
ground — `CityMap.wall_between()`. Thick or thin is decided tile by tile: a building tile is part of
something thicker when one of its corners is a point where four building tiles meet, and otherwise
it is part of a one-tile wall, the bend of an L of them included. Every source asks it, the crowd's
walkers and cars too (`CrowdExcitement`, through the same `ExcitementSource.contribution_at()`), horn and bump jolts included. A line across
a one-tile wall is blocked at its middle, square or slanted, except within half a tile of an open
end of the wall. A building two tiles thick has its points a tile in only along its middle line, so
it blocks a line across it only away from its ends: within a tile of an open end a line straight
through 64px of building passes, and a building two tiles square blocks only a line through its very
centre — the ends as the player described them *(bouncy-kestrel, inbox #568: "Near the end of the
building the same spacing is used so a 2x8 building has a 6 unit long line through its middle")*.
A line that clips a corner, runs along a face or crosses only a building's outer tile blocks
nothing; and half a tile is over the pram's own body radius, so her body poking into a wall's edge
shields her from nothing. The line runs from the source's own node — a flock's centre, a shaped
row's middle — to her centre, and is asked only once the field is positive. It is the deeper test
beside the pursuer's catch, which refuses a line that touches a building at all (`CityMap.clear_line()`,
"Running that matters" in docs/MECHANICS.md). **The meter, the halo and the caret read the same
answer**: the meter's sum and the halo's pick both call `contribution_at()`, and the caret's
projection asks the wall between where the two bodies will be at each step, so a car about to come
out from behind a building expects what it will land once it is out. **Indoors the building's own
walls answer it**: every source there stands on the building's map (`InteriorMapPlan`, a
`WorldMap`), open where she may stand, and `WorldMap::wall_between()` answers it at the same depths,
so the solid between two flights of a stairwell stops the masked man's field as a building stops a
busker's. The one source indoors no wall stops is the explosion outside (`FieldSpec::through_walls()`, asked as `passes_walls()`),
whose instance stands where she is for a bang that has already come through the walls to reach
her. A rig's row on open ground (`WorldMap.open_ground()`) is blocked by nothing. `docs/COSTS.md`
prices a row with nothing between, so a route past buildings pays less than the sum of its rows'
table prices.

**A row may carry a second, louder part close in, and one does.** The field's core rate and
core reach are a core: the same curve over a shorter band, and the row emits **the larger** of
the core and the field at every distance, so a core only ever adds and only ever inside itself.
`leaf_blower` is the row it exists for — past the core's reach it is a busker, number for number, and
inside it, it is a wall. Every other row leaves both at zero and is one field as before. **A core
answers a body standing still at the inner radius, not a pass at `tuning::WALK_SPEED`**: at walking
speed a body crosses even a wide core in a fraction of a second, so a core buys little against a
pass measured that way — see `homeless_yeller`'s own entry above for the row this ruled out.

**`EventDef::emission_at_distance()` is the one place the two parts are put together**, and
everything that prices this row goes through it: the cost table below, the placement rules that
read what a row denies, and `contribution_at()` above, which is what the baby is actually charged.
The instance hands it `current_intensity()` rather than the catalogued peak, so **the telegraph and
the pulse damp the core by the same fraction they damp the field by** — a leaf blower between
bursts is a quarter of a wall inside a quarter of a busker, not a full wall inside a quiet field.
A row with no core comes back as `field::falloff` on its own field and nothing else, bit for bit;
no suite walks the catalogue to hold that.

**The field is the Minkowski sum of the body and a kernel.** `field::falloff()` is still the one
arithmetic home and still prices a plain distance `d` — what changed is what `d` means.
`GroundShape::field_distance()` supplies it: `distance_to_spine()` in the emitter's own frame for
a stationary body (a point's field is exactly the circle it always was; a segment's is a capsule
about the spine, so the inner and outer radii mean distance *from the spine*, not from the
centre), or `eccentric_distance()` for a moving one — a conic with the emitter at one focus rather
than at the centre, per the player's own *"the entity itself lives in one of the focus points"*.
`GroundShape::eccentric_distance()`'s docstring carries the polar form and the derivation;
`field::eccentricity()` turns a speed into the conic's own eccentricity, capped at
`FIELD_ECCENTRICITY_MAX` so nothing flattens to a line.

**The ellipse keeps the resting disc's own width, and motion only adds reach ahead of it.**
*(2026-09-10, playtest 55: "while the car moves the field gets narrower and oval -- this is good
but when the car stops it becomes round and bigger? this is counter intuitive. the stretching
should retain the area so an unstretched car field should be the same width with shorter
height" — and, asked to choose between retaining the area and retaining the width, "if anything
the moving size should be bigger than the rest size since moving causes more excitement.")* So the
boundary at the catalogued radius `R` is `r(θ) = R / (1 − e·cosθ)`: exactly `R` abeam whatever the
speed, `R · field::scale(e)` (`R/(1−e)`) dead ahead, `R/(1+e)` behind. `field::scale()` is the
one function that states the growth, beside `field::eccentricity()` itself; a car at `CAR_SPEED.x`
(130px/s) sits at `e` = 0.26, forward reach 1.35R and rear 0.79R, and the eccentricity cap
(`FIELD_ECCENTRICITY_MAX` 0.5) holds every field in the game to at most twice its own catalogued
radius ahead of itself — `FIELD_ECCENTRICITY_SPEED` is chosen so nothing catalogued reaches it: the
fastest mobile row sits at 0.48.

**Moving objects are points.** The two kernels compose — body ⊕ disc standing still, point ⊕
ellipse moving — without ever building the general capsule-and-ellipse sum, because everything that
moves in the catalogue is small enough to be a point already: the cat, the loose dog, the cyclist, a
flock's own birds and every pursuer. The one emitting segment that moves is the patrol car, whose
body reaches 21px from its centre, inside its own 44px core, so priced from its centre while it moves its field loses
none of the body; standing, it is priced from its capsule like any segment
(`tests/test_shapes.gd` holds the body inside the core as a regression guard). `CrowdAgent`'s walkers and cars
are the same — always points in field terms, moving or not, off `velocity()` rather than a shape of
their own — which is what keeps a car's horn jolt and a walker's bump jolt reading as the same
source being louder rather than a second falloff with its own idea of where the source is.

The debug view's fields layer (`DebugLayers`, `1`) traces the exact boundary
`GroundShape::field_outline()` computes from the same arithmetic, cut wherever a wall keeps the field
from that point (the line from the emitter's own node, asked of its own `wall_grid()`, in pieces of
at most `DebugLayers.CUT_PIECE`, 8px), so a screenshot of a field agrees with what the meter does,
behind a building or in the open, to within one piece —
see docs/TELEMETRY.md, "The debug view".

The lookup is a **linear scan**, not a spatial hash. A late day has around 26 events
instantiated at once — the whole day is four times that, but only what is inside
`EVENT_STREAM_RADIUS` exists as a node — and 26 distance checks per physics frame is nothing,
while a hash would be more code with more ways to be subtly wrong. Revisit if an act ever wants
hundreds of live sources at once; the streaming radius is what decides that, not the bags.

## Telegraph contract

Every event must satisfy, at authoring time:

```
telegraphs_for() × WALK_SPEED >= outer − inner
```

i.e. *a player walking at normal pace, standing at the edge of the danger zone the instant
the event becomes visible, can get clear before it hurts.* lethal events get double
that margin. This is asserted in `Tuning.validate_event()`; a violation is a bug, not a
difficulty setting, and `tests/test_events_catalogue.gd` checks the whole catalogue.

**It governs in-world telegraphs even without a coming warning** (see "What telegraphs").
The cat, the waiting mouse and flock, and the patrol retain their validation. The loose dog is
met with its telegraph already spent and has none to hold to a floor.

**For a row warned of before it exists, the instant it becomes visible is its badge**, and what is
held against the minimum is the whole warning, from the badge to the earliest it can reach her —
`EventDef::warning_time()`: its badge alone (`EventDef::warned_for()`, at most
`tuning::WARNING_ALONE_MAX`), with nothing in the world, plus the time it takes from where it is
created closest (`offscreen::min_boundary()`, just off screen on the view's short axis) to
reach her walking into it, at its lethal reach for a lethal row and its field's forward reach
for any other. For every other row it is `telegraphs_for()`, the time between appearing and being at
full strength.

**And the minimum it is held to is flat: `tuning::OFFSCREEN_WARNING_MIN`, a second**, not worked out
from its field or its speed. *(PLAYTEST-145: "to a human 100ms feels instant, 1s is time needed to
react to something" · "the 2.9 is not important"; busy-quail, inbox #569: "1s warning should be
enough -- there is enough screen space to cross".)* `EventDef::minimum_telegraph()` answers it for
every non-pursuer warned of before it exists — the cyclist, the fire engine and day
13's column — and `Tuning.validate_warning()` checks it; a pursuer is held to `validate_pursuit`, and
every other row keeps the minimum its field sets. A field-derived floor is the walk out of a field,
and a thing warned first has no field to walk out of until it exists, while its place follows her
all through the badge. The cyclist's second of badge is then 0.51s from 180px out to his 33px reach
at 289px/s of closing; the fire engine's field and the column's already reach her
where they are created, so their second is the whole of their warning.

**`EventKind::Ambient` events are exempt**, and have to be: each stands from dawn where its own source puts
it, never drawn from a bag, so there is no moment at which it appears and nothing to warn about. The player
learns where the playgrounds are on day 1 and that knowledge holds for the whole run, which
is the point of a city that does not change. The squirrels are the one ambient row that ends,
and they are exempt on the same ground: they stand from dawn and never appear, and they charge,
obstruct and end nothing. What binds them is that nothing vanishes while she is looking at it:
they leave by the ordinary departure, away from her and out of sight.

**The contract is stated over the spine-measured band and the row's own forward reach**, which is
larger than the catalogued outer radius for anything that moves. `outer radius − inner radius` is
a band width, and subtracting a segment's spine half-length from both radii (see "Solid things
are solid") leaves that width untouched; every emitting segment row but the patrol car is
stationary, so its own forward reach never grows past its spine half-length plus its outer
radius, and the patrol car's moving field is priced from its centre as a point's is. For a moving
point — a cat, a dog, a cyclist, a pursuer — the escape she is owed is stated over `outer radius
· Field.scale(e)` (a full forward-reach clearance for a row faster than a walk) or `(outer radius
− inner radius) · Field.scale(e)` (a band clearance for a slower one), `e` from the row's own
route speed (`RouteSpec::speed()`) or `PursuitSpec::speed()`: `tuning::required_telegraph_time()`
and `Tuning.validate_pursuit()` are the two places this is stated, and every row in the catalogue
whose forward reach grew past what its telegraph already bought had its `telegraphs_for()`
re-derived — never its radii — to the new minimum plus the margin it already carried. What
changes for a "how far" rule that reads the outer radius alone rather than a band width — the
lethal clearance a placement keeps, the streaming radius, `expected_impact_at()`'s early-out — is
`EventDef::field_reach()`: a segment's along-axis reach unchanged, or a moving point's own forward
reach.

### The contract is per event, and the player experiences the sum

`validate_event()` checks each row in isolation. At one event per block the outer radii routinely
overlap — `firefight` alone reaches 374px against a block period of 624px up the screen and 608px across it — so **walking out of one
field can mean walking into another**, and nothing in the catalogue can see that. This is how the
density breaks quietly, and which half of it is a problem is worth being exact about:

- For a row that only costs points, it is **not** a violation. She got clear of the thing she was
  told to get clear of; the next field costs her the meter, which is exactly what a dense street is
  supposed to do. This is the density working.
- For a row that **ends the day** it is a real breach, because the escape she was offered would
  have walked her into a death she never had a telegraph for.

So the rule the scheduler enforces at placement is: **nothing else happens inside a lethal
event's field.** A lethal event keeps its whole outer radius clear of every other event,
and it is the one spacing rule with no fallback — a firefight that cannot find room is simply
not placed. `tests/test_masts.gd` holds one case of it (a queued mast is never generated inside a
planned lethal field) and `tests/test_events_costs.gd` holds who is exempt. **No suite walks a
planned day for the rule, because a walk would find no field to ask.** `EventScheduler.role_for()`
gives a lethal row placed on a tile the `BlockerRole::Wall` role unless the row is a one-shot, a scenery row or
an ambient one (the last two keep the role `NONE`, as does a plan built without `give_role()`),
a wall is exempt (below), and the catalogue's one one-shot, the burning building, is not lethal;
the one lethal row in a day's plan outside a wall and pursuit is the cyclist, which the director
sends at her and no dawn or unit places. **What is already placed near his route is lived with**
(inbox #1836 in crisp-hedgehog): what is drawn appears, and the only lever is not to draw something new where it is not
allowed, so the director never refuses him for a placed plan, and nothing drawn is refused, withdrawn
or held back because of him. The city is a board of slots, each unknown until it is drawn and drawn
once (`UnitDraw`); a slot the dawn, the tutorial route's phase or a walk drawn whole before she sets
off (`DaySpec::draws_before_she_sets_off()`) decided is already filled. Only a slot still
unknown draws while she walks, so no draw is made to wait for him or to keep out of his way. A row a dawn phase or a unit places whose plan keeps its
field clear (`EventPlan::keeps_its_field_clear()`: it ends the day, is not a wall and does not
pursue) adds the walk, in `tests/test_events_scheduler.gd`, which holds the planned days.

Two cases are exempt, and both are about the field having no fixed place to keep clear of
anything. **Off the day's corridor**, where the whole point of the ground is that she should not
be on it, so an overlapping lethal field there is the city saying so rather than a fairness
failure — `EventScheduler.role_for` gives such a placement the `BlockerRole::Wall` role, and
`EventPlan::keeps_its_field_clear()` reads that role directly. **A pursuer**, because it follows her rather
than sitting on a tile the day chose, so there is no ground for the rule to be stated about —
`charging_dog`, `alley_robbery`, a hunting `roadblock` and the men a hunting van lets out all carry a
lethal radius with them wherever she is, and `EventPlan::keeps_its_field_clear()` says so by name
rather than leaving it to follow from the `BlockerRole::Wall` case by coincidence.

**The exemptions above are about a field's spacing from other fields, and never about her start.** No lethal row is placed inside the clearance of where she steps out, a waiting pursuer included (the charging dog that stands where it is put until she comes close, exempt from the spacing above, is kept clear of her start like every other row). Where a day puts her down (`CityMap::stepping_out_position()`, just below her door) is handed to every dawn phase that can place a lethal row (`DawnContext.ground_she_starts_on()`: the units' draw `DawnDraw`, the scripted rows `DawnScripted` such as the firefight, and the roadblock phase `DawnRoadblocks`), and to the resistance director, which stands the alley robber a chalk mark sets at dawn from day 6 (`ResistanceDirector._maybe_set_a_trap()`); none is offered a lethal row on the tiles within `EventScheduler.clearance_around_her()` of it. The tutorial, ambient, spoiler, mast and scar phases (`DawnTutorial`, `DawnAmbient`, `DawnSpoilers`, `DawnMasts`, `DawnScars`) place no lethal row and are not handed it. The radius is the whole outer radius and half a tile, the radius the doubled exclamation mark is raised over her at (PLAYTEST-94 9), so no warning shows on her first frame and a player who stands still is not charged. It is refused at the candidate loop, as the escape's is, never moved afterwards, and reaches as far as the row's own radius, which a rule about the tiles beside the home street does not. `tests/test_events_start_clearance.gd` holds it on a hand-drawn map for the charging dog, on a generated day 13 for the firefight and the roadblock, and on every day of several runs started as the game starts one; `tests/test_resistance_traps.gd` holds it for the alley robber, on a door laid where the doorstep rule alone lets him stand.

## What an event actually costs

**[`docs/COSTS.md`](COSTS.md) is the generated, checked-in table**: one line per catalogue row, its
geometry and role, the net rate while walking a fixed distance from it, and the net points from a
real pass at `tuning::WALK_SPEED` — awake and asleep, at fixed distances and offsets identical for
every row. `tools/cost-table.sh` regenerates it from the real `EventDef`/`EventInstance`/`Tuning`
code the game charges with, never a hand-computed copy; `tools/cost-table.sh --check` (wired into
CI) fails and names every row and column that moved when a balance change touched the catalogue or
a decay constant without regenerating it. What follows here is the reasoning the table's own numbers
rest on — regenerate the table itself, do not hand-edit numbers back into it.

**The shape of `field::falloff` is `1−t²`, the one curve every row shares**, so a field
holds three quarters of its intensity at the midpoint of its band. The middle distances are what
cost: the meter has to go substantially up from some way off rather than waiting for contact, and a `(1−t)²` field — a quarter of its intensity at
the midpoint — is one you can stand almost inside for free.

**The integral prices a field, not a route.** Being stopped by a body is a route cost neither
`walk_through_cost()` nor `docs/COSTS.md` counts, and a solid row is one most straight-line walks
cannot actually be made through at all; see "Solid things are solid". It is still the right way to
price a **row**: it is what being close costs.

**A row is priced at the point of its own life she meets it at, and for a `SpawnMode::TowardPlayer` row that
is the moment it is created**, but for the dog walker the director sends ahead of her. A `SpawnMode::Map`
placement was made before she came near it, so by the time she walks up to it the telegraph is
hours over and the pass is the whole field at full strength. A row the director sites down her own
line is warned of before it exists, or created at once where it does not telegraph its coming, and
created just off screen with its telegraph spent, so it meets her at its own intensity from its
first frame; the pass columns of `docs/COSTS.md` are measured from that creation, at the closest it
is ever made (`offscreen::min_boundary()`), and a pulsing one at the point of its beat it is
created at (`EventSpawner.age_when_warned()`). The dog walker the director sends is the row she
would come upon, put just ahead of her, and is created at a point of its bark drawn on the
director's stream, so it is priced as the row she walks up to is, its pass averaged over its bark
("The dog walker, the patrol and the convoy are sent ahead of her").

**Three kinds of row are priced differently from what a straight read of the field would suggest.**
A lethal row's `walk_through_cost()` is notional, because nobody finishes the walk. `car_accident`
is the one row whose body does not span its own field — solid at its two cars and open between them,
so the line it prices is one she can actually walk, which is what "the integral prices a field, not a
route" costs everywhere else. A **flock** (`flock().count()` birds sharing the peak between them and
wheeling inside `flock().spread()` px) breaks the assumption every other row's figure rests on, that *all of
the intensity is at the centre*:

- **Its cost is computed from the birds**, not from one disc. Priced as a disc it reads roughly
  twice its true figure and breaks the running rule on a row that in fact keeps it, which is
  exactly the kind of silent breakage that rule exists to catch. `tests/test_events_costs.gd`
  prices the flock through the same `walk_through_cost()`, so the two cannot drift.
- **The straight line through the middle is not the whole story for it.** Walked against the real
  instance it costs several times as much through the centre as eighty pixels off it, and nothing
  at all at the rim. Every other row falls away gently from the middle; a flock is a hot spot with
  a wide quiet margin, and that gradient is the reason to build it out of eleven sources rather
  than one.

**The ground every one of these rows stands on is a fact the table does not carry**, and it is
large:

- **An ordinary footway is net recovery to walk, and visibly so.** The quietest pavement in the
  city charges 70–120 points of crowd over a forty-second walk against a decay that pays back 240
  — measured over three seeds by `tests/probes/m117_decay.gd`, which is what to run again when a
  rate moves. So an authored row on an ordinary street is very nearly the *whole* of what that
  stretch costs, which is what the table's own figures assume.
- **The middle of a pavement is the cheapest line along it**, by `CrowdLanes::SIDEWALK_LANE_SPREAD`,
  which spreads the walkers off it: an ordinary midline is 56 points per forty seconds.
- **Crossing the main road costs about 25**, and the wait at its lights about 33 more — between them
  a `dog_walker` and a `loose_dog`, and neither is in `docs/COSTS.md` because neither is an event.

That last point is the one to carry: the cost of a route is not only the events on it, and the
*street kind* is a bigger term than most rows in the table. A balance argument that reaches for the
table alone is answering a narrower question than it thinks.

**No cue says which rows carry a caret, because no row does.** The caret is decided in play
from a source's own projected course at wherever she is standing — `expected_impact_at()`
against `tuning::EXPECTED_IMPACT_POINTS`, `will_be_lethal()` for the doubled red — so the same
row reads red on one approach and carries nothing on another, and a stationary row never
carries one at all; see "Showing the danger".

**A pursuer follows, so there is no crossing to price for it and no pass to measure either** — the
same reason `docs/COSTS.md`'s own pass columns are dashed for one. Walking away from a pursuer loses
the day; running away costs 35 points from the lunge and less the sooner it is given. See
`docs/MECHANICS.md`, "Running that matters", for the measured tables.

**Three rows are cheap to walk through by taste, three are priced somewhere else, and every
zero-intensity row is cheap by construction.** `burnt_shell` and the two poster crews —
`poster_crew` against a wall, `poster_crew_square` at a column — are scenery asked to be nearly
free on purpose, and the crews are one decision rather than two: the same field on two kinds of
ground. `chatting_mother` and `checkpoint_hut` are the
**detainers**, whose price is not their field at all: coming close locks her movement and charges
`tuning::CHAT_EXCITEMENT` flat over the hold, so a disc sized to clear the walking decay as well
would be charging the same body twice. `tests/test_events_costs.gd` names both lists, and holds
the detainers to charging their capture instead — an exemption that owes no check of its own is
a way of not being tested.
`construction`, `delivery_van` and `barricade` sit well below zero for a different reason: **a
thing whose whole job is to stand in the way costs route and nothing else**, so a peak of `0.0` or less
is its own blanket exemption — walking "through" a solid body was never a real choice to price, and
the negative figure is what `walk_through_cost()` answers once nothing at the centre is left to
outweigh the walking decay. Everything else — every row that still emits — must be more expensive
to walk through than to walk around, or the correct play is to plough into it. A new zero-cost row
is a decision about what a thing is (a pure obstruction) rather than a number nobody checked; a new
*positive* exemption is the one that still needs naming by hand.

**Running is correct on exactly one row in the catalogue, and every other row is why that is a
threshold rather than a taste.** Running costs `EXCITEMENT_FROM_RUNNING` (14.0/s) *and* collapses
the decay from 6.0/s to 0.5/s, so it is a fixed price per second against a saving that is only ever
the shorter exposure — which means walking wins on every field whose mean emission along the line
sits under about 30/s, and that is every row but `car_accident`. The crash is the one asked to cost
more than half the meter to squeeze past, and no field short enough to be *felt walking up to it*
rather than from down the street can charge that without clearing the threshold. So sprinting past
a crash saves about eleven points of a hundred, and the answer to it is still the route rather than
the run. Making running *necessary* remains a mechanic to build rather than a number to tune: it
needs something running escapes, which is a pursuer.

**And what a *street* costs, which is the question `docs/COSTS.md` does not answer.** An errand — home
to the furthest calm block and back, 7,500px through a real day with the crowd and the events both
running — is walked well inside the meter on an ordinary route, and the same day walked carelessly
straight down a busy pavement loses in seconds. What separates them is the crowd rather than the
catalogue: the breakdown at the moment of a contact reads `crowd 30–44/s` against `events 10–14/s`.

**So the crowd is most of what a street costs, and the events are what make it a decision.** That
ratio is the design working: careless is fatal in seconds, careful is nearly free, and the gap
between them is where the game lives. None of it is in `docs/COSTS.md` — a contact with a pedestrian
lands about 10.8 points of jolt and a car's horn about 8, and neither is in the catalogue at all.
See MECHANICS.md.

**And every row prices walking through one event against walking around it**, which at one event
per block is a move the player rarely has in front of her: going around one is often going through
the next. It stays the right way to price a **row** and it is not a description of what a street
costs.

## Showing the danger

### Audio is never the only channel

This is one case of the wider rule that everything the game tells the player reaches them through at
least two channels that work with the sound off (a picture and words, a colour and a shape, a motion
and a mark), never one alone (inbox #1976 in dotted-heron). That sound is never one of the two is the
orchestrator's reading, open to the player's overturn; the plainer alternative is that sound may be
the second channel as long as the visual alone is sufficient (the cues skill, "Proposed, not asked
for").

**Every cue that will eventually be audio must also exist visually, and the visual must be
sufficient on its own.** Audio reinforces; it never carries. A player with the sound off, or
who cannot hear it, must be able to play the game exactly as well.

This is not an accessibility afterthought bolted onto a sound design — it is the order the
work happens in. The visual channel is built first and judged on its own; audio is added
afterwards as redundancy. Any event whose telegraph only works "because you hear it coming"
is an unfinished event.

The rule has teeth because of the fairness contract: a telegraph the player cannot perceive
is not a telegraph, and `Tuning.validate_event()` cannot tell the difference.

### The visual vocabulary

**No entity is ringed for danger, and that is a standing decision rather than a style.** The
reason is worth keeping rather than merely acting on:

> A ring communicates a falloff radius, which is a number. A silhouette communicates a threat.
> How dangerous a thing is should be visible from looking at *the thing*.

The second half of that is what decided the shape of the vocabulary below. A ring also cannot cover
the field it is drawn for: a crowd agent has no def to ring, so on a normal street a few things
would be ringed, most would not, and nothing would explain the difference. **A cue that marks
everything says nothing**, and every rule below exists to keep the replacement from becoming that.

**One row in the table below draws a ring rather than a circle, and it answers questions the rest
of this vocabulary never had a cue for.** *Asked for no rings and no drawn fields, held since this
vocabulary was written · overturned on 2026-09-07 for the "Entity halo" row only, because the
player asked for exactly this:* "it should use the outline of the sprite. that's why it needs to be
a shader. or draw the sprite in a uniform color multiple times." The reasoning quoted above is about
*danger* — what a thing will do to you — and stays true of every other row here: nothing is ringed
to say how bad it is. The halo answers two different questions instead, one per axis:
*which of these things is charging the meter right now* and *how much has this one actually cost
her.* **It traces each entity's own silhouette rather than any radius drawn from a def.**
*(2026-09-07, the player: "halo meaning only the outline of the object not the influence radius ...
the halo should not extend more than a few pixels beyond the object's outline.")*
`EntityHalo` re-runs the entity's own `draw_body()` at a ring of twelve offsets,
`HALO_MARGIN` (4px) out, so a busker's rim is its own 11px body and a barricade's is its own run of
segments — a shape a circle could never draw for either of them.

**And it re-runs it on every frame the rim is drawn at all, not only while the glow is changing.**
A `_draw()` in Godot is retained: it re-runs when something asks for it and not otherwise, so a rim
traced once is that instant's silhouette until another trace is asked for. The body under a
perfectly steady glow moves all the time — a car changes view as its heading sweeps round a turn, a
flock's birds are somewhere new every frame, a walker swaps gait frame — so the rule is *while
anything is drawn*: at zero alpha nothing is traced, and above it the rim is re-traced every frame
and is always the rim of the body being drawn now. The cost is bounded by the selection rather than
by the crowd, `ExcitementHalo.MAX_SOURCES` (8) rims of twelve re-draws apiece, whatever is happening
on screen.

**A rim exists only while it is lit or fading, and never more than `EntityHalo.RIM_BUDGET` (15) at
once.** The renderer can read the per-rim colour of only sixteen rims at a time, and in a browser a
rim built past that draws nothing at all, with no error, for as long as it lives. So an event or a
walker builds its rim the first time it is picked and gives it back, freed on the spot, once it has
faded out. **No fade is cut short to keep within the budget**, since every change a rim shows eases
(the cues skill, "Both channels ease rather than jump"): when the budget is full of rims still
fading, a newly picked source waits until a block is free and no stronger pick wants it, and its rim
then eases in from nothing like any other. *(2026-10-04, the player: "if we have a limit with number
of halos the selection should be by intensity so only the top k most intensive halos show at any one
time".)* So the blocks go by strength: a pick that still holds a rim, lit or fading, is lit again at
once in the rim it has, and picks with no rim are served strongest first, by what each delivers at
her now, as blocks come back. There is no line, so a weak pick may stay unlit for as long as
stronger ones keep arriving, and no fade is cut short to change that; once the stronger picks stop,
it is lit within one `EntityHalo.FADE_OUT_SECONDS`, and a frame or two. `ExcitementHalo._process()`
has the argument. `EntityHalo`'s class doc has the engine's numbers.

**A field-sized halo, then a circle sized off `obstructs_within()`, were each built and rejected on
screenshots before this one.** The field spanned the row's outer radius (up to 200px against a
640x360 view) and painted most of the frame whatever brightness curve sat on top of it; the circle
fixed the footprint but was still a number's shape rather than the thing's, and a barricade's own
circle read smaller than the barricade the moment a ceiling was tried to stop a busker's from
swallowing the street.

**Brightness and colour both answer "how much has this actually cost her", on two different
curves, and a second played session is what settled that.** *(2026-09-07, the player: "the color
of the halo should be determined by the absolute magnitude with red being strong and light yellow
being weak and the faseout should be by the fraction of its value ... the intensity of the halo
states how far away I am. the color should state how dangerous it is.")* That first answer put
brightness on distance, and the same player overturned it the next session, once magnitude was
being tracked at all: *(2026-09-08: "the transparency shouldn't show distance since distance
actually doesn't matter. only the actual received amount counts ... this frees up transparency for
also encoding magnitude. color and transparency shouldn't be the same number. transparency can be
used to emphasize low values.")* `ExcitementHalo._colour_for()` is linear over `landed()`, pale to
red by forty points; `ExcitementHalo._magnitude_for()` is the same `landed()` on a curve that rises
fast and saturates by fifteen points, so a point or two already reads as a faint rim while colour
is still climbing — transparency carries the low end, colour carries the difference between
fifteen and forty. Both channels ease toward whatever they are last told over
`EntityHalo.FADE_IN_SECONDS` (0.3s) / `FADE_OUT_SECONDS` (0.8s) rather than jumping, *(2026-09-08,
the player: "all changes should transition (hue and transparency) instead of immediately showing
the actual value".)* so a burst brightens and reddens together and drains together rather than
switching on and off.

**Colour is points that actually reached the meter, traced from the meter's own sum rather than
recomputed.** *(2026-09-08, the player: "don't derive it from the source numbers but trace an
increase in excitement back to its constituents. if a honking car caused 35 excitement to the
player that's the number that informs the color of the halo. with 1/3 of the bar that's pretty
red already".)* `Baby._update_excitement()` is where the meter is fed, so it is where the
attribution happens: `WorldContext.excitement_sources_at()` returns every live source's own share
of what is about to land, and each one's `accumulate_landed()` gets exactly that share —
sensitivity included — rather than the halo pass recomputing anything from `contribution_at()` on
its own. `ExcitementHalo._colour_for()` is a pale-to-red ramp (`palette::HALO_WEAK` to
`palette::HALO_STRONG`) over `landed()`, a true five-second sliding sum of those shares — not a
decayed average, so a 35-point burst reads as 35 for the whole window and then drops — saturating
at `tuning::EXPECTED_IMPACT_POINTS` (40 of the 100-point bar, the same line the caret goes amber at
read the other way round). A protest she skirted the edge of and a protest she walked through are
the same row and correctly different colours.
`SourceRim.set_strength()`, which `ExcitementHalo` calls once a frame on each source's rim, is what
carries both numbers to the shader. `.claude/skills/cues/SKILL.md`, "A glow, not a field" is the narrow version
of this exception, kept narrow enough to still refuse the next ring somebody wants.

**The light a lit lamp of a street or a park lays on the ground is not a row of this vocabulary.** It says nothing
about what anything costs her: it is the same at every lamp, never moves, and lies under every halo and
mark (docs/CITY.md, "A street lamp stands at one corner"; the cues skill, "A lamp shines, and says
nothing").

**The candidate set is every live event and the whole crowd — every walker and every car, not
only a startled body, less a walker who could answer nothing this frame (below).**
*(2026-09-08, the player: "a busy street is noisy because of cars and a
busy sidewalk is noisy because of people ... that will allow us to attribute the source
exactly".)* The tabled question this answers — "The crowd has a halo" in `docs/TODO.md` — offered
three shapes and none of them is this one: the crowd is not a floor to fold into events, not one
combined outline, and not gated on a higher threshold. `ExcitementHalo._select_sources()` takes
every `ExcitementSource` of the sets it is handed, an event's and a crowd body's alike since both
compose one, so the crowd and the events are offered on the same terms. `CONTRIBUTION_FLOOR` and `MAX_SOURCES`
(the eight strongest) are what keep a busy pavement legible rather than a special case admitting
only the caret-worthy. **A walker who could answer nothing this frame is not asked**
(`CrowdExcitement.has_anything_for()`): one with nothing left in his window and no rim held, whose
course never comes within his field's reach of hers over the horizon. Every rim, its strength and every
caret are what asking the whole crowd would give.

Four cues, four sentences, each decided by one quantity — and the same two numbers, the points a
source lands on the meter and the five seconds either side of now, carry all of them:

- **Caret**: *stand here and this will cost you* (amber), or *end your day* (doubled red).
- **Halo**: *this is costing you now, and this much.*
- **Exclamation over the player**: *the clock on you has started.*
- **Badge**: *something lethal or faster than a walk is coming, and this is what*; and the escape city's explosion, the player's explicit ask (minty-lemur #785).

| Cue | Means | Where |
| --- | --- | --- |
| **Legible entity** | The thing itself reads as what it is: a crouched cat, an idling van, a scaffold, a burnt shell. **This carries most of the load, and everything below is for what it cannot carry.** It is a rule with a test rather than an aspiration — one picture per row, no two rows sharing one. See point 6 below. | the art, one `Look` per row |
| **Caret over the entity** | *If you both keep doing what you are doing, this will cost you*, or *end your day.* Raised by what the thing is **anticipated to net her — her own current velocity carried forward, not held still** — and by nothing else — see point 1 below. | `Sprites.draw_caret()`, from `EventLook._draw_mark()` and `CrowdAgent._draw_mark()` |
| **Its colour** | **Amber** at `tuning::EXPECTED_IMPACT_POINTS` net over the horizon — go round it, or slow down, or speed up. **Deep red, doubled**, when a step of the *source's own* projection (her position held fixed for this one, since it is an absolute claim about the day ending) puts her inside the thing's lethal reach on its current course, **except through the raised hand of the man an unmarked van lets out** (the escape van's included, `WarningSpec::by_the_raised_hand_alone()`: he cannot catch her before his warning is over, and whom he is after is told by the way he looks). The amber threshold reads the same net quantity the halo reads back — what the thing is projected to land beyond what it lands now, less its share of the decay the bar would give back over the horizon, floored at zero — so a source is amber only while it is actually projected to cost more than the bar is already giving back. **Amber also stands over a man whose catch is a stop, the one a patrol car lets out, while he is about to stop her**: his stop is counted whole, since the net charges five seconds of decay against a cost that lands in one (`EventExcitement._expected_catch_at()`). | `EventLook._mark_colour()`, `ExcitementSource.caret_strength()` |
| **Its flash and its hollow form** | *It has not started yet.* The telegraph phase, told on the caret by two channels (inbox #1976 in dotted-heron): while the thing is still in its warning the caret flashes, off the screen for part of every beat, and is hollow, a band of its colour round a pale middle; the moment the thing starts it is steady and filled. A flash is read over time and a shape in one glance or a still frame, so each carries the phase where the other is missed. Only a thing with a caret up tells its phase this way, and a car, which has no warning, always has a filled one. The colour cannot carry the phase, because a telegraph is usually over before the event is on screen, so an amber that meant *telegraphing* would only ever be seen on the rows sited in front of the player and would read as *near*. | `EventLook._draw_mark()`, `Sprites.draw_caret()` |
| **Breathing** | The caret's size and ride height track *current* emission, so a pulsing event visibly swells and settles and can be timed. A car with no jolt running holds full size, having no pulse of its own to breathe with. | `EventLook._share_of_its_peak_now()`, `CrowdAgent._draw_mark()` |
| **Entity halo** | *This is costing you now, and this much — and the bar is rising because of it.* A thin rim hugging the thing's own silhouette — its own sprite re-drawn a few pixels out in a ring of offsets, never a radius, and re-traced every frame so a turning car or a flying flock wears the rim of the body it is drawing now — for every live event and every startled crowd body (a honking car, a bumped walker) whose `contribution_at()` at her own position clears a floor. **Colour** is pale-to-red, linear over its own **net** — what it delivered to her in the last five seconds less its own share of the decay the bar took in that same five seconds, shared between every source in proportion to what each delivered, never below zero (`ExcitementSource.net_landed()`) — so the halos of every source live at once sum to the bar's own rise over the window, and a rim reads red only while the bar is actually climbing because of it. **Transparency** is the same net on a curve that saturates by fifteen points, so it carries the low end colour cannot show yet. Both fade in and out over a third and four fifths of a second rather than switching. Drawn under the entities, the crowd and the player, and gone the instant she is out of reach of every candidate at once. | `ExcitementHalo`, `EntityHalo`, `assets/shaders/excitement_halo.gdshader` |
| **Edge badge** | *Something lethal or faster than a walk is coming, and this is what*, and the escape city's explosion, the player's explicit ask (minty-lemur #785). Warned of before it exists, for the whole of that warning, then carried on to the thing the warning created until she can see it: a disc at the screen edge carrying the thing's own silhouette, a chevron pointing at where it will come from (or at it) and the distance. Says *what* is coming, not that something is. **Once up, a badge stays up until its danger is in sight or has left the world** (no timer, and neither turning away nor slowing ends it), and a thing she has seen carries none again. A charger already in the world never carries one, wherever its charge begins: it warns in her view instead. Nothing in the world is measured. There is no cap: every badge is drawn, and where two overlap on an edge the soonest arrival lies on top. | `BadgeModel` decides, `DangerEdge` draws |
| **Exclamation over the player** | *The clock on you has started.* A lethal event still telegraphing whose radius covers her, or a car closing on the lane she is standing in; **not the man an unmarked van lets out (the escape van's included) while his hand is up**, who raises it only from his first charging frame. Down the moment it stops being true. | `Stroller._draw_alert()` |
| **Doubled red over the player** | *The clock on you has started, and it is nearly out.* Something lethal is live, she is within `LETHAL_MARK_LEAD` seconds of the radius that ends the day, **and the gap is closing at the speeds in play**. Not *inside the outer radius*, which for a cyclist is about seven times the area that can hurt her (90px against a 33px lethal reach) and stays true while the bike rides away. | `WarningBoard.warn_about_the_ground_she_is_on()` |
| **Thought bubble over the player** | *A hint at the moment it applies*, told twice (inbox #1976 in dotted-heron): a paper-white cloud holding no words, and the same thought in words on the HUD (below). The cloud is a paper-white cloud, unlike every danger cue in shape and colour, holding one picture: turning back once she is pressed against a seal, region wall or closure that shuts its street, or the fenced park's ground (on every day: her own circle or the pram's within a few pixels of holding against the barrier's solid body, or a closed tile just ahead, for `TurnBackWatcher.PRESS_SECONDS`, so it never shows on the day's walk or route tree, whose ground no such barrier stands on; a region wall across an alley is not asked), the wrong way on a tutorial day, day 1 or day 2 (a timed bubble each time she goes the wrong way before the park: off the route's ground for `BackToRouteWatcher.OFF_ROUTE_SECONDS`, any ground, a carriageway and a corner's far side included, or `BACK_TILES` steps behind her furthest point along it, where `TutorialRoute::steps_along()` counts a tile along a street and a whole junction box as one step, flat across a street's width; armed again by one step the right way on the route, and never asked beside the park, its ground and one street's width round it), the zebra crossing when she stands on the carriageway with a crossing within ten tiles, crossing the street when a body that closes it (not a checkpoint's hut or boom, which are answered at the door; a roadblock is one, and crossing to the open sidewalk is its true move) stands on her sidewalk ahead, centred on it and leaving her less than her own width to pass (a body she can pass, or one in an alley or at the curb, is another thought's; a body of any kind on the far one keeps it from being open), with half of it or more in view, the far one is open and a crossing lies within ten tiles, a thing to avoid ahead of her the moment the whole of it is in view, never at the amber caret (inbox #2045 in teal-gecko), on her own sidewalk of the street she walks and nowhere else (to cross for or to keep away from; "What each thought teaches" has the case), sorted into its case by `SeenThings` against her way and the street across it; no thought says that a thing is harmless (inbox #2587 in tiny-pelican), the way to the park on day 1 (at the start and when the park comes into view, with the slim blue arrow beside the tree pointing the route's next step) and on day 2 (when the second park comes into view, none at the start, since she walks a way she knows), the chalk mark coming into view, a checkpoint hut she may walk through, and the walk home, the first time the baby sleeps (once in a run; the pram with its sleeping mark, no sign; counted only once she has seen it, a bubble that stood a second, and then kept through a lost day, `HintWatcher.stays_through_a_lost_day()`; never on a walk that starts with the baby asleep, the escape's, nor on her doorstep, where the day is won; obsolete once she wakes; below every thought that corrects what she does or is about a thing in the street, above the way to the park, the chalk mark and the hut, so it waits for its moment; `HeadHomeWatcher`). The bubble holds one picture and at most one sign beside or on it, never a "!" or a caret (the exclamation mark over her keeps its one meaning, and a caret is a claim about a moment the bubble outlasts): a question mark in the outline's near-black beside the chalk mark (*go and look*), three amber sound lines beside the picture of a thing to keep away from (*this is noise, keep off*), a slim blue arrow beside the picture of a thing to cross for, in place of the sound lines and pointing across its street to the far sidewalk (or the blue U-turn arrow where that sidewalk lies behind the way she walks as the thought goes up; the cloud holds one sign), a blue U-turn arrow beside the barrier turning back (*this way is shut, go back that way*) and beside the park tree when she has gone the wrong way (*go back that way, the park is there*) and, for crossing the street, a slim blue arrow drawn on the crosswalk itself from her sidewalk to the far one (*do this move*), while using the crosswalk, the hut and the rest have nothing beside the picture. **A thing seen is shown as its thought picture** (`EventInstance.thought_picture()`, `EventPictures.thought_picture_of()`): the part of the thing that is the lesson, never a figure who only stands beside it, so the picture of every row is its own silhouette but three: the dog walker's, whose cloud holds the dog alone beside the three sound lines or the arrow across the street (the dog makes the noise, the walker who holds its lead makes none; the screen-edge badge still draws the walker), the schoolchildren's, three children side by side (a pack, where one child is a passer-by), and the cafe tables', a table with its sitter seated behind it as the street seats one (the conversation is the noise and the table the obstacle; a bare table is furniture), each part laid at its own size as the street lays it (`ThoughtPicture`), and a thing is named only by the cases its row declares (`ThoughtSpec`): a row that declares none (the neighbor, the chatting mother, and every row that has a warning or a thought of its own) is offered in no case, whatever its field and its place, since a passer-by is neither to avoid nor to point at (inbox #2066 in velvet-kestrel). **An arrow is true or it is not there** (inbox #1830 in jolly-llama): one of up, down, left or right on the screen, a way she can walk, read from the street and never from the way she faces, bar one tie (of two equally good steps the wrong-way arrow takes the one more against her heading: off a street, on a street whose two ends both lead to the route, and on a tile a seal or a closure holds that she stands on), and an arrow that stops being true comes off the cloud that tick, and the bubble becomes obsolete (below). Cross the street's arrow is the step from her sidewalk toward the carriageway, read from the street on each of the four sidewalks a street can give her, and it is untrue when she stands on the far sidewalk (the arrow would point back) or on another street's sidewalk; on the junction box's corner square where every crosswalk begins, on the stripes and on the road the arrow she is following is still true and stays to the end, though the bubble is obsolete on her own street's stripes and road, whatever her heading, and on the junction's tiles in her sidewalk band (the corner square, a side street's stripes) only when she heads across her street (walking straight on along it through the junction, it stands the whole way): she already crosses (inbox #2043 in dappled-hawk), so it is not asked there or while she steps toward the carriageway the arrow's way. **A thing to cross for names its way too**: the street's own step across to its far sidewalk (`FarSidewalk::way_across()`), the slim arrow beside its picture, or the U-turn arrow where her heading is turned 45 degrees or more from the street's line, away from that step, as the thought goes up (the far sidewalk lies behind the way she walks); the heading picks the drawing and never the direction, and the arrow is read once and never re-pointed. It comes off the cloud that tick when crossing is no longer the answer to the thing (`SeenThings.is_still_to_cross_for()`: the thing has left that street or gone over to the far sidewalk, its noise no longer reaches her sidewalk, or crossing no longer answers), the cloud then showing the sound lines for the rest of its time with her words unchanged, while an arrow she follows (crossing that street toward the far sidewalk, or across it) stays; a sign laid beside a picture has a seat as wide as itself, never under 14 px, so the picture beside the sideways slim arrow is fitted into 24 px of the paper's 44. The turn-back bubble goes up at every press, and its arrow is there only where one is true: it points the way back, away from a seal along the street it shuts, on the side of it she stands on, to the junction box, and only when she walks into the barrier along that street, standing 28 px or more from its middle. A road closure's or region wall's barriers stand against the junction box, so they are pressed from the box, where the arrow points back along the street she last walked that the day has not shut (a street is shut when both its sidewalks are blocked, neither walkable from one end to the other: by a closure, a region wall, or a seal with a body on each sidewalk, level with each other or not, while the road between them decides nothing; and when a hard seal shuts it by its noise, the car accident, whose sidewalks are free; `ShutStreets` is the one place that says it, and walking a shut street is not remembered), read from where she has been and not from her heading. Where no direction is true the bubble goes up with the barrier's picture and no arrow: pressed from the side of a body across the street, or grazing the end of a long one, from a box where no such street is an arm of it (she came out of a shut street through an alley, or the walk began there, or every other street off the box is shut) and at a barrier on no street (the fenced park's ground), as it did before there were arrows (the player limits where an arrow goes and takes no bubble away, inbox #1830 in jolly-llama). A turn-back bubble is obsolete as soon as she walks away: she is no longer pressed into the barrier and has moved a quarter tile from where she was pressed, in any direction (across a junction box or along its arm as well as straight back), so it never stands past its second while she walks toward the route or the park, and it stands while she is held at the barrier (inbox #1860 in speckled-ibis); one that carries an arrow loses it once the way back changes or goes: she has got to the barrier's other side, walked into the box from a seal on its street, or walked out of the box by any street, and a bubble that was replaced, or became obsolete, before it had stood a second gives its show back; one with no arrow stands its time until she walks away; the wrong-way bubble's points the first step of the shortest walk back to the route over the day's open ground (`WayToRoute`, one sweep of the city's walk field from the route's ground on the first tick of a walk, today's closures and soft seals shut and no other body, so its first step can land on a tile a stall stands on): along the street she is on, the carriageway's lanes and the corner she turned included, and from a junction box, an alley or open ground the step that keeps bringing her nearer longest; on the route it points the way on toward the park (`TutorialRoute::way_on()`). One step the way it points is always one nearer, it is never read from her heading, and it does not go up on a tick she already walks that way. Its arrow comes off when no walk back exists (she has stood off the route for `OFF_ROUTE_SECONDS` and none is left) or its direction is another than the one it went up with; standing on the route again does not take it off, since an arrow she is following stays to the end. The bubble is obsolete when she has walked a quarter tile the arrow's way from the point furthest against it, and beside the park; the crosswalk's bubble, which is the one a step into the road shows, is not asked on the stripes or on the road with the stripes within four tiles along her facing, is obsolete there, on the stripes and on the sidewalk beyond (inbox #2042 in dappled-hawk), and stays down on a tutorial day, day 1 or day 2, while she is off the route before she has stood in the park (`UseZebraWatcher`: the wrong way is answered with the turn-around, never the crosswalk, so none shows before the wrong-way bubble goes up or after it comes down, and none is counted), and asks as ever on the route's own roads, after the park and on every day that walks no route. The way to the park carries the slim arrow beside the tree on day 1 (the route's next step from where she stands, `TutorialRoute::way_to_park()`, which the standing cloud takes anew each tick: the arrow turns with the route, is off where there is no step and back where there is one, with the same cloud, the same one line of words and the same one counted show) and none on day 2. The picture is the thing as the street draws it, laid through the same drawer and scaled into the cloud, the crosswalk excepted: the park tree for the way to the park (on day 1 with the slim arrow) and for the wrong way (with the U-turn arrow), for the crosswalk the pram she pushes, the stroller's own picture, standing on a short band of bold stripes, a glyph of their own, and for crossing the street the crosswalk's stripes between their curbs with its arrow on them in the pram's place (laid the way the street runs on the screen, and one picture on every street, a signalled crossing on the main road included), the body she is pressed against as the screen-edge badge draws it (a closed street's barriers with the sign behind them at a road closure, the park's own fence with its sign at the fenced park), the thing she has seen, the chalk mark alone, in ink, and the door she may walk through; where the thing is comes from the street itself. **Her thought on the HUD** is one short line in her voice, to herself, in a label low in the picture, under where she and the pram stand however far the camera leads her, which the teaching line gives way to while it stands (**what is shown at once**, below), up while the cloud is (`HintWatch` reports the hint's id, its arrow's direction and, for a thing seen, its case, the thing and what she calls it on `EventBus`, `HintWords` picks the line, `HUD` shows it; a thing seen says the line of its case with her name for the thing and the sound it makes): replaced with the cloud, changed when its arrow comes off, fading with the cloud when the cloud fades, down when it comes down and while the exclamation mark has the column, never on a timer of its own, and whether or not the control lessons are learned; no line names a direction or a place she could not know (the wrong way says that this is not the way she planned, or on a shut street that this does not look right, whichever way its arrow points), and its box stands between the corners the on-screen controls cover. Each lesson's bubble shows a few times a run (`tuning::HINT_SHOWS_PER_LESSON`), the wrong-way one every time; a thing seen once a run for its own row, and the walk home once a run. One bubble at a time, in the order of the watchers `SimulationBuilder` builds; a higher one replaces a lower one that is up once that one has stood `HintWatch.STAND_SECONDS` (1 s; a thought replaced within a fraction of a second is the flood the player warned of, inbox #2040 in dappled-hawk), the waiting one going up when the second is over if it still holds, except one that corrects what she does this moment, which replaces it at once (`HintWatcher.pre_empts()`: turn back, back to route and the crosswalk), and the exclamation mark wins the column and the bubble waits. **A bubble does not go abruptly** (inbox #2043 in dappled-hawk): when she already does what it asks (`HintWatcher.is_obsolete()`), or the arrow it carries is untrue, the bubble is obsolete and stands `HintWatch.OBSOLETE_SECONDS` (1 s) more, or what is left of its four seconds if that is less; she has the time back if she stops doing it before the fade begins; the last `HintWatch.FADE_SECONDS` (0.4 s) of every bubble's time, obsolete or timed out, the cloud and her words fade together and nothing is asked of them. The start thought of the way to the park (she waits `WayToParkWatcher.ON_THE_DOORSTEP_SECONDS`, 8 s, on her doorstep first) is obsolete once she has walked off the doorstep (the thought that shows the park when it first comes into view is not); a thing to cross for or to keep away from is obsolete once it is behind her or nothing of it is in view (a thought never stands for what she cannot see, and one that waited under the exclamation mark comes back only for a thing she then sees ahead of her), and for crossing once she is crossing the thing's street (on its carriageway or its stripes, headed across; her own street's junction stripes along her way are not) or is across it (`HerPlace`); the chalk mark and the checkpoint hut ask no move: each stands its time; a thought she obeys is not given back to its watcher, so the thing is not offered again, though its show is refunded in the ledger. **What is shown at once** (inbox #2040 in dappled-hawk; `HudLines`, which the HUD hands every report of the cloud and every teaching line): **one line of text at a time**, never her words and the teaching line together, ranked: the run lesson (a chaser's warning), then her words, then the teaching line. A line that is covered is not dropped: its clock runs on and it shows again if time is left. Every line's clock counts seconds of play, none running while the game is paused (a line the pause screen or the day summary covers keeps the seconds it had left). A teaching line asked for while a thought stands (the pause lesson) waits for the line to be free. The cloud, her words and the move never differ for a thought that asks a move (turn back, back to the route, the crosswalk, a thing to cross for or to keep away from). **No line explains the rim** (inbox #2073 in striped-hare): the rim round a thing that costs her is a cue drawn on the thing, beside her thought about it, and no text on the HUD says what it means; the player learns the connection unaided by correlating the thought bubble with the halo (inbox #2086 in merry-bison). | `HintWatch` decides, `ThoughtBubble` draws, `HintWords` and `HUD` say it in words, `HudLines` ranks the lines |
| **zzz over the pram** | *The baby is asleep* — the return phase, and the state with the most consequence and the least presence on screen. Flashing instead of breathing: *she is stirring*, and waking costs half the sleepiness bar. | `Stroller._draw_baby_cue()` |
| **Waves over the pram** | *She is not settling* (amber, at the calm threshold, where the day stops progressing) and *she is nearly crying* (red, three of them, flashing). | `Stroller._draw_baby_cue()` |
| **Sound lines** | Concentric arcs thrown off a source on the rising edge of a pulse — the visual form of a discrete noise (a yell, a bark, a beep, a siren whoop). Built for the mast (`art/events/sound_pulse.svg`, drawn while it speaks — `FigureLook._draw_mast()`); the walk-wide thought bubble quotes the same three arcs in the same two colors, still, beside a thing seen that is one to avoid (`art/ui/hint_sign_noise.svg`); every other source this row could carry stays queued in `docs/TODO.md`. | `FigureLook._draw_mast()` |

**Nothing is ringed for danger, and that is the rule.** It is a standing decision rather than a
preference: if something new needs signalling, reach for one of the rows above; if none of them
fits, that is a design conversation and not a licence to draw a radius. The one ring in the
table — the entity halo — is not that licence exercised again, and the reason is its shape: it is
one cue, for the cost being charged right now, traced from the thing's own silhouette and nowhere
near a radius that thing reaches. It leaves the caret, the badge and the exclamation mark meaning
exactly what they meant before it existed.

Three rules underneath the table, in the order they matter:

1. **The caret is raised by anticipated net gain, and by nothing else.**

   *(2026-09-08, the player, closing the fork this rule used to leave open: "carets shouldn't be
   chosen by source value but by expected impact value".)* What a row is declared to cost on
   paper decides nothing; what a source is actually projected to land on her, from wherever she is
   actually standing and headed, does. Every source's `ExcitementSource.expected_gross_at()`
   extrapolates the thing's own current velocity **and her own** in quarter-second steps over
   `tuning::EXPECTED_IMPACT_HORIZON` (5s), samples the thing's field at her own projected position at
   each step, sums the points, subtracts its present rate times the horizon, then scales that gross
   figure by `Baby.current_sensitivity()` and floors it at zero.
   `expected_impact_at()` is that gross figure less its share of the decay the bar would give back
   over the same horizon, stepped from what the bar holds (below) — so two bodies both held still
   expect nothing, an approach either of them is making expects its approach less what walking is
   already earning back, and a departure expects nothing rather than a negative figure. **Amber** at
   `tuning::EXPECTED_IMPACT_POINTS` (40, the same line the halo saturates red at); **doubled red**
   when a step of the *source's own* projection, her position still held fixed for this one claim,
   puts her inside the thing's lethal reach — a lethal row's inner radius (`core_within()`), a car's strike
   box — on its current course. `tests/test_danger.gd` holds the scenarios this replaces the old
   catalogue-wide rule with.

   **A pulsing row's own rate is the horizon's own mean, not this instant's beat.**
   `homeless_yeller`'s pulse (5s) and `busker`'s (7s) both turn over inside the horizon (5s), so
   holding "as it stands now" for the whole projection could read anywhere from a quarter to the
   full peak depending on which beat the caret happens to be asked on. `EventInstance.
   _pulse_mean_multiplier()` integrates the envelope's own `0.25..1.0` cosine in closed form from
   this instant's own phase forward, so a caret opened at a beat's quiet trough and one opened at
   its loud peak both project the same *whole* five seconds rather than five seconds of whichever
   instant they happened to ask on — exactly `0.625` (the envelope's own mean) whenever the horizon
   is a whole multiple of the period, as it is for `homeless_yeller`, and genuinely phase-dependent
   otherwise, as it is for `busker`.

   **Shared between every source that lands, the way the halo shares its own decay, and stepped from
   what the bar holds.** *(2026-09-20, PLAYTEST-115: "with two sources near her every caret reads
   low", each netting the whole of her decay against itself.)* Once a frame, in the pass it already
   runs for the halo's own `total_landed`, `ExcitementHalo` asks every candidate, live event and crowd body alike, for
   its gross (the gain above what it lands now) and reads back the series that gross was worked from
   (`ExcitementSource.projected_series()`: the rate it is projected to put out at each quarter second
   of the horizon, its present rate held where it is not sampled). The sum of those series times her
   sensitivity is everything projected to land over the horizon, and `Baby.decay_taken_over()` steps
   the bar through it from what the bar holds now: each step takes the decay, or on an empty bar only
   what has just arrived, so a calm bar gives back less than the walking decay (`tuning::EXCITEMENT_DECAY_WALKING`) over
   `tuning::EXPECTED_IMPACT_HORIZON`.
   Both numbers go to every candidate through `set_expected_horizon()` before anything asks a
   caret, and each source's `expected_impact_at()` is `ExcitementSource.net_landed()` of its gain, everything
   that lands and the decay taken: the rim's own arithmetic read forward, so the caret from a calm
   bar reads what its rim will show five seconds on (PLAYTEST-115 7). **Amber therefore means this
   thing will net her `tuning::EXPECTED_IMPACT_POINTS` over `tuning::EXPECTED_IMPACT_HORIZON` beyond what it lands now**: a thing already
   landing on her with nothing about to change has no gain and no caret, and its rim reports it.
   A caller that never tells a source the horizon — a data-level test among them — keeps the simpler
   answer: the gain less the whole nominal decay, charged against that one source alone.

   **Her own motion is now part of the projection, and that overturns the rule this replaced.**
   *(2026-09-08: "I don't want a caret when walking into a car from the side" · overturned
   2026-09-20: "caret communicates anticipated net gain. basically if I keep doing what I'm doing
   I very likely get that amount in net gain (so the halo will match roughly the caret if that
   happens)".)* A car passing wide of wherever she is *headed* still carries no mark, and one
   whose course crosses her own projected path does — including a car she is walking toward from
   the side, which used to be exempt because her position never moved under the old projection.

   **The trap it is written against** is a rule like *danger that changes over time* — lethal,
   telegraphing, swelling, or pulsing fast enough to be timed. Every clause of that is a true
   statement about a thing and **none alone says what it will net a player who keeps doing what
   she is doing**. A fire engine on a course that misses her may carry nothing; a stationary
   market stall uses its silhouette and active-cost halo, not an approach caret, unless she is
   walking straight at it.

   **A cue that marks everything says nothing**, so the ordinary crowd at ordinary density is left
   alone — measured on the arterial, not argued: a crowd at ordinary busyness around a standing
   player raises no amber caret at all.

   What this gives up, as a decision rather than an oversight: **`cat_dash`, dashing at a standing
   player, carries no caret**, because its projected landing on her stays under the line —
   `tests/test_danger.gd` holds this scenario by name. The crouch is its own silhouette and the
   vocabulary's first row is that the entity carries it.
2. **Breathing is load-bearing.** It is the one thing a ring gives for free that a discrete
   symbol does not, and without it a pulsing event stops being something to time a pass
   through and becomes something that hurts at random.
3. **The exclamation mark is the load-bearing one.** Every other cue says *a thing exists*;
   that one says the fairness contract is now about you and the clock has started, which is the
   difference between information and instruction. It is also the one cue a ring could never have
   replaced: a lethal car has no telegraph phase to ring, and a ring round a car doing 185px/s is
   off the edge of the screen for most of the warning.
4. **And the mark means one thing: *this will end your day*.** Only a lethal event and a car
   closing on her raise it, and the man an unmarked van lets out (the escape van's included)
   raises it from his first charging frame, not through his hand; his warning through his hand is the
   raised hand itself, a picture, and the van stopping to let him out, a motion, the two channels the
   patrol car's man has. Raised for **any** telegraphing event whose radius reaches her it
   means *a number is about to move faster* — which the meter already says continuously and
   proportionally, so the mark says nothing the player has to act on. It is rule 1 in a second
   shape, arriving at the one cue that cannot afford to mark everything.

   The cost is real and is the right cost: acts I and II contain nothing lethal, so the mark is
   nearly silent before day 8. That is not the cue being broken; it is the cue being honest about
   a game where nothing is dangerous yet.
5. **And a cue is a claim about a *moment*.** Rules 1 and 4 are about *which* things a cue is
   raised for; this one is about **when**, which no test in `tests/test_danger.gd` can see,
   because it asserts what is marked and not when.

   Two rules, and they are the same rule at two ends:

   - **A cue is lowered when its condition stops being true, by the system that can see the
     condition.** The traffic's mark has a 1.4s hold that survives the gap between two cars in
     one lane, and the thing that ends it is her stepping over the kerb — where a car cannot
     reach her at all. `Stroller.stand_down()` lets the raiser take *its own* mark down without
     handing anybody a setter for everyone else's.
   - **Measure the thing, not the gap.** A cue that tests how fast the *distance* is shrinking is
     measuring her 124px/s plus its speed, so walking towards anything lethal raises it. The red
     caret projects the source's own course with her held still (`ExcitementSource.will_be_lethal()`),
     and the badge measures nothing at all: it is a warning put up before its danger exists, and
     carried on to the thing until she can see it, so her own walking neither raises one nor makes
     one flicker on the screen's edge.

6. **And row one is a rule, not an aspiration: one picture per row.** A look is the name of one
   picture and there is no generic to reach for. `tests/test_events_catalogue.gd` holds both
   halves: **no two rows share a look**, and **no two looks share a silhouette**.
   `event_pictures::icon_for()` is the single table, and it is also what the badge draws — a
   second table of which picture a look means is how a badge ends up showing a delivery van for
   a fire engine.

   **The trap is the category.** `PERSON`, `VEHICLE`, `OBJECT`, `ANIMAL`, `FIRE` are all things
   you can always put one more row into, and rows collapse into them until a man shouting, a
   busker, a poster crew, a protest and the robbery that ends the day are one drawing. It reads as
   an art chore and it costs findings: a player can only report *"the robber"*, so two rows drawn
   as the same man are one row as far as any feedback is concerned, and *"who is the person
   killing me?"* is the question this row of the vocabulary exists to answer.

   The cost of adding an event is a drawing, and that is the point — the same move as deriving
   `obstructs_within()` from the silhouette, on the other half of the vocabulary: a field that is
   only ever *reached for* is a list wearing a rule's clothes.

   **A vehicle needs more than one picture the moment it can face more than one way.** One
   side-on sprite mirrored east and west shows a patrol car heading north its own flank, so every
   vehicle row draws a front, a back, a side and two diagonals through the same
   `EventLook._draw_eight_view()` every other eight-view family in the catalogue uses, and the
   patrol car, rendered from a model, a picture of its own for each of the eight ways
   (`EventVehicleLook._draw_modelled_vehicle()`).
   `police_patrol`, `fire_truck`, `abduction` (the unmarked van) and `military_convoy` read the octant from their own actual
   travel, turning corners along their routes; `night_raid`, `delivery_van` and
   `ice_cream_van` read it from the heading they are parked with, the way the lane beside them
   goes, so their side, their front and their back are seen; `reversing_lorry` reads it from the
   wall it backs into, always east or west of it, so only its side view is. Each is *its own* picture rather than
   the crowd's (whose cars are end-on because at that angle the front and the back of a car are
   the same shape): the whole content of a vehicle row is which vehicle it is, and a van that
   becomes a generic box the moment it turns north loses the one silhouette the badge exists to
   show at the moment it starts coming towards her. The **badge keeps the side view**, because an
   icon is read at 40px against a row of other icons and a vehicle end-on is a box at any size.

**The lamps of a vehicle on a call flash, and they are no mark.** *(Inbox #2681 in
[fluffy-chipmunk](playtests/2026-12-22-fluffy-chipmunk.md): "the real fire truck has angled red lights that flash alternating".)* A
mark that flashes says that a danger has not begun; the lamps stand on the vehicle, are part of its picture and say only that it is
on a call (`VehicleSpec::answers_a_call()`). **The patrol car** has them on from the moment it stops for her until the last man it let out is
back in, and dark while it drives by and while it drives on; the raid's car, pacing before her door, has them on throughout. **The fire
engine** has them on from the moment it is in the world, on its way to the fire and parked there. A car that leaves for good has them
off. They run on the vehicle's own clock, so they stand while the game is paused, two cars are in step only by chance, and the
blackout leaves them on. One lamp comes on after another, each at once and at full, and fades or glows after its turn (`VehicleLamps`), and they lay no light
on the street. A lamp that shines keeps its color at dusk and on the darker days, as a lit street lamp does; a dark lens dims with everything else.

**The police car's bar runs two rounds at once, half a round apart, so each of its lamps comes on four times a second.** Two runs rather than one is the
player's leaning (inbox #2698), made knowing that the guidance on seizures from flashing light warns of red that flashes more than three times a second. The
same guidance (WCAG 2.3.1) holds safe a flash whose area is under a quarter of a ten-degree field of view, which all of a car's lamps together are far under.
No other lamp on either vehicle comes on more than three times a second.

**The traffic pays for its own warning.** The vocabulary's first row is *the entity itself carries
most of it*, and the traffic is the place that is easiest to miss: the caret is drawn by
`EventInstance`, and a car is not an event. A lethal thing bearing down on the player that produces
a mark over **her** head and nothing anywhere else is the load-bearing cue paying for a warning it
should only be adding to. The horn cannot carry it either — a horn is silent in a game with no
audio, which is *"audio is never the only channel"* failing in the one place the traffic fairness
contract depends on it. So a car whose projected course reaches her carries the same caret a
lethal event does, in the same two strengths, and the honk is a **consequence** of that rather
than the rule it follows: `Crowd._horn()` still sounds at closer range than the caret needs, so a
car can be marked before it has honked, and the mark breathes with the horn's own decay while one
is running. The shape lives in `Sprites.draw_caret()` so there is one chevron rather than two that
slowly stop being the same chevron.

### What the edge badge is for, and what it is not

`fire_truck` does 190px/s with a 340px radius and `military_convoy` is the same shape: a thing that
fast is on her soon after it comes into view, and an on-screen cue is only useful once it is on
screen, which at that speed is most of the warning gone. Without a badge the fairness contract is met
by the geometry and missed by the player. **Off screen means out of sight** (`VisibleView`): a thing
under a corner the joystick scheme's controls cover keeps its badge until she can see it.

It announces two things and no others: anything **lethal**, and anything **faster than a
walk**. Everything else she can turn round and leave, which is the same line
`required_telegraph_time()` draws when it decides whether the escape distance is the falloff
band or the whole radius. It also requires a silhouette to put in the badge — an arrow that can
only say "something" is an anxiety rather than a warning. Nothing caps how many are up at once: a badge, once raised,
stays until its danger is in sight or gone.

Two things it does **not** announce, each for its own reason:

- **Anything that was not warned of before it exists.** Every badge is a warning put up before its
  danger is placed *(minty-dolphin #852, the player: "Don't let legacy implementations prevent you
  from establishing a clean design")*, so nothing in the world is measured. **A charger already in
  the world never carries one, wherever its charge begins** (`EventInstance.was_warned_of()`;
  "Every charger that does not arrive charging warns first", its two kinds of charge): it is an
  on-screen charger, and it warns in her view instead. The waiting robber, the hunting roadblock's
  guard and the dog that waits past day 3 notice her only with all of their warning picture in sight
  (inside the camera's view and, in the joystick scheme, clear of the two bottom corners its controls
  cover); day 13's guard set on her with all of his warning in sight raises his hand there, wholly
  off the camera's view he is sent as an off-screen charger under a badge, and between the two his
  order waits; a vehicle stops for her only with its men's place all in sight, so they get out where
  she can see them, hand raised; and the checkpoint guard's warning is the raised hand of a hut
  guard she can see all of. A charger that warned her in view and whose charge runs on out of
  it, or that falls behind out of it and closes again, carries none. A stationary firefight two
  streets away is a place, and
  finding out it is there is what walking a street is for; her own footsteps are not news.
- **Anything that does not telegraph its coming** (`EventDef::telegraphs_its_coming()`, "What telegraphs"). The
  crossing cat comes faster than a walk, and it gets no badge because it does not telegraph: it
  crosses her line rather than coming at her, and costs her about nothing (the player's own
  exception, PLAYTEST-145 20).

**A warning with nothing in the world yet is announced for the whole of it.** Something that
arrives from off screen under the badge is warned of before it exists (see "Everything arrives from
off screen"), so its badge is not measured from an approach: it is up from the moment the warning
is, for at most a second (and as long once more where there is no place for it then), pointing at the place the thing will come from, which moves only with her,
and is carried on to the thing once it exists until any of it has come into view
*(minty-dolphin #852, the player: "Anyway a badge shouldn't disappear before the entity is
visible")*: for a thing created just off screen as soon as it moves, for the masked man on the stairs as she comes
out on them.

The badges are ordered *by arrival* rather than by distance, the soonest drawn on top: for a
warning with nothing in the world yet, the time until it exists.

### The cue that is not about the world

Every cue above says something about the **world**. The **baby** is the only thing the player is
trying to change, and her two meters live in the corner of a screen whose camera is on the pram — so
four of her states are drawn over the pram itself.

Four states, and the two rules that keep them from becoming rings again:

- **Stages, not a gauge.** A meter drawn over her head is the HUD moved, and a mark that is up
  whenever a number is moving is the thing rule 1 exists to stop. What earns a place is a small
  number of states, each a different instruction: *the day has stopped progressing* (excitement
  at the calm threshold, where sleepiness freezes), *the day is about to end*
  (`EXCITEMENT_NEARLY_CRYING`), *you are on the way home*, and *she is about to wake and it will
  cost you half the bar*.
- **It must not collide with the exclamation mark**, which means one thing only. Different motif —
  waves and a zzz, never a chevron or a bar — and a different anchor: the pram, stepped aside when
  the pram is on her own axis, since walking away from the viewer puts it exactly where the mark
  lives.

The colours are the vocabulary's own — amber for *about to be a problem*, red for *about to end
the day* — because a crying baby **is** a lost day. The escalation is more of the motif as well
as a colour change, the same rule `alert_close.svg` is drawn to.

### Where the visual channel is incomplete

- **Sound lines.** A discrete noise — a yell, a bark, a beep — reads only as the caret swelling.
  Concentric arcs thrown off on a pulse's rising edge would give it a "that just happened" beat.
  Queued in `docs/TODO.md`.

And the shape of two gaps that are closed, because both hid for milestones and both hid the same
way:

- **A vocabulary written as one class's private method has an invisible edge.** The caret lived on
  `EventInstance`, so *an entity carries its own cue* silently meant *an **event** entity does*, and
  the one lethal thing in the game that is not in the catalogue — a car — had nothing.
- **A player can only name what they can see.** While rows shared a drawing, a complaint about one
  of them was filed against another, and a milestone went on the wrong row. Row one of the
  vocabulary is the row that carries the load; when it fails, the failure arrives disguised as a
  finding about something else.

### What each thought teaches

**Every thought bubble teaches one true lesson** (**cues**, "The thought bubble is a cloud, a picture and
at most one sign"; inbox #2066 in velvet-kestrel). This section is where each bubble's case is written
down: the lesson (what the player knows or does after it), and how the picture, the sign and the words each
say it. A bubble added, or one whose trigger or picture is widened, gets its line here first. The sign is
the bubble's own row of the vocabulary (a question mark, three amber sound lines, the blue U-turn arrow, the
slim blue arrow laid on the crosswalk), and a how-to carries none. The words are the line her thought says on
the HUD while the cloud stands (`HintWords`, from `Texts`); text in play is her thought and nothing else, so
no words explain a cue, a rule or a picture (**cues**, "Text in play is her thought and nothing else"; inbox #2073
in striped-hare). **Her voice** (inbox #2079 and #2080 in dappled-otter): first person singular, to herself, never a
word to the baby or to a listener; a line about a thing seen names the thing as she calls it (`texts::THING_NAMES`) and,
where it is loud, what it does ("that guy is yelling"; `texts::THING_SOUNDS`), and the sentence of its case says what she
does about it; none says a timing or a pattern (bursts, intervals, when it stops). Every line fits the HUD's one line.

**The hints that are not about a thing seen.**

| Hint (id) and when | Picture | Sign | Words | Lesson |
|---|---|---|---|---|
| Turn back (`turn_back`): she is pressed into a body or closed tile that shuts its street, on every day | the body as the screen-edge badge draws it, or, at a closed street, the two barriers across its road with the sign ROAD CLOSED behind them, or, at the shut park, the park's own fence with its sign | the blue U-turn arrow where a way back is true, none where none is | "The way is blocked. I'd better turn back." with the arrow, "I can't get through here." without | this street is shut, go back. It goes up only once she is stopped, so it never calls the route she is on wrong (speckled-elk #1811) |
| Wrong way (`back_to_route`): day 1 and day 2 before the park, each time | the park tree | the blue U-turn arrow, the first step of the walk back | with the arrow up, "This isn't the way I planned. I'll go back to it." on a way that goes on, the route walked backwards included, and "This doesn't look right. I'll try a different way." off the route on a street that is shut (both its sidewalks are blocked, or a car accident's noise shuts it, `shut_streets::is_shut()`, the answer the turn-back thought goes by too, asked as the bubble goes up); neither names a direction, since she cannot know where the park is. "I should find a park." once the arrow has come off a bubble that stands (it comes off when no walk back is left or the way is another, never when she steps back onto the route) | she has left the way the opening shot showed, which is no fault where the way goes on (inbox #2494 in mossy-lark); where the street is shut, it is not the way; the arrow is read from the world, so it is true |
| Use the crosswalk (`use_zebra`): she stands on a carriageway away from stripes with a crossing within ten tiles | the pram standing on a short band of bold stripes | none | "I shouldn't walk in the road. I'll use the crosswalk." | the road is for cars, cross on the stripes; not while she is on or heading for the stripes (inbox #2042 in dappled-hawk), nor on the crossing a thought about a thing told her to make, which is one crossing and only until she is past the thing or ten tiles from where it was said |
| Cross the street (`cross_street`): a solid body centred on her sidewalk leaves less than her width, the far sidewalk is open, no thing in her sight would leave her meter higher for a walk past it on the far sidewalk (the pass's net, below), and a crossing lies within ten tiles; it looks only as far as her way goes on along her street, a stretch that ends where the route turns off it, so a van on the next street does not shut this one; on a junction's corner square it looks along the sidewalk past the box she faces, so it speaks while the crosswalk is still beside her | the crosswalk's stripes between their curbs | the slim blue arrow laid on the stripes, from her sidewalk to the far one | "The sidewalk is blocked. I should cross the street." | a blocked sidewalk is answered on the other one; the picture is the answer and not the body |
| Turn here (`turn_here`): day 1, once a walk, on either corner past the crossing street where the route turns (`TutorialRoute::bend()`), with a body that leaves her no room at least half in the picture on each sidewalk of her own street ahead; not before the crossing street, not on its crosswalk, not while she already heads the way the route takes, and not once she has been past the turn or in the park, so never on her walk home | the barrier on the sidewalk ahead of her | the slim blue arrow beside it, pointing down the street the route takes, off once she is where that way cannot be walked | "Both sidewalks are blocked. I'll turn here." | a street shut on both sides is answered by turning, and the barriers in the picture are the reason (inbox #2688 in azure-sparrow) |
| The way to the park (`way_to_park`): day 1 after eight seconds on the doorstep and when the park first comes into view, day 2 when the second park does | the park tree | day 1: the slim blue arrow beside the tree, pointing the route's next step (`TutorialRoute::way_to_park()`: the route's way on, and in its last junction box, where the park comes into view, tile by tile the step the route's line takes: out to the end cell where her tile lies in the cell's span, across toward that span where it does not, and from the end cell into the park; none where the park's way in lies across the last street), the standing cloud taking each tick's step and the tree alone where there is none; day 2: none, the tree alone (inbox #2417 in golden-raven: the first day helps, the second no longer does) | "I should take her to a park. She'll sleep there." | the goal is a park, and that one is it |
| The chalk mark (`chalk_mark`): today's mark first in view | the mark, a paper boat, in ink | the question mark | "Hmm, what is that chalk mark?" | go and look (minty-dolphin #868) |
| Walk through the hut (`walk_through_hut`): a door she may walk through, the first time she sees the whole of it ahead of her on her way: a hut on her own sidewalk of the street she walks (`SeenThings.is_a_door_on_her_way()`) | the hut as the street draws it; a door that has held her raises none | none | "I can walk through the gatehouse." | you may pass this door (curly-moose #819) |
| The walk home (`head_home`): the first time the baby falls asleep, once in a run; not on a walk that starts with her asleep, not on the doorstep; a lost day does not give it back once she has seen it | the pram she pushes, in profile, with the sleeping mark that floats over it | none | "She's asleep. I should head back home." | the walk now goes home: the baby is asleep, as the mark over the pram says, and the way to go is the home arrow's (inbox #2853 in spotted-squirrel) |

**The two cases of a thing seen** (`SeenCase`, sorted by `SeenThings`, the one place a thing's case is
decided): a thing to avoid is the hint `walk_wide`, its picture beside three amber sound lines (a thing to cross for, beside the slim arrow across its street instead), *this is
noise, keep off*. **No thought says that a thing is harmless** (inbox #2587 in tiny-pelican: that is the opposite of
what a thought is to teach): a food cart she can squeeze past and a van that leaves her a lane raise none. The picture is the thing's own
thought picture (`EventInstance.thought_picture()`): the part of it that is the lesson, as the street draws it,
which is the thing's silhouette for every row but three: the dog walker's, whose picture is the dog at the end of
his lead and not the man who holds it; the schoolchildren's, three children side by side, a pack and not one child;
and the cafe tables', the whole of what stands on the sidewalk with its guests, the noise and the obstacle together.

| Case | Words | The player knows or does | True when |
|---|---|---|---|
| cross (`cross`) | "That dog is barking. I'll cross the street." | cross the street at the crosswalk, away from the noise | the thing's noise reaches her sidewalk and a walk past it on the far one, which is open, with a crosswalk within ten tiles, raises her meter no higher than it began (the field averaged over a whole beat against the walking decay of 6 a second, summed over the far lane inside its reach; `FarSidewalk::pass_net_beside()`); false for a thing that comes at her faster than she walks, see below |
| keep away (`keep_away`) | "That loose dog is barking. I'd better keep away." | keep clear of it | its noise reaches her way and *cross* does not hold |

**A thought names only a thing on her own sidewalk ahead, on the street she walks** (inbox #2578: the thought comes when
she can see the thing and it is in the direction she wants to take). Her way is her sidewalk straight on as she faces,
for ten tiles and through junction boxes, as far as the tutorial route runs on a day that has one (`SeenThings.her_way()`).
What stands across the street, on a street she has not turned into or past where the route turns off asks nothing of her
and brings no thought, on every day. **A thing is on her side by what of it is there** (`SeenThings`): its middle stands on
her sidewalk; or its solid body reaches over her sidewalk from the road, as day 2's loud crash does across its whole street, so it is
named (*keep away*) to a player who walks on toward it, on either sidewalk; or its middle stands on open ground right beside
her sidewalk with no road and no wall between, as the street musician's does on a square and the protest's. A man pacing across a junction's box in line with her sidewalk is on her way too.
**Nor does a thing she is already walking away from bring one** (`SeenThings.is_left_behind()`): where her heading, followed to abreast
of the thing, takes her off her sidewalk, over the curb or out onto a square, or on the road further from the thing's side, she
is doing what the thought would ask, though the thing is still ahead of her. Slanting into the houses is no such way, and going straight on
again she is told. The blocked sidewalk and the huts are held to the same.
*Proposed, not asked for:* that this holds on every day, and that a thing on open ground beside her sidewalk counts as on
her side, are the orchestrator's and the builder's picks. The rule is about a thing or a door she meets in the street; the thoughts about where
she is or goes (turn back, wrong way, use the crosswalk, the way to the park, the chalk mark) have triggers of their own.

**She sees the thing when its thought goes up** (inbox #2578): it is drawn, not leaving, ahead of her in her facing, and the
whole of its drawn box is in the picture on that very tick (`EventManager.sees_plainly()`; a box longer than half the
picture, the car accident's, is seen with half of it there). A part of it at the edge brings none however long it stands
there, nor does having seen it before. The body that shuts her sidewalk needs half of its box in the picture, and to be ahead
of her and not beside her. A thought about a thing or a door that waited under the exclamation mark is held to the same when the
mark comes down (`HintWatcher.comes_back()`), and does not come back once she has crossed to the other side; every other thought
comes back as it was.
`tests/probes/grassy_kestrel_thoughts_on_every_day.gd` walks every day of a run turning, standing, running, crossing at a slant and walking
back at random, and measures at each thought how much of its thing is in the picture and on which side of her it stands;
`grassy_kestrel_walks_at_an_angle.gd` beside it walks her at a thing straight, slanting into the houses and slanting away. **A late thought is better than a
confusing or a wrong one** (inbox #2593 in tiny-pelican): where the two pull apart, a thought waits until it is true.

A thing is offered a thought once, never at the amber caret (inbox #2045 in teal-gecko). A thing is named only by the cases its row declares, and a row that pursues her, drives, ends the day, inspects her (a checkpoint's hut)
or is a boom declares none: each has a warning or a thought of its own.

**Every row declares its thought** (`row.thought(ThoughtSpec....)`, `EventDraft::thought()`; `EventDef::validate()` refuses
a row that does not), and `SeenThings` names a thing only by the cases its row declares (a thought comes from the row,
never from a rule that sorts every row alike: a rule over a field and a body cannot tell a night raid from a street
musician, or a person from a skip; inbox #2066 in velvet-kestrel). A declaration is one of:

| Declaration | Cases that may name the row |
|---|---|
| to avoid (`ThoughtSpec::to_avoid()`) | *keep away*, always |
| …`.crossed_for()` | also *cross*: the far sidewalk is an answer (the thing does not come at her faster than she walks) |
| none (`none()`) | no case, whatever its field and its place |

A case a row does not declare is not said of it: a thing that comes at her faster than she walks is never *cross*.
Its reason stands in its catalogue row, under `# **Thought**:`, and the sheet of every cloud (`tests/probes/olive_yak_thought_sheet.gd`)
prints it beside the row. The declarations:

| Row | Declares |
|---|---|
| the dog walker, the market stall, the cafe tables, the leaf blower | to avoid, crossed for |
| the man shouting | to avoid, crossed for (his own thought is to cross: inbox #2080 in dappled-otter) |
| the street musician, the ice cream van | to avoid, crossed for |
| the pigeons | to avoid |
| the loose dog, the schoolchildren, the street chase | to avoid (they come at her faster than she walks) |
| the night raid, the loudspeaker mast, the basement steam (it stands only in the escape's building, where no thought goes up), the protest, the car accident (day 2's crash seal) | to avoid |
| the food cart (its field is under the walking decay and it leaves her a lane), and the delivery van, the repair van, construction, the skip, scaffolding, the moving van and the burnt-out car (silent bodies; one that leaves her no lane is what cross the street answers) | none: no thought says that a thing is harmless |
| the military convoy | none: it keeps to the road and is on her within about a second of being seen, so there is nothing left to do about it (inbox #2578 in plush-magpie), and it has a warning of its own |
| every other row: the neighbor, the chatting mother, the poster crews, the cat, the alley mouse, the squirrels, the playground, the burning building and its scar, every seal, roadblock and crater, the escape's explosion, an announcement with nothing drawn, and every row that pursues her, drives, ends the day, inspects her or is a boom (each has a warning or a thought of its own) | none |

A row that pursues her, drives, ends the day, inspects
her or is a boom declares none (`tests/test_events_catalogue.gd`).

**The thoughts each row may raise, with the words each case says today:**

- **The dog walker** is a loud thing to avoid: its cloud holds the dog, which makes the noise, beside the sound
  lines (the arrow across the street where he is to be crossed for), and the walker is in no cloud.
- **The market stall, the cafe tables, the leaf blower, the street musician, the ice cream van and the pigeons**
  are loud things whose picture is themselves: *cross* (the pigeons never) or *keep away* by
  what their noise reaches. **The man shouting** is *cross* where a walk past him on the far
  sidewalk would leave her meter no higher than it began (the pass's net: his field averaged over a whole beat, 0.625 of its top, against the walking decay, over the far lane inside his reach; the line the far-sidewalk check draws for every thing), which on the game's streets is from either lane of hers: the far lane is 168 px from him or more, and a pass nets no rise from 135 px on. He is *keep away* where there is no way across to take; his bursts are no part of what she thinks (inbox #2080 in
  dappled-otter), so nothing here is timed, and neither are the loudspeaker mast and the basement steam, which are
  *keep away*.
- **The cafe tables' cloud holds the tables with their guests**, as the upper sidewalk shows them. **The loose dog, the schoolchildren and the street chase** come at her
  faster than she walks and are *keep away* only; **the schoolchildren's cloud holds three children side by side**, the
  pack's two children alternating, not the one child of the screen-edge badge.

**The cross thoughts never send her onto a loud sidewalk**: `FarSidewalk::is_a_way_across()`, asked by both cross
thoughts, refuses a stretch a thing in her sight is loud on (a thing whose field at the top of its beat is over the walking
decay on the lane of that stretch farthest from it shuts it), so the sidewalk-is-blocked thought never points back over the
street she crossed for the dog walker. Day 1's dog walker's own *cross*, "That dog is about to bark. I'll cross the
street.", goes up once she has turned onto his street and the whole of him is in the picture, with the crosswalk over it
behind her. **It is late, and that is accepted** (inbox #2593 in tiny-pelican): his dog is quiet at first, so a player who
stops two seconds to read it and then crosses pays nothing, and one who walks on has it bark in front of her (**day 1's
lessons**, above; the record sandy-quail-brisk-otter has the costs).

## Keeping a day winnable

Three rules run while a day is planned, and none after it:

- **Nothing is placed near calm she has not used this act.** The calm ground of every area she has
  not settled in is refused to every row at every location (`UnusedCalmRule`, through the dawn
  draw's ground), so the events that would have landed there go somewhere else. Ambient events and scars are exempt — an ambient row stands where its own source puts it
  rather than where today's draw would (a playground is a free feature of the map, and the squirrels
  charge nothing and stand only in a park she has not used), and a scar is something that already
  burnt.

  **It is a refusal rather than a repair**, which is the rule about checking before accepting: a day
  planned in full and then stripped of whatever landed on the calm places its events twice, and
  leaves the guarantee running only on the days a weaker one has already failed. Refusing the ground
  keeps every unvisited area clean on 64 planned days of 64 *and* raises the density, because
  nothing is placed to be thrown away.
- **At least one park is left unspoiled.** This has work to do in exactly one case: she has settled
  in every calm area there is, so the placement rule protects nothing. Before the spoilers are
  placed, the area she used longest ago that nothing spoils yet, or else the one the fewest rows
  spoil, joins the ground nothing may reach (`DawnCalmKeptClean`), so the spoilers
  pass over it — and where there is a choice, the park it keeps is **not** the one she used
  yesterday.
- **A park stays reachable on foot.** See "Keeping a late day walkable".

### The city remembers where she went

Going to the same park on day one and day two must not be possible, and the reason is not
repetition. It is that **the game's only verb stops being a decision on day two**: a player who
finds a good park on day 1 has no question left to answer, and answering that question is the whole
game.

So the calm block the baby actually fell asleep in is remembered — by the run (its `SettledState`), not by
reading the telemetry; see docs/TELEMETRY.md — and the next day plans something loud into it.

**And the day's route tree plans around every area this remembers** (`ClosurePlanner.
calm_to_shut()`; docs/CITY.md, "Shutting a spent park"): the tree neither grows a branch to a used
area nor routes through it, checked before it is accepted the way a street closure is. **One used
area, at most once a run and never before act III, is fenced instead of spoiled** — the first one
`calm_to_shut()` accepts once the run is that far along, closed the way a street is for the rest of
that act and never chosen again. Every other used area — which on most days is every one of
them — gets what follows here.

Three things keep it from being a punishment for playing well, and all three are load-bearing:

- **It spoils with events, not by taking the ground away.** The park is still calm ground and
  still walkable; things are standing in it, visible from the street, and she decides.
  Nothing lethal or mobile is ever chosen for this, and nothing whose body would close the lot.
- **The usable-park rule is told to protect a different one**, or the two halves fight — the day
  puts spoilers in her park, and the rule, looking for the least disturbed calm ground, finds the
  block with spoilers on it and strips the very events that were the point.
- **They are ordinary events from the same day's pool.** Day 2 is not day 1 plus a punishment,
  it is a day whose noise happens to be somewhere she was counting on.

Two exemptions, both the same one: if the city has only one calm block, or every other calm
block is already spoiled, a **winnable day outranks a fresh decision** and she gets her park
back.

It is the same finding as *the calm area is a lap rather than a route* one scale up: that one found
the destination was not a decision, this one that *which* destination was not one either.

#### It has to cover the ground, not stand in it

**What denies calm ground is not reaching it, it is out-emitting `DawnSpoilers.CALM_ZONE_DENIAL_RATE`**,
7.7/s — so a busker at intensity 19.3 is useless past 157px however far his 190px
field reaches, in a lot that is 928px across. One spoiler is a small share of a four-block calm
zone: the day rolls its spoiler for the block she used, and she settles in that same block anyway.
**The rate is fixed and a row's intensity is not**, so intensity is the one thing that widens a
denial radius — which is why a row that stands on calm ground is raised no further than it has to
be.

`DawnSpoilers._denial_radius()` is that arithmetic, and a spoiler is a **crowd** laid out on a grid
over the calm ground, sized from what each of them actually denies and capped at
`DawnSpoilers.SPOILERS_TO_DENY_A_PARK`. Two details that are not incidental:

- **Each cell rolls its own def**, so a spoiled park is a busker *and* a leaf blower *and* a market
  stall. A park that is busy today is busy with several different things, and nine copies of one
  sprite in a field would read as a duplicated sprite — which is what `EVENT_SPACING_SAME` exists
  to prevent everywhere else in the scheduler.
- **The roll is weighted by area, not just by `weight`.** Everywhere else a def's weight says how
  *common* it is; here the job is covering a lot, and what a row denies goes as the square of its
  reach — a busker covers several times the ground a market stall does.

Measured over five seeds and twenty lots: the share of the calm ground she cannot settle on goes
from **8–12% on an ordinary day to 91% of a one-block courtyard and 99% of a four-block zone**. The
body a spoiler may have scales with the lot too — a sixteenth of its shortest side, floored at
`DawnSpoilers.OBSTRUCTION_A_PARK_CAN_HOLD` — because a 28px market trestle is nothing in a 928px zone and a wall
across a four-tile courtyard.

#### The park she remembers is spoiled in sight of the route

On a tutorial day that walks to a park she has not used, the route goes by the park of the walk
before it (day 1's, on day 2), which the dawn has spoiled when she settled in it, and the day teaches that it is spoiled by what she sees there with the cues every day
has: things standing in it, no squirrels on its lawn, the meter, halo and caret when she heads at one.
Day 2 is that day: its route is day 1's four lesson streets
and a leg on, so it crosses the junction at the corner of day 1's park (`TutorialRoute::remembered_park()`
is that park's calm ground, `remembered_park_junction()` the tiles of the box). The grid of a
one-block park asks one to four things, the nearest of which can stand four tiles in, out of view of
the far side of that box, where the line crosses, so the phase **stands one thing more in
sight of it**: `DawnContext.seen_from(block)` answers the box's tiles for the one park the day's route
remembers and none for any other park, and for the park it names `DawnSpoilers` rolls one more spoiler
from the same pool on the same stream after the grid's rolls, so the grid is the grid it would be
without it, and stands it on the open tile of the park nearest the box that the day's routes allow
(`DawnContext.keeps_the_routes()`). It is left out where a grid spoiler already stands within
`DawnSpoilers.SIGHT_STRIP` (two tiles) of that tile. It is a row like any other of the pool, nothing
that moves or ends the day, and it stands on no route tile.

**It costs the line nothing.** The line crosses the box on its two columns farthest from the park. A
spoiler at the corner of the lot is out of the reach of every row of the pool from the line in most
cities and inside the reach of the busker and the leaf blower (190 px) in some, where the line passes
at 182 px, at the edge of their fields, which charge there less than walking decays the meter: walking the line at `tuning::WALK_SPEED` nets the meter nothing from the park in both, while walking
from the box into the corner of the park nets it points (`tests/test_remembered_park.gd` holds both). A park she
did not settle in is not spoiled and has no such spoiler, and a park she settled in that the route does
not remember (another park than day 1's) is spoiled by its grid alone.

## Pulsing events

`homeless_yeller` and `protest` use an intensity envelope rather than a constant:

```
intensity(t) = base × (0.25 + 0.75 × pulse(t))
```

with a visible/audible tell on the rising edge. This rewards the player for *waiting and
watching* rather than just avoiding — a different skill from pure pathing.

## Adding a new event

Defs live in code, not in `.tres` files — see "Where events are defined".

1. Add a `static func _<id>() -> EventDef` in `src/events/data/event_catalogue.gd`, in its act's
   section, and list it in `_build()`. It starts a draft (`var row := EventDraft::new("<id>")`),
   writes one statement per ability the row has (`row.look(...)`, `row.body(...)`,
   `row.field(...)`, `row.warning(...)`, and the row's own settings: `row.from_day()`,
   `row.ground()`, `row.drawn()`), leaves out every part the row has none of, and returns
   `row.build()`.
2. Add a row to the catalogue table above. The docs are the design; a def with no row is an
   event nobody decided on.
3. Decide `spawn_mode` deliberately — `SpawnMode::Map` unless the entire content of the thing is *the moment
   it happens to you* (`SpawnMode::AheadOfPlayer`) or *a road she has to answer with a route decision*
   (`SpawnMode::TowardPlayer`).
4. If it stands still and is drawn, give it a solid body (`BodySpec::solid()`) of half its silhouette. That
   is a rule rather than a choice; see "Solid things are solid".
5. **Draw it.** A new `Look`, a new SVG in `art/events/`, its pictures in
   `EventPictures`, a `_draw_*` in the look that draws its family (`src/events/simulation/views/`, picked by
   `EventLooks.for_row()`), and a row in `event_pictures::icon_for()` so the screen-edge badge has a
   silhouette to show. There is no generic look to borrow — that is deliberate, and
   `tests/test_events_catalogue.gd` fails the build if two rows share a picture. See "The visual
   vocabulary", point 6.
6. Run the project. `EventDef::validate()` rejects unfair geometry, a body on something sited
   ahead of the player, and a lethal radius its own body would hide, all on load.
7. If it needs behaviour no setting covers, add a **setting of the part that owns the rule**
   (`PursuitSpec`, `VehicleSpec`, `TakeSpec`, `LethalSpec`, `HoldSpec`, `WarningSpec`, ...),
   with the draft statement that writes it where a row says it, or a new part with its own
   statement on `EventDraft`, and handle it in the behaviour that owns that rule under
   `src/events/simulation/behaviours/`, or in a new `EventBehaviour` that `EventBehaviours.compose()` adds
   for every row whose data asks for it, saving and restoring its own state. The composer hands a
   behaviour what never changes under it (its settings, the map, the navigator, what it walks as,
   where she is, the run log its event writes to, the behaviours beside it it works with), and it
   asks its event what changes through the event's narrow interface, `EventInstance.Figure`, never
   through its fields. **Key new behaviour on data, not on `look` or `id`**: a picture is for
   drawing, and a part one row plays elsewhere is an `Role`. Resist a script per event:
   whether a row pursues (`EventDef::pursues()`), the warning's `holding_still()` and `pavement_side` are all one setting
   each, and each one is shared or checkable.
8. A variant of a row (a heated shape, a copy for a later day, the one sent ahead) is a
   redraft: `row.redraft()`, the parts it differs in written over the draft, `build()` again. Nothing
   changes a built row, so a variant is never made by writing a field of the row it came from.
