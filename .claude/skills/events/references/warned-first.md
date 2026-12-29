# Rows warned of before they exist

Read this before touching `WarningSpec::warned_first()`, `WarningBoard` (`ports/src/warnings.rs`),
`EventDef::as_warned()`, `the-event-manager/src/sent_to_her/` or a pursuer sent from out of her sight. A path
below that begins with a crate's name is under `game/crates/`. The design, row by row, is
`docs/EVENTS.md`, "Everything arrives from off screen"; this file holds what the fairness contract
asks of such a row and the traps in the code.

## What the contract asks of a row warned first

**For a row warned of before it exists, "becomes visible" is its badge**, and the contract holds
`EventDef::warning_time()` — the badge to the earliest it can reach her — against
`minimum_telegraph()`, which for such a non-pursuer is the flat `tuning::OFFSCREEN_WARNING_MIN` (a
second, the player's time to react), never a figure worked out from its field or speed — the fire
engine and day 13's column included, whose place follows her so a walk out of their field is not one
she can take during the badge. A pursuer warned first is held to `validate_pursuit` like every
pursuer: its telegraph is the approach she watches once it exists. A sent robber or guard instead
arrives chasing, with no approach: its notice is its badge alone. Running while it is offscreen
counts toward `PURSUIT_SHAKEN_OFF`, so it can be shaken off before it becomes visible (tall-owl).
`EventDef::validate()` requires that badge and validates its chase without inventing an approach.
What binds every pursuer, warned first or not (the day-3 dog's separate notice floor, the clock of
a pursuer that waited for her, verifying escape with the actual Baby meter), is `SKILL.md`, "The
telegraph fairness contract".

## From the badge to the thing

A row that arrives from off screen under the screen-edge badge is one
`EventDef::warns_before_it_exists()` answers true for: its row's `WarningSpec::warned_first()`, or made so
by `EventDef::as_warned()`, which a warning of what is sent to her goes through. It stands first as a
`Warned` on the `WarningBoard` (`put_up()`; PLAYTEST-145 2): nothing in the world, the badge up at once for the
row's own `EventDef::warned_for()`, **at most `tuning::WARNING_ALONE_MAX`** (`validate()` faults
longer; busy-quail #569), its place moving only with her walking, so the badge never jumps: it is
fixed against her, or, for a thing that keeps its line (`Warned::along`: the
cyclist and the charging dog), moves along that line only.

Then the thing is created **just off screen** (calm-kestrel #559), where its ground has a place for
it from where she is by then: `SpawnSiting::just_out_of_sight()` (`finding-the-way`) puts everything it can
draw (`event_boxes::footprint_of()` in `rows`) wholly outside the camera's whole view, corners included, never
nearer than the view's half height (`offscreen::min_boundary()`). **No pop-in** (olive-hedgehog #598):
`the-game/src/play/tests/no_pop_in.rs` walks and runs real days over eight bearings and fails where anything appears or
goes in her picture, two walks by itself and the fourteen days with `OLD_SWEEPS=all`. It lets two breaks by, which its
ignored test names: a queued car pushed back into the picture, and a chaser who gave up and ends in it. Each kind of row has its own ground, listed in the doc; a
pursuer sent from out of her sight (the resistance's trap, the torn poster's man on foot) is one
`SpawnSiting` search under its named rules (`ports::StartRule`; `sent_to_her/poster_pursuer.rs`,
`resistance/src/tasks/pursuers.rs`).

- **A non-pursuer is created with its telegraph spent** (`warned_to_come()`,
  `the-event-manager/src/manager/living.rs`), since the warning was the telegraph.
- **A pursuer is created with its telegraph still to run**, since its telegraph is its approach —
  except one that arrives chasing (`Start::ArrivesChasing`): the resistance's sent
  robber and guard, and a torn poster's pursuer on foot (olive-hedgehog #598).
- **Where its ground has no place when the warning's time has run, it is asked again each tile she walks, for at
  most as long once more, and then the warning is withdrawn** (`WarningBoard::tick()`); a
  withdrawn day-3 dog is owed again. **A badge is not to come down with nothing after it**
  (minty-dolphin #852), so a row's place is asked for enough before its badge goes up that the second
  ask has one: the cyclist and the charging dog keep the
  street and sidewalk their badge chose (`ComesBy::HerLine`, `ComesBy::HerHeading`), the line
  asked to have a place on it past as far as her view can come meanwhile, so nothing she does off that line is asked.
  **A sent pursuer and the fire engine keep their place too**, and no badge goes up where their way to it is shut: the
  engine its road (`placing::place_on_its_road()` in `facts`), the pursuer his start while it is still one
  (the rules that ask whether it still stands). **A place she can see is no place**, nor one with a checkpoint between
  them: his search is asked again whole, never a second set of rules, and with none in that time he is owed
  (`WarningBoard::owe()`).
- **A row a place sets off** (`EventDef::is_set_off_by_a_place()`: the masked man on the escape's
  stairs, the escape city's explosions) is warned of the moment she comes within its
  `sets_off_within()` of where it starts (`sent_to_her/set_off.rs`; minty-dolphin #852), and created there
  rather than where a siting finds a place, only while everything it puts on the screen there is
  out of her sight, what it leaves where it goes off included (`event_boxes::footprint_of()`,
  the explosion's crater), with its badge up for its row's own `warned_for()` first. **A plan may be
  sent by her step onto a piece of ground instead** (`EventPlan::come_whenever_she_steps_on()`, the
  masked man, whom the door she takes to his stairs sends): its row's `sets_off_within()` then says how far from its start
  the step puts her, which `EventDef::warning_time()` counts from after the badge's time alone and which has to be warning enough
  with it. The badge's time is over before the door has put her down in sight of the start, or he is refused as
  appearing in her view. A fresh one comes each time she steps there.
  **The badge of a thing that comes all at once (`EventDef::comes_all_at_once()`: the explosion, whose
  badge is the whole of its notice) goes up only where her running for the whole of it cannot bring the
  place into her sight**, so it never comes down without its bang (minty-dolphin #852), and `set_off.rs`
  sets it off from far enough out that walking or running at it never makes the badge wait: its row's
  own distance (`event_catalogue::FINALE_EXPLOSION_SET_OFF_WITHIN`), or what is out of her sight
  (`tuning::OUT_OF_SIGHT`), how far her view can come meanwhile and what it draws, where that is more.

**Every screen-edge badge comes from this path** (minty-dolphin #852): a warning, then the thing it
created keeping the badge until any of it is in sight (the event's `was_warned_of`,
`BadgeModel` in `screens`). Nothing in the world is measured for one, and a danger already in the world
carries none.

**A charger is one of two kinds, and only the off-screen kind has a badge** (velvet-marten #699,
#705; calm-kestrel #559; busy-quail #569; bouncy-owl #1774). An off-screen charger comes by this
path and enters her view already charging, always, never standing or walking: a pursuer warned
first arrives chasing (`Start::ArrivesChasing`), the day-3 dog arrives on its running approach, the
masked man runs his line from the tick he exists. An on-screen charger is already in the world and
never carries a badge, wherever its charge begins: it warns her in her view before any charge
(`pursuits.md`). So a charger whose warning could start out of her sight is fixed by a check before
that warning (the waiting charger's view, a vehicle stopping for her only in view, day 13's guard
warning in place only with all of his warning in sight, sent under a badge only once wholly off the
view and held in between, a door's crossing warned of by a hut guard whose hand she can see all
of), never by giving it a badge.

**The warning time is the row's own number** (PLAYTEST-145 1). Nothing about where a thing is
created may be derived from its telegraph, and a row's telegraph is not shortened by shrinking its
field.

**The day-3 dog keeps its gold timing, in the player's terms**: the warning is badge to visible,
the chase is lunge to catch, and the chase has three answers, one each for her walking into the
dog, standing, and walking away from it. `the_lessons_dog_keeps_its_gold_timing`
(`an-event/src/that_chase/tests/walked.rs`) fails if one of the three moves, and `the-game/tests/real_days/lesson_dog.rs` if the
warning does: the badge up alone until there is a dog, and the dog in the picture as the row's time (`warned_for()`) ends. **No pursuer gives up on a walker**
(olive-hedgehog #598): every chase lasts `tuning::PURSUIT_TIME`, a long cap, so walking away loses by
construction; running ends it at `PURSUIT_SHAKEN_OFF`'s rate. **The one other end is something shut**: a chaser it
holds, with no short way round that she sees the whole of, stares for a moment and turns away
(`that_chase/pursuit.rs`),
so a start is sited with its way open and the rule is never what a wrong start leans on.

## What is not warned first

**A patrol sent down the road.** It does not telegraph its coming at all (slower than a walk; its
strike is a car's, warned the way a car warns, see `event-cars.md`). A convoy is sent at her and
warned first, in the lane beside her as day 13's column is (`EventDef::as_sent_ahead()`), on an
ordinary day and in the escape alike: the escape's `military_convoy` trucks are the director's to
send (`DaySpec::hands_the_director()`), not places its plan stands. **Do not add a row to this
list, and do not cite it as the reason something else is not warned first.** What stands in the way
of it is `docs/EVENTS.md`, "Everything arrives from off screen".
