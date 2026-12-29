---
name: events
description: Rules for adding or changing an event in the catalogue — the fairness contracts every row must satisfy, what obstructs_within() and spawn_mode and role actually mean, and the drawing a row owes. Load this BEFORE touching game/crates/rows/src/catalogue_rows.rs, EventDef, the an-event, the-event-manager, dawn-draws or dawn-phases crates, or anything about telegraphs, pursuits, lethal radii or event placement.
---

# Events

This is about the game in Rust; the old game in `src/` keeps these rules under its own names,
still ships and gets nothing new.
A path below that begins with a crate's name is under `game/crates/`.

**The rules not to miss:**

- **The telegraph fairness contract**: a player who starts walking away the instant an event
  becomes visible gets clear before it hurts. A violation is a bug, not a difficulty setting.
- **Nothing else happens inside a lethal event's field.** No fallback: no room, no placement.
- **A lethal radius its own solid body covers never fires.** `EventDef::validate()` faults it.
- **Anything that stands still and is drawn is solid at half its silhouette**, never a balance value.
- **A new row owes a drawing of its own.** No two rows share a picture or a silhouette.
- **A row's new figure moves while it stands, sits or waits** (**illustrated-png**, "Whoever lives
  moves").
- **What a row draws on a sidewalk is measured on the whole sidewalk** (**city**, "The sidewalk is measured
  whole").
- **Whether a row telegraphs its coming is the rule's question**, never switched to pass a contract.
- **Nothing appears in her view and nothing vanishes while she is looking at it**, but for a figure
  going in at a door, drawn as stepping into the doorway (the word `EventWord::GoInAt`, the morning
  neighbor at the station; minty-hedgehog #449). That figure is also hidden in a checkpoint hut for
  its hold, as a walker is: the crowd's own rule, not a new one.
- **A charger is off screen or on screen** (velvet-marten #699, #705; bouncy-owl #1774): off screen,
  a badge and then her view entered already charging; on screen, no badge ever, and a warning in
  her view before any charge.
- **Something may happen in the tutorial alone only if it teaches a lesson that holds in general**
  (inbox #2392 in jolly-otter), as the first dog walker's stop does.
- **Excitement is a pure query.** Nothing outside `Baby` feeds her excitement meter.
- **A guarantee about a day is decided at dawn or by a unit's own draw (`UnitDraw`)**, never in the
  streaming.
- **A number that moves regenerates `docs/COSTS.md` in the same commit** (`tools/cost-table.sh`; the
  **balance** skill).
- **Before changing where any event is placed**, read `docs/EVENTS.md`, "The three views and the
  placement order": the player's design, and where the code does not follow it yet.

The catalogue is data. **Nothing in play validates a row**: the tests of `rows` ask
`EventDef::validate()` of every row (`rows/tests/catalogue_rules.rs`, `rows/src/event_catalogue/tests.rs`),
so a row nobody has tested is a row nobody has judged. Almost everything a new row needs already exists
as a field; resist adding an ability per event. `docs/EVENTS.md` is the design and owns the detail. This
file keeps what a coder must not miss, and the reference files beside it hold the traps of one
area each, to be read whole before the first edit there:

| Before touching | Read |
|---|---|
| `WarningSpec::warned_first()`, `WarningBoard`, `EventDef::as_warned()`, `sent_to_her/set_off.rs`, a thing sent from out of her sight | `references/warned-first.md` |
| `VehicleSpec`, `that_drive_or_leave/car_driving.rs`, the patrol car, the fire engine | `references/event-cars.md` |
| `row.pursuit`, `row.notice`, `PursuitSpec`, `that_chase/pursuit.rs`, a charger, robber or guard | `references/pursuits.md` |
| `row.flock`, `FlockSpec`, `that_chase/flock.rs`, a look that moves, a partly animated picture | `references/flocks-and-moving-pictures.md` |
| a new row, `spawn_mode`, `on_her_way`, `lethal`, the role, `pavement_side` | `references/fields.md` |
| `plan_the_dawn()`, `UnitDraw`, `the-event-manager/src/manager/streaming.rs`, `ExcitementSources`, anything that emits | `references/plan-and-excitement.md` |

## Adding a row

The steps are `docs/EVENTS.md`, "Adding a new event". A row is a function in
`game/crates/rows/src/catalogue_rows.rs`, listed in `build()` there. It starts an `EventDraft`
(`writing.row("<id>")`), writes one statement per ability it has (`row.look = ...`,
`row.body = ...`, `row.field = ...`, ...), then `row.build()`; a part it has none of is left out and
holds that part's default. A variant of a row (the heated shape, the copy for a later day, the one
sent ahead) is its `redraft()`, the parts it differs in written over it and built again, and **a
built row is never written to**. The step that gets skipped is **a drawing** (its step 5): a look,
an SVG, its pictures and a silhouette of the row's own; a row warned of before it exists names what its badge shows too
(`LookSpec::announced_as()`; **cues**). There is no generic to borrow, and
`picture-tables/tests/pictures_of_the_catalogue.rs` fails if two rows share a picture or two looks
share a silhouette.

**A new row's thought is judged under the cues rule** (**cues**, "The thought bubble is a cloud, a street sign and at
most one beside it"; inbox #2066 in velvet-kestrel), and its line goes in `docs/EVENTS.md`, "What each thought
teaches": the lesson, and how its signs and words teach it. **A row that raises one names the street sign that shows it**
(`ThoughtSpec::shown_by()`), one that exists before a new one is drawn. **Every row declares its thought**
(`row.thought = ...`, and `EventDef::validate()` faults a row that does not): `ThoughtSpec::to_avoid()` with the answer true of
it (`.crossed_for()`), or `none()` for a harmless thing (no thought says that a thing is harmless, inbox #2587 in tiny-pelican), for a figure who is
neither to avoid nor to point at and for every row that has a warning or a thought of its own; its reason stands in a
`// Thought:` comment above the line; a row that raises one also says what she calls the thing (`.called("key")`, a key of `texts::THING_NAMES`, and of `texts::THING_SOUNDS` where it is loud), and `validate()` faults one that does not. `SeenThings` (the crate `hints`) names a thing only by the cases its row declares, and no thought comes from
a rule that sorts every row alike, which is the generalizing the player objected to (inbox #2066 in velvet-kestrel).

How a row is drawn is a `LookSpec` (`EventDef::look()`): its picture, the picture it warns in,
whether a shadow goes under it, how far behind it what it trails reaches (a lead, a pack), whether
a rider of it may be drawn as the pelican and a roadblock's guard sides. The looks (the crate
`event-looks`) read those settings from that part and the row's body part; what a picture needs of
the live event's field or route is the event's to answer.

If it needs behaviour no setting covers, add a setting to the part that owns the rule (and the draft
field or statement that writes it), or a new part with a field of its own on `EventDraft`, and handle
it in the ability that owns that rule in `game/crates/an-event`, or in a new `Ability`
(`ports/src/abilities.rs`) that `compose()` (`an-event/src/the_event/compose.rs`) adds for the rows
whose data ask for it. **An ability that keeps state saves and restores it** (`save()`, `restore()`),
or a streamed-out event comes back with it fresh and nothing says so.

## The fields that are decisions, and the ones that are not

`references/fields.md` says what each means and is read before a row is added or one of these
changes. In one line each:

- **`spawn_mode` is a decision**: `SpawnMode::Map` unless the whole content is the moment it happens to
  her (`SpawnMode::AheadOfPlayer`) or traffic on her line she answers with a route
  (`SpawnMode::TowardPlayer`). Neither director-sited mode may obstruct.
- **`on_her_way` and `lethal` are decisions**; a row that ends the day (`LethalSpec::ends_the_day()`)
  decides where the thing goes as well as what it does.
- **The role is not a decision.** `event_rules::role_for()` reads it off the def, and a row that
  wants another role needs a change there, not a new field.
- **`obstructs_within()` is not a decision**, and `pavement_side` usually is not one either. A row standing still
  on a sidewalk leaves her no lane of it or says that it does (`leaves_a_lane`), and `validate()` faults the row in between.
- **A flock (`FlockSpec`) changes what a row *is***, and `departs_at` matters only for a stationary event
  with a `duration`.

## The telegraph fairness contract

**A player who starts walking away the instant an event becomes visible must get clear before it
hurts.** `EventDef::validate()` asks it, and `rows/tests/catalogue_rules.rs` asks that of the whole
catalogue on every day at every heat. A violation is a bug, not a difficulty setting.

One documented exemption: `AMBIENT` events, which never "appear". Nothing is city-wide: every row
has a place and an edge to walk out of, the loudspeaker masts included.

A director-sited (`AHEAD_OF_PLAYER`/`TOWARD_PLAYER`) event is **not** an exemption. A crossing
has no telegraph she can see coming from down the street, so its contract is paid in geometry: the
director sites it a row-specific lead ahead of her. `EventDef::validate()` faults a `TowardPlayer`
field that would reach her from where it is created, and any director-sited row that obstructs,
because nothing checks a route around a thing with no tile.

**For a row warned of before it exists, "becomes visible" is its badge**, and the contract is held
against a flat minimum, never a figure worked out from its field or speed
(`references/warned-first.md` has the whole of it).

**Every pursuer is held to the pursuit contract as well** (`rows/src/event_refusal.rs`, which
`EventDef::validate()` asks), warned first or not, and three things bind a change to any of them.
The day-3 dog's approach keeps its separate notice floor (`tuning::PURSUIT_MIN_NOTICE`). A pursuer
that waited for her, a robber included, warns inside its one radius on its own clock
(`PursuitSpec::warns_for()`), so that floor bounds nothing it does (inbox #788 in minty-lemur). And
**verify escape with the actual Baby meter**: reaching the pursuit cap after the baby cries is a
lost day.

## What telegraphs, and what is warned first

**A thing telegraphs its coming only if it goes fast, comes toward her, and carries a heavy penalty
— it can end the day or hit her hard** (PLAYTEST-145 18-23; olive-hedgehog #598). A thing that does
not is **outside** the screen-edge badge and warning-first placement (`EventDef::telegraphs_its_coming()` is
false), and its in-world telegraph still satisfies the fairness contract. `docs/EVENTS.md`, "What
telegraphs", has the rule row by row with each row's numbers. **Do not turn a row's telegraphing
off to make a contract pass**: whether it telegraphs is the rule's question, not the contract's.

**A row that arrives from off screen under the badge is warned first, for at most
`tuning::WARNING_ALONE_MAX`, and is then created just out of sight** (PLAYTEST-145 2; busy-quail
#569; calm-kestrel #559), with **no pop-in** (olive-hedgehog #598), which
`the-game/src/play/tests/no_pop_in.rs` holds on real days walked and run every way (`references/warned-first.md` says
what it lets by). **The warning time is the row's own number** (PLAYTEST-145 1): nothing about where a thing is
created is derived from its telegraph. **No pursuer gives up on a walker** (olive-hedgehog #598),
but one something shut holds with no short way round in her view, which stares and turns away
(`docs/EVENTS.md`, "A chase never stands running against something shut").
The design is `docs/EVENTS.md`, "Everything arrives from off screen"; the contract such a row is
held to, what is created with its telegraph spent, and the one thing that is not warned first is
`references/warned-first.md`.

**There are two kinds of charge, and every charger is exactly one** (velvet-marten #699, #705;
calm-kestrel #559; busy-quail #569; bouncy-owl #1774). **Off screen**: warned of by the badge, then
in her view already charging, always. **On screen**: already in the world, no badge wherever its
charge begins, and a warning in her view when she comes close, then a charge under its own rule.
`docs/EVENTS.md`, "Every charger that does not arrive charging warns first", lists every charger
with its kind; `references/warned-first.md` and `references/pursuits.md` hold what each kind asks
of the code.

## The contract is per event and the player experiences the sum

**Nothing else happens inside a lethal event's field.** A lethal event (`ends_the_day()`) keeps its whole
outer radius clear of every other event at placement (`placing::room_around()` in `facts`), and it
is the one spacing rule with no fallback — one that cannot find room is not placed. A new lethal row
inherits this, not just the telegraph. Held are the judge, which refuses a place inside such a field and such a field
round a thing that stands (`street-judge/src/tests.rs`), a waiting mast on a real day with a lethal row put beside it
by hand (`the-game/src/placements/tests/fields.rs`), and who is exempt (below). **No test walks a planned day** from
`plan_the_dawn()` for the rule, because the walk would find no field to ask:
`role_for()` makes a lethal row placed on a tile a `Wall`, which is exempt, except
a one-shot, a scenery row or an ambient one (it returns `None` for the last two before it reaches
the `Wall` check), and the catalogue's one one-shot is not lethal. **A row a dawn phase or a unit
places whose plan keeps its field clear (`EventPlan::keeps_its_field_clear()`: it ends the day, is
not a `Wall` and does not pursue) adds the walk**, among the tests of the crate that places it
(`dawn-phases`, `dawn-draws`). That covers a lethal one-shot, a lethal scenery or ambient row, and a lethal plan
built without `give_role()`, whose role stays `None`. **The cyclist the director sends is the one
lethal row no placement judges, and what is already placed near his route is lived with**: what is drawn
appears, and the only lever is not to draw something new where it is not allowed (inbox #1836 in crisp-hedgehog), so
the director never refuses him for a placed plan and nothing drawn is refused, withdrawn or held back
because of him. The city is a board of slots, each unknown until it is drawn and drawn once; a slot
the dawn or a walk drawn whole before she set off decided is already filled, and only a slot still
unknown draws while she walks, so no draw is made to wait for him or to keep out of his way.

Two exemptions, both about a field with no fixed place to keep clear: a **wall** placement, which
is off the day's routes by construction, and a **pursuer**, which follows her.
`EventPlan::keeps_its_field_clear()` names both, and `facts/src/plan/event_plan/tests.rs` holds
who is exempt. The reasoning is `docs/EVENTS.md`, "The contract is per event, and the player
experiences the sum".

## A lethal radius and a solid body are the same mechanism

The player is stopped with her centre `obstructs_within() + PLAYER_BODY_RADIUS` from the centre of a
thing, so a lethal event whose body reaches its own inner radius **can never fire at all** —
which is not an unfair event, it is an event that has quietly been switched off, and that is worse.
`EventDef::validate()` faults the arrangement.

## Anything that stands still is solid at the width it is drawn

`obstructs_within()` is **half the silhouette** and not a balance value — the spread's look
(`event-looks/src/people_and_animals/spread.rs`) draws a blocking object at exactly the width it obstructs for the same reason in the other
direction.

Four exemptions, each written down in `docs/EVENTS.md`, "Solid things are solid": anything
**mobile** (a moving wall pins her) but a car that drives, anything **director-sited**
(`validate()` faults it), anything with nothing drawn in the world
(`LookSpec::is_drawn_in_the_world()`: no picture, or shown only by its badge), and a **flock**
(`validate()` faults that too — several bodies wheeling inside one disc have no silhouette to be
half of, and being walked into is the event). `everything_that_stands_still_is_solid`
(`rows/tests/catalogue_rules.rs`) requires everything else to have one.

**A body is a route cost, not a closure.** `BODY_A_PARK_CAN_HOLD` (`dawn-phases/src/spoilers.rs`) is the
`obstructs_within()` a spoiler may carry and still count as something a park can hold — a body you can
walk around does not close a park; one you have to route around does. **If a rule tests
`obstructs_within() > 0`, ask whether it means *has a body* or *closes ground*.**

**A car that drives is the one body that moves** (`VehicleSpec`: the patrol car, the fire
engine and the unmarked van). It never moves into her, its `obstructs_within()` stays zero, and its lethality is a strike
area ahead of its nose, only while it drives its route, only with her on the carriageway, under the
crowd car's contract of the carriageway and the horn instead of a telegraph. It gives way where the
crowd's cars do. `references/event-cars.md` owns that rule and the seven traps.

**The unmarked van (`abduction`) is such a car with no lethal core**: it drives up and stops for her, and
its one man gets out no nearer her than his least gap (`pursuit::least_gap_beside_her()` in `base`, stated over
distance and measured from his lunge, never from his catch). Below the hunting rung his errand is a passer-by,
whom the crowd hands him through `ports::PassersBy` (the van stops as the other kind does and only where one stands on the street within reach of its man's
door, the stop's last condition `has_someone_to_take()`; he runs at one at no more than the pace every pursuer on foot is held to); he grabs the one he reaches, or walks back with nobody, and is never dangerous to her; from the hunting rung he comes for her on one van in two (the director's kind bag hands the other the cold van, `HuntSpec::one_in()`), and in the escape on every van. No van stands at dawn: it is sent ahead and warned first
in its lane. **A man a vehicle lets out looks at the one he is after from his first frame**, her or the
passer-by, and turns with them while his hand is up (`that_chase/pursuit.rs`, `that_chase/officer.rs`); and he is drawn
whole from the frame he is put down to the frame he is in, never growing out of the vehicle or shrinking into it
(inbox #2329 in pebbly-otter).

## A fixture can move, and a pacing route (`RouteSpec::pacing()`) is how

A **beat** rather than a journey: it walks its route, turns round at the ends, and neither departs
nor expires. A stationary source is a line the player draws once; a man pacing a stretch of
sidewalk is a timing problem on top of a routing one.

The price is the body: anything mobile is exempt from the solidity rule, so making something pace
**takes its `obstructs_within()` away**, and what has to replace it is intensity.

## Nothing vanishes while you are looking at it

**The one exception is a figure given a door** (`EventWord::GoInAt`): it walks to the door's
pavement, steps into the doorway and is gone there, because the door explains it and the player
asked for it (minty-hedgehog #449). That figure is also hidden inside a checkpoint hut for the
walkers' hold and drawn again on its far side, as a walker is, because it is held as a walker is
(`an-event/src/that_drive_or_leave/door_queue.rs`): the one other vanishing in her view. Nothing else
ends in her view.

An event that is over **leaves** (`be_done()`, `an-event/src/the_event/turn.rs`): it emits nothing,
cannot end the day, carries no cue, and moves until it is out of her sight before it is deleted: past
`EventDef::out_of_sight_beyond()`, which is `tuning::OUT_OF_SIGHT` and as much again as what the row
draws trailing behind it (the loose dog's lead, the schoolchildren behind their leader, the policeman
behind the robber in the street chase). **It is over
the moment it starts leaving.** What never leaves, the one thing that leaves and is not deleted (the
guard who set off from a barrier), and how streaming treats a departure are `docs/EVENTS.md`, "Going
away". Three things a coder must not miss:

- **A departure that starts beside her, or that she can stand against, is held to the sight rule**
  (`must_clear_sight`, `an-event/src/that_drive_or_leave/departure.rs`): a completed task's departure, a
  car that drives, the guard walking away from his barrier, the man a vehicle let out walking back to
  it, and a walk down a way it was given. The backstop clock (`LEAVING_GIVES_UP` there) does not end one of
  these while she could be watching; it ends every other departure, a cat's or a flock's included,
  watched or not.
- **A plan streamed out while its guard is spent or leaving must carry that**
  (`save()` in `an-event/src/that_chase/barrier_post.rs`), or the barrier comes back armed.
- **Streaming is a way out too.** `stream_around()` (`the-event-manager/src/manager/streaming.rs`) keeps
  any live instance within `EventDef::out_of_sight_beyond()` of her in the world however far its route is, or a car she follows out of
  its street is deleted in front of her; a leaving plan it does stream out is spent.

## Pursuits, flocks and moving pictures

**A fairness contract about a moving encounter is stated over distance and checked by walking**,
never by asserting the numbers it was written from. A pursuer closes to its stand-off
(`pursuit::standoff()` in `base`) and lunges from there; a charger that waits for her charges on a clock,
never on a distance; **no row but the checkpoint guard may start `Start::ChargesAtOnce` without the
player's word** (inbox #764 in minty-lemur, inbox #788 in minty-lemur). The traps are
`references/pursuits.md`.

A thing made of several bodies is a `FlockSpec` (`EventDef::flock()`); a moving thing bobs by distance covered;
a partly animated scene keeps its still pixels and its moving pixels in separate layers. All three
are `references/flocks-and-moving-pictures.md`.

## The day follows from its seed, and excitement is a pure query

**Do not move a guarantee out of the dawn (`plan_the_dawn()`, the crate `dawn-phases`) or a unit's own
draw (`UnitDraw`, the crate `dawn-draws`) and into the streaming.** Every guarantee is stated over a day and is a property of
the plan, which the dawn and each unit's draw make the same whatever her path, but for a unit a
beat her walk laid or a row a mark rigged stands in or beside, which draws round it on purpose
(the beats, inbox #1521 in breezy-magpie; the rigged row, inbox #1520 in breezy-magpie), and the
units touching one whose draw that changed, which can differ with it; what streams is the instantiation, and a spent plan stays spent while a running one resumes. **Do not add a code path that feeds her
excitement meter from outside `Baby`**: `Baby` asks each owner of sources (`ports::ExcitementSources`)
and sums what they answer, and anything that emits is a source there, which asks whether a wall stands
between it and her. The
reasons and the traps (the stream radius against the widest field, what a stream-out carries, the
caret's projection and the wall) are `references/plan-and-excitement.md`.

## Things deliberately not done

**No `impulse` field.** A sharp spike is a short `duration` at a high peak.

**Events are defined in code, not in data files** — reviewable in a diff, and assertable as a whole
catalogue in a test.

**No spatial hash.** The concurrent count stays a few dozen even on the last day; a linear scan is
free.
