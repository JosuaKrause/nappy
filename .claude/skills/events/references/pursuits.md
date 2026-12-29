# Pursuits

Read this before touching a row's `pursuit` or `notice`, `PursuitSpec`, `NoticeSpec`,
`an-event/src/that_chase/pursuit.rs`, `an-event/src/the_event/notice_run.rs`, or any charger, robber or
guard. A path below that begins with a crate's name is under `game/crates/`.

The mechanics — the stand-off, the break-off as a rate, the waiting state — are
`docs/MECHANICS.md`, "Running that matters" and the sections under it. **A fairness contract about
a moving encounter is stated over distance and checked by walking**, never by asserting the numbers
it was written from.

**Every charger is one of two kinds of charge** (velvet-marten #699, #705; bouncy-owl #1774): an
off-screen one comes under its screen-edge badge and enters her view already charging
(`warned-first.md`), and an on-screen one is already in the world, never shows a badge, and warns
her in her view when she comes close before it charges by its own rule (below). **A warning of an
on-screen charger starts only in her view**: a waiting charger notices her only with all of its
warning picture in sight, a vehicle stops for her only where it and its men would stand whole in
sight (`would_stand_in_her_view()`, `an-event/src/the_event/turn.rs`, asking `sees_all()` of the view it
is lent: the camera's view less, in the joystick scheme, the two bottom corners its controls cover;
feathery-lynx #581), day 13's guard set on her warns in place only with all of his warning in sight, is
sent as an off-screen charger only once he is wholly off the camera's view, and waits in between
(`resistance/src/tasks/roadblock/guard.rs`), and a door's crossing is warned of by the hut
guard whose raised hand is all in sight (`hut_that_warns()`, `the-event-manager/src/manager/doors.rs`). A charger that fits neither kind is fixed by such a check,
never by a badge.

**Three things bind a change to any pursuer, and `SKILL.md`, "The telegraph fairness contract",
states them**: the day-3 dog's separate notice floor, the clock a pursuer that waited for her warns
on, and verifying escape with the actual Baby meter.

## The traps

- **Clamping the approach at zero is not a stand-off.** The pursuer stands still while *she* closes
  the gap and dies on the first lethal frame. It closes to its stand-off
  (`pursuit::standoff()` in `base`) and lunges the moment she reaches it, so the chase starts at the
  stand-off however she came. **A pursuer that stands still for its notice
  (`PursuitSpec::stands_for_its_notice()`) closes nothing and keeps every lunge**, which
  is what keeps standing from being this trap for one that comes for her (woolly-penguin #748);
  one that waited for her charges on its warning's clock instead (next trap); one that sets off
  beside her charges from where it stood once its notice has run. A wall between them that holds the lunge back is the same trap: at an
  alley mouth the line clears with her already inside the stand-off. The notice, the lunge and the
  catch all ask for a clear line, so a held lunge is not deferred until the line clears: the pursuer
  holds the ground of one that sets off beside her (the held lunge of `that_chase/pursuit.rs`) — it stands while
  she is nearer than the stand-off and follows at it once she is further, or only stands if it
  stands for its notice — and lunges once she is back at the
  full stand-off; a timed notice does not run out while she is inside it (`hold_the_notice()`)
  — a notice ending there is the same trap, reached by her standing still.
- **A waiting charger has one radius and charges on a clock, never on a distance.** Charged at a
  stand-off while she walks into it, `pursuit::PURSUIT_REACTION` of its approach is worth about a fifth of a
  second, too short to turn and run. So every charger that waits for her (the waiting dog, the
  alley robber, the hunting roadblock's guard) warns for its row's `PursuitSpec::warns_for()` from
  the frame it notices her inside its one radius, and charges only if she is still inside once
  that has run; out of the radius first, it waits again (`warns_by_radius()`,
  `notice_time()`; inbox #788 in minty-lemur). **Every charger's warning and notice
  radius come from one `ChargerTiming`** (curly-moose #803; minty-dolphin #834): the catalogue
  builds its rows from the run's (`EventCatalogue::of_run()`, `--chargers`), a row
  writes its radius and the run draws it at `ChargerTiming::notice()`, so a charger is never given
  a warning or a notice radius of its own; the stairwell masked man is the one exception. **Running while it warns counts for nothing**: the pursuit adds to
  `PURSUIT_SHAKEN_OFF`'s count only once it has charged, or a half-second run beside a roadblock's
  band would send its guards off with no lure. Behind a wall at that moment it goes on warning until the line
  clears. A late notice, at an alley mouth, is answered by the warning: a walker has its whole length to
  leave, and a runner coming in deep may be charged and outruns it. It notices her only with all of
  its warning picture in sight (`would_stand_in_her_view()`, asking
  `sees_all()` of the view it is lent, so
  never under a corner the joystick's controls cover); an event stepped with a view of no
  area gets the radius alone, so a test of the view hands it one that has an area. **The masked man does not
  wait for her**: he runs a line rather than pursuing, and her step onto the door to his stairs sends
  him (`EventPlan::come_whenever_she_steps_on()`, `sent_to_her/set_off.rs`; minty-dolphin #852): he is not in the
  world until then, and comes running from the top flight of the stairs once his badge has been up for
  `event_catalogue::MASKED_PURSUER_BADGE_ALONE`, inside the door's black, with no
  warning clock (`warned-first.md`). She cannot set off until the picture of his stairs is there, so his start and hers are both told from it. **He is no pursuer on
  purpose**: `PURSUIT_SHAKEN_OFF`'s third of a second of running would end his chase halfway down the
  first flight, and she has to run to the door (inbox #764 in minty-lemur).
- **The checkpoint guard is the one pursuer exempt from the stand-off, by the player's choice**
  (inbox #764 in minty-lemur, inbox #788 in minty-lemur). His warning comes before he exists — from the frame she crosses a
  door's line, the hut's guard across the road (the nearer hut's where the far one's
  hand would not be all in sight) raises his hand for every
  charger's warning (`ChargerTiming::warning()`); back across first, it is called off — and once it has run with her
  still across he charges from that hut, inside his own stand-off
  (`Start::ChargesAtOnce`: no notice of his own, telegraph 0). So his charge is not met at the
  stand-off: the answer is the warning — go back, or go on running — whose calling off
  `the-event-manager/src/manager/tests/doored.rs` holds. **No other row may start `Start::ChargesAtOnce` without the player's
  word**: on any other pursuer it is exactly the trap above.
- **A break-off stated as a distance needs two inequalities, and they fight.**
  `tuning::PURSUIT_SHAKEN_OFF` ends a chase at a **rate** — the gap opening — which only running can
  do, and it is stated over *her*, because a proxy over the pursuer's geometry resets at every
  corner and kerb.
- **Check it with a rig that accelerates.** Nobody turns round in nought seconds; reversing a walk
  into a run takes `(WALK + RUN) / ACCELERATION`, and the contract includes it.
- **A rig that runs on a timer runs into it.** The director sites a pursuit in front of the
  direction she is *actually travelling*, so a `--flee` that starts early puts the pursuit in front
  of the run. It waits for the chase.

## The waiting state

Two more, about the waiting state (`EventDef::waits_for_her()`): **whatever follows it starts when it notices
her**, not at dawn — for a pursuer its warning's clock, for anything else its telegraph; and **whatever draws it asks `is_waiting()` as well as `is_telegraphing()`** — each is
false in the other's phase, so a picture that asks only the second holds its whole wait in the
wrong posture.
