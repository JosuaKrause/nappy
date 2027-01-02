# Nappy — Mechanics & Tuning

The balance constants two or more parts of the game read stand in the `base` crate, most of them in
`game/crates/base/src/tuning.rs` (the `tuning` module); one that a single part reads is a `const` in that part's
own file. Values below are the design intent; the code is the source of truth.

## The two meters

### Sleepiness (0 → 100)

The win meter. Fills only under the right conditions.

| Condition | Rate (per second) |
| --- | --- |
| Walking, excitement below calm threshold | `+0.42` |
| Walking, in a **four-block calm zone** | `+0.42 × 20` = `+8.4` |
| Walking, in a **two-block** calm area | `+0.42 × 28.3` = `+11.9` |
| Walking, in a **single-block** calm area | `+0.42 × 40` = `+16.8` |
| Running | `0` (never fills while running) |
| Idle / near-idle | `-1.0` (drains) |
| Excitement at or above `EXCITEMENT_CALM_THRESHOLD` | `0` (frozen, never drains) |

**Key rule:** while `excitement >= EXCITEMENT_CALM_THRESHOLD` (default `35`), sleepiness does not rise at all.
It does not drain either — the baby is just too interested in the world.

At `sleepiness = 100` the baby falls asleep and the day enters its **return phase**.

**In acts III and IV, the return leg owes its own pressure.** `owe_the_return()`
(`game/crates/the-event-manager/src/sent_to_her/queue.rs`) runs the moment `Told::ReturnBegan` is told, owing
`RETURN_PATROLS_PER_ACT` (`[0, 0, 2, 3]`) extra `police_patrol` rows, each rigged into her route's bag so its
marble is drawn within `RETURN_PATROL_WITHIN_THE_NEXT` events of the one before (a patrol with no room then
waits for a later turn that has some), and switching its pacing to `RETURN_PATROL_INTERVAL` (9–16s, tighter than
the ordinary 11–26s) for the rest of the day — see `docs/EVENTS.md`, "The return owes her patrols", for the
siting and the fairness. Acts I and II are untouched, so the days she is taught the mechanic on stay exactly as
they were.

**Where a day is won.** These three numbers are pitched against the *day*, not against each
other, and they are what makes the walk the game:

- A whole day of undisturbed street walking reaches about **76** of 100. The street is real
  progress and can never be enough, so circling the starting block cannot win a day.
- A calm stretch clears the meter in **11.9s** in a four-block zone and **6.0s** in a single
  block, and the walk out has already contributed. A second in a park is worth twenty on the
  pavement, because the park has to be *obviously* the answer. **The reward moves whenever the walk
  to it gets harder**: everything between the doorstep and the park — a solid catalogue, a crowd
  that bites, a pacing man, a robber — is spent on the way there, which is where the day is meant
  to be lost, and a reward left the same length while the journey grows turns the park into a wait.
- Standing still drains faster than walking fills, so waiting is never a strategy — but it
  drains *slower* than a calm zone fills, so stopping to let something pass stays a move
  worth making.

**And the calm has to be big enough to walk in.** The three rates above are jointly sufficient for
a *lap*: progress requires motion, so a calm area smaller than a stretch of walking is somewhere you
circle rather than somewhere you go. A four-block calm zone is 928×1008px — 11.0s corner to corner
against the 11.9s a full meter takes — so the calm is a route. A two-block zone is the same claim on
one axis: 928px long across or 1008px up, 7.5s or 8.1s end to end against the 8.4s two blocks fill in. The margins are narrow
and it is the relationship rather than either number that has to survive: **a calm area must be more
than one lap wide.** See `docs/CITY.md`, "Calm zones".

**The rate is a curve over the lot's size, and it exists to pay for that lap rather than to be
generous.** It goes as `1 / sqrt(blocks)`, normalised so a 2x2 zone is the base — **20x for four
blocks, 28.3x for two, 40x for one.**

**It divides by the side rather than by the block count**, and that is the trap in it: a 1x1 against a 2x2 is a
factor of two in width and *four* in area, so dividing by blocks makes a single block four times a zone where
twice is what the design wants. It is also what the design says in words — *a lap is a length, not an area.*
Paying inversely to width pays every size about the same for one traverse of itself — **1.5 traverses for a
single block against 1.02 to 1.1 for a zone**, against 2.75x apart at a flat rate — so a small calm area is not
the weaker destination for a reason that has nothing to do with what it is, and *which* calm area to head for
stays a real question. What is meant to hold is that ratio rather than either number.

**A day is aimed at a minute of play, with a grace of three and a half.** Dusk — 210s on an
ordinary day (1 to 5), 180s once curfew shortens it (6 on) — is the outer bound, not the target: a
day walked well is over in about a minute, and the rest of the clock is there for a day that goes
wrong. It also means the day is not lost to the *meter* — once calm ground is reached the meter is
a formality — so **the difficulty has to live in the walk**, which is what every obstacle between
the doorstep and the park is for.

The first two are claims about `day_length()` rather than about numbers, so lengthening the day must not quietly
make the street sufficient again. That calm ground puts it to sleep well before the street does is held in
`game/crates/her/src/baby/tests.rs`.

### Excitement (0 → 100)

The lose meter. Anything interesting in the world pushes it up.

Sources:

| Source | Contribution |
| --- | --- |
| Proximity to an active event | `peak × falloff(distance)` per second |
| Proximity to a passer-by | `4.2 × falloff(distance)`, inner `22`, outer `30` |
| Proximity to a passing car | `5.4 × falloff(distance)`, inner `38`, outer `104` |
| Running | `+ (speed − walk_speed) / (run_speed − walk_speed) × 14.0` per second |
| Standing in an alley | `+3.0` per second (slow, constant dread) |
| Sudden events (cat dash) | one-shot impulse on trigger |

The crowd is the same kind of quantity as an event and is summed the same way, which is what makes the **noise
floor emergent**. There is no city-wide "background noise" number anywhere; a street is loud in proportion to
how busy it is, and a park is quiet because no crowd walks it: the people sitting and standing in it are scenery
and make no sound (`game/crates/park-people`). Both facts are visible on screen, which a constant never could
be.

Excitement moves at the **net** rate, `incoming − decay`, and the decay is two things multiplied:
what she is doing, times what she is standing on.

| Player state | Decay per second |
| --- | --- |
| Walking | `6.0` |
| Running | `0.5` |
| Idle | `0.0` |

| Ground | × | Walking decay |
| --- | ---: | ---: |
| Calm zone | `2.0` | `12.0/s` |
| Precinct | `1.5` | `9.0/s` |
| Ordinary street | `1.0` | `6.0/s` |
| Alley | `0.58` | `3.5/s` |
| Main road | `0.02` | `0.12/s` |
| Escape basement | `0.0` | `0.0/s` (see "the meter does not fall in the basement", below) |

**The decay is what the bar shows.** A player watching the meter on a street with nothing on it is
watching this number and nothing else, so it is set from a *net* measurement rather than from
taste: the quietest ordinary pavement, with the day's own crowd on it and nothing authored in
range, loads about 1.3/s, which leaves 4.7/s downward and a full meter in about twenty-one seconds
of walking. Quiet ground has to read as recovery while she is on it, not merely come out negative
on paper.

**The multipliers are ratios; the rates on the right are the design.** Each ground is somewhere
she is meant to be able to recover at a particular speed, so a change to the walking rate re-derives
all five rather than leaving them alone. The park's own floor is that it stays a place rather than
a switch: at `12.0/s` a full meter takes eight and a third seconds to clear, which is long enough
to be somewhere she walks to and stays in.

**The ordering is motion-shaped, and that is the model.** The pram is a rocking chair with wheels
on: what settles a baby is being pushed. Walking settles her most, running is still motion and
settles a little, and standing still settles nothing at all.

**An idle decay faster than walking is the trap here**, and it is the ordering a physical reading
of "resting calms her" produces: it makes standing still the strongest move in the game — a full
meter cleared in under twenty seconds for a handful of points of sleepiness, anywhere, including
the middle of a street she has no business being on. A trace of that reads as a minute or more with
no entry in it at all.

Netting rather than "decay only when nothing is happening" is what makes the decay column
matter. Two consequences fall out of it, and both are wanted:

- **Standing still freezes the meter** rather than clearing it: the day stops moving in both
  directions at once. Waiting is not a plan, and the counterplay it replaces was always the better
  one — walk somewhere quiet, which is what the calm-zone multiplier is for and what the whole
  route is about.
- **Sprinting past an event is far worse than walking past it** — running contributes
  excitement *and* drops decay to almost nothing, so the same event hits roughly three
  times as hard. Panic is punished twice, everywhere except against the one thing that
  chases (see "Running that matters" below).

It also sets a floor on what counts as a source: anything weaker than the decay on the ground she
is on cannot move the meter on a walking player at all. That floor is a different number per
ground, which is the point — an empty alley's `+3.0/s` of constant *pressure* sits just under the
`3.5/s` an alley gives back, so it can never be a threat on its own and is never quite recovery
either, while the same trickle on a park would be nothing at all.

**The crowd is pitched so that a contact and a busy pavement cost, and a lone passer-by does not.** One person
at arm's length is `4.2`, under the walking decay, so somebody going past at the pavement's width is nearly
nobody and an empty street reads as recovery — which is the whole sentence the decay was raised for. What costs
is walking **into** them, `18/s` of jolt for a second and a bit, and that is a thing she did rather than a thing
that happened; and what costs more is several of them, because the load is a sum and a crowded pavement never
stops emitting. One car is `5.4`, and no single car is dangerous either. The danger is that on a main road there
is always another one, and the ground itself gives back next to nothing to offset it — the arterial's mean load
runs many times what its own ground recovers, where an ordinary street's load stays under what it recovers.
Above about half the meter to cross it, it is a street nobody can use rather than a route decision.

**Every one of those comparisons is against the decay on the ground it is measured on**, not
against the walking rate on its own. The spine gives back `0.12/s` and a back street `6.0/s`, so
pricing a crowd load against the unmultiplied number flatters one street and libels the other — and
standing still settles nothing at all, so the only question a street has to answer is what it costs
to walk down, which is what a route is made of.

**The bar may reach and sit at `excitement = 100` without ending the day.** The day ends crying only once a
further mass of excitement has arrived while she is already sitting at the cap — `OVERFLOW_TO_CRY` (9.5) points
inside `OVERFLOW_WINDOW` (3s), both in `game/crates/her/src/baby.rs` — so a single contact that only just
reaches 100 leaves almost nothing behind it and does not end the day, and a source that keeps her at the cap
does. See "Baby state machine", "A push at the cap", for exactly what counts as that mass and what happens to it
once she gets away from the source.

**The entity halo reads this same subtraction, per source.** `ExcitementHalo` traces every live source's own
gross points landed over the last `LANDED_WINDOW` (five seconds, the same figure the baby sums the decay above
over, `BabyNow::decay_lately`) and subtracts that source's own share of the decay taken in the same window —
shared between every source in proportion to what each landed, never below zero (`net_landed()`,
`game/crates/ports/src/shared.rs`). So the rims live at once sum to exactly what this section's net rate bought
the bar over the window, and a source reads red only while the bar is actually climbing because of it — not
merely because it is loud. See `docs/EVENTS.md`, "The visual vocabulary," for the whole cue and its colour and
transparency curves.

## A conversation

`chatting_mother` is the one row in the catalogue that takes the player's own controls away rather than costing
a meter: coming within `EventDef::detain_distance()` of an instance that has not yet chatted locks her movement
input for `detains_for()` (5s) — the run key does nothing, and she keeps no speed of her own: velocity runs out
through the ordinary friction rather than stopping her dead, the same as letting go of every key would.

**No new meter rule prices the stop**, because the idle rules above already do: sleepiness drains at
`SLEEPINESS_DRAIN_IDLE` and excitement decay freezes at `DECAY_IDLE` (zero) for as long as she is held still,
exactly as they would for a player who stopped on her own. What the conversation adds on top is the meter's own
content while it runs — `tuning::CHAT_EXCITEMENT` (25) added flat over the capture while the baby is **awake**,
and nothing at all while she is **asleep**, read off the baby's state rather than scaled through
`SLEEPING_SENSITIVITY`: a *pure* time loss means the contribution is exactly zero, not merely smaller. Five
seconds is a quarter of the lose meter outbound and only the clock on the way home, which is why the same body
reads as a different obstacle in each half of a day. See docs/EVENTS.md for the row itself.

## A checkpoint

`checkpoint_hut` — the gatehouse a region wall's own door stands, see docs/DECISIONS.md, "M62 — Checkpoints that
divide the map" — reuses the conversation mechanism above at a shorter hold, `CHECKPOINT_DETAIN_SECONDS` (2s,
`game/crates/rows/src/event_catalogue.rs`): a toll paid at every crossing of the wall has to stay cheap to
repeat, where a conversation is spent once.

**The boom between a street door's gatehouses, `checkpoint_gate`, is not an inspection.** *(2026-09-24,
the player: "Boom shouldn't inspect her. It should block her.")* Lowered it is a wall across the
carriageway; raised for a car it is ground she may walk under, at the price of that car, and it does
not come down while any of her rig is beneath it. A gatehouse does not take her in from the carriageway
the boom spans, so the inspection is where the guards are: at the gatehouses, on the sidewalks. Walking
under it is unlawful: a guard steps out of the nearer gatehouse after her — running outpaces him, walking
does not — and a catch ends the day. See docs/EVENTS.md, "Checkpoints".

**The inspection starts as she walks up, measured from the door body's own wall** — `CHECKPOINT_DETAIN_REACH`
(48px) past its solid edge, rather than a radius from its middle. A door body is something she cannot walk
through, so a trigger stated from the middle has to be wider than her own body *and* than whatever she is
pushing in front of it; stated from the wall, one number covers both, and the hold cannot be switched off by a
change to the pram. Only the nearest of a door's bodies ever captures her, so one approach is one inspection.

**She comes out just clear of the door, standing inside its own trigger, and what stops it taking her again is a
latch rather than distance.** `ReleaseLatch` (`game/crates/ports/src/shared.rs`) is armed on the way out with
the trigger's own circle and holds until she is measured outside it: standing where she was let out is free for
as long as she likes, and leaving is what re-arms the toll. Every door body whose reach she lands in gets one —
two doors can meet at a corner — so a crossing costs one hold. The escape scene's own doors reuse the same
latch.

**She and the guard are both gone for the hold's duration**, reading as *inside* rather than as frozen in the
street — `HerOrder::HideForInspection` and the hut's picture, which draws no guard while its hold runs, stop
drawing the two of them the moment the hold starts, and both are back the moment it ends, her on the far side of
the door so being let out reads as being let through (`let_her_out()`,
`game/crates/the-event-manager/src/manager/doors.rs`).

**Going in and coming out are owned by different halves, and that asymmetry is the whole of why she reappears
where she is let out.** Hiding her is ordered in the step the hold starts, so no drawn frame can catch her
between the two. Showing her again has to happen in the step she is *moved*, and the move is the release, in the
same step as the one whose seconds ran the hold down and after it. So the release does both, in order: teleport,
then show, then hand the camera back. Ending the hold by un-hiding her where its clock ran out would draw her
standing at the place she went in. The pram's cue and the alert mark hidden along with her are the same drawing
call that draws her, so nothing about them needs its own switch. The meters keep running throughout — sleepiness
still drains at the idle rate, because the baby is still there whether or not the player can see her.

**An input held through the release keeps steering her; one lifted during the hold leaves her standing still.**
*(2026-10-11, the player: "with the gatehouses if I don't lift my finger during the move I don't expect the
movement to get reset. so, only reset if I lift my finger. basically keep updating navigation"; for a key:
"Keyboard holding is the same as finger holding. If I don't lift it I expect it to remain active".)* The release
zeroes her velocity. A key, a held finger and a joystick drag still down at the release steer her from that
frame on; one let go during the hold is gone, so she stands still until the player chooses again. A tap's or a
drag's locked heading whose finger is already up counts as let go and is dropped
(`TouchControls::stand_still_after_the_hold()`). It is one mechanism for every `detains_again()` hold: the
region doors' gatehouses. `game/crates/controls/src/touch/tests.rs` holds both halves for a finger on the
joystick.

**The hold charges its toll and nothing else.** While she is inside a door — inside the trigger of a
`detains_again()` instance whose hold is running — the only thing the meter sums is that hold's own flat
`tuning::CHAT_EXCITEMENT` (25) over `CHECKPOINT_DETAIN_SECONDS`. Every other event field and the whole crowd are
off: a set of sources that holds her alone is the whole of what charges her (`Baby::charge()`,
`game/crates/her/src/baby.rs`), and the events' set holds her alone exactly while `door_holding_her_at()` finds a
door. She is in the gatehouse for those two seconds, not on the pavement, so what happens to stand beside that
particular door is not part of what the crossing costs — *"it works in both directions with the same cost each
time"*. Nothing gives back either, since `DECAY_IDLE` is zero for a player held still, so the hold is exactly the
toll. `chatting_mother` is deliberately not in this: her conversation happens on the pavement with both of them
still drawn, so a lorry reversing beside them is part of what it costs.

**The gatehouse, the boom and the shadow under them stay exactly where they are.** The guard is what goes
inside, not the building he works in: a checkpoint that blinks out for two seconds reads as the
door having been removed rather than as her having gone through it.

**The crowd is held at the same gatehouses, and none of it is her machinery.** *(Playtest 58: "walkers walk
through checkpoints..."; asked which rule they get, "Held at the hut like her"; then "a small fraction can do
that"; "others can turn back"; "don't want a queue that is long".)* A walker draws its answer once, when it is
placed: one in eight walks through, one in four turns back at the last junction the way it does at a wall, and
the rest are held. A held walker walks up to the gatehouse on its own sidewalk, waits stopped beside it in its
last facing behind whoever is already in the line, goes **inside** for `WALKER_DOOR_HOLD_SECONDS` (1s, shorter
than her own two, because a walker is not the one being looked for) and is not drawn, and comes out on the far
side of the door on the same lane with a cooldown that keeps that gatehouse from taking it again until it has
left the gatehouse's area — so the crowd's own steering turning it round just past a door cannot put it through
a second inspection. One inside at a time, and **the line is short by construction**: a door holds one walker
inside and `DOOR_QUEUE_MAX` (2, `game/crates/crowd/src/walkers/walker.rs`) behind it, and the next walker to see
it turns back at the last junction instead of joining. The decision is taken where the lookahead first sees the
door — the same seven tiles the crowd sees a wall from — rather than at the gatehouse, because a walker has no
about-face to make once it is standing in a queue.

It is the crowd's own state throughout — `hold_walkers_at_doors()` (`game/crates/crowd/src/keeper.rs`), the
huts' `HutLines` and the walker's four `DoorState`s, keyed on the gatehouse body's ground point from the region
plan. It reads no catalogue row: not `detain_distance()`, which is the reach *she* is caught at, and none of the
detention above, which teleports her, hides her, moves the camera and charges her meter.

**The camera eases onto the door instead of following her**, and back again once she is released —
`HerOrder::FocusCameraOn` and `HerOrder::ReleaseCameraFocus`, a smooth-stepped ease over `EASE_SECONDS`
(`game/crates/her/src/camera.rs`) rather than a cut or the ordinary walking follow of each step. This is the one
camera move in the game that is not her walking; any later one that is not either reuses the same two calls
rather than a second camera.

**An ease starts from where the camera was drawing, which is not her place.** The picture follows her by an ease
of its own, leads her the way she walks and, indoors, is held inside the building's bounds, so
`Camera::focus_on()` starts from the noted picture, which has all three in it, and the lead ends there. While
the camera is on its way to a hut or back there is no following ease on top, because the ease is the smoothing
and two of them in series make a half-second move read as a cut.

## Baby state machine

**A push at the cap.** The bar may reach and sit at `tuning::METER_MAX` without ending the day — `Baby::step()`
still nets `incoming − decay` every step the way it always has, and the day only ends once `OVERFLOW_TO_CRY`
(9.5) points of that net have arrived **while she is already sitting at the cap**, summed over the last
`OVERFLOW_WINDOW` (3s). That sum is the bar's own would-be overflow — the part of a positive net rate the clamp
would otherwise have piled on top of 100 — not the raw incoming: a single contact from just under the cap spends
nearly all of itself getting *to* 100 and leaves almost nothing over, so it no longer ends the day on its own,
while a source that keeps emitting once she is there keeps feeding the sum. The moment incoming drops under
decay, the bar falls back from 100 at its ordinary ground-and-motion rate exactly as it always has, and the sum
itself never resets — it simply drains as its own entries age out of the three-second window, the same way the
decay side of the meter already ages out of `LANDED_WINDOW`. Two constants, both in
`game/crates/her/src/baby.rs`, tightened once from the player's own starting point of 10 over 3s to 9.5 over 3s
(`docs/DECISIONS.md`, M96 and M100).

```
        ┌────────────────────────────────────────────┐
        │                                            │
   ┌────▼────┐  sleepiness = 100   ┌────────┐        │
   │  AWAKE  ├────────────────────▶│ ASLEEP │        │
   └────┬────┘                     └───┬────┘        │
        │                              │              │
        │ excitement = 100             │ excitement ≥ │
        │ and a push at the cap        │ WAKE_THRESH  │
        │ (above)                      │              │
        ▼                              └──────────────┘
   ┌─────────┐                     (sleepiness drops to 50,
   │ CRYING  │  day lost            back to AWAKE)
   └─────────┘
```

The same edge — excitement at 100 and a push at the cap, described above — reaches `Crying` from
`Asleep` as well, checked before the wake transition below: a push while asleep ends the day
directly rather than waking her first.

While `Asleep`:

- Sleepiness is pinned at 100.
- Excitement still accumulates, but from a *lower* baseline — a sleeping baby is harder to disturb. Incoming
  excitement is multiplied by `SLEEPING_SENSITIVITY` (default `0.55`).
- If excitement crosses `EXCITEMENT_WAKE_THRESHOLD` (default `60`) without the push below having reached the
  day-ending mass yet, the baby wakes: sleepiness resets to `SLEEPINESS_ONCE_WOKEN` (default `50`) and the day
  continues.
- If excitement reaches 100 and a push at the cap reaches `OVERFLOW_TO_CRY` while
  asleep, the baby cries → day lost — "A push at the cap" above is what a push is and how it
  drains.

This makes the walk home a real second act rather than a victory lap.

## Movement

| Property | Value |
| --- | --- |
| Walk speed | `124.2 px/s` |
| Run speed | `226.8 px/s` |
| Acceleration | `945 px/s²` |
| Friction (letting go, or steering aside or back) | `1640 px/s²` |
| Idle threshold | speed `< 12 px/s` counts as idle |

**The walk is what the player chose by playing** *(inbox #2565, #2566 in fluffy-koala)*: a block and the street
beside it take her 4.9 s across the screen and 5.0 s up it. What is timed to her pace is worked out from it:
every pursuer goes halfway between her walk and her run (`tuning::PURSUER_SPEED`), a horn sounds for so many of
her crossings of the road, and the things that run down her sidewalk keep a lead over her walk. The crowd, the
cars, the cyclist and the seconds of a day are not.

**Every one of them is over the ground she covers, and how much of it the screen shows up and down is a setting
of the run**: `--up-the-screen <speeds> <distances>`, two shares from 0.4 to 1, which the map hands out
(`WorldMap::ground_rule()`, `GroundRule`). By the share of speeds (`tuning::SPEEDS_UP_THE_SCREEN`) she is seen
to go slower up and down the screen than across it, at 0.643 of it 80 px a second beside 124, while she covers
as much ground, takes as long to get to her walk, steps at the same rate, rolls the stroller as far and is
charged for a run alike whichever way she goes. Only she goes by it: the crowd, the cars and every event go as
fast up the screen as across it whatever it is. One length is measured by the share of distances
(`tuning::DISTANCES_UP_THE_SCREEN`): how near she comes to the quiet dog of day 1's lesson before it barks. Both
ship at 1, where a px up the screen is a px across it.

**What is pressed is a heading on the ground**: two arrow keys held together walk her as far across as up on the
ground, which the screen shows as less far up by the share of speeds (at 0.643, 33 degrees and 104 px a second).
A finger is turned to the ground before it presses (`press_for()`, `game/crates/her/src/mother.rs`), so she goes
exactly where a tap or the joystick points.

Controls: arrow keys or WASD to walk, hold **Shift** to run, **Esc** to pause. There is no
interact key — touching a resistance chalk mark or a task's own contact is what completes it. The
keyboard is a device rather than a scheme and works this way regardless of what a pointer does. A
press on the arrows or WASD resets whatever heading a click, tap or drag last locked in, so the
keys steer alone from that frame; a later click sets a fresh heading as it does today.

The title screen offers a choice of two pointer schemes, picked by pressing one of its two buttons — a direction
key or `space` begins a run in the **tap** scheme instead. Both share the same shape: a press sets a direction
that is locked in and walked with nothing held down until the next press changes it; a double press sets the
direction and holds **run** until the next press changes or releases it, the same deliberate act **Shift** is
rather than a gradient a thumb could cross by accident. Held down and moved, the pointer keeps re-aiming
continuously until it lifts. There is no partial-strength walk on any input path: every press or motion event
presses a full-speed unit vector, so the only two speeds in the game are the walk and the run. *(2026-09-06,
playtest 27: "there is no way to walk slowly -- that is intentional -- there should only ever be one speed (plus
a second via running)".)* Every pursuit's speed band and lead time is stated against `tuning::WALK_SPEED` as
*the* walking speed, so a slower walk would make each of them wrong, and
`every_press_is_a_whole_way_however_near_the_middle` (`game/crates/controls/src/touch/tests.rs`) holds the rule
for a press. **A press is a heading, never a destination**: a tap that walked her to a point would pathfind, and
a tap that pathfinds hands the route decision to the game.

The two schemes differ in where a press is measured from. **Tap** aims from wherever she is
standing, and a press within the radius around her stops her. **Joystick** aims from one fixed
focal point, on the side the title chose: the title's two joystick buttons stand where the two
focal points are, and pressing one makes that side steer and the other side **Run** for the
sitting — until the title asks again, after a run ends *(2026-10-10: "selecting the left one will
make the left side permanently joystick and the right side permanently run button (permanently for
the sitting). vice versa on the right side")*. Nothing in play swaps the sides, and the walk out
in the escape keeps the scheme and the sides the run's title chose. From the first frame of play
the steering side shows its ring, and the other focal point a same-size Run disc. Neither scheme is
tied to touch hardware.

The steering side reaches two thirds of the way from its focal point to Run's *(2026-10-10:
"instead of splitting the in middle we can move it closer to the run button; although I wouldn't go
all the way")*, with a stop band of the ring's diameter at its edge. Everything beyond that edge is
Run's: a press there, on the disc or off it, holds **run** and never steers. Inside the ring a
undrawn 16px dead zone at its centre stops her (a press just past it steers; the 5% catch is the buttons' only), as does the stop band; dragging back out steers
again. The heading locks in where a steering drag lifts, so a swipe through the dead zone that
lands outside it keeps her walking toward the landing point, and one that lands inside it stops
her *(2026-10-10: "make sure swiping over it but landing outside of it correctly keeps the player
moving in the direction of the final position")*.

Each pointer keeps the role its press gave it until release. A run finger never steers, wherever it
travels; a steering drag carried past the band onto Run's side steers on from the same focal point
and never takes Run. Several run fingers can hand the hold over; it ends on the last release.
Double tapping independently latches run, so releasing a hold does not cancel a latch. Pause keeps
the locked heading while releasing pointer holds. Keyboard steering never moves the sides.

Every round button catches at least **105% of its visible radius** and never less than it caught before that
margin was asked for *(2026-10-10: "the 5% should go over the visible size making the area *larger*!")*: each
catch is the larger of its older reach and the 5% circle. Pause's 26px disc catches at 46px, and its release
fires within the same 46px. The title, pause-screen and summary discs (46px drawn) catch in a 122.7px square,
which holds the 48.3px circle. Run's whole half catches, so it holds its disc and 5% past it. Press and hover
use the same shape in ordinary and rotated presentation. The joystick dead zone and stop band do not grow.
Background continue presses and restart holds retain their own semantics. **A help text that names a button
shows that button's own symbol in the line.** *(2026-10-04, note #533: "the press pause to pause text should say
press <pause button> to pause where it uses the in-game symbol. Likewise joystick run should now say hold <run
button> or double tap to run where it makes sense".)* The pause lesson reads *Press* + the pause symbol + *to
pause* in every scheme, since the pause button is always drawn. The run lines (day 1's *Tap to walk, hold* + the
run symbol + *or double tap to run*, the first pursuit's *Hold* + the run symbol + *or double tap to run*, and
the pause screen's body) name the run button in the joystick scheme only, where it is on screen; the tap scheme
keeps *double tap to run*. The title screen is shown before a scheme is chosen, so its body keeps *double tap to
run*, which holds in both. The symbol is the atlas region the button wears, drawn one text line tall in the line
(`game/crates/screens/src/text.rs`).

Where a heading is measured from, and what stops her, are the one place the two schemes disagree.
**Tap** aims from her own world position, and a press within a small radius of her body — the
8 world px of the centre of her sprite, the joystick's dead zone at the camera's zoom (16px on screen) — stops her. **Joystick** aims from the steering focal
point — drawn as a ring with a knob (a dot on the focus at rest; the dead zone is not drawn) at the heading she
is actually walking, so what she is walking can be read off the glass without watching her — and is
stopped by a press in the dead zone or in the stop band at the steering side's edge, never by a
press near her own position. **The ring's knob shows the heading she is walking** whatever set it,
including the keyboard: the knob reads the walk's own input state directly rather than only the
last press, so a real key overriding a stale click shows up on the ring the instant it does. Tap
draws nothing to update, having only her own position to aim from.

The pause button, top right, is shown on every device once a day — or a section of the escape, the run's own
ending — is actually running. A press of it asks for what **Esc** asks for (`Asked::Pause`,
`game/crates/controls/src/touch.rs`), as a thing that happens once rather than as held state. It fires on
release rather than on press, and only when the release is still over the button, so a thumb that lands wrong
can slide off without stopping the day. **Esc** pauses too, on every device, silently. Losing the window's focus
opens the same screen, unless `--no-focus-pause` says otherwise. Neither ever opens over a section's brief or
the escape's epilogue, each of which stands between her and a walk not yet begun or already done. Over a lost
day's screen, a lost section's and `GAME OVER` included, Esc does nothing and no pause opens: the restart is on
that screen. Esc does open over a won day's summary and over a won run's ending, where focus loss does not.

The stroller faces the movement direction and lags slightly behind the mother, so the
player can read direction at a glance.

## The street has physics

**A crowd that is a field with a picture attached is not a street.** If you can walk through a
person, through a car, through a queue at a bus stop, and the only thing that happens is that a
number moves, then the route is never a decision: every pavement is identical, none of them can
hurt you, and a day can cross the whole city without meeting anything.

Four mechanisms, all of them in the crowd's step (`game/crates/crowd/src/keeper.rs`), all of them about the
*player* — which is why they live there rather than in a body's own step, which has no business knowing she
exists.

### A body is solid

| | |
| --- | --- |
| Contact radius | `14 px`, centre to centre, released past `19 px` |
| Separation | positional, `70%` to them and `30%` to her |
| Deflection | `55 px/s`, decayed by `FRICTION` |
| Cost | one jolt: `18/s` fading over `1.2 s`, so **~10.8 points** |

The jolt is pitched against what the *authored* content costs: the crowd is most of what a street
costs and must not be all of it.

**The radius is set by the lane spacing, not by a body's width.** Pedestrian lanes are one tile
apart, so the only line with no contact on it is the midline between two of them. Too wide a radius
closes that line everywhere on a two-tile pavement, so every walk collects a bump every few seconds
however carefully it is done — a toll, not a decision. At the contact radius above, a lane centre
still costs bumps for the length of the walk and the midline costs none, which is what makes staying
on it a real decision.

Three things about it that only show up by walking a rig down a real pavement and reading the
meter, none of which a data-level test can see:

- **Somebody bumped along their own line of travel steps aside**, rather than being pushed
  further along it. She walks at 124 and they walk at 60, so pushing them straight ahead
  separates nobody: it ploughs a wedge of pedestrians down the pavement in front of her, all of
  them permanently in contact and permanently loud.
- **A contact startles once, not once per step.** The walker's touched mark is the hysteresis.
- **Whoever is bumped walks back to their own line.** The sidestep lasts a couple of seconds, and
  then they steer back and go on their way, in the crowd as much as a figure of an event. The going
  back is what gives the people agency: somebody who stays where she pushed them looks as if they
  had no will of their own (inbox #2740 in amber-marten).
- **The separation is positional and the deflection is not.** Resolving position means two bodies can never end
  up inside each other however fast she is going; the velocity kick on top is what makes a crowd somewhere you
  get pushed around. It is kept as a push of its own (`HerOrder::Shove`) rather than folded into her velocity,
  because her velocity is what tells whether she is idle and how much she is running, and those two questions
  are about the *player*, not about the crowd.

### The bump is a source, not a write

**Excitement stays a pure query.** A contact does not touch the baby's excitement meter (`BabyNow::excitement`
reads it); it *startles the person she walked into*, and the crowd's set
(`game/crates/crowd/src/keeper/sources.rs`) sums that walker like it sums every other one. An event's figure who
walks is met by the same rule (`bump_overlap()`; [EVENTS.md](EVENTS.md), "Solid things are solid") and heard
through the events' set. So contacts still compose by plain addition, there is still no ordering to get wrong,
and the baby still adds its sets (`Baby::charge()`: the events' and, in the city, the crowd's). See the **events**
skill.

### The crowd gives way to event figures

**When an event figure and the crowd meet, the crowd yields and the figure keeps its course and its
timing** (inbox #884 in plaid-raven): a charging dog does not care, and a pedestrian does not want
to be overrun. An event figure, an event car and day 12's cordon officers are given way to; nothing
about them changes for the crowd, but for the fire engine, which is too long to be driven round: the crowd makes way for it as far
as it can, and it waits behind the cars that are before it in its lane and for a junction to be clear ([EVENTS.md](EVENTS.md)). So every catch, notice and departure is timed as it is with an
empty street.

- **A walker gives way to every figure under way, and to an object or a vehicle standing still, but may walk
  through a person or an animal standing still** (inbox #905 in freckled-moose): he walks round a parked van,
  the patrol car at a light or the fire engine at its fire, and through a street musician, a policeman standing
  for his notice or a dog waiting or crouched before its charge. Each row says which it is (its body's
  `is_walked_round()`); a figure counts as under way for a third of a second after it last moved. An object with
  a solid body, a stall or a café's tables, is walked round by its tiles as well. A person or an animal put on
  the map who has not yet taken a step, a dog waiting for her or a policeman at his post, is a figure standing
  still, so he is walked through. A figure set down on other ground by hand, as day 13's guard following her to
  her roadblock is, has not walked there: a step of more than 32px in a step of the game (`PLACEMENT_STEP`; the
  fastest figure, the cat, covers 8) is a placement, with no speed and not under way.
- **He makes way for a figure coming at him as he does for her** (noticed within `tuning::CROWD_YIELD_DISTANCE`,
  130px, a lane over within his own footway), and his step is then moved clear of every figure's body he gives
  way to, so a figure walking into him pushes him out of its way and he slides round one he walks into. Pushed,
  he keeps going the way he was pushed for a couple of seconds, as her bump has him do; pushed back along his
  own line, he steps to the side his footway has room on. Squeezed against a wall he cannot go aside: overtaken,
  he is moved on and hurries ahead; met head on along his own line by a figure under way, he walks on and the
  figure brushes past him, the one overlap this leaves; against a standing object or vehicle he waits behind it.
  He is not startled, so a figure walking through the crowd costs her nothing the crowd did not already cost.
- **A crowd car stands for a figure in its lane ahead, or coming into it within half a second**,
  braking toward a point a few pixels short of its body the way it brakes for a stop line, and its
  step is held short of the body if the brake arrives late. It never swerves and never drives
  through a figure, moving or standing, for as long as it stands (inbox #909 in freckled-moose). **Behind a figure
  that has parked it turns round**, as it does at a blocked street, rather than hold the lane all
  day: the fire engine once it is at its fire. Behind one that is only stopping — the patrol car at
  a red light or while its man is out, a dog standing for its notice — it waits until it moves.
  Each row says whether its figure parks (its body's `parks()`), and the figure says when it
  has: one that drives to where it stops has parked only once it is there, so the fire engine at a
  red light on its way is waited for. What was placed and never moved, a stall or a barricade, is left
  to the map: it is a blockage by its tiles, as it always was, and a thing standing there with no
  solid body is not stood for by a car until it has moved. A car stands only for a figure ahead of
  its centre, so one that walks into its side or tail is overlapped. **A car in the middle of a turn
  stands for nobody**: it drives its arc through a figure crossing the junction. **And a car that can still stop does not drive into a junction box it would
  have to stand in**: a figure in its lane beyond the box, moving or standing, holds it at the line,
  as a car standing beyond the box does where it leaves no room for the whole of the next one. Two cars are not held: one already within its braking distance
  of the box, which counts as in it, and one already inside the box when a figure comes into its lane,
  which stands there for as long as the figure stands. A car that stands for a figure is a stopped car to the strike,
  the horn and the queue behind it. No figure waits on the crowd (the one thing an event asks of it, a walker
  to take, is asked through `PassersBy` and answered at once), so a car waiting on a figure is never one the
  figure waits on.

`SeparationPass` (`game/crates/facts/src/moves/separation.rs`) is the world's half: which movers are given way
to and the geometry of clearing them. The crowd asks it at each body's own step, between the step's proposal and
its check (`MoveProposal`).

### A car is lethal

Stepping into the carriageway in front of a moving car ends the day (`car_strike`). A crowd car and a taxi
stand on 88.5px of ground by 46.4 (`VehicleFootprint`, the one table of the vehicles' sizes); the camera shortens
ground running up the screen, so one is seen 88.5px long and 29.8 wide heading across it and 56.9 by 46.4 heading up
it. The strike volume is a **box**, the front half of that ground: from the car's centre forward to its nose, 44px
heading across the screen and 28 heading up it, and as wide as the car, 15px either side of its axis and 23. Behind a
car that drives away from her she is safe. A box rather than a radius, because a car is twice as
long as it is wide and a radius that covered its length would kill people standing beside it. It
only counts while she is standing on a road tile, and a car below `20 px/s` cannot run anybody
over, so a car halted at a zebra is scenery.

### The traffic fairness contract

A car is not an event: it has no telegraph, it is not in the catalogue, and `EventDef::validate()` never sees
it. Two things stand in for the telegraph, and the traffic check of `game/crates/base/src/tuning/tests.rs`
checks the second.

1. **The road itself.** The carriageway is painted, permanent and learnable, and the kerb is
   an edge she chooses to step over. Same shape of contract as `alley_robbery`, where the
   alley is the warning.
2. **The horn.** A car sounds it at anybody standing in or beside its way, `2.2 s` of its own travel before its
   strike reaches her on a road of 96px and `2.9 s` on one of 128px. Its way is the way it will drive: straight
   on, or, committed to a turn or a turn round, up to the turn, round it and down the lane it lands in. Its horn
   sounds where the horn's band in front of the car, twice as wide as the car (30px either side of its line
   heading across the screen, 46 heading up it), covers her somewhere on that way, so she hears it before she
   steps into its path, and its strike reaches her where the strike's box, as wide as the car, does (`way_to()`,
   `game/crates/crowd/src/cars/car/her.rs`). The time comes from the width of the road she stands on
   (`tuning::car_horn_time()`; in a junction box the wider of its two), since it must exceed the time to walk
   the whole width of the carriageway with the doubled margin every hard fail is owed:

   | Road | At least, to be fair | The horn |
   | --- | --- | --- |
   | 96px | `96 × 2 / 124.2 = 1.55 s` | 2.2 s |
   | 128px | 2.06 s | 2.9 s |

   A car that speeds up counts the way it covers speeding up to its own speed, so one pulling off toward her
   warns her as long before its strike reaches her as one at its speed does. A car too slow to run anybody over
   and not speeding up times it from its middle instead, so the last of a car's roll to a stand beside her, or a
   queue standing beside her, sets off no horn, and so does one that slow speeding up beside her path, a queue
   car inching into a gap. **And a car nearer her than it would cover speeding up in a horn does not start
   toward her**: a car that stands does not set off while its way touches her where she is, or where she walks
   to within 0.6 s, whoever has the right of way and whatever the light shows (`WayPastHer::may_set_off()`), and
   one that has not come to its own speed since brakes as hard as it can for somebody who comes back into its
   way. It stands for as long as she is there: it sounds its horn once it has stood a horn's length for her, for
   as long again, and so on in turns, and drives off once she is out of its way. One whose strike's way does not
   touch her does not stand for her: a car passing beside her, which may still sound its horn as it passes, or
   one turning off its line, round or into a side street, short of where she stands on it, which is silent. One
   whose turn swings its strike over her beside its line, or brings it back down the other lane at her, stands
   and sounds as for her in front of it, its turn already begun included. Every horn is 2.7 walks across the
   road (`tuning::CAR_HORN_CROSSINGS`), more than the two it has to be, with 0.11 s over them
   (`tuning::FAIR_TIME_SPARE`), rounded up to a tenth of a second: the rest is time to notice and to choose,
   which walking faster does not shorten. The horn is itself a jolt (~8 points), so a near miss costs something
   even when it stays a near miss. The crowd watches for it as far out as the fastest car drives in the longest
   horn its streets have, and half a car (`tuning::car_horn_watch()`) — wider than the 200px the strike and the
   give-way scan use. `game/crates/base/src/tuning/tests.rs` holds it by formula, and
   `game/crates/crowd/src/keeper/tests/she.rs` by cars driven at her.

The horn also raises the **exclamation mark over the player**, the load-bearing cue of the visual
vocabulary. See docs/EVENTS.md.

**A patrol car keeps the same contract.** `police_patrol` is a car (docs/EVENTS.md, "Solid things are solid"): a
solid body she walks round in every state, which ends the day only in front of its nose while it drives its
route and she stands on the carriageway. Its warning is the same horn (`tuning::car_horn_time()`), in seconds of
its own travel before the strike, said with the same exclamation mark over her head, and the doubled red caret
is over the car while staying put in its lane would end the day. With her on the sidewalk and her pram over the
kerb, it stops for her instead. **And it gives way where the crowd's cars do**: it stops short of a zebra she
wants to cross at on any street but along the main road, and at a red light, and drives on only once she is out
of its lane or beyond its warning — so the zebra below stays the safe way over with a patrol on the street too.

**On the main road the light is the contract, and with the power out the horn is.** The spine's traffic does not
give way at a zebra (a car that turns onto it does, below), so what stands between her and a hard fail there is
the length of the side street's green (`the_side_streets_green_clears_the_main_road`,
`game/crates/base/src/tuning/tests.rs`). On the last night, after the blackout, the lights are dead: a spine
junction is negotiated the way a side street's is, and crossing the spine is kept by the same two things every
other street's carriageway is — the paint and the horn. The horn is the one the spine's own width asks for, in
seconds of the car's own travel, so the check above is the dark spine's check too. That night's roads are harder
on purpose; see docs/CITY.md, "Traffic signals".

Belt and braces: a car in its lane has a strike box geometrically incapable of reaching over the kerb. A car
drives down the middle of its half of the road, 32px from the kerb on a street running up the screen and 24 on
one running across, so its side is 8.8px inside the kerb on the one and 9.1 on the other. A box that reached the
pavement would kill people who never stepped off it and would look exactly like a fair death.

**No manoeuvre puts a car's body over a kerb**, an about-face in a street included, and a strike only counts while she is
on a road tile, which is the same kerb read from her side. See "How a car turns".

### The zebra is a negotiation

Traffic **gives way** at a crossing to somebody who plainly wants to cross there: a car looks `CAR_ZEBRA_SIGHT`
(200 px) ahead, which is nearly four times the 53 px it needs to stop from top speed. The
margin is the point — the slowing has to be *visible from the kerb*, because a player deciding
whether to step off needs to see the car slowing rather than discover afterwards that it would
have.

**Being near is not wanting to cross** (`CrosswalkWish`). She is waited for while she is on the road at
the crosswalk, for as long as she is there; while she walks toward it from beside it; and standing at
the curb at its end, on the half of the sidewalk against the road, for `HOLDS_SECONDS` (5 s). After that the
traffic goes on past her for `GOES_SECONDS` (6 s) and then waits again, so somebody who only stands there
holds no car for good, and she is let across a few seconds later without stepping out in front of
one. Having crossed, she is not waited for at the far curb. Standing against the wall, a few steps along
the block or walking away, she holds nobody.

So the crossing is the safe way over and jaywalking is the fast way over, which is the choice the
zebra exists to offer.

**The crowd's own people are none of this.** Its cars stop for them at a crosswalk too, and have their turn after 4 s, by a rule of
their own (`PeopleOnTheRoad`, `GapInTheTraffic`; [CITY.md](CITY.md), "Life on the streets"), in which she is nobody: what a
car owes her is said here alone, and a car that waits for somebody of the crowd owes her no less for it.

**A car gives way *at a place*.** Braking toward **zero speed** from wherever it noticed leaves a car stopped
wherever the curve ran out — with four times the room it needs, most of a block short — and says nothing about
not stopping on the paint. Both halves of that are the same missing thing: somewhere to stop. A crowd car's nose
stands 8px short of its line (`tuning::CAR_STOP_LINE_SPARE`), just behind the painted stop line; an event's car,
not yet at its real size, stands 34 short (`tuning::CAR_STOP_LINE_SETBACK`).

The rules, and they are separable:

- **A car asks one question of the way it will drive** (`WayPastHer`, asked of `DrivenWay`): could she touch it
  at a place of its way before it could stand there? Its way is where its whole body goes from here on: its
  lane, or the straight up to its turn, the arc and the lane it lands in, until it is past her. She is asked for
  on the ground she may go over (`HerOnTheStreet::crossings`, from `CrosswalkWish`): the crosswalks near her,
  from as far off as she runs while the fastest car comes to a stand (146 px off the street), and while she is
  on that road the road up to 56 px beside the paint, and 76 px where she is going there, a third of a second of
  her run, to either side, so a corner she cuts is hers too, from her last steps to the curb on where she walks
  to it aslant. Running along the road to a crosswalk she has that ground as she comes to it, before she is
  within the 56 px. So a car that turns owes her the crosswalk it turns onto and the one it turns off over, and
  not the one straight past the junction, where it never comes.
- **Whether she has the right there is a fact about her and her light, not about the car.** Over an ordinary street she
  always has it. Over the main road she has it from her green, and a car that is still driving counts the seconds until
  then, so it slows before the change and not at it. With the power out she has it only against a car that turns onto the
  main road: what drives along it owes her its horn alone. **Once she is on a road with the right, she keeps it until she
  is at a curb**, through amber and red, so she can stand on the main road and hold it.
- **It drives no faster than it can stand from in the least time she needs to touch it**, at a run, at whatever
  angle, her body and her stroller counted (`HerGround`, `VehicleThere`), until its tail is past her. It goes by
  at a crawl (`CRAWLS_AT`, 30 px/s) or not at all. So the lane beside her passes the slower the nearer she
  stands to the road, and the far one faster. Against the wall she holds nobody, and the cars beside her still
  slow down a little. **If she steps out in front of it, it stops where it is, on the paint too**, and goes on
  once she is out of its way. A car that stands on the paint for a moment is the lesser fault: the other way is
  a car that reaches her with no warning she could use.
- **One she runs up on from behind counts her before she is level with it.** She runs faster than any car
  drives, so she is not left behind for its driving on. While any of it is over her crosswalk or still comes to
  it, it goes no faster than it can stand from before she could be in front of its middle, which is where it
  strikes (`WayPastHer`, `VehicleThere::seconds_until_in_front()`). At its full speed that begins with her some
  70 px behind its middle; who stands there or walks after it holds back only one she is all but level with. A
  car that is off the crosswalk drives on.
- **Where she wants to cross ground on its way, it waits before the junction** (`WayPastHer`'s answer
  `holds_before_the_junction`), at its line, which is also the near crosswalk's, and gives the junction up
  meanwhile: one car standing in the box stops every street that meets in it, and then the junctions their
  queues reach back to. One already in the box goes on past her while she only stands at the curb, and stands
  short of the ground she walks over, or where it is, when she steps out. A car too fast to hold at the line
  drives on at its pace.
- **Where a light decides, standing at the curb is no wish to cross**, at the side street's crosswalk of that corner as well
  as the main road's: her light tells her when. Walking to the road and being on it are.
- **Where her stroller, turned to the road, is out over the curb of a crosswalk in a car's way, that lane waits for as long as she
  stands there**, over the main road from her green on. She looks like somebody about to cross.
- **A crowd car goes by somebody who stands along the very edge of the curb, the stroller along it, and touches her nowhere**
  (`berth_beside()`, `game/crates/finding-the-way/src/past_her.rs`). On its
  lane's line its side is under 10px from the curb, so it keeps over toward the middle inside its own lane, by up to 7.6px on a
  street running up the screen and 8.1 on one running across, only while it drives, and goes past at its crawl. **It begins 0.6 s before she is beside it**, from where
  she then is along the street and across it: it slows for somebody who runs up on it from behind, and once it stands it cannot steer. It does so
  anywhere along the curb, for her and for no walker of the crowd. **Away from a crosswalk it does not wait for a stroller held
  out over the road**: as far over as its lane lets it be, it passes over the stroller's front by about 2px on a street running up
  and 3 on one running across. An event's car goes by her along the edge
  the same way, but waits for the stroller; one not at its real size yet (the unmarked van) waits for her within about a px of the edge too.
- **The approach is shaped by `CAR_ZEBRA_APPROACH_BRAKE`, not by `CAR_BRAKE`.** The gentle rate
  is what makes the easing begin as the crossing comes into sight; `CAR_BRAKE` stays in reserve
  for the emergency. Shaping it with the hard brake makes the onset of braking and the commit
  point the same instant, and then no car ever stops at all.
- **An event car asks the same, once a step** (`game/crates/an-event/src/that_drive_or_leave`): it stands at
  once from any speed, so its pace is all or nothing.
- **In a crowded junction the standing cars are asked in turns** (`MOST_ASKED`): every car that drives is asked
  every tick, and one that stands may keep its answer for a few ticks, so it stands that much longer.

Why it matters more than tidiness: the painted carriageway is one of the two things standing in
for a telegraph in the traffic fairness contract. A car halted on the zebra cannot hurt anybody
— it is under `CAR_STRIKE_MIN_SPEED` — but it is *unreadable* scenery parked on the one place
the game has told the player is the safe way across.

### How a car turns

**A turn is a path a car follows, not a swap of its axis and its lane.** It plans one arc before it
starts, drives its own lane up to where the arc begins, and then follows the curve frame by frame —
so its position and its heading are continuous the whole way round, and it lands on the centre line
of the lane it was turning into rather than steering across to it afterwards.

**The arc is a circle on the ground, and the screen shows its image.** The camera sees ground running up the
screen at 0.643 of its length (`GroundRule::drawn()`, no setting), so a turn is drawn as a circle a little
flattened, and a car slows on the screen as it swings up it while its wheels keep their pace. The slowing is not
gradual at the ends of an arc that meets a street running up the screen: a car is seen at 0.643 of its pace
heading up the screen in the arc and at its whole pace in the street, so the speed seen steps between the two in
one frame (60 and 38.6px/s at the turn's own speed) as the arc begins or ends there. Its place and its heading
stay continuous through the step.

**The radius is the city's geometry rather than a dial.** An arc tangent to both lanes has one free parameter,
and where the arc may lie fixes it: it begins and ends inside the junction it is taken at. The near-side arm
takes the tightest circle the streets have, the distance of the nearer of the two directions' lanes from its own
kerb (`StreetLattice::tightest_turn()`): 32px, a street running up's. The far-side arm is a circle of 51.75px of
ground there for a crowd car and of 70 for an event's, whose corners are laid for a shorter vehicle
(`EVENTS_VEHICLE_TURNING`). An about-face in a junction is half the ground between the two lanes, and one in the
street the circle that keeps the whole car between the two curbs. `tuning::CAR_TURN_SPEED` (60px/s of ground) is
the speed the arc is taken at — 0.84s in the tightest quarter turn, where the 130px/s cruise would be through it
in 0.39s — and the approach eases toward it from the moment the car knows it is turning.

**A car's back swings to the outside of its turn**, which is why the two arms start in different
places. Turning toward its own kerb, the tail swings into the far lane, which is road; turning away
from it, the tail swings over the pavement of the street it is still leaving, so that arm does not
begin until the tail is past the kerb — a body's half length into the junction. Its nose swings out
the same way as it straightens, so the same arm is done turning half a body short of the far kerb.

**Nothing is committed to before it has been checked.** The car's whole ground (`VehicleFootprint`, not just its
front-half strike box) swept along the curve is the footprint, and it is validated against the pavement,
closures, seals, walls, precinct paving and the edge of the map; the lane the car lands in must have a car's
length free, and that place is *held* for every frame of the manoeuvre so nothing else turns or recycles into
it; and there must be road past the end of the arc for the car to leave by. Where the street a car leaves ends
at the junction, as at the city's edge, its nose would come 3px over the sidewalk ahead as it swings round into
the far lane, so there it ends its turn a few px nearer the middle of the road it joins (`try_an_arm()`,
`game/crates/crowd/src/cars/car/planning.rs`), and a half turn there begins that much sooner. A turn that fails
any of those is not taken, and the separation pass is never asked to repair one — `space_out_the_traffic()`
refuses to slide a car that is on an arc.

**A lane makes room for a car that is coming.** The room above is a fact about the frame the turn
was committed in, and the car is not standing there until a run-up and a whole arc later; the
traffic in that lane keeps driving in the meantime. So the booked landing is given to the lane as a
**stopped leader**: the nearest car behind it keeps a headway to the spot exactly as it would to any
car in front of it, and the gap is open by the time the turn arrives. Nobody ahead of the landing is
told anything, since they are driving away from it and a leader behind a car is how a queue
deadlocks. Nor is anybody until the turning car has its junction: the landing is inside the box, and a
crossing car that stopped in the box behind it would be what the turning car is waiting for.

**A half turn keeps more of the lane free than a quarter turn.** The gap leaves the nose of the car behind a
landing the least gap of a queue less half its length from it: 58px on a street running across and 42 on one
running up. A half turn's body sweeps back past its landing further than that, about 75px and 45 in a junction
and 76 and 63 in the street, so the lane keeps the difference free as well (`CarTurn::room_behind_landing()`),
for the follower's headway and for the landing the car books. The booking asks the whole stretch
(`has_room_to_land()`): the gap at the landing, which a car ahead of it too near refuses, and the gap at the
landing less that room, which a car behind it refuses.

**And the arrival is never moved off the end of its own arc.** A brake aims at a point and arrives
late, so the follower that was holding back can settle a little inside the minimum gap rather than
outside it — and a body too close *behind* an arrival is what the front-to-back resolve is for: it
moves the car behind, by the overlap. The alternative, sending the arrival to the back of the lane
the way a recycled car merges, is the one thing a turn may not rest on: off screen at the entry band
"further back" is more off-screen road, and at a junction it is most of a street, so a car drives a
visible arc and then disappears backwards past every other car in it. **The room a turn needs is
checked before the arc starts or the turn is not taken**, and the landing frame decides nothing.

**What a car does when nothing fits is brake.** It aims to stop a half turn's worth of road short of whatever is
in the way, plus a few px however wide the lane is (`TURN_ROOM_MARGIN`), which is what leaves it somewhere it
can still turn round with a little to spare. **A manoeuvre that fits exactly does not fit**: a brake arrives a
frame late and a swept body is sampled rather than solved, so a car that stops with precisely the arc's own
length in front of it finds its own turn refused.

Three places a turn can happen, in order of preference: the arm the car picked, the other arm, an about-face in
the middle of the junction box, and — only when a barrier leaves it no junction to reach — an about-face in the
street. **No turn takes any part of a car over a kerb, that one included**: on the circle from lane to lane its
corners would come up to 6.8px past both kerbs of a street running up the screen, so there it steers over gently
first, turns on the widest circle round the middle of the road that keeps it between them, and straightens out
as gently into the other lane. That takes 63px of road before its middle on a street running up and 76 on one
across, and it is what the car leaves itself when it stops. A junction whose other arms are shut is turned round
in the same way. Every hard blocker is refused too, so a car turning round in a dead end never touches what it
stopped for. **And no car is put down, in the morning or as it comes in, where a road shut close before it
leaves it no such room** (`can_go_on_from_here()`, `game/crates/crowd/src/cars/car.rs`), while there is another
place.

**It never turns round into her.** The turn brings a car's corners to the very kerb, and somebody who stands at
the edge reaches out over it with her stroller. So a car does not begin one while she stands where it would come
within 3px of her however she turns her stroller, about 25px behind the kerb, or walks there
(`would_turn_into_her()`): it stands short of it for as long as she does, with its queue behind it. And one
already on its arc stands before she and it meet, and does not set off again while she touches it.

**And a car that finds no arc this frame waits, because most of the reasons an arc is refused go
away on their own.** The lane a half turn lands in is the other side of the car's own carriageway
and the traffic on it is driving somewhere, so a landing that is taken now is free a moment later;
the ground the body sweeps, the geometry of the arc and the shape of the map are not going anywhere.
A car refused for the first reason stands at the point it braked to and asks again, with its
followers queueing behind it exactly as they queue behind any stopped car, and takes the arc as soon
as the lane clears. **The wait is bounded** — long enough for a car to clear its own minimum gap at
the speed a turn is taken at — because waiting on a car that is itself stopped is a deadlock, and a
car that never moves again takes its whole street with it.

**The last resort is a heading reversed where the car stands**, with no path in it at all, and it is
reached only from a state that waiting cannot mend: the ground the arc would sweep is a wall, a
closure, a seal or a precinct's paving. It costs a stride before the car may reverse again. **A
reversal that lands in the same state is not an escape** — it swaps the lane the car belongs to
without moving it, and the ordinary steering then slides the body over to the other lane's centre at
three pixels a tick, which is a car shaking its head rather than turning round. So a car with less
than a half turn's road at *both* ends of the piece of carriageway it is on does not reverse. It
stands where it is and leaves the way any body with nowhere to go leaves — recycled at the first
frame the camera is not on it, the same rule a body caught in a pocket already follows.

### Which side of the road

**The city drives on the right**, and that is a rule about the side of the road relative to *travel*, so it
flips with the axis. **Stating it over the lane offset is the trap**: "offset 3 runs the positive way along the
axis" is eastbound in the southern lane on an east-west street, which is right-hand traffic, and southbound in
the eastern lane on a north-south street, which is left-hand traffic. `road_direction()` and `road_lane()` are a
pair that both take the axis, and `a_carriageway_lane_and_a_direction_name_each_other`
(`game/crates/facts/src/map/crowd_lanes/tests.rs`) holds it for both axes and both directions: the lane a car is
in is the one on its own right.

**Nothing in a suite or a screenshot can see that going wrong.** Separation, headway, capacity and
noise are all true whichever side anybody drives on, and a stopped frame does not say which way a
car is pointing. It shows up the moment a human watches a junction.

**Walkers have no side convention**, and that is deliberate. They are not mirrored — they are
unordered, which is a different thing. Giving them one is a design change with a measured cost
attached: the contact numbers the pavement is balanced on — a lane centre costs bumps, the midline
costs none — assume somebody may be coming the other way in any lane.

### Traffic queues

A car keeps `CAR_HEADWAY_TIME` seconds of clear road in front of it and never closes to less than its own length
and 14px more, middle to middle (`VehicleFootprint::least_gap()`): 102.5px on a street running across the screen
and 71 on one running up it. The two wants compose by taking the lower, so a queue at a zebra is the front car
stopping and everybody behind it honouring the headway rather than a special case for queues.

The **separation is positional**, not a brake, and that is the load-bearing part. A brake keeps a gap that
already exists and cannot open one that does not: two cars inside each other both choose zero and stay there
forever, and recycling puts a car into a lane at a point it cannot see. `space_out_the_traffic()` resolves each
lane from the front backwards, so a whole chain comes apart in one pass. It is the same shape as the player's
bump, for the same reason — see the **events** skill.

**No car is moved where she would see it move** *(olive-hedgehog #598, the player: "I don't want any pop in")*. One in her
picture waits until the car ahead has driven on, and one out of it goes back to the picture's edge at the most, or as far
as whoever stands behind it can make room unseen (`room_behind()`, `game/crates/crowd/src/keeper.rs`). What a car lacks for
braking a little late, up to 4px in a step, is made good anywhere: it reads as slowing down. The gap a lane keeps is that of
the way the lane runs, also while its last car stands across it in the arc of a turn.

The relationship, rather than the numbers: **the headway has to outlast the time it takes to
brake from cruise**, or a car cannot physically honour the gap it is keeping and the queue
resolves by interpenetration again however good the controller is.

**The spacing correction never places a car on ground it could not have driven onto itself.**
`LaneMover.nudge_back()` and `CarStrategy.join_the_back_of_the_queue()` are pure arithmetic with no
notion of the map underneath them, so both ask the same `cannot_go_on()` the forward-looking lookahead
already trusts about blocked ground — a hard seal, a region wall or a dead end's own built-over
footprint — rather than parking a car inside it. A recycle's merge is refused whole, since the spot
it rolled is still somewhere to stand. **A nudge goes as far back as the ground allows and stops a
pixel short of the first blocked tile**, walking the tiles between rather than probing only where it
would end, because a refused nudge is a deferred one: the pair stays inside each other, and the
overlap is paid in one jump on whichever later frame the leader has pulled far enough ahead for the
whole slide to be legal — a frame nobody chooses, so possibly one she is watching.

**A hard seal, a region wall, and the closed streets a car cannot see through, all read the same way to the
traffic.** `cannot_go_on()` (`game/crates/crowd/src/cars/car.rs`) treats a tile on a held segment (a hard seal's
own ground, or a region wall's) exactly like a closed one: a car turns off at the last junction rather than
driving into a barrier it has no physics against. A soft seal takes only the pavements, so a car still crosses
it — the street reads quiet on foot and ordinary on the road.

**The same street is not shut to a walker, and the asymmetry is the manoeuvre rather than a
policy.** *(2026-09-19: "pedestrians should only avoid the area if they cannot reach it physically.
right now they give up if there is an event at all when they should only give up if they touch an
impassable wall".)* A car has to decide while the last junction is still in front of it: a turn is
an arc that needs a junction box to fit, it has no reverse gear, and one stopped nose to a wall
holds the street behind it. A walker turns round in a stride wherever it happens to be standing, so
deciding early buys it nothing and costs the city a great deal — a street given up from a junction
away is a street with nobody on it for the whole of its length, which is how sealed blocks and side
streets came to stand empty. So a walker walks a held street up to the seal's own bodies, which are
recorded tile by tile like every other solid body, and turns where it meets them. A car is turned
by the hold; a walker is turned by the thing.

**And a walker picking an arm at a junction weights a sealed street like an open one.** *(2026-09-19:
"they should still go into the section until they cannot continue. this should also happen from
inside the path since right now we have offshoots that are clear because nobody attempts to go
in".)* The only thing a walker refuses to turn into is ground nothing travels — a T-junction on the
edge of a calm zone has one arm that is park, and a walker that turns into it is standing on grass
before anything notices. A street with a barrier somewhere along it is a street to walk into as far
as the barrier, from either end, so a side street off the day's route fills as far as its seal and
the people who reach the seal turn round and walk back out. A car still asks the whole question at
an arm, because an arm it cannot get out of is a car parked there for the rest of the day.

A region door is carved out for whoever it means to let through: a car brakes and queues for the
gate the way it already does at a red light or a zebra, and so does a walker — unless the answer it
drew when it was placed is to turn back, which one in four do, and the door then reads to that
walker exactly like the wall either side of it. That is the one barrier a walker still gives a
street up for from a junction away, because turning back at a door is a decision about the door
rather than about the ground. A walker that crosses is held at the gatehouse on its own sidewalk, one at
a time; see "A checkpoint" above.

**And every other solid body diverts the crowd too, as far as avoiding it.** *(2026-09-12: "yes every solid body
should do that -- not necessarily force a turn around but at least avoid the solid".)* A café's tables, a
construction band, a parked van, a stall, a skip, a burnt-out car: `WorldMap::obstructed_tiles()` records the
tiles each stationary solid body stands on — every piece of it, for the one row that is several
(`docs/EVENTS.md`, "A row may be solid in parts") — filled from the day's plan rather than from the events in
the world: the dawn's plan as the day starts, and each unit's rows as the unit draws, which is before any of its
ground comes within the stream radius of her. The crowd is steered over ground wider than the reach an event
exists within. Mobile rows are exempt, the way the catalogue's own solidity rule exempts them; so is a body on a
segment that is held anyway, and so is a door, because a hard seal and a gatehouse each already have an answer.

**A body stands on the tiles whose middle it covers, and shuts the car lanes whose line it covers or its own
middle stands in (`ShutLanes`), and that is what keeps a row on the pavement out of the road.** Every lane in
the city is travelled down its own line — a car's is the middle of its half of the road, however wide the road
is, and a walker goes eight pixels either side of a sidewalk tile's middle — so a lane whose line a body leaves
clear can still be walked or driven. A 22px body whose middle is 18px from the kerb overhangs the carriageway by
four pixels: counting every tile it touches would hand the crowd a whole lane of road as taken, and turn every
car on that street for something standing on the pavement. The row of cones on the road beside the repair van
stops her and shuts no lane: the cars pass it (`StandingPiece::leaves_its_lane_open()`).

**A walker of the crowd does not go where she could not, so a sidewalk lane beside a body is shut to it where
the strip the body leaves there is narrower than she is wide.** Each lane of the sidewalk a body stands on whose
line lies in a strip the body leaves free, between it and the sidewalk's edge, under her 28px (`HER_WIDTH`,
`game/crates/rows/src/sidewalk_stance.rs`), is shut to the crowd's walkers in the rows the body stands in
(`BodyStance::lanes_beside_it_she_cannot_pass()`), as the tile under the body is, and a walker she pushes is not
pushed into it. A van parked on a street running across stands with 27px free up the screen of it, so the lane
in that strip is shut: the one along the houses on the north sidewalk, the one at the curb on the south. The
footway is shut with it, and a walker turns round at the van as she must rather than slipping by. The same holds
wherever a body leaves such a strip: at the nose of the reversing lorry, which leaves 27px toward the curb, and
on both sides of the man with a leaf blower on a street running across, 25px each (on one running up he leaves
29). A strip she can pass leaves its lane open, and a figure with a body of its own (hers, a pursuer's) is
stopped by the strip itself and never by this record.

**A walker steps round it and a car turns at the junction, and the difference is that a walker has another
lane.** A footway is two lanes wide, so a walker whose own lane is taken steers into the other one
`BODY_SIDESTEP_TILES` (4 tiles, 128px or more) before it gets there and steers back once it is past — the same
sidestep a bump gives it, aimed at a lane rather than away from a person. Only a body that takes **every** lane
of one footway at the same point along the street shuts that footway, and then the walker walks up to it and
about-faces in front of it — with the other footway and the carriageway still open, which is the whole
difference between a body and a seal. A precinct is one footway as wide as its street, a lane to every tile
across it: a body in some of its lanes is stepped round, and whatever leaves no way past, one body across all of
them or several in neighbouring rows that no lane runs through, is a wall the walker turns round in front of.
**A walker leaves a precinct by a sidewalk**: its middle lanes are the road's past its end, so the same 4 tiles
before the paving stops, whoever walks down one steps over to the nearest sidewalk lane and keeps to it
(`leaves_the_precinct_by_a_sidewalk()`, `game/crates/crowd/src/walkers/walker.rs`), and nobody is put down on a
middle lane there on the way out. A car has one lane per direction and the oncoming one is not an option, so a
body on its own lane tile shuts that direction to it and it turns at the last junction; a car already past the
last junction stops behind the body the way it stops behind a queue, and the oncoming lane keeps flowing.

**An about-face costs a stride before the next one may be taken, and that is what keeps a barrier
from collecting a crowd that shakes its head at it.** A walker that turns is committed to its new
heading for the time one stride takes, so nothing reverses on consecutive frames however it is
boxed in; and because it turns round rather than stopping, it walks back out the way it came
instead of standing at the barrier — two walkers meeting one wall leave in opposite lanes of the
same footway and the ordinary separation keeps them off each other.

**Neither the brake nor the sidestep is what makes this true, and that is worth knowing.** Both are
*approaches* — they aim at a point and arrive late by whatever the last frame's speed bought — so
the guarantee is positional instead: an agent's step is held inside the tile it started the frame
on whenever it would have carried its centre into a body, the sideways half given up before the
forward half so a walker crossing a pavement beside a stall keeps walking along it rather than
wedging against it.

### The car-free start

Day 1 starts with no new cars (`DaySpec::starts_car_free()`, `CarFreeStart`,
`game/crates/crowd/src/cars/free_start.rs`): the title keeps the traffic it drives today, the opening shot's pan
keeps it too, with a patch held round her door (below), and from the hand-over that ends the shot
(`SceneNews::DayBegins`), or from the first tick of play where no shot plays, a car that would re-enter the
crowd's box is **parked** instead (`hold_new_cars()`: out of the simulation, drawn nowhere, holding no slot,
since the traffic index, the junction boxes and the gates are rebuilt each tick from the cars in the crowd).
Every car nobody can see is parked at once; one in her view keeps driving and is parked when it leaves the box,
so nothing vanishes where she is looking. A day 1 started with no title in front of it (a retry, a checkpoint)
populates its morning with the cars parked.

The cars are let in once, for good (`let_cars_in()`), at whichever comes first: she is past the delivery van's
street, from the junction at its far end on (`TutorialRoute::ground_where_the_cars_come_in()`), or she is a
block's shorter side (`CarFreeStart::for_route()`) from the tutorial route's streets, wherever she left it: on
the game's square blocks, the near sidewalk of the next street over, or a block down a side street. The parked
cars re-enter through the ordinary recycle at the box's edge, one after another over `LET_IN_OVER` seconds.
Coming back to the route holds nothing again. Every other day lets the cars in before its morning is populated.
Day 2 lets its cars in from the first frame: it has no car-free start.

**The delivery van's crossing is the first with cars: one at a time comes to it, and she sees it come before she
steps off the curb** (`AtTheCrossing`). A car that re-enters at the box's edge takes any street and is five
seconds away, so one of the held cars is put down for that crosswalk (`wait_with_a_car_at()`, `CarsComingBy`):
from when she comes to the dog walker's street it waits at the line before the crosswalk, on the van's street,
out of her sight. It drives from the third of the dog walker's street nearer that crossing on
(`TutorialRoute::ground_before_the_crossing_with_cars()`), which is soon enough for it to come into her picture
before she is at the curb, and late enough that it does so only once the dog walker is behind her. The people of
the crowd at that curb let it go at once (`has_stood_its_time_already()`): a car that waits for whoever steps
out next would stand there, below the edge of her picture, until she is over. While she is before that crossing
another is put down out of her sight once none is on its way there (`send_cars_by()`), so whoever stands and
looks sees cars come again; once she has stepped off the curb, none is. Coming again begins it anew: once she
has turned back onto the dog walker's street, another waits at that line as the first did, and drives when she
is near. Off that street nothing more is asked for until she is on it again. A car already sent drives on, so
who turns back may see it on the first van's street. Where no car can be put down, the place is asked for again
a quarter second later (`BroughtCars::ASK_AGAIN_FOR_A_PLACE`), never on the next tick. What a car does for her at
the crosswalk is every car's rule ("The traffic fairness contract"): nothing of it is the tutorial's.

**No other car drives on the van's street until she is past it.** Half way up it the thought about the man who shouts tells her to
cross, and its arrow points straight over the road, where no crosswalk is: whoever does as it says there must not walk into
traffic in the first minute with cars.

### Her door opens at every day's start

**Every day that starts at her door opens it first** (inbox #2153 in misty-llama): her street door shows its
open picture (`HomeDoor::swing()`, `game/crates/houses/src/home_door.rs`) and stands open for `OPEN_SECONDS`
(0.5 s) with her still inside. **Then she walks out of it with the stroller**, seen from the doorway on, at her
own walking pace, and is never put down before it at once (inbox #2742 in amber-marten: "no getting out of the
home is the point"). She waits behind the wall (`StepOut::wait_behind()`); as long as her feet are inside, she
is drawn over the house but only where the doorway shows her (`HerOrder::ComeFromBehind`, the painter's
doorway), dark in the hall and lit by the time she is through. **The door shuts in the first picture in which
nothing of her or the stroller is drawn over the doorway** (`HerPicture::covers()` asked of
`HomeDoor::doorway()`), behind her and never over her: a door somebody comes out of shuts as soon as they are
out (inbox #2673), and out is what one sees, since she is drawn upright and her feet pass the door's sill well
before her head does. Where play begins on the sidewalk (days 1 and 2) that is on her way out; where it begins
just below the door (day 3 on) she is still drawn over the doorway there, so **the door stands open behind her
into play** and shuts as she steps off it, staying open while she stands before it or walks back up to it. A
walk cut short by a press is held to the same. An open door is only a picture: coming home is decided by where
she stands, nothing reads the door's state, and every dawn, a loaded save's included, puts it shut. **The view
rests on the spot play begins on from before the door opens until she takes a step of her own**, so nothing in
the picture moves but her. When she stands there the day begins and she is the player's. **A finger or a mouse
button that goes down while her door holds the start and is still down when control begins walks her at once**,
where it then is, without being lifted (`TouchControls::walk_with_the_held_finger()`); the press that dismissed
a screen before the door, and the one that cut the shot short into play, walk nobody. **The meters, the clock
and the pause button come in after that**, `SoftArrival`'s `WAITS` (0.35 s) later and over its `COMES_IN` (0.6
s). No door sound plays. The sequence is one struct (`DoorOpening`, `game/crates/day-flow/src/door.rs`), held
once: day 1's opening shot ends in it (below) and `Day::open_the_door()` runs it at every other start at her
door: the title's press on a later day, a resumed day's brief continued, a checkpoint carried on, the summary's
continue into the next day. **All fourteen days start at her door** (`Start::Doorstep`; day 14's station is its
goal, not its start), so none is left out; the escape's two sections start inside the building and at its
service exit (`Start::Flat`, `Start::ServiceExit`) and have no door of hers to open. So do the rigs: a
`--no-title` boot and an authored scene start the day at once, and a developer's page that puts her down away
from her door (`?at=x,y`) leaves the walk out. During the beat on a day with no shot the day waits as it waits behind day 1's shot (the day's clock,
the meters and the resistance are paused, the city runs on: cars, walkers and pigeons move, the walkers going
round the sidewalk below her door), she is out of the world until it begins, and the HUD waits; Esc is taken and
does nothing, and a window losing focus opens its pause when the day begins. There is no skip on such a day: the
whole takes a little over a second. **On days 1 and 2 she walks on down to the sidewalk and turns to the way the
route goes** (below); from day 3 on play begins right below the door, she facing south. **A sealed door (day 11
on) opens too**, in its own picture (`sealed_open`: the open door with the notice and its red stamp on the leaf
and the seal strips torn) and shuts back to the sealed one, by the same rule. A save of a continued day is
written as she steps out, when the day is engaged.

### The opening shot

A day 1's first attempt (`DaySpec::opens_on_a_shot()`: day 1 alone) does not start on her. When the title is
dismissed (or, for a resumed day 1, when its brief is continued) the view cuts to the tutorial park (a new
game's press under the morning fade below), rests there, follows the tutorial route back at one pace to her
door, her door opens, she walks out of it, it shuts once she is clear of it, and once she stands on the sidewalk
the view goes to her own camera and play begins (`OpeningShot`, `game/crates/day-flow/src/shot.rs`; the route's
line, the park's centre and the junctions the route passes back to the one it leaves the doorstep's street at,
is `OpeningShot::line_for()`, and `OpeningShot::begin()` ends it on her own camera's view). **Every leg of it
runs along a street or straight across to one, never diagonally** (inbox #2579 in plush-magpie): out of the park
straight to the street beside it, along that to the junction on the park's near corner where the route ends,
home by the lesson streets, along her own street until it is level with her door, then straight up or down to
the door. Its corners at the junctions are quarter circles of `CORNER_RADIUS` (120 px), so the view turns and
does not jerk; the last one, from her street to her door, is square, along and then up. A tap or a key cuts to
her door, which she comes out of; a second one starts play at once (one tap is one press: the mouse click a
phone sends beside a touch is not a second, and of a mouse's buttons only the left one presses). It is part of
day 1, with no flag (inbox #2588 in tiny-pelican; inbox #2601 in misty-hare): `OpeningShot` and what the root
puts in the city for it; the door's sequence is every day's, and the shot ends in it.

- **It plays on day 1 alone, from a title's start**: day 1's first attempt, and a
  resumed day 1 as well, which plays it when its brief's continue hands her the day (a save of day 1
  is what a game closed on the first day leaves, and the day starts at her door at dawn either way).
  **Day 2 opens on no shot** (inbox #1954 in cozy-squirrel). A retry, a checkpoint carried on and a resumed later day start on her; so does a city with no
  tutorial route, an authored scene's (every generated city has one).
- **The park it rests on has its people in it from the first frame**: they stand before the first frame of the
  day (`ParkPeople::dress()`, `docs/CITY.md`, "Life on the streets") and are drawn with the scenery prepared
  round the park, and the same people stand when the shot hands her the view, none added and none taken away.
- **The camera rests on the park for `REST_SECONDS` (2 s), counted from when the picture is whole** (inbox #2355
  in woolly-elk; inbox #2566 in fluffy-koala): a shot put up under the morning fade waits for the fade's
  `IN_SECONDS` first (`begin()`'s `whole_in`), and one with no fade begins its rest at once. **It rests for longer where
  pictures of the day are still on their way** (inbox #3107 in breezy-llama), for as long as they are: people and
  cars go on, the shot's own time stands (`OpeningShot::stay_for_a_step()`) and no time of the day is spent. A press
  meanwhile is remembered and cuts to her door once all is here. **Then it travels
  at one speed, `TRAVEL_SPEED` (300 px a second, about two and a half times her walk), however long the way is**
  (inbox #2493 in mossy-lark), so a longer way takes longer. Her door's own sequence is held once, by every
  day's (above). The shot has a view of its own, retired as play begins, which hands the view back to her
  camera.
- **The shot ends on the picture play begins with, to the pixel, centred on where play begins** (inbox #2078 in
  dappled-otter, inbox #2099 in tiny-swan, inbox #2742 in amber-marten): the sidewalk below her door, the door
  in the picture above it. Her own camera rests there with no look-ahead from before the shot begins
  (`StepOut::wait_behind()`), and the line ends on what that camera shows in its middle. The camera stands still
  while she comes out to the middle of its picture and is hers without a movement. It goes to her softly with
  her own first step (`HerOrder::ReleaseCameraFocus`), its look-ahead easing in after that; a step the game
  leads her brings none.
- **Her door opens, she comes out, and the door shuts** (inbox #2081 in dappled-otter), as at every day's start (above),
  the shot's view held until she stands where play begins. A press on the way back cuts the view to her door, the
  street in that picture already laid and peopled, and she comes out of it all the same; a press then has her stand where
  play begins at once.
- **Cars drive the pan for most of its travel, and none is in the home block's picture from the moment it comes
  into view to the hand-over** (inbox #2088 in freckled-owl). The crowd's box follows the shot's camera (the
  crowd is told where the shot looks), and the view outruns traffic (it travels faster than the fastest car), so
  a car is in it for a second or two: the morning's own density leaves most of the pan with none. So the shot
  supplies cars. **Laid out once**: the camera's way is known when the shot begins (`CameraWay`,
  `Day::way_of_the_shot()`), and so are the lanes and how fast a car goes, so under the black the whole way's
  cars are laid out (`seat_cars_for_the_shot()`, `PanTimetable`): for every fifth of a second, cars that are in
  the picture then, up to `PLANNED_AT_A_MOMENT` (5), each drawn on a stretch of its lane where a car may be put
  down today (`LanePlaces`), driving straight on over open road, on a road that does not lead to the picture the
  shot ends on in the time left, and never where the patch below would park it before the view has it. **Put
  down as its moment comes**: the ones the way begins with stand before the first frame, and each later one is
  put down out of sight (`UNSEEN_ROOM` outside the view), short of a junction, as late as that allows. What
  nobody can know ahead is asked then, once: whether fewer than `CARS_IN_VIEW` (2) of the shot's cars will be in
  view as it comes in, and whether another car is on the spot or in the junction. A car left out is not looked
  for again; a later one of the timetable stands for the same seconds, and one that a hold takes or a light
  keeps back is made up for the same way. A car that has been through the picture goes, out of sight. **Kept out
  of the picture**: the picture the shot ends on, her own camera's view, and every place a car could drive to it
  from in the time left, at the fastest a car goes and with `CAR_PATCH_ROOM` over (`car_patch()`), is held for
  new cars from the first frame and on every step (`hold_new_cars()`, handed on through `SceneNews::HoldCarsOn`;
  the hold parks the cars out of sight of the box's own centre, so the box moves first). That drive is measured
  by road, across and then along (`HeldGround`), so a street the view travels a block or two aside from her home
  keeps its cars, which have the corner to go round. The patch shrinks to the picture as the hand-over nears, a
  car outside it cannot reach the picture in time, and a car out of sight inside it is parked, a seated car
  being let go of rather than parked for later. A car in view is left driving, so nothing appears or vanishes in
  view. **What it does not promise**: the view is on the picture for the shot's last two seconds or so, when no
  car can be in it, and a seated car's road is predicted as a straight line, so a car that turns is not where it
  was placed for. **At the hand-over every car seated for the shot goes** (`let_go_of_the_shot_cars()`: in sight
  or not, since the crowd's radius reaches past her screen and one left just off it would drive into her first
  picture while the door stands open), and with it the timetable and the crowd's questions to the shot, which is
  freed a moment later. The cars standing in her first picture are parked first (`park_cars_in()`), so a skip,
  which reaches the hand-over from the middle of the pan, leaves none at her door. Then the whole city's hold
  takes over (`hold_new_cars()`, which replaces the patch's), the day's own cars in view drive on and leave, and
  the car-free start above goes on. Her view replaces the shot's when she is handed to the crowd at play's
  start.
- **As many people walk the streets of the way as walk a street in play, and none comes or goes in view** (inbox
  #2566 in fluffy-koala). The camera outruns the walkers too, so left to re-enter at the edge of the crowd's box
  they would never reach the picture as it travels, and would all gather where it stops. So while the shot runs
  **the walkers belong to the ground** (`seat_walkers_for_the_shot()`): under the black every street of the box
  gets its people, and from then on each piece of street gets its own when the box comes to it, well before it
  is in view, as many as a morning puts on it (`StreetsComingIn`: a street's share by how busy it is). A walker
  the box has left waits where it is to be seated again (`outrun_the_walkers()`), and a few are made over the
  day's count while none is free. At the hand-over a walker re-enters at the edge again and those over the count
  go, out of sight only (`let_go_of_the_shot_walkers()`). **Nobody walks where she comes out**: the crowd goes
  round the sidewalk below her door (`CityMap::doorstep_tiles()`) until she has walked off it, so nobody walks
  into her while she still stands where the game put her (`DoorstepHold`). A skip cuts the view, so the box goes
  to her with it and everybody is placed anew there (`place_the_walkers_anew()`).
- **Everything the day has on the way is in the picture as the camera passes** (inbox #2573): parked vehicles,
  works, closures, stalls and people of the day's events, the lesson's own first, each at its place and past its
  warning, as she meets it that morning. Her streaming leaves them out of the world, since she is at her door,
  so `ShotEvents` (`show_along()`) stands a figure of each for the shot alone: what the first picture holds
  stands before its first frame, the park's squirrels among it (inbox #2088 in freckled-owl), and the rest is
  met by a front that runs 1.5 seconds before the camera on the same way and is stood while still out of its
  sight, one a tick, so nothing comes into view or goes in it. A figure is taken down once the camera has left
  it as far behind as she leaves a streamed event. The first picture's stand before the crowd's people and cars
  are put down, so nobody is put on their ground. **What her walk will be sent on the way is there too**: the
  lesson's dog walker, whom the director sends and no plan of the day holds, comes down his street from its far
  end (`what_the_route_will_send()`, which draws and spends nothing), and she is sent him as she would have
  been. Where along the street he is when she meets him is her walk's to decide, and so is everything her bag
  hands out off the route and on her walk home: none of that is in the shot. **The day is not touched by it.** A
  plan is only read, and a unit of the day's locations that has not drawn is worked out and not recorded; a
  figure charges nothing, notices nobody, is not in the day's live events and says nothing to the run log or the
  counter. So she meets each new, at its place and its beginning, a dog walker too. At the shot's end or a skip
  every figure goes, all of them out of her first picture; what stands round her door is the day's own and
  stays, and has run since the title as the rest of the street there has. The tutorial park has its group on
  every city: where it has no open grass tile three tiles in, the dawn's ambient placing
  (`game/crates/dawn-phases/src/ambient.rs`) stands the group two tiles in (`LEAST_INSET_TILES`, the nearest
  that still leaves the group's own ground inside the calm ground), which every tutorial park has, on the days
  the shot plays (`DaySpec::opens_on_a_shot()`) and in that park only: every other park keeps the inset of
  three, and its group. That park's people stand clear of the group (`ground_of_the_park_shown()`, asked of that
  park's ground and handed to `ParkPeople::dress()`): the people yield, since the animals' place is the day's
  and theirs is the city's, and every other park's people stand where they stood before. The group leaves that
  park a bench with somebody on it: the dawn draws its tile from the park's open lawn, where no bench stands
  (`ParkFurniture::is_on_the_open_lawn()`).
- **A morning fade takes the title into the park** (inbox #2098 and #2102 in tiny-swan). A new game's press on
  the title starts a fade (`MorningFade`, timed by `MorningFadeClock`, both in
  `game/crates/day-flow/src/fade.rs`) that runs in two phases: the title goes to black over `OUT_SECONDS` (0.4
  s), then the park comes up from black over `IN_SECONDS` (1.2 s), the cover turning from black to a warm
  morning colour by half way and falling to nothing, so the picture ends as it normally looks and no tint is
  ever laid over one already showing normally. Under the black, once it is whole, the title closes and the shot
  begins, so the park's first frame, its cars, its squirrels and its scenery are all in place before any of it
  shows and nothing appears during the fade; the camera holds still until the park has come up whole, and for
  its rest after that. A press that skips the shot lands on the normal picture at once. A press on the title
  while it goes to black starts nothing twice and skips nothing, since no shot is running yet. The fade holds no
  clock of the day and no input: play begins on the frame it would without it. A resumed day 1's cut from its
  brief to the shot, a retry, a checkpoint and any later day have no fade.
- **She appears where stepping out of her door facing south puts her, on every day, and the game walks her out
  on days 1 and 2** (inbox #2099 and #2101 in tiny-swan). Every day she is put down just below the door, centred
  under it, half a tile below its foot on the first row of the two-tile notch her door stands at the back of
  (`CityMap::stepping_out_position()`), facing south. The sidewalk below the notch,
  `CityMap::doorstep_world_position()`, stays the anchor of everything else about her door's street: the day's
  end, the flood from home, the routes and closures, the placements, the scenery kept resident round her door.
  On the days that walk a tutorial route (`DaySpec::walks_the_tutorial()`, days 1 and 2) the game then leads her
  (`HerOrder::Lead`) straight down at her walking pace onto the sidewalk and turns her on the spot to the way
  the route goes (`TutorialRoute::facing_from()`) before the first press is hers (`StepOut`,
  `game/crates/day-flow/src/step_out.rs`): the same walk that brings her out of her door, before the day begins
  and with its clock still. A start with no door sequence (a rig's) has her stand before the door and leads her
  down in the running day, the camera following. A developer's page that puts her down with `?at=x,y` starts her elsewhere and
  leaves the walk out. Every other day play begins before her door, she facing south, and the view's
  look-ahead stays at nothing while she stands, so the view holds still, centred on her; it eases in on her
  first step (turning on the spot is not one), as it does on days 1 and 2.
- **The day does not run during the shot.** She is handed to the day once she stands where play begins, so the
  clock, the save and the walking line wait for it: the walking line said at the title's choice waits whole
  behind the shot, because no HUD line's clock runs while the day is paused.
- **The window losing focus during it opens no pause over it** (the shot takes any key as its skip);
  the loss is remembered and the pause opens when she steps out and play begins. Like the walking
  line's wait for the end, this goes beyond the player's words and is open to overturn.
- **The boot's first frame and the title rest on where she appears** (`CityMap::stepping_out_position()`, just
  below her door): only the cut after the title's press moves the view.

## The world near you

Nothing is loaded upfront: the crowd and the events exist in the few blocks around the player and
nowhere else.

**The city is 6976×7104 px (194×204 tiles) and the visible world is 640×360 px, well under one
percent of it, the same on every screen.** The window letterboxes to that aspect rather than
showing more city on a wider monitor, so a measurement stated in world px means the same thing for
every player. A city-wide population is divided by that before any of it reaches the player,
which is how a hundred cars read as a street you can ignore. The licence for spending the budget
locally is that continuity of a car you cannot see is unobservable, so it is free to give away, and
density where somebody is looking is not.

**The camera leads her the way she walks, and further up the screen than down it** by a grown figure's height
(`lead_for()`, `game/crates/her/src/camera.rs`). A figure stands upward from its feet, so what comes down the
screen at her is whole in the picture that much later than what comes up it; with the further reach the two are
seen whole equally far off. The further reach eases in more slowly than the rest of the lead, so a turn up the
screen stays soft.

**The longer she keeps going one way, the further the picture reaches that way** (`LeadGrowth`): by up to
`tuning::CAMERA_LEAD_GROWS_ACROSS` across the screen, `CAMERA_LEAD_GROWS_DOWN` down it and
`CAMERA_LEAD_GROWS_UP` up it. Nothing is added in the first 46 px of her walk (0.4 s), and the whole of it is
there after 276 (2.2 s), worked from her pace (`WHOLE_AFTER`, `game/crates/her/src/camera/lead_growth.rs`). A
step round somebody, a tap or a short stop leaves the picture still; a turn she keeps to carries the added reach
over to the new way, a walk the game leads her on adds nothing, and when she stands it goes away softly, the
lead of her first steps staying. So a street she walks down shows more of what is coming, and whoever comes from
behind her is seen later, but for the warning at the screen's edge, which stands until she can see him.
`--lead-grows` plays another reach.

**The crowd is a field.** `Field` (`game/crates/crowd/src/walkers/field.rs`) is a `CROWD_FIELD_RADIUS` box
centred on the player. Agents that pass the edge they are heading for — or fall further behind the edge they
came in at than the entry band is deep, or end up on a street the box no longer reaches — are recycled into a
band outside the edge they will re-enter through. `tuning::CROWD_PEDESTRIANS_PER_ACT` and `CROWD_CARS_PER_ACT`
are populations *of the field*. **That band never crosses the map's own true edge**: a walker or a car on an
ordinary street re-enters from inside the map, out of sight, and only a car on the spine re-enters through the
tunnel or off the bridge — see docs/CITY.md, "Life on the streets".

The radius has one floor and it is the screen: half the viewport diagonal is the furthest
anything visible can be from the camera, so an agent recycled outside that is always off-camera
when it appears, whichever way she is facing.

**And a recycle never lands a car somewhere with no way out.** It is not put into a junction box behind a
queue that leaves it no room past the box (docs/CITY.md, "Junctions"). A junction with every arm shut is a
*pocket* — carriageway with no street out of it — and both the morning's placement and every
recycle refuse a car a spot inside one, because a car cannot turn round against a barrier and one
stopped nose-on holds the queue behind it. A car a seal goes up around while it is already standing
there stands exactly where it caught it — no step, no steering, no turn — until it is recycled out,
at the first frame it is further from the camera than `OUT_OF_SIGHT` and half its length: the field's own edge is off
camera by hundreds of pixels, and this is one of the two recycles that have to check, the
third below being the other. **A car can be caught
one scale below a pocket** — on a stub of carriageway too short to turn round in, between a
precinct's paving and a van parked on its lane, which is not a junction and so is invisible to the
pocket record. It does the same thing for the same reason: it stands, and it goes when nobody is
looking.

**A car a body lands on is the third.** A body placed after dawn can land on a lane where a car already stands:
a unit's stall or barrier drawn as she comes near it (900px or more from her, out of her view), day 13's
roadblock swapped in across a section, a mast put up, a place put on her route, a siting moved. A plan new to
the walk (the draw, the swap, the mast, a route's place) and a plan the walk already holds that the director
sites on her way, the first time or again (day 3's fire, a poster crew, a route's mast before it is in the
world), lay their body through one routine (`take_the_ground_of()`, `game/crates/ports/src/live_events.rs`),
which notes the ground the body stands on (`BodyStance::of_plan()`) once the body is recorded; the root hands
those tiles to the crowd's `recycle_cars_on()` before the crowd steps, so the car's new place is rolled with the
body already on the map. Every car whose body covers one of those tiles is recycled (`leave_if_unseen()`). A car
can stand there because the crowd's field reaches further than a draw's distance: its box's corners are 1,131px
from her, and a lane's entry band runs 420px beyond the box's edge. A draw lands about 870px or more from her,
far past `OUT_OF_SIGHT`, so on a played day every such car is out of view; a body put down near her, as day 13's
swapped roadblock is, can have a car under it in view, and the check against `OUT_OF_SIGHT` is what keeps it
from vanishing there. A car it finds in view is left alone and drives out of the body, as a walker walks out: it
is in no pocket, so the pocket rule above does not hold it. A walker needs none of this.

**Sealed-off ground has walkers in it, and they keep walking.** *(2026-09-19: "they should be able
to spawn inside a closed off section but shouldn't stand in one place but instead walk until they
are forced to turn around (by the environment)".)* There is no walker pocket: a person turns round
in a stride, so a crossing sealed on all four sides is ground to walk the whole of — down each stub
to the barrier on the end of it, about-face, and back out into the next one. The morning places
walkers there like any street and a recycle lands them there like any street. What used to make
that ground look like a trap was walkers giving a street up from a junction away and pacing the
one junction they had left, which is fixed where it was caused — see "The crowd goes round a seal"
above — rather than by emptying the ground of people.

**The morning's own placement is unpacked before the first picture is drawn.** Every car is placed without
consulting the ones already placed, so some of them start inside each other, and the front-to-back resolve is
what pulls them apart. A day's first picture may show what was placed before the step that would correct it, so
a correction left to the first step is a car jumping most of its own length on the street she is standing in, on
the first thing she sees. `start_day()` (`game/crates/crowd/src/keeper.rs`) therefore runs that resolve itself,
once, before returning. **It is the overlap resolve and nothing else**: no car is given a position, and a car
that was not inside another one does not move at all. Spacing the morning out to a minimum headway would be a
different thing and is not done — it would turn a random morning into platoons and make every street read as
busier than the day asked for. **And the index a car looks at is filled from that resolve before `start_day()`
returns**, since the first step's turns and recycles ask it whether the road is free before any step has rebuilt
it. An empty one tells each of them yes: a turn books a landing a queued car is standing on, and the queue's
resolve shunts that car a car's length backwards whenever the turn arrives — seconds later, and possibly in
front of her.

**Events stream.** The dawn (`game/crates/dawn-phases`) still plans the whole day across the whole city — every
guarantee the game makes is a property of the *plan*, so nothing about one usable park, two routes to two calm
areas, one-shots firing once, or determinism from a seed is touched. What changed is when a plan becomes an
event in the world: `stream_around()` (`game/crates/the-event-manager/src/manager/streaming.rs`) puts a planned
event in the world when the player comes within `EVENT_STREAM_RADIUS` and takes it away again when she leaves,
with `EVENT_STREAM_HYSTERESIS` so pacing on the boundary does not rebuild it every other frame. An event that
has finished is **spent**: streaming may take an event away and give it back while it is running, and may never
rewind one that is over.

`EVENT_STREAM_RADIUS` has a second floor on top of the screen one, and it is what makes
streaming an event legal rather than a way of dropping things on people: it is wider than the
widest field in the catalogue, so an event is outside its own outer radius at the moment it
becomes visible.

The gameplay consequence is larger than the frames. Without streaming a day can pass with **zero**
events ever coming within reach: a twenty-second event planted across the city at dawn is over
before the player could have reached it. An event that waits for her is an event she meets.

**And some events have no place at all.** `SpawnMode::AheadOfPlayer` events are owed by the day and sited by the
director (`game/crates/the-event-manager/src/sent_to_her/director.rs`), which puts them across her line
`AHEAD_LEAD_DISTANCE` in front of her while she is walking. See docs/EVENTS.md, "Where an event happens", for
which events earn that and what the contract on them is.

## One event per block

**The density target is one event per block**, and streaming is what makes it computable: the
stream radius is a knowable fraction of the map, so what she is standing in is a knowable fraction
of what the day planned. The declared table's cells are per location for the same reason
(`PlacementDensity`, events per hundred draw locations), and no daily cap bounds a row the units
draw — see docs/EVENTS.md, "The density, and why it is a declared table".

What the density does to the game is a change of kind, not of degree. A street with one event every
four blocks is a street with an event *on* it — you see it, you route around it, and the rest of the
walk is empty. A street with one event per block has no empty stretch to route into, so the question
stops being *"can I avoid this"* and becomes **"which of these is cheapest to walk through"**. That
is the route decision the whole game is about, and a sparse city cannot ask it.

## Excitement falloff

Each active event's field has a peak, an inner radius (`inner` below) and an outer radius (`outer` below).

```
contribution(d) = peak                                   , d <= inner
                = peak × (1 − t²)                    , inner < d < outer
                = 0                                      , d >= outer
   where t = (d − inner) / (outer − inner)
```

The square is the one curve: every row, the crowd and the debug layers drop by `t²` (`field::falloff()`,
`game/crates/base/src/field.rs`), and it is the curve the rest of this section is about. A row's shape comes
from its two radii alone.

**The shape has a shoulder on it, and that is a design decision rather than an implementation
detail.** The meter has to go substantially up from some way off rather than waiting for contact.

**One row has a second, louder part close in.** The field's core (`FieldSpec::with_a_core(rate, reach)`) puts
the same curve over a shorter band and the row emits the larger of the two at every distance, so the leaf blower
is a wall inside the pavement it stands on and a busker beyond it. Both numbers are zero everywhere else. It is
one field rather than two: the same `EventDef::emission_at_distance()` answers the meter, the cost table and the
placement rules, and an instance's telegraph and pulse damp the core by the fraction they damp the field by.

**`d` is a distance to a field, not always to a point.** The field is the Minkowski sum of the object's own
`GroundShape` and a kernel — a disc while it stands still, an ellipse while it moves — so the inner and outer
radii mean distance *from that shape*, not from a fixed centre. A point body's field is exactly the circle
above; a segment's (a café frontage, a barricade) is a capsule about its own spine,
`GroundShape::distance_to_spine()`. A moving emitter is a point either way — nobody builds the general
capsule-and-ellipse sum, because the one emitting segment that moves, the patrol car, has its whole body inside
its own field's core — and its field is `GroundShape::eccentric_distance()`: a conic with the emitter at one
focus rather than at the centre, eccentricity from speed (`field::eccentricity()`). **The resting disc's own
width is what the ellipse keeps**: it holds exactly the outer radius abeam of a moving thing whatever its speed,
reaches `outer radius · field::scale(e)` ahead of it — more than a disc's outer radius, since motion only ever
adds reach — and less far, `outer radius / (1+e)`, behind. See docs/EVENTS.md, "The emission model", for the
full derivation and the debug view (`DebugLayer::Fields`, layer `1`, `game/crates/frame-figures`) for where the
boundary is checked by eye.

**And `d` is never measured through a building.** *(plaid-wombat, inbox #554: "Excitement should not go through
any wall".)* Every source — an event, a walker, a car — reaches her only while the straight line between them
stays short of a tile (`tuning::WALL_SHIELD_DEPTH`) into any building thicker than one tile, and short of the
middle (`tuning::THIN_WALL_SHIELD_DEPTH`, half a tile) of a wall only one tile thick, measured from the nearest
open ground (`WorldMap::wall_between()`); past that the contribution is zero. *(Inbox #568: "half a tile was
only supposed to be done if the wall is only one tile wide otherwise it should be one tile".)* So a wall stops
it once the line reaches that far in, and nearer its open ends a wall is shallower: within half a tile of the
end of a one-tile wall, and within a tile of the end of a building two tiles thick, a line straight through
passes *(bouncy-kestrel, inbox #568: "Near the end of the building the same spacing is used so a 2x8 building
has a 6 unit long line through its middle")*, and a building two tiles square blocks only a line through its
very centre. Clipping a corner or standing with the pram's body against a facade stops nothing. Indoors the
escape's building stops it at its own walls the same way, all but the explosion outside, which has already come
through them. The meter, the halo and the caret all read the same blocked contribution. See docs/EVENTS.md, "The
emission model".

**`(1 − t)²` is the shape that looks equally reasonable and inverts the game.** It puts a
**quarter** of the intensity at the midpoint of the falloff band and six percent three quarters of
the way out, so a café at 12/s sits under the 6.0/s walking decay across the whole outer 70% of its
own field — and a run log written at an event's own outer radius reads `events 0.0`. An event you
are not charged for until you touch it is not something to route around, it is something to bump
into.

`1 − t²` holds **three quarters** of the intensity at the midpoint and reaches zero only at the
outer edge. Two consequences worth knowing before touching it again:

- **The telegraph contract is unaffected.** It is stated over *distance* — how far she has to walk
  to be outside the radius — and no radius moved.
- **It applies to the crowd too, and the crowd compensates in radius.** A field that bites from a
  distance is right for an authored event and wrong for one of a couple of hundred bodies, so the
  pedestrian and car outer radii are tight (30 and 104) — a close pass costs what it should and the
  summed street floor lands where the balance wants it.

## Running that matters

Running is deliberately the wrong move against every event you route **around**. The numbers above are why:
`FROM_RUNNING` (14/s) plus the collapsed decay outweighs the shorter exposure for every row in the catalogue,
and `running_is_the_answer_to_a_pursuer_and_to_nothing_else` (`game/crates/rows/tests/catalogue_rules.rs`)
asserts it row by row. That is not an accident to be tuned away — an event that merely emits is a *place*, and
the answer to a place is a route.

The exception is the one kind of thing a route cannot answer: something that **follows**. Such a row says so
(`EventDef::pursues()`), and three properties make walking and running give *opposite outcomes* rather than the
same outcome at two prices:

| | |
| --- | --- |
| Speed | strictly between `WALK_SPEED` and `RUN_SPEED`, by `PURSUIT_MIN_MARGIN` either side |
| Lethal | it ends the day (`ends_the_day()`), so the alternative to running is losing the day rather than paying points — except the man an investigating patrol car lets out at heat, whose catch is a 40-point stop (`PursuitSpec::stop_excitement()`, docs/EVENTS.md, "The heat"), still far more than running from him costs |
| Bounded | gives up after `tuning::PURSUIT_SHAKEN_OFF` seconds of the gap opening, which only running does, and for a charger that waits for her only once he has charged, never while he warns — **not** to a walker *(amendment 8 of M226: "pursuers should never (or a long time) stop pursuing if she walks")*: its `duration` is `PURSUIT_TIME`, a long cap (30s) a walk cannot outlast, there only so a pursuer stuck against a wall lets go in the end |

Its telegraph is the **approach**: it exists and visibly closes on her the whole time it telegraphs. One sent at
her from off screen is warned of first like everything that arrives from off screen, its badge alone its own
half second (`EventDef::warned_for()`): the day-3 dog is then placed just off screen with the whole approach
still to run, where a non-pursuer warned first (the fire engine) spends its telegraph as the badge, with nothing
in the world; the resistance's robber and guard arrive already chasing (`Start::ArrivesChasing`,
`game/crates/rows/src/pursuit_spec.rs`: "the proximity rule is only for standing robbers"). Running while a sent
pursuer is offscreen counts toward the same `PURSUIT_SHAKEN_OFF` timer; he need not become visible before she
can shake him off. A pursuer that stands still while it telegraphs hands her more ground in two seconds than the
entire chase can take back; what she is owed by an ordinary pursuer is `PURSUIT_MIN_NOTICE` seconds of visibly
being closed on. `EventDef::validate()` asks the whole contract of every pursuer (`refusal_of_pursuit()`,
`game/crates/rows/src/event_refusal.rs`), in the tests of `game/crates/rows` and not as the game starts.

**And it stops at walls.** A chase is a straight line at whatever is chasing her (all but two, who walk the way
to her round buildings from the first, where no clear line runs to her: day 13's task guard, set on her from
wherever he stands, `docs/EVENTS.md`, the resistance's trap; and the roadblock's posted guard, so turning a
corner past his post is no way past him; the others take a short one in her view once something shut has stopped
them, `docs/EVENTS.md`, "A chase never stands running against something shut"), and every step of it goes
through the one navigator every mover moves by (`Navigator::step()`, `game/crates/finding-the-way`): it is
refused where it would enter ground a figure on foot may not stand on — a building, a precinct's post, a
closure, a soft seal or a stationary body (`WorldMap::passable()`) — sliding along whichever single axis is
still open when the direct line is not, rather than cutting the corner of a building or a barrier the way an
unclamped chase would. **The step is swept**: every tile it crosses is asked, so a long frame cannot carry a
chaser through a wall a tile thick, and the ground his body's reach takes past where he lands, in the way he is
going, has to be open too. It is not a body — a pursuer stays exempt from `obstructs_within()` for the same
reason `dog_walker` is, a moving wall on a two-tile pavement pins her against a building.

**Nor does it reach through them: it catches her only by touching her.** *(freckled-goose, #544: "Only if the
Robert touches the player should it end instantly".)* A pursuer's catch is its reach **and** a clear line —
`ends_her_day_at()` (`game/crates/an-event/src/the_event/event.rs`) asks whether the straight line from it to
her crosses any ground a figure on foot may not enter (`WorldMap::clear_line()`), every tile the line enters, so
within reach across a building's corner, a barrier or a café is not a catch. The line sees out of a band the
pursuer stands in, and the tile she stands on never hides her. The reach itself is unchanged, and only a pursuer
asks — every other lethal row's catch is still the straight-line distance.

**Nor does it notice or lunge through them.** *(leafy-puffin, inbox #648: "yes noticing needs a clear line";
mossy-beaver, inbox #650: "how can it pursue without noticing? obviously it needs a clear line".)* A waiting
pursuer notices her within `EventDef::notice_within()` only along the same clear line, and its charge asks for
it too: a waiting charger whose warning runs out with a wall between them goes on warning until the line clears
or she leaves its radius. For a pursuer that comes for her, a lunge the wall holds back is not simply deferred
until the line clears, which would clamp the approach at zero — at an alley mouth the line clears with her
already well inside the stand-off, and it would fire from a fraction of it. Instead the pursuer holds the ground
a pursuer that sets off beside her holds (`Start::SetsOffBesideHer`): it stands while she is nearer than the
stand-off, follows at the stand-off once she is further, and lunges the moment she is back at the full stand-off
with the line clear. One held while it stands for its notice (day 13's task guard set on her in her sight,
`notice_her_at()`) follows nowhere: it stands where it is and lunges the same way. **A pursuer
that waited for her charges on its warning's clock** (`warns_by_radius()`, `PursuitSpec::warns_for()`), so a
late notice at an alley mouth is answered by the warning's whole length to leave in, and where the wall keeps
the line from clearing until she is out of its radius, it never charges and waits again. **The timed notice of a
guard a task sets on her does not run out while a held lunge has her inside the stand-off**
(`hold_the_notice()`), since a notice ending there would start the chase from a fraction of it, the same trap
reached by standing still. A held pursuer she stays beside never sets off: it stands turned toward her with the
doubled red caret up and its field charging her, and the way out is the walk the contract was written for. A
waiting robber is drawn facing her only along the same clear line, so he does not visibly track her round a
corner. The doubled red caret does not ask for the line: it projects the straight-line reach, so it can read red
before the pursuer has come round a corner.

### The stand-off, and what a contract in seconds cannot say

**A contract stated entirely in speeds and durations can pass every line of itself while the dog is
killing people, because a pursuit is played out in distances.** A pursuer sited across her line a
couple of hundred pixels ahead — *where she was already walking* — closes that gap in under a second
and then stands **inside its own lethal radius** for the rest of a telegraph that is not yet allowed
to kill her. The instant it is, it does, from a standing start, with nothing she could have done
after the first second.

Two rules answer it, and they are the same rule twice: the contract restated as geometry.

- **`pursuit::standoff()`.** The telegraph is spent closing to `standoff_reach() + speed × PURSUIT_REACTION`
  (the reach is the inner radius unless a row catches at a reach of its own; the alley robber catches at 26px
  and his lunge is measured from 38px, `PursuitSpec::lunge_reach()`, so his stand-off is 143px) and *holding*
  it, lunging the moment she walks in, because she will: it is sited in front of her and forward is where she
  was going. Clamping the approach at zero instead leaves the contract true of the dog and false of the
  encounter — it stands politely still while she closes the gap herself.
- **`tuning::PURSUIT_SHAKEN_OFF`.** It gives up once the gap has been **opening** for that long. Without a
  break-off at all, the price of the *right* answer is set by the clock rather than by the escape — the same
  forty points whether she reacted on the first frame or the last, which is a player doing exactly what the HUD
  asked and losing the day to the meter with the dog well behind her.

**A man put down beside her has no approach to hold a stand-off through, so the rule is stated over where he may
be put down**: `pursuit::least_gap_beside_her()`, his lunge plus `PURSUIT_MIN_MARGIN` plus what she walks in her
`PURSUIT_REACTION` plus the ground she needs to brake a walk toward him (`WALK_SPEED² / (2 × FRICTION)`), 138px
for the robber's 38px lunge. The vehicle that lets him out does not stop while a place he may get out is nearer
her (`game/crates/an-event/src/that_chase/investigation.rs`), and the pursuit contract (`refusal_of_pursuit()`,
`game/crates/rows/src/event_refusal.rs`) refuses a copy that keeps less or whose notice ends before she can be
running away. It is priced for her walking at him; her running at him is the case it does not price, as `standoff()`
does not.

`charging_dog` is 175.5px/s and intensity 12 for two reasons worth keeping. 175.5 is *symmetric*, halfway between her
walk and her run: walking loses 51px a second and running gains 51, which is the version of "opposite outcomes" a
player can feel. And it is lethal — it does not also need to be the loudest thing in act I.

### Why the break-off is a rate and not a distance

A break-off stated as a distance needs two inequalities to be safe — walking must not reach it
inside the chase, running must — and they pull against each other in the same three numbers. That is
how a stand-off widened to buy reaction time eats the escape from the other end, and how a robber's
trigger, which has to fit *between* the two, ends up with an eleven-pixel window to live in.

Stated as a rate, both facts come free from the speed clauses that were already there. A pursuer is
faster than a walk and slower than a run, so the gap can only open while she is running and must
close while she walks:

- **Walking away can never end a chase.** Not "loses if the arithmetic works out" — it cannot happen
  at any distance, for any row, at any radius.
- **Running away always ends one**, in `PURSUIT_SHAKEN_OFF` seconds plus the about-turn, and no
  slower for a large pursuer than for a small one.

The measured encounter, on a rig that **accelerates** (`game/crates/an-event/src/that_chase/tests/walked.rs`) —
a constant-speed rig cannot see any of this, because nobody can turn round in nought seconds:

| she | outcome | cost |
| --- | --- | ---: |
| turns and runs at the lunge | it gives up, 95px at the closest | 0.87s of running, **12 points** |
| dithers 0.1s, then runs | it gives up, 60px at the closest | 0.75s, 11 points |
| dithers 0.2s, then runs | it gives up, 30px at the closest | 0.65s, 9 points |
| dithers 0.25s or more | caught | the day |
| walks away | caught | the day |
| stands still | caught | the day |

**The price of the answer is flat, and that is the design**: running from a thing that follows costs
about an eighth of the meter, and hesitating costs the day. What reacting sooner buys is margin — 95px
against 60 — rather than a discount.

**The open question is the window at the lunge**, which the table puts between 0.2s and 0.25s. She is
walking *into* the thing at that instant, so the gap closes at its chase speed plus `WALK_SPEED` and the
stand-off is worth about a third of the `PURSUIT_REACTION` it was bought with; reversing a walk into
a run costs another 0.32s on top. A player answers during the **telegraph**, where the dog is
visible and closing for two and a half seconds, so the lunge is the worst case rather than the
expected one — but the worst case is what a contract is for. Widening it means widening the
stand-off, and a stand-off much past 180px is a dog that visibly reverses away from her through its
own telegraph, which a player has watched and called nonsense. See `docs/playtests/PLAYTEST-10.md`, section C.

### A pursuer can be a place before it is a moment

`charging_dog` is a **moment**: the director sites it in front of her and the chase is the whole of it. A row
that waits for her (`EventDef::waits_for_her()`) is the other shape — a thing that is **somewhere**, that you
can see and price and route around, and that becomes a chase if you do not. Three states rather than two:

| | it emits | it can kill | it moves |
| --- | --- | --- | --- |
| **waiting** | at full strength | no | no |
| **warning** (for its `PursuitSpec::warns_for()` while she is inside `EventDef::notice_within()`; out of it first, it waits again) | at full strength | no | the alley robber walks at her at a slow walk of his own (`PursuitSpec::walk_speed()`) and stops where he is if she walks out of his radius; the others stand (`PursuitSpec::stands_for_its_notice()`: the waiting dog, the hunting roadblock's guard) |
| **chasing** (`duration`) | at full strength | yes | holds, then comes |

Two things are deliberately not the same as an ordinary telegraph. **The warning is one radius and a clock
inside it** *(inbox #764 in minty-lemur: a warning happens when she comes close; she can turn around; inbox #788
in minty-lemur: "We should do one radius and warn inside it for 2s. If the player leaves the radius nothing
happens and the warning stops. If they stay within the charge starts")*: it starts when she comes inside
`EventDef::notice_within()` along a clear line and with all of its warning picture in sight (in the camera's
view, and in the joystick scheme under neither bottom corner its controls cover), not when the day put it there;
leaving the radius before its `PursuitSpec::warns_for()` has run stops it, and it waits again; still inside when
it has run, it charges (`warns_by_radius()`). Standing in it and running 0.3s after the charge gets away
(`docs/EVENTS.md`, "Every charger that does not arrive charging warns first"). A guard a task sets on her from
wherever he stands (`notice_her_at()`) is not on this rule: with all of his warning picture in her sight he
stands with it up for `tuning::WARNING_ALONE_MAX` and then charges, wholly off the camera's view he is sent at
her under a badge of the same second, and between the two (under a covered corner, or half past the view's edge)
the order waits until he is one or the other. And its warning does **not** damp what it is emitting:
`TELEGRAPH_INTENSITY_FRACTION` means *this has not started yet*, and a man who has been standing in that alley
since she came round the corner has started. What has not started is the lunge.

**The second of those flips for a row whose waiting state is the harmless one**, and `NoticeSpec::is_quiet()` is
where a row says so. `pigeon_flock` waits the same way without being a pursuer at all — birds pecking on a
pavement, priced and walked around from down the street — and there the damping is telling the truth: what is
standing there is nearly nothing and the event is the flock going up. With the flag, the top two rows of the
table above read *at `TELEGRAPH_INTENSITY_FRACTION`* instead of *at full strength*.

**And what ends a telegraph is her, wherever a clock cannot know when the thing started.** The lunge of a
pursuer that comes for her through its telegraph (the day-3 dog) fires when she reaches its stand-off rather
than when its clock runs out, and a flock's flush fires when she reaches the birds — the flock's spread plus her
own body — for the same reason: the birds are on the ground for the whole telegraph, so its length is the wait
between her walking into them and them reacting, and a fixed wait puts them up behind whoever walked in.
`telegraphs_for()` is then the backstop for a flock she came near and never reached, and the geometry
`EventDef::validate()` checks is untouched either way.

The contract has two clauses for the trigger (`refusal_of_pursuit()`, `game/crates/rows/src/event_refusal.rs`). It has
to notice her from **outside its own stand-off**, or the notice is spent standing still; and from **inside its own
field**, or it decides about her before she could have felt it.

**Both clauses are stated over derived quantities**, which is what lets the robber's trigger
and field move — as the stand-off changes, the trigger has to stay outside it and the field outside
the trigger, so *on sight* keeps coming before *he has seen you* — without any clause being
rewritten.

Against the alley robber, walked on the real instance (`game/crates/an-event/src/that_chase/tests/walked.rs`,
her reaction 0.3s):

| she | outcome |
| --- | --- |
| walks up and stops | charged once his 1.75s warning has run, and caught |
| walks on in | caught |
| walks or runs away as he warns, out of his radius | never charged: he stops and waits again |
| runs inside his radius as he warns, then stands | charged once his warning has run, and caught: running shakes him off only once he has charged |
| stands until he charges, then runs | gets away, 62px at the closest |
| walks away once he has charged | caught |

### A beat rather than a journey

A route that paces (`RouteSpec::pacing()`) walks and turns round at the ends, for ever. It is the difference
between a `dog_walker`, which is *going somewhere* and is gone at the end of its route, sent down her sidewalk
toward her and past her (inbox #1460 in silky-lemur), and a man shouting, who is **at** a place. Without it the
only way to say the second thing is to make him stationary, and a stationary source on a fixed patch is a line
you draw once rather than something to time.

A paced event never reaches the end of its path, so it never departs and never expires: it is a
fixture that moves. The price is its body — anything mobile is exempt from "solid things are solid",
because a moving wall on a two-tile pavement pins her against a building. What stops you walking
through a man shouting is the meter: intensity 14 over 210px.

**Nothing pursues before `RUN_TAUGHT_DAY` (day 3).** Day 1 says *Tap to walk, double tap to run* (in the
joystick scheme, *Tap to walk, hold* + the run button's symbol *or double tap to run*, said when the title's
choice is made, or when the opening shot ends on a first attempt) and nothing more; day 3 is when something
comes after the pram, and the HUD says *Double tap to run* (in the joystick scheme, *Hold* + the run button's
symbol *or double tap to run*) — naming no key on any device, since the keyboard's own **Shift** works silently
like every other key this game never puts on screen — on the frame the **first** pursuit of that day telegraphs,
rather than at dawn — a line of text at dawn is a control list, and the same line over a dog at the pram is an
instruction. The director moves that first pursuit to the head of its queue, so the lesson is not left to a
weight of 1.4. The hint says nothing again for the rest of the run: it is the lesson, not a running commentary
on the mechanic, so every later pursuit — a second dog the same day, `alley_robbery` from day 8 — telegraphs in
silence.

**Day 1 teaches the same way, at its own scale.** The day is named by its spec
(`DaySpec::walks_the_tutorial()`), its lessons are placed at dawn outside the bags on the way to the tutorial
park (`game/crates/dawn-phases/src/tutorial.rs`), the director's handouts are held on that route on her way to
the park and on her walk home as far as the third lesson's street, but for day one's two dog walkers, which that
street sends her, and a retried day 1 replays them. **Day 2 walks its route with nothing rigged by the
director** (its lessons stand at dawn, `docs/EVENTS.md`): the director hands out nothing while she is on the
route before the park and runs its bag from the park on, and the way-to-park bubble waits for the second park to
come into view (`TutorialRoute::is_walked_again()`). `docs/EVENTS.md`, "The lessons on the tutorial route", has
the lessons and their rows.

**On day 1 her thought to turn comes on her way over the crossing street**, once, where the route leaves her street and
both of its sidewalks are blocked ahead: from the moment she steps off the near curb and still heads straight on, once half
of what blocks her own sidewalk is in the picture and any of what blocks the other, the barriers of a shut street
included. So she can turn before she has walked up to it (inbox #3062 in amber-hedgehog). It is silent for one who
already turns and on her walk home (`game/crates/hints/src/watchers/turn_here.rs`).

## Tearing a poster down

**She tears a poster down by pushing against its wall**, and there is no button for it. Her heading has to point
into the postered wall — at least thirty degrees off its line (`PRESS_INTO`,
`game/crates/the-event-manager/src/manager/posters.rs`), so a diagonal counts — while her feet are at its face
(`PRESS_REACH`, a few pixels past where the pram stops her), for 0.4 seconds (`PRESS_TO_TEAR`). Walking past,
even drifting into the wall, tears nothing; a push can still happen by accident, which is how it is found, and
nothing teaches it: tearing is an easter egg, taught by no hint, tutorial or prompt anywhere. What is read is
her steering rather than her velocity, since the wall stops the one and not the other. A diagonal slides her
along the wall, and **once a push has torn its first sheet, every intact sheet she slides in front of tears at
once** while it is held: a push held along a papered wall strips it, a door, portico or fire escape in the wall
included (she is still on the building's front, and the push goes on across the gap). Letting go, turning out of
the wall or stepping back from its face, or walking off the building's front, ends the push, and the next one
takes the 0.4 seconds again.

The sheet shows one of the three tears and stays torn until a crew, or a dawn, pastes that wall
again. **A tear costs nothing on the meter and counts for nothing**: it is a gimmick, judged by
feel.

**What it can do is bring a pursuer on foot, and whether it does is drawn from a marble bag** rather than rolled
(`MarbleBag`, PLAYTEST-125): each tear draws one marble at random and removes it, and an empty bag is filled
again with the same set, so over every bag the share is exact where a roll at the same odds runs streaks. The
run's first bag is a pre-bag of one "no pursuit" marble, so the first tear is always safe; every bag after it
holds one "pursuit" and nine "no pursuit" (`TEAR_PRE_BAG`, `TEAR_BAG`). The bag draws from a stream of its own
off the run's seed, and its whole state is how many tears the run has made (`PosterState::tears_made()`), so a
save, a lost day and a retry all draw the same marbles. **A pursuit marble sends a pursuer on foot at once**, a
policeman through day 8 and a guardsman from day 9 (`send_a_pursuer()`; inbox #591: "the pursuer is not a
scheduled event. it is instant! policemen get switched to guardman on day 9"): the screen-edge badge goes up the
moment the marble is drawn, for half a second with nothing in the world, and then he is created just off screen
already chasing, as a task's robber is and under the robber's rules (`SpawnSiting`) — never anywhere on the
camera's view, and never with a run at her through the region's wall or a district door, so where no start
passes those nobody comes — with no wait for her to turn from the wall or for a street. Walking does not end his
chase within `tuning::PURSUIT_TIME`'s 30s; running shakes him off; **his catch ends the day**
([merry-stork](playtests/2026-10-10-merry-stork.md): "Ends the day (Recommended)"). The tears' bag and the day's
event bags never cross: a tear draws no event marble and moves no event's turn, and nothing an event does draws
a tear's marble ("nothing influences across them"). A pursuit marble drawn while he is on his way or after her
sends nobody more. The same type is the bag her route's events are drawn from (`docs/EVENTS.md`, "What she
meets on her route is drawn from a marble bag").

## Telegraphing

Every event has a `telegraphs_for()` (default `2.5 s`, longer for big events) during which:

- The event is **visible** (sprite, audio cue).
- It emits at most `TELEGRAPH_INTENSITY_FRACTION` (default `0.15`) of its full intensity.

A telegraph the player cannot perceive is not a telegraph. **Every cue must be legible with the sound off** —
audio reinforces the warning, it never carries it (see docs/EVENTS.md, "Audio is never the only channel"), and
the wider rule it is one case of: everything the game tells the player reaches them through at least two
channels that work with the sound off (that sound is never one of the two is the orchestrator's reading, open to
the player's overturn). `EventDef::validate()` checks the geometry and cannot tell whether the player was
actually warned, so that part is on the author.

The design contract: *from the moment an event becomes visible, the player must have enough
time to walk out of its outer radius at normal walking speed.* Event authoring must satisfy

```
telegraphs_for() × walk_speed >= escape_distance × margin
```

where `margin` is 2 for lethal events, and

```
escape_distance = outer − inner     for anything at or below walking pace
                = outer                    for anything FASTER than walking
```

The split matters for a row that is in the world while it telegraphs. A row warned of before it exists is not
one: it is created with its telegraph spent and held to the floor below, the escape's `military_convoy` trucks
among them, which are sent ahead of her as a day's convoy is. A stationary event, or one slower than the player
(a dog walker at 32 px/s), only has to be walked away from, so clearing the falloff band is enough. Something
faster than the player cannot be outwalked at all; it sweeps its entire outer radius along the street, and the
only escape is getting off its line, so it must give enough warning to clear the *full* radius. A row warned of
before it exists is held to a different floor instead: the flat `tuning::OFFSCREEN_WARNING_MIN` (a second) from
its screen-edge badge to the earliest it can reach her, since its place follows her and there is no field to
walk out of during the badge, and its badge alone is at most `tuning::WARNING_ALONE_MAX` (a second; as long once
more where there is no place for it when that is up, which only lengthens the warning). The fire engine, warned
first this way, is created just out of sight with its field already on her when she is on its street, so its
one-second badge is the whole of its warning.

The tests of `game/crates/rows` ask `EventDef::validate()` of every row on every day at every heat, so an unfair event
fails `tools/game.sh check` and never reaches a run; the game itself does not ask it as it starts.

**Coming warnings and in-world telegraphs have distinct contracts.** A thing telegraphs its coming only if it goes
fast, comes toward her, and carries a heavy penalty — it can end the day or hit her hard
(PLAYTEST-145, statements 18-23; inbox #598: "the telegraphing rule was about heavy penalty not
*only* lethal"). One that does not — the loose dog and the cat, the alley mouse, the pigeons, the
patrol, the dog walker the director sends ahead of her — is outside the screen-edge badge and
warning-first placement, and is met as it comes. Its in-world telegraph still satisfies the fairness
contract: the cat's crouch, the mouse's and flock's wait, and the patrol's approach. The two sent down
her line at once, the loose dog and the dog walker the director sends ahead of her, are met with
their telegraph already spent, so neither has one to validate (`docs/EVENTS.md`, "What
telegraphs").

## Calm zones, and what every other ground does

Parks, quiet squares, forests and courtyards are `CALM` tiles. Inside them:

- Sleepiness gain ×`15` in a four-block zone, more in a smaller one — a second in a park is worth
  fifteen on the street. Only calm ground fills the sleepiness bar at all, which is why that half
  stays a threshold rather than a rate.
- Excitement decay ×`2.0`, so the park reads on **both** bars — a full meter clears in eight and a
  third seconds of walking under the trees, which is fast enough to be worth the walk and slow
  enough that a park is a place rather than a switch.

**And the excitement half is a rate everywhere**, not calm-or-not: the ground under her answers with what it
does, and the order is

    calm 2.0  >  precinct 1.5  >  ordinary street 1.0  >  alley 0.58  >  main road 0.02

so a route is a **recovery rate** and not only a set of things to walk past. Three consequences worth holding on
to. A precinct is worth walking to although it is loud — a retail street is busy, and it is still the best
ground outside a park to bring a meter down on. An alley is the shortcut that is not recovery, which is what
keeps the fast route a real choice rather than a free one. And the main road is the calm zone's sentence
inverted: it is the one ground in the city that is actively bad at letting her recover, which is what *"a main
road is crossed, not walked"* means arithmetically. Walking its length loses a day in about seventeen seconds at
act I density; that is the intent, measured over three seeds.

But calm zones are contested — see `docs/CITY.md` (spoiling) and `docs/EVENTS.md`. The spoiling remembers a
whole **act** rather than a night, and the city has one calm area per day of the longest act plus one in reserve
(`tuning::calm_areas_needed()`, which only tests ask; the city is made with at least `MIN_CALM_BLOCKS`,
`game/crates/city-making/src/purposes.rs`), so finding a new one is the work of an act and the parks go quiet again
when it turns.

## Alleys

Alley tiles apply a constant `+3.0/s` excitement trickle. They are shortcuts, and they are
where the resistance meets. Both facts are the point: the fastest route and the story route
are the ones that cost you the baby's calm.

A resistance pickup's chalk mark follows her rather than sitting still: it counts as noticed only once she has
been within `SEEN_WITHIN` (150px, kept under the visible world's own 180px vertical half-extent so a mark
ahead of her or beside her is well inside the camera's view, never right at the screen's own edge) of it, and in
sight — what she can see, `SeenGround`: behind her as she walks up the screen the view reaches less far than
that, and in the joystick scheme a mark down and to one side can be under a corner its controls cover, and where
it is not in sight its dwell does not run — continuously, for `SEEN_AFTER` (1.0s) — near enough, for
long enough, that walking past it rather than to it is a choice, not the instant its tile merely swept across
the camera on the way to somewhere else. Until then, walking more than `MOVES_WITHIN` (400px) away from it
moves it to the nearest reachable alley mouth within that radius of her instead, once none of its picture is in
her view, which reaches further than that ahead of her — a mark is only ever chosen at an alley's mouth, at dawn
as on every move (*"Mouth only"*, 2026-10-03, inbox #486 in [quiet-yak](playtests/2026-10-03-quiet-yak.md)), and
stands one tile in from it (a courtyard's one-tile passage puts it on the courtyard tile just past), 48px in
from the street's edge, so that touching it, within the 36px touch reach of its centre, takes her at least 12px
inside the alley, never from the pavement at the mouth (*"let's move the chalk mark one tile into the alley so I
actually have to enter the alley to activate it"*, 2026-10-10, azure-puffin, inbox #664), on the path rather
than off it, and never where any part of the mark's picture, or of the guard standing on in that
alley (or in the courtyard, past a courtyard's passage), would be on her screen — the camera's whole
view, a corner the joystick's controls cover included, since what stands under the controls is still drawn there
— so neither is ever planted in front of her — skipping an alley a completed step's mark already stood at as
long as some other one is still in reach. Its guard moves with it, to where the same rule as at dawn puts him:
on in that alley, or in the courtyard, no further than 155px from the mark and never within 62px of it, so that
whoever reads the mark wakes him (`docs/NARRATIVE.md`, "Every mark is guarded"), and never within his own
`EventDef::notice_within()` (225px as shipped) of her or in view when he is placed. A move never lands where
that spot would be within his notice of her, as it never lands where he would be in view, so a moved mark has
its guard unless the ground refuses him everywhere. The mark does not move while its guard is awake or any part of him is on her screen, since the
move retires him and he would vanish in front of her or out of a chase; once read, the mark never moves and its
guard stays until the day ends. The guard a task stands at its own contact, placed the instant she reads its
mark, is never placed in view of her either.

Neither the mark nor its guard is ever offered ground she cannot reach that day: a held
segment, a sealed alley, or the ground behind a region wall's band — including a crossing
alley the wall seals at both mouths, which is unreachable in its own right even though it is
never on the closed-street list and never on a `StreetNetwork` segment.

## Day timer

Each day runs for `tuning::day_length()`'s length of in-game dusk — `DAY_LENGTH_SECONDS` (210 s) on an ordinary
day, `CURFEW_DAY_LENGTH_SECONDS` (180 s) once curfew starts (day 6 on) — and is aimed at being won in about a
third of that. Running out is a day loss. The timer is shown as a light-level shift rather than a number, with
an explicit clock in the HUD corner, `m:ss` through `RunState::format_clock_seconds()`. The street lamps come on
as the clock passes its middle (`LAMPS_LIT_BELOW`, `game/crates/paint/src/now.rs`; docs/CITY.md, "A street lamp
stands at one corner"), and nothing she does or feels depends on them.

**The day's clock is frame locked** (inbox #866 in minty-dolphin): it counts down one 30 Hz tick at a time, on
the same ticks the run clock below counts — a tick on which she walked the day, with the day not paused and no
screen in front of the walk (`Clock::run()`, `game/crates/day-flow/src/clock.rs`). A frame drawn late adds only
the ticks the game stepped in it, a lag spike past the game's steps per frame slows the clock with the game, and
a faster machine reads no lower time. The resistance's clocks — a task's deadline, the note's lingering rider,
the mark's sight dwell, the red arrow's choice and its sweep, the day's happenings and the park cordon — run on
the same tick (`StepPart::Resistance`), before the day's (`StepPart::Day`). The events step on every tick the
city runs, which on a day includes the ticks behind the title screen, where the street plays on, and so does the
crowd: every walker and car moves, gives way, sounds its horn and is bumped once a tick, on every machine, and
is drawn interpolated between two ticks, as she is. Inside the tick the traffic is spaced out, the doors held
and she is met first, and then every walker and car steps, so a strike, a horn or a bump reads where the last
tick left the cars. What a walker's or a car's picture does besides move is redrawn on the tick, thirty times a
second: a car's rolling wheels, the bob over them and a walker's gait step at that rate even on a faster screen,
while a marked car's caret, a danger cue, breathes with its horn on every drawn frame. The escape's clock, which
reads to the hundredth, is drawn between two ticks as the tick's countdown advanced by how far the frame is into
the next one (`Clock::seconds_shown()`), so its label moves on every drawn frame without the countdown itself
moving off the tick.

The summary between days (`day_over()`, `game/crates/the-game/src/evening.rs`) names the same clock at the
instant the day ended, as its own title: a won day reads *"She fell asleep after 1:24."*, a lost day reads its
own reason with the clock worked into it — *"She started crying after 1:24. There is no settling her now."* for
a crying loss, the reason then the clock as its own sentence for a hard fail — and a day lost to running out of
daylight shows only its reason, since dusk already is the whole day and printing the day's own length back would
only repeat it. `RunState::format_clock_seconds()` is the shared `m:ss` formatter the HUD clock and this line
both read through, so the two can never disagree; the ending screen's *"Time played"* line stays on
`RunState::format_clock()`'s millisecond form, over the whole run rather than one day — see "The run clock"
below.

**A title, brief or body of more than one sentence breaks onto more than one line only where its own width needs
it to**, at whichever sentence end splits the text most evenly and never inside a sentence — a short one stays
on one line, and a single sentence too long for the width still wraps inside itself word by word.
`break_at_sentences()` (`game/crates/screens/src/text.rs`) is the one function this title, the day briefs, the
finale's own body, the endings, the pause screen's walking instructions and the big message shown when a chalk
mark is touched are all broken through, rather than a line break typed into each string. The small HUD task line
is never broken: it is the short version (`out there:` and the step's header) and stays on one line.

**The label is wide enough for each sentence on its own line.** A sentence the label's width cannot hold wraps
word by word, and the last word of an otherwise full line (`her.`) drops onto a line of its own although the
screen has room. The day summary's labels are 900 px wide (the longest sentence in them measures about 830 px at
the title's size) and the pause screen's body is 1120 px wide (its longest sentence, 1042 px at the body's
size); `game/crates/the-game/tests/every_text_fits.rs` lays every text of the game on its screen and asserts
that no line runs out of its box or off the screen.

**Everything below that one line is the coming day's, not the day that just ended.** The day number, the nerves
carried into it and the morning's own line (`texts::DAY_BRIEF`, below) all read off `run.header().day()` — the
day about to start, whether that is tomorrow (a win moves the calendar) or today again (a loss with nerves left
retries the same day) — never off the day that just ended. The day brief a resumed run opens on
(`game/crates/the-game/src/evening.rs`) is built the same way, since it is the same screen showing what a load
already charged rather than what a day just did.

## A lost day shows what caused it

A lost day (the baby crying, a hard fail or the clock running out) is not followed at once by its summary: the
world stops on the frame of the loss, and for about two and a half seconds the game shows the cause, with the
loss's sentence over it (`LossHold`, `game/crates/day-flow/src/loss.rs`), in three beats:

1. **The flash.** The frame freezes and one white flash goes up over the whole screen, the HUD included (0.6
   opacity, fading out over 0.15 s: `LossHold::flash()`). Under it the world cuts to grey, with no fade
   (`LossHold::draw()`), and every halo, caret, her exclamation mark and the screen-edge badge comes down
   (`LossMarks`). The one thing that caused the loss, when one thing did, stays: its own picture is drawn over
   the grey in colour (`lay_over_the_grey()`, `game/crates/paint/src/looks.rs`) and its halo is a neutral white
   rim at full strength, even if it was faint. The HUD and the summary keep their colour (the meters are the
   screen's, not the world's: the orchestrator's pick, open to the player's overturn); the thought bubble over
   her and the baby's sign over the pram stay up, in grey. One flash, never repeated, white and not red, since
   red already means danger in the cue vocabulary.
2. **The still beat**, 0.35 s on that frame, which the flash fades out inside.
3. **The framing**: the camera eases (0.7 s) from her view to a framing of her and the cause
   together, closing in to at most 1.25 times her own zoom, and holds (1.5 s) before the summary
   comes up. The corners of the screen darken in with the zoom (a vignette, 0.85 black at the
   corners, clear in the middle third). The framing closes in as far as both stand inside the clear
   middle, and **never zooms out**: the view is never wider than her own. A cause on her own
   screen that does not fit the clear middle stands in the vignette's shade; one she could not see
   (a crying day's, whose field reaches 340 to 520 px against the 180 px half-height of her
   screen) is framed at her own zoom, the picture leaning toward it as far as she stays inside the
   screen's margin, so a cause farther than that is not in the picture (the orchestrator's pick,
   open to the player's overturn: keep a zoom-out for an off-screen cause, or zoom in on her as if
   no single cause). When no one thing caused the loss,
   the same beats run on her: grey, every cue down, nothing marked, and the same zoom in on her.

**Nothing skips the beat**: a tap, a key, Esc and the window losing focus leave it running to its end, since she
is walked by taps and keys and one in flight when the day ends would skip it on its first frame, and the player
does not want a skip. **The loss's reason is on screen through it** (a crying day no one thing caused says what
wore her down: the crowd, the traffic or her own running, one sentence each from `texts::CRYING_BY_GROUP`, the
builder's wording, open to the player's overturn), in the day-over screen's own title (`day_over()`'s, laid out
as the screen lays it out: `draw_the_reason()`, `game/crates/screens/src/summary.rs`), where the screen puts it,
in the title's cream colour with a dark outline the screen does not need, up once the flash has faded and kept
through the hold, so a scene the picture does not explain still is, and the words do not move when the screen
comes up. It stands in the 1280x720 box the screens are laid out in and is turned with them in a portrait phone
window, and again if the phone is turned during the beat, when the beat's camera turns with it and the framing
is worked out again for the new screen shape, carrying on from where the zoom had got to (`LossHold::turn()`).
For a loss no one thing caused, her thought bubble (the second channel for that cause) stays visible: the beat
frames her below the sentence's band rather than at the middle (`LossFraming::words_end`; the orchestrator's
pick, open to the player's overturn), so the sentence covers nothing of her. When it ends, under the summary,
the vignette, the cause's picture and every cue go back as they were, while **the framing stays behind the
screen** (the beat's camera keeps the view) until the next day or the retried section starts, when her own
camera takes the view back and follows her (`Moment::LossShown` holds the beat until then); **the world stays
grey behind the loss's screen until it is dismissed** (a lost day's, a lost section's and `GAME OVER`), the
screen-edge badge staying down with it, while the screen's own words and buttons and the HUD keep their colour.
A loss's screen darkens the world behind it less than a won day's does (`LOSS_DIM`), so that the grey is seen,
and `GAME OVER`'s red heading is a step lighter inside a black outline there. Every constant of the beat is in
`game/crates/day-flow/src/loss.rs`.

What the cause is, one thing or none, is read in the step the day ends (`finish_day()`,
`game/crates/day-flow/src/end.rs`, handed on in `DayEnd`), from the name the loss already carries (`LossCause`):

- **A car strike**: the car that struck her (`car_that_struck_her()`).
- **A hard fail by an event**: the instance whose reach struck her, remembered when it struck (`struck_by()`,
  `game/crates/the-event-manager/src/manager.rs`), and nothing once it is gone.
- **A crying day lost to a catalogue row**: the live instance of that row with the largest landed share of its
  own, the share the cause's group is summed from, so the camera goes to the one that did the most and never to
  the nearest, which may have done little (`thing_behind()`, `game/crates/day-flow/src/end.rs`).
- **A crying day lost to the crowd, the traffic as a whole, or herself**, a cause that no longer
  stands in the world, and **a day lost to the clock**: no one thing, so the beat zooms in on her
  where she is.

A won day has no beat. The escape's sections lose the same way. The window losing focus inside the beat opens no
pause over it, as it opens none over the summary the beat leads to (`LossHold::is_running()`); Esc in the beat
does nothing, as no key skips it.

## The run clock

`run.header().play_ticks()` is a second clock, over the whole run rather than one day: the ticks on which she
walked a day — a section of the escape included — out or on the way home (`Leg::Out`, `Leg::Home`), with the day
not paused and no screen in front of the walk, read in seconds at the 30 Hz tick (`play_seconds()`). **Frame
locked** (inbox #866 in minty-dolphin): it counts the ticks the game stepped, never a drawn frame's length, so a
machine that draws a frame late spends no extra time on the clock — a lag spike past the game's steps per frame
slows the game instead — and a faster machine reads no lower time. The save holds it in seconds and loads it to
the nearest tick, whatever seconds an older save holds. Not wall time, and not the day timer above, which resets
every day — a retried day's first attempt counts toward it, and neither the pause screen, the day summary nor
the title screen do. It only ever grows during a run (inbox #920 in plaid-penguin): going back to a checkpoint,
day 1's included, keeps it and does not put it back to that dawn's reading (see "Two modes"); only a new game
from the title starts it at zero.

It is hidden throughout play — no HUD, no pause screen, no day summary — and two screens show it, once each:
every ending alike (bad, neutral and good) carries a line under its body text reading the run's length as
`%d:%02d.%03d`, to the millisecond, and the escape's last screen carries the same total beside its own section's
time. `RunState::format_clock()` is the one place that format is written, so a second clock reading to the
millisecond calls it rather than carrying a second copy of the string.

**A reload in the middle of a walk makes that total short, and the screens that show it say so.** A run resumed
from a save written while a walk was under way (`day_under_way: true` for a day, `section_under_way: true` for a
section of the escape; see "Saving and resuming") lost the stretch walked since that write, so
`total_time_is_short()` is set for the rest of the run: it is saved with the run, kept by a lost day and by a
return to a checkpoint, and cleared only by a new game. Under the total on the ending and on the escape's last
screen a line reads *"Inaccurate: the game was reloaded mid-day"*. A save written at a day brief, a day's
summary or a section's brief resumes with no flag, since nothing was walked, and an older save follows the same
rule: flagged where it was written mid-walk, unflagged where it was written between walks. A day's own clock
(the HUD's countdown, the day summary's *"She fell asleep after 1:24."*, the last day's time beside the total,
the escape's own time) restarts whole with its day and is never marked. The player's note asks for exactly this:
displayed times marked inaccurate after a reload that interrupted a running game, none for a reload from a day
brief (inbox #965 in brisk-pelican).

**The `BAD` ending's own line names the day the run reached** — *"You made it to day %d."*, beside "Time played"
— the last day played rather than the last day completed, so a hard run that loses its last nerve on day 1 reads
day 1, not 0, and one that loses it in the escape reads day 14. `run.header().day()` already holds it: the
calendar is never advanced past the day nerves ran out on, or past the day a load spent the last one on
(`RunCalendar::finish_day()` ends the run before it would move the calendar). The neutral and good endings say
nothing about the day, since both are reached by finishing day 14.

## The escape, which is the run's ending

The walk out of the building and out of the city is the fifteenth and sixteenth walks of a run: no route to a
calm area and home, but one way out, played in two sections — the building and the city — that are **each a day
of their own**, with a day's brief, a day's clock, a day's outcome screen and a checkpoint at the brief.
*(minty-lemur #785: "the escape is just like a normal day with some special settings".)* Each is run by the
day's own code: a `DaySpec` (`game/crates/rows/src/day_spec.rs`, `DaySpec::for_section()`) says what is special
about it — its goal, its clock's precision, the night it is walked in, what losing or winning it costs — and is
handed to the day's own flow (`game/crates/day-flow`), so the clock, the three ways to lose, the loss and its
cause, the outcome screen, the counters and the run log are a day's. Each is counted as a day of its own, **day
15** the building and **day 16** the city (`BUILDING_DAY`, `CITY_DAY`), while the calendar
(`run.header().day()`) stays on day 14, since the run has not moved past it.

**It is where a won run ends.** A day 14 that is won with every task complete —
`run.calendar() .earned_good_ending()`, `tuning::RESISTANCE_GOAL` errands run *and* the last night's sabotage
performed, the same pair that has always decided the good ending — goes on from its own summary to the building
instead of to the ending screen. A won day 14 without them keeps the neutral ending it has. Nothing about the
run is recorded as finished on the way in: `RunCalendar::finish_day()` is not called until she is out of the
city, so the run has no `ending` and its save stays on disk for the whole escape, which is what the checkpoints
come back to. `--start-escape` reaches the same sequence directly, with a fresh run behind it, so it can be
walked without playing fourteen days first.

**Nothing about the last night is the easy half.** *([PLAYTEST-121](playtests/PLAYTEST-121.md): "the escape
shouldn't be easy!")* The sabotage is a hand-over at the power station's door and changes nothing there; once
she is `BLACKOUT_DISTANCE` from the station the city's power goes (docs/CITY.md, "The power station"). Every
mast stops with it, so the rest of the walk home has no loudspeaker anywhere — but it is walked under dead
traffic lights, across a spine that no longer stops for anybody, with everything else the last day carries still
out. The escape after it is in the dark as well.

**A full clock per section, `FINALE_LENGTH_SECONDS` (180s), stated on its own rather than reused from the
ordinary day's length** — the player asked that the escape not be easy, so it does not grow when the ordinary
day does. Each section starts one as it begins, standing still behind its brief the way a day's stands still
behind the title, so the time spent walking down the building is not time the city has lost: the service door is
the building's goal, which ends its day, and the city's begins with a whole clock. The countdown, the three
losing paths, the time the HUD draws, and `--invincible` standing the clock still are all a day's and none of
them change; **the goal is the section's own**: the building's service exit, reached once its fade has covered
the screen, and the city's tunnel or bridge, won when her centre is on the spine's last row at either end,
across the carriageway (`DaySpec::exit_row_px()`), reached however the baby is. The border junction's crossing
before that row is still the city. The last row is the threshold: her own control ends there, and the game walks
her on by herself into the tunnel or across the bridge (`EscapeWalkIn`).

**The clock reads to the hundredth** — `%d:%02d.%02d` through `RunState::format_clock_hundredths()`, in place of
a day's `%d:%02d` — and the HUD is told the clock on every picture while a section's spec says so
(`DaySpec::counts_in_hundredths()`), so the digits move as often as the screen draws; a day's clock still
changes once a second. Digits ticking make the same countdown read as faster, which is the whole of the reason.
*(The player: "escape clocke we can try 100s but it's not going to be much better? framerate is too low? all of
this was on phone.")* The ending screens' run length stays at milliseconds, a still number.

**A lost section states its reason and starts again where it began, and in a normal run costs no
Nerve.** Being taken, the meter reaching 100 and the clock running out are the same three losses a
day has, and each ends the section through the day's own finish path: what ended it is named, the
charges still running are closed, and the day's outcome screen comes up with the reason and the
clock it was lost at, the section's own words standing where "Day N of 14" stands *(minty-lemur
#785: "losing an escape should still state the reason like the rest of the game. nothing should be
different")*. Its continue puts her back at the start of the section she was in — the hallway
outside her own door, or the service exit — with a fresh clock, the baby asleep with sleepiness
full again, and, in a normal run, the run untouched. A fourteen-day run is never thrown by one
wrong turn in the last minutes; at zero the way out is gone, and what she does about it is walk it
again.

**A hard run's escape has nerves.** *(gentle-osprey, the player: "with hard mode the escape also has normal
nerve counts and ends if nerves go to zero (instead of restarting indefinitely; this is only for normal
mode)".)* She enters it with the nerves day 14 left her. A lost section costs one (`RunCalendar::finish_day()`,
with the section's `DaySpec`), and the last one is the bad ending, on the `GAME OVER` screen after the section's
outcome screen, rather than the section again. No section gives one back, so a hard run can be lost in the
escape *([mossy-kestrel](playtests/2026-10-11-mossy-kestrel.md), #718, the player: "No regain in escape either.
Also, nerves behave the same in escape for hard mode so the game can actually be lost")*. Walking out of the
city ends the run. Hard mode is the player choosing to have the wrong turn in the last minutes count.

**Every section opens on its brief** — the same day brief a resumed run opens on
(`game/crates/the-game/src/evening.rs`), titled *"Escape the building"* or *"Escape the city"* where a day's
number stands (`DaySpec::title()`), and carrying the Nerve count as the run holds it — unchanged in a normal
run, whose escape spends none, and in a hard run whatever its lost sections spent. A retry opens on it too,
after the lost section's outcome screen: the outcome screen says why the section was lost (minty-lemur #785),
and its continue brings up the section's brief before she walks it again, for the building and the city alike
and whether or not a nerve went (PLAYTEST-94 10). Continuing from the brief is the moment she starts walking,
and the section's own words are said by the HUD every time she does — a first walk, a retry and a resumed one
alike.

**And the brief is the checkpoint a closed game comes back to.** A save is written as each brief
comes up, carrying which section it is (`run.facts().escape_section()`, written beside the day-under-
way flag rather than inside the run snapshot, so a save from before the escape existed still
loads), and opening the game again puts that section's brief back up with a whole clock behind it
— the same way closing a game mid-day comes back to that day's brief. Nothing about the escape is
ever a day under way, so no nerve is charged for leaving one, in either mode; the save written as a
section's walk starts says `section_under_way` instead, which only flags the run's total time as short
for the stretch walked (see "The run clock"); a hard run's spent
nerve is already on disk, written as its lost section's outcome screen comes up.

**Everything around a day exists around a section too, built the same way.** `Esc`, the pause
button and losing the window's focus open the same pause screen a day opens, with the same continue,
the same held restart and the same quit; the held restart ends the escape in a fresh run,
`run.facts().escape_section()` cleared, the same way it ends any other run. There is one boot: the
HUD, the touch controls, the summary, the pause and the title screens, the orientation handling,
the developer readout and the debug-mode note are built the same way for whichever day it opens on,
and only the world the first day is walked in differs.

**The building shows what the city shows.** *(PLAYTEST-115: "The escape shouldn't behave any
different than the rest of the game.")* The screen-edge badge, the excitement halo and the debug
view's layers are built with whichever world a boot builds first and pointed at the next one when
she walks out of the service door. What they read is the world's **events** — the day's own
`EventManager` in both, the building's handed the building's map and its own placements
(`game/crates/escape-building/src/inside.rs`) — and a crowd only where there is one, so indoors the masked man coming down a stairwell raises the same badge a
fire engine coming down a street does, and the fire she is standing beside wears the same rim a
dog on a sidewalk does. The debug view's fields, shadows and bounding boxes (`1`–`3`) trace the
building's events, walls and her; the readout (`4`) names the section's day and its words beside
the seed, and its ground and events where a day names its tile, calm and crowd; and the frame graph
(`6`) is fed the same way. The route lines (`5`) have nothing
to draw in either section, since neither has a day's route tree. **The run log watches a section as
it watches a day** — see `docs/TELEMETRY.md`, "The escape's log".

What a day has that a section does not is the home-guidance arrow, since escaping owes no return
leg to point one at; what guides her in the city is the route's yellow kerb tint, on the escape's
streets as on a day's (below). The save indicator is built only for a run's own escape, never the flag's,
since a dev-flagged boot writes nothing a symbol could ever announce.

**Section one is a route with the first turn already taken.** A fallen ceiling fills the top floor's hallway
between her own door and the right stair door, both rows of it (`TOP_FLOOR_RUBBLE`,
`game/crates/escape-building/src/layout.rs`), so the right stairwell cannot be entered on that floor at all and
the only flight down is the left one — which is the shaft the fire is in (fixed rather than rolled, since a fire
on the shut side would leave her nothing). **The building is the lobby and two hallways above it, hers the top
one** *(inbox #2568 in frosty-elk, the player: "two hallways forced left side first which has a fire. second you
enter in the middle and the man chases from the top floor")*, as many floors as the front of her home shows
(docs/CITY.md, "The home"). **The fire always stands on the first floor's level approach, never rolled**
(`fire_tile()`, `game/crates/escape-building/src/inside.rs`: the left shaft's first-floor landing, one cell in),
so it closes the flight from there down to the lobby and the walk is the same every attempt: left from her floor
to the one below, then across that hallway to the other stairwell and down it to the lobby. Getting past the
fire means stepping through the nearest corridor door and walking to the other end of that hallway, which is why
the two stair doors are at opposite ends; the right shaft it leads to is where the masked man is.

**Every line on those stairs leads past the fire** *(inbox #3142, the player: "All parts of the stairs should go
past the fire since you can't change the position on the stairs once you're on them")*. The flight from above comes
down onto the fire's tile as well as onto the landing beside it, and on a flight she keeps the line she came onto it
by, so the ground before the fire has a level upper edge (`before_the_fire()`,
`game/crates/escape-building/src/inside.rs`), one pixel above the fire's own body (31px over its middle) and
carried into the side of the flight. Whoever comes down on a low line meets that edge on the last steps, goes on
along it to the landing with the same key held, and stands below the door, 45px from the fire's middle: as near as
the fire lets anybody come there, and at the fire's ordinary cost. It stops her alone, as the burning steps do.

**She has to run to the door** *(inbox #764 in minty-lemur, the player: "player should have to run to the
door")*. She comes out on the landing in the middle of the right stairs and a masked man runs down them from the
top floor after her, past her door and on to the lobby's landing. **That door puts her down on the landing, 58px
below the doorway's middle** (`comes_out_at()`; every other door puts her down in its doorway), since the
doorway is beside the foot of the flight he comes down and the lobby's door lies down and to the left: from
there a stick pointed at that door takes her to the flight down. **Her step onto the hallway's door sends him**
(`EventPlan::come_whenever_she_steps_on()`, `game/crates/the-event-manager/src/sent_to_her/set_off.rs`): his
badge goes up on the door's side of the screen as the door closes behind her, and he sets off 0.22s later, while
it is dark, from the first steps of the top flight (`PURSUER_STARTS_DOWN`, 50px down his line). **She cannot set
off before the picture of his stairs is there**, which is the rule at every door of the building (`FADE`,
`game/crates/escape-building/src/doors.rs`): what she has held since before the door takes her on from that
moment, so nothing on the way is won or lost in the dark. As the picture stands he is on the flight above her,
in her view, about 165px away. He runs at the pace of everybody who chases her on foot (`tuning::PURSUER_SPEED`,
175.5px/s) against her walk of 124 and her run of 227.

**A runner gets through on every stick from straight left to 80 degrees below it** if she stands no longer than
0.6s once the picture is there, whether the stick was held through the dark or pushed then. Until the lobby's
door takes her he comes no nearer than 39px, 15.5 past his catch (`MASKED_PURSUER_CATCH`, 23.5px); in that
door's fade no nearer than 37px. Held all but straight down the stick runs her into the landing's floor, where
she stands and is caught. Going down the landing first and then turning, she has the same 0.6s, with 12.5px to
spare on the slowest such line until the door takes her; 0.7s is in time on all of them, the slowest by a hair,
and 0.8s on one. **A walker gets away only if she already holds her way as the picture appears, and then by a
few pixels**: with a stick from straight left to 60 degrees below it, by 2.0 to 6.1px, as the door is taking
her; steeper she is caught. Setting off 0.1s later she is caught but at 45 and 50 degrees (by half a pixel), and
0.2s later on every stick. Walking down for a second and a half before she runs is in time on every line down
the landing. A fifth of a second up the wrong flight, up and toward him, is in time if she stood no longer than
0.3s first, a third of a second if she stood no longer than 0.1s, and half a second is not.

**There is no waiting him out.** Standing where she is put down is caught 0.9s after the picture is there: his
line passes within his catch of the doorway and of every corner of the landing below it
(`run_down_the_right_stairs()`). **The door lets her back in at once while he is after her**, as soon as she
presses into its opening or steps up onto its tile (`turns_back_in()`). She is put down below it, so she is back
in the hallway only if she turns as the picture stands, or about 0.1s after at a run; later he has her first.
Back in the hallway she is safe, and the next step onto the door sends a fresh one from the top. **With nobody
after her the door takes her again only once she has left its area**, as every door does, and here that area
reaches as much further as she is put down below the tile. On the lobby's threshold a runner is out of his
reach, and the chase ends there; a walker he may still catch on it, while its fade begins.

**On a stair she walks the stair's own 45 degrees** *(inbox #783 in minty-lemur)*, **and off a stair the way she
presses** *(inbox #782 in minty-lemur)*. On a flight tile any press with a leftward part walks 45 degrees to the
left, down if the flight descends to the left and up if it climbs, and a rightward one likewise; a pure up or
down press on a flight moves nowhere, as there is no floor beside the tread to step onto. On a landing, as in a
hallway, a press is not turned, so stepping off a landing onto a flight is a level step until she is on its
first tread (`WorldMap::slope_dir_at()`, the building's map answering it, read by `along_a_flight()`).

**And her body goes where she is steered, because a flight's edges are straight.** The solid cells either side
of a flight meet it at square corners only 22.6px apart across the slope, against her 28px body, so with
whole-cell walls she could pass each pair of corners only nearly flat or nearly straight down, and a held press
would walk a zigzag. Each of those cells has the part inside the flight's band cut off along the slope
(`cut_outline()`, `game/crates/escape-building/src/flights.rs`), leaving straight edges 51px apart across it
(`HALF_WIDTH`). From the landing tile level with a flight's first or last tread she walks the whole flight
within two degrees of 45 and touches neither edge; from the landing tile one row below that, she slides along
the stair side for about a tile before she is on the line.
`game/crates/the-game/tests/walks_the_escape_building.rs` walks every flight at its slope. **The wedge between
two flights that meet at a landing has no point**: it is cut off upright a little short of the landing, and past
the landing's edge there she is on the flight down, so a press down and to its side never holds her against it.
In the building only a press within 5 degrees of straight into a wall stops her, in place of the street's 15
(`WorldMap::goes_along_a_wall_from()`).

**The building is dark, because it is the night of the blackout.** *(The player, 2026-09-20: "it can be gloomy
in the hallways and basement and maybe emergency (red?) lighting in the stairs".)* Nothing in it has power: the
wall lamps and the chandeliers are drawn unlit, and the part she is in is multiplied by one light, her included
(`light_over()`, `game/crates/escape-building/src/light.rs`) — a cold gloom in the hallways and the lobby, the
fire's own light at the lower hallway's west end, a gray one in the windowless basement, whose picture is lit by
three battery lamps and the green sign over its exit alone, and the red of the emergency lighting in the two
stairwells, where the fire keeps its own color and lights her the nearer she is (`firelight_on()`). Its flames
burn down over the first steps of the flight to the lobby, and who comes up from there is stopped below them
(`burning_steps()`). The light changes only when she changes part, which is under a door's fade to black. The
city she walks out into is the same night, with every window, street lamp and traffic light dark from its first
frame (docs/CITY.md, "The power station").

**The night outside is light and noise, and they are separate things.** Every `FINALE_EXPLOSION_INTERVAL` a bomb
goes off close enough to shake the building: every hallway window in it goes white for `LIT_FOR`
(`game/crates/escape-building/src/night.rs`) and the hallway she is in is lit with it, and the meter takes the
hit, wherever she is standing. **None comes while she is on the right stairs**, where the masked man is after
her. **Where the first one finds her is a matter of when she gets there**: somebody who never stops is in the
basement by then. It falls due on his stairs for somebody who has lost some 4 to 6s before them, and comes to
her a second after she has left them, in the lobby (`EventPlan::stay_off()`, `EXPLOSION_AFTER_THE_STAIRS`); a
later one that falls due there is left out. Between those, far more often, a distant flash lights the same
windows the same way and does nothing else at all — no event, no field, nothing on the meter. A shelled city is
what she can see out of the window; what she is charged for is only what is close enough to hear.

**Every window flashes together, always** — near bang or far flash, one call and no way to light a subset,
because a window lighting while the one beside it stays dark reads as a broken sprite rather than as a city
under fire. The waits between distant flashes are a short-biased smooth draw on
`[FINALE_DISTANT_FLASH_MIN_SECONDS, FINALE_DISTANT_FLASH_MAX_SECONDS]` (0.1s to 5s) with its mean at
`tuning::FINALE_DISTANT_FLASH_MEAN_SECONDS` (1.3s), taken from the section's own seeded stream so a seed replays
the same night: mostly quick double-taps, with the occasional long dark gap. Two flashes close enough to overlap
run together as one longer one rather than blinking.

**And the basement is three gates on three clocks.** The corridor jogs between three brick-walled bands and is
one tile wide at three places on the way to the service exit (`BASEMENT_NARROWS`), each of them a cell the walk
cannot go round. A steam vent stands on each, in the same place every attempt, blowing on its own period out of
`STEAM_PERIODS` — 4, 4.5 and 5.5 seconds, pairwise coprime in half-seconds, so the three of them never fall into
a rhythm. A blow shuts its cell outright for `FINALE_STEAM_BLOWS_FOR` after a notice, and the shortest period
still leaves twice as long open as walking through the vent's reach costs. Waiting is the answer; there is no
line past one. Standing at a blowing vent costs the meter hard *("steam should be 40 to 50")*: one blow takes 40
to 50 points awake at the 30px a vent holds her out, so waiting right at the gate is paid for, and the pocket
between two vents is still never shut at both ends for long enough to fill the meter. **And the meter does not
fall in the basement** *("let's not replenish the meter in the basement it's a tense situation")*: walking there
earns no decay, awake or asleep, because the building answers what the ground does with
`GroundForTheBaby::BASEMENT` (a multiplier of 0) on the basement's tiles. What a blow charges her with stays
until she is out, so a mistimed vent is paid for at the next one. **The lobby before it gives back 3.8 times
what other ground does** (`GroundForTheBaby::LOBBY`), so the run from the masked man, and an explosion outside
that found her on the way down, are off the meter as she takes the basement's door; the rest of the building is
an ordinary 1.0.

**Two hint lines, said once each** as she starts walking a section she has not walked before:
*"Escape the building"* and *"Escape the city"* — the same words that head each section's brief,
so the line on the screen and the line in the HUD are one instruction rather than two.

**Section two is the city she knows with the men in it.** Army trucks, off-screen explosions, unmarked vans and
roadblocks at full resistance progress stand on the streets either chain walks, drawn from one marble bag for
the whole escape: each street draws one marble and stands one row at most, and the bag holds the most trucks,
then explosions, then vans, then roadblocks (`ESCAPE_BAGS`, the default bag's counts), beside one empty marble,
and a plan draws about two full bags over its streets (inbox #2030 in leafy-yak). The trucks are the event
director's and not a street's marble (a street owes every truck it draws and draws on), so every street but
about one stands its one row where the bag holds one that fits. A danger a street has no room for stays in the
bag for a later street. *(Inbox #785 in minty-lemur: "a marble bag is absolutely needed with empty events
(nothing happening) as well. we need a fair mix"; "frequency order is trucks > explosions > vans > barriers >
empty".)* See `docs/EVENTS.md`, "The escape — the walk filled before she sets off". A roadblock is a barrier
with a guard standing at it from the moment it is placed; when he notices her **he** comes for her, on foot, and
the barrier he leaves stays drawn and stays shut across the road behind him. What takes the baby is his own
reach (`MASKED_MAN_REACH`, 28px, the same as the man on the stairs) — nothing about the barricade catches her.
See `docs/EVENTS.md`, "The heat".

**An explosion goes off out of her sight, under its badge, and leaves its crater as it does** *(minty-lemur
#785: explosions off screen with a warning sign showing the explosion; craters already there when she walks
toward them; a bright flash with each, matching the building's; random flashes for bombs further away; a little
shake for a close one; nothing so short or quick it is dangerous for viewers)*. One the bag stood on a street is
set off as she comes near it, from about 1045px: its screen-edge badge, the mushroom cloud, points at it for a
second, and then it goes off there, but only while it and the crater it leaves are wholly out of her sight, so
neither a bang nor a crater ever appears in her view. The distance is what can be out of her sight at all
(`tuning::OUT_OF_SIGHT`, with her view led as far as it goes), as far again as her view can come while the badge
is up, and the crater, so walking or running straight at one she still has it go off ahead of her, and the badge
never comes down with nothing after it. It is never less than the field's reach
(`FINALE_EXPLOSION_HEARD_WITHIN`) and as far again as she runs in its badge and its bang
(`FINALE_EXPLOSION_SET_OFF_WITHIN`), so heading straight at one she hears none of its bang. The crater is laid
the moment it goes off. As it goes off the city's light is lifted toward `palette::ESCAPE_FLASH_LIGHT`, the
light a hallway of the building lifts to while its windows flash, by `NEAR_PEAK`
(`game/crates/screens/src/blast.rs`), rising in a twentieth of a second and dying away eased over
`FALL_SECONDS`; between the bangs, fainter flashes (`DISTANT_PEAK`) come on the building's own waits, light with
no noise. **No more than three flashes begin in any one second**, near and far together (`LEAST_GAP`), the usual
guidance for photosensitive viewers; a bang's flash that comes sooner waits for the gap. The screen-edge badges,
the HUD and the controls are drawn over the world and are never lit or moved. Her view shakes by how near the
explosion goes off (`her_numbers::share_at()`: full on top of her, none at `FINALE_EXPLOSION_FELT_WITHIN`,
further than the bang is heard), at most `tuning::VIEW_SHAKE_PX` and eased away over `view_shake::SECONDS`; the
game has no reduced-motion setting for it to honour. **The building's window flashes keep the player's own
curve**, down to a tenth of a second and a double flash; whether they take the city's limit waits on the
player's answer on the board.

**A roadblock is passed by luring its guard off.** *(Inbox #771 in minty-lemur: "it should be in a way that
luring away the guard is enough")* Walking straight past his post on the open sidewalk meets his charge, which
catches a straight walker along his street, some 260px past the band, and a walker who turns the next corner
first is caught round it: once he is after her he walks the way to her round buildings where no clear line runs
to her *(inbox #1534 in velvet-alpaca: "sure, your pick", the pick being that he follows her round the corner)*.
Walking in until he charges and running back until he gives up takes him off for good, and once he has left his
post the guard at its far post walks off with him, as on every day
(`game/crates/an-event/src/that_chase/far_guard.rs`), so it stands unmanned. The band itself costs nothing to
walk past at any time, manned or not, as every roadblock's band, a day's included (`roadblock()`,
`game/crates/rows/src/catalogue_rows.rs`): the guard is the danger, not the concrete. One roadblock a street
means there is one guard to lure, not a second band's still posted beside the first, and no two bands stand
where both guards can notice her, so she meets one guard at a time. His warning starts with him on the screen
and drawn above everything round him. See `docs/EVENTS.md`, "The escape — the walk filled before she sets off".

**Nothing on the walk closes a street.** *(Inbox #747: "one sidewalk must be open if they're en-route. the
escape's street should not have fully blocking events like in the normal game.")* A roadblock's band leaves the
far sidewalk open past it and a burst's crater narrows the road's edge — and every street either chain walks
keeps at least one of its two sidewalks walkable from junction to junction past all of them together, and past
the reach of a guard's catch as well as its body, standing as they stand for the whole walk: the band stays
after its guard has gone, and the crater stays where the burst was. The seals off the chains count too: an
unused alley's mouth wall stands in the alley's end tile, beside the chain street it opens onto, and can narrow
that sidewalk's outer lane. **And nothing standing on the walk cuts it anywhere else**: where a chain leaves a
street in the middle of a block, through an alley, a park or a courtyard, the ground around a placement still
joins up everything it joined without it, so a roadblock and a burst's crater either side of an alley's mouth
cannot shut it while the street's far sidewalk stays open. Each placement is checked before it is accepted
(`WalkGround::accepts()`: the day's own sidewalk-band reading asked of both bands, and the day's line rule at a
junction asked of the ground around the placement), so a roadblock and a burst's crater can stand on the same
side of a street and never on opposite sides of it, and the walk from the service exit reaches both exits past
everything that stands on it.

**And the streets of the walk carry the route's kerb tint**, the faint yellow on the curbstones a
day's route streets carry (`docs/CITY.md`, "Guiding her to the calm"), on both kerb lines of every
street either chain runs through. *(Inbox #747: "yes, of course the yellow tint. we spent the whole
game establishing that why would it be different in the last section?")* A street a chain only
turns at is sealed and plain.

**It ends in the tunnel or across the bridge.** The section is won, and the clock stops, when she stands on the
last row of the spine, where the tunnel's portal (`game/crates/water-and-edge`) begins (the bridge has no
portal: its deck begins at the map's edge). Her control ends there. The game walks her on by herself, at a walk
as deep as the tunnel's opening (she darkens step by step in its dark ramp) or at a run along the whole length
of the deck, the camera following her past the map's edge, and **the summary screen comes up when she is in**,
with the way out behind her and nothing triumphant on it — and the clock she took, to the millisecond, which is
the only number that screen carries. Nothing can catch her on the way: the section is already won and the world
stands still around her, the baby's meters with it. No walkable ground is added.

## Nerves

The run-level health bar. Starts at 5. Every lost day costs one, and in a normal run a day she **wins** gives
one back, up to the same five (`RunCalendar::regain_a_nerve_for_a_won_day()`) — so a bad single day is
recoverable rather than a tight spot carried all the way to day 14. **A hard run's won day gives nothing back**:
it starts with five and only loses them. **What 0 does is the run's mode**, chosen on the title as a new game
begins (see "Two modes" below): a normal run goes back to its latest checkpoint with five, and a hard run ends
with the bad ending.

**A normal run's escape gives none back**, on either of its two sections or on walking out at the end, and so
does a hard run's (see "The escape, which is the run's ending"): the run's last `finish_day()` call, as she gets
out of the city, skips the gain in both because the section's `DaySpec` says a win gives none back. Day 14
itself still gives a normal run one back — it is an ordinary day, so its own win reaches the gain directly from
the hand-over to the escape rather than waiting for `finish_day()`, which by then is deciding the escape's
ending instead of day 14's.

**Drawn as stars everywhere they show, never as a digit or a word for the count** — the HUD's debug header, the
day brief, a section's brief, the day summary and the pause screen all read the count through
`texts::nerve_stars()` (`game/crates/rows/src/texts.rs`), a star per nerve and `-` for none, so a sixth screen
that shows nerves has one function to match rather than a number to invent.

**Five is a number to be measured, not derived**, and nobody has played a run against it: the run
log's `nerve` entries are what say where they went. What makes it hard to reason about from first
principles is that a nerve is worth more now that it buys only a retry — three attempts were set
when a lost day *also* advanced the calendar, so a nerve cost a day of the fourteen as well as a
life. A run that ends on day 3 ends before the game has shown what it is.

**A nerve buys a retry of the same day.** The calendar moves only when a day is **won**, so the
nerves are failed attempts spread wherever they are needed and the fourteen days are fourteen days
the player actually plays. A lost day costing a nerve *and* a day punishes twice for one mistake and
hides act I from the player who needs act I most.

Three consequences, all of them chosen:

- **A retry is the same day.** The city, the closures, the dawn's plan and every unit's draw (a
  street, a junction box, an alley, a park or a square, each drawing its locations as she comes
  near it, `UnitDraw`) follow from the seed and the day number whatever her path, which is what
  makes a retry worth having in a game about learning a route; the exception is a unit a beat of her
  walk stands in or beside, which draws round it, and a unit touching one whose draw that changed. What is sited from her walk (the moments, day 3's
  fire, the poster crews' walls, a task's places, day 6's second man shouting and day 7's second
  van) is sited from the walk she takes
  then: *"if the player does something differently different things might happen. if the player
  were to do exactly the same everything would behave exactly the same. beats are marbles, yes"*
  (inbox #1521 in [breezy-magpie](playtests/2026-11-17-breezy-magpie.md)).
- **What a lost attempt spent is given back.** *"a retry always rolls new -- nothing that happened on the day
  that got retried can influence the next repeat -- that has been a long standing rule"*, and *"it is the same
  day exactly how the player encountered it the first time this run. exact same state at the beginning of the
  day. nothing else"*. A retried day is the state the run was in that morning: where she settled, everything the
  resistance did, and everything the attempt did to the city — the one-shots it consumed, the scars it left and
  the block arcs it advanced. Only a day she **wins** keeps any of it. See `RunCalendar::finish_day()`.

**A lost day gives the resistance back.** *"a task is only complete if it is done on the day that won"*: a mark
touched, the task it unlocked, a contact lost to its deadline, a package picked up and the day-14 sabotage are
all undone when the day is lost — a task is one day, so both halves of it are the same attempt's to lose.
`RunCalendar::begin_day()` photographs the five fields that say what the resistance has done — the completed
steps, the failed ones, the progress count, the package and the sabotage — and the loss restores them before the
retry, so the retry starts at the same mark again, in the same place, from the same seed. A won day commits the
photograph.

**And gives the day's fire back with it.** Three more fields are photographed beside those five and restored the
same way: `consumed_one_shots`, `scars` and the whole of `CityState`. So a day 3 lost after the fire burned owes
a fire again — sited from whatever walk the retry takes, which is why a player who lost walking east and retries
walking west meets it on another street — and leaves no shell standing in the meantime. The city photograph is
taken **before** the dawn arc roll, since `RunCalendar::begin_day()` runs ahead of `CityState::begin_day()`, so
the retry's own dawn makes that roll again from the same seed and the same day rather than inheriting it. **The
once-only happenings of days 10 to 12 come back the same way**, since each is kept in one of those fields: the
block day 11 boarded up and the park day 12 took are arc steps in `CityState`, and whether day 10's neighbor was
taken is read off the completed steps (`run.neighbor_was_taken()`). Day 13's column leaves nothing to keep. A
retry of any of those days meets its happening again.
- **The run cannot end by running out of days while nerves remain.** The run length is a promise
  rather than a budget. In a hard run the bad ending is the only way to lose; a normal run cannot
  lose at all, only go back to a checkpoint.

### Two modes

**A new game offers a Hard Mode checkbox on the title, and the run keeps the answer.** *(gentle-osprey, the
player: "a "Hard Mode" checkbox on the title screen (if new game) that decides whether checkpoints are
available".)* It shows only when the title begins a new game — never in front of a resumed save, whose run
already has its mode. There the checkbox's place holds the mode's name instead, "Normal" or "Hard Mode". The box
opens unchecked every time, and is never remembered between sittings. A touch or a click on its box or label, or
anywhere within the larger of 5% beyond them (the margin every button catches by) and 28 design px
(`check_catch()`, `game/crates/screens/src/title.rs`), or `H` on a keyboard, flips it and never starts the run:
the run still begins only from the title's three controls buttons or a key, so the box can be set first
(`Title`). The mode is `RunCalendar::in_hard_mode()`, fixed for the run and carried in the save. **Nothing
during play shows it** and nothing about the city, the events or a day's difficulty reads it: *"hard mode
doesn't affect gameplay -- only restart pacing"*. **Gameplay is anything that happens during a day**
*(dotted-hawk, the player: "by gameplay I mean -- enemies are not harder. or excitement or sleepiness doesn't
move in on different values", "or distribution of events doesn't change", "anything that happens *during* a day
is gameplay")*: how hard the enemies are, the values excitement and sleepiness move by, and the distribution of
events. Hard Mode changes none of it; nerves, which decide only when a run ends, are restart pacing, and that is
where it differs.

- **Normal mode has checkpoints and never reaches the bad ending.** The checkpoints are days 4, 8 and 12, the
  first days of acts II, III and IV (`tuning::ACT_START_DAYS`), and day 1 is checkpoint zero. Spending the last
  nerve sends the run back to the latest checkpoint it has begun, with five nerves, in the same city.
- **Hard mode has none.** Its last nerve ends the run with the bad ending, on the `GAME OVER` screen,
  and its escape spends nerves as well.

**A checkpoint is the exact state of the run at that day's dawn.** *(gentle-osprey, the player: "store the exact
state at the checkpoint -- continuing should not have anything that happened after the checkpoint".)* It is the
whole run as the save carries it, apart from the play time — the resistance's steps and progress, the scars and
the spent one-shots, every block's arc, the posters, where she settled each day, the fenced park and the alleys
a mark has used — kept by `RunCalendar::begin_day()` the first time a checkpoint day is begun, before anything
of that day can have happened, and given back whole when a normal run spends its last nerve, with five nerves
instead of whatever that dawn had. A retry of a checkpoint day, or a run sent back to one, keeps the checkpoint
it has; only the next checkpoint day replaces it. Day 1 is not stored: the run's own seed rebuilds that dawn
exactly. **The run's play time is the one thing that does not go back**: going back to a checkpoint, day 1's
included, keeps the time played, since the game sent her back and she did not start over; only a new game from
the title starts it at zero (inbox #920 in plaid-penguin).

**A checkpoint cannot strand the good ending any more than the run already had.** Tasks belong to
their days and a checkpoint restores exactly what the run had done by that dawn, so a run that
neglected act II's tasks comes back to checkpoint 8 with the same tasks behind it and act III's still
ahead; winning day 14 still gives the neutral ending.

**Out of nerves, a normal run's screen is the lost-day screen**, not an ending: it says where she goes back to —
*"Your nerves gave out. Back to day 8."* — with five stars and the ordinary continue, which carries on into that
dawn. **The continue starts the world anew** and opens straight on the checkpoint's day, with no title and no
brief, on the run read back the way a load reads it (`GameSave::load_in_memory()`,
`game/crates/saves-and-counts`): the world is rebuilt from nothing, so it cannot keep anything a later day put
on it — day 11's boarded window over the neighbor's flat is drawn on her building for the rest of the run, and
no dawn takes it down. The `GAME OVER` screen, which has no continue ([PLAYTEST-28](playtests/PLAYTEST-28.md),
finding 4: *"the game over screen cannot have a continue button"*), is a hard run's alone. **The held restart
starts from scratch in both modes**, never from a checkpoint ([PLAYTEST-143](playtests/PLAYTEST-143.md):
*"restart button restarts the game from scratch"*), and goes back to the title, where the checkbox shows again.

## Saving and resuming

The run is saved implicitly — there is no save button, no slot and no menu — at exactly two moments, each saying
which one it is. `GameSave` (`game/crates/saves-and-counts`) is the one place every read and write of it
happens, gated behind `uses_save()` so a run without a window, a debug build's run carrying a dev flag or
`--no-save`, and a page whose address used a flag of the release-safe bundle never touch it: none of those runs
may land in or overwrite what may be the player's own day 9. A debug build's run carrying any dev flag already
falls outside the gate by being one; `--no-save` is what a flagless one asks for the same thing with.

**The release candidate keeps a save of its own.** The candidate (the build of `main`, served at the site's
`/rc/` beside the release at the root) shares the release's `localStorage`, which is one for the whole site, so
`key_of()` (`game/crates/saves-and-counts/src/keeper.rs`) gives it a key of its own, `save-rc` beside the
release's `save`: trying a new feature never overwrites the day a player reached on the release, and a save a
newer build wrote never reaches the release's resume. A person who tries the candidate has its own run there,
never the release's, and the next build of `main` resumes the last one's day. Which build is the candidate is read from the channel it
was built with (`BuildInfo::is_the_release_candidate()`, `rc` for the deploy's build of `main`), never from a
version or from `git describe`, so a developer's checkout keeps the release's save.

**A run saved in the old game goes on in the new one.** The old game keeps its save as a file in the browser's
IndexedDB, one for the release and one for the candidate (`name_of_the_old_file()`). A published page, the
release or the candidate (`BuildInfo::is_published()`), that has no save of its own asks for the file of its
channel and takes the run up from it (`GameSave::try_the_old_run()`), at the cost a save of its own would carry
for a day that was under way. Nothing writes or deletes the old file, and the old game, at the site's `/old/`,
goes on writing it, so a mark beside the save (`save-old-run`, `save-rc-old-run`) holds the seed of the run that
was found: a run begun in the old game after that is not taken up, and none is once a run has ended or been
thrown away here. A file of another format stays where it is and a new run begins.

**Written `day_under_way: false` the instant a resumed run's own retry exists but has not yet been handed to the
player, when opening the save charged a nerve** — `take_up()` (`game/crates/saves-and-counts/src/resume.rs`)
charges it, and the dawn is written once the retry is built, before the title, or the title and then the day
brief, is ever shown — **and written `day_under_way: true` the instant she actually starts playing a day**:
continuing from the title on a fresh run, from the day brief a resumed one opens on, or from the previous day's
own end-of-day message straight into the next day, which has no gate at all between the two. **On day 1 that is
the end of the opening shot**, which stands between the title (or the resumed day's brief) and her first step, a
fresh start's and a resumed one's alike. Opening a save whose day was under way costs a nerve and gives the day
back, and *"either it saves with one less nerve and a cleared "during active game" flag. or you defer saving to
the actual day start"* is why that charge is written at once, with no day under way: a kill at any instant then
finds exactly what is on screen, never a free retry of a day that was started and never a second charge for one
abandoned day. **A save written between days charges nothing when it is opened, so opening it writes nothing**:
the file already says `day_under_way: false`, which is all a rewrite would record, and the next write is the
`true` one when the day is started. **A fresh run writes nothing at boot at all** — merely opening the game to
look at the title is not playing it, and there is no earlier charge on disk to protect — so the first write a
fresh run or a held restart's next run ever makes is the `true` one, the instant its own title is actually
dismissed (on day 1, when the opening shot ends); a save never appears just from looking at the title screen.
When the charge ends the run the save is deleted and nothing is written. The end of a day writes the same
`false` that a charged opening does, at the moment the day ends rather than at a dawn nothing stands behind: as
its end-of-day message comes up on a won day or a day run out by its clock, and in the frame of the loss on a
day lost to the baby crying or to a hard fail, before the beat that shows its cause (see "A lost day shows what
caused it"), so closing the game inside that beat takes nothing back. Nothing else writes: losing focus, a phone
sending the game to the background, closing the window and quitting all still do what they always have — the
game still pauses on focus loss (M161), the run log still closes — but none of them changes what a save holds,
since a save is the run and the day, never the moment inside one (PLAYTEST-82).

**A save holds the run, never the moment inside a day.** The run's parts (`RunState::run_data()`; the ones under
its `"state"` are those in the snapshot) — the seed, the day, nerves, resistance progress, scars, consumed
one-shot events, the block arcs the run's own history has moved, where she settled each day and the run's clock
— plus the facts that ride beside it: whether a day was under way when the file was written, which section of
the escape it is in, if any (see "The escape, which is the run's ending"), which alley tiles the resistance has
already used for a completed mark, so a mark on a later day does not reuse one it does not have to, the posters
and the fenced park, **the run's mode, and its latest checkpoint** (see "Two modes"). A save written before
there were two modes loads as a normal run, and one written before there were checkpoints goes back to day 1 of
its own city when its nerves run out; neither changes `FORMAT_VERSION`. Her position and heading, the meter and
the sleepiness, the day's own clock, every event instance and the crowd are not saved; the city and each day's
plan need none of this either, since both are functions of the seed and the day. Recording the moment itself
would have to carry the crowd, every event instance and the random state, with every later change to any of them
owing the save format its compatibility — the largest option, for a requirement (quitting is never an escape) a
lost-day penalty already satisfies at dawn instead.

**Opening a game whose save says a day was under way loses that day**, through the same code path an ordinary
lost day takes: one nerve, the resistance given back, the same day again, the last nerve doing exactly what it
does there — a hard run ends, a normal one goes back to its checkpoint. **The one exception is a page a fault of
ours stopped**: its next start gives the day back, with what the attempt spent, and costs no nerve
(`take_up_after_a_fault()`, `game/crates/saves-and-counts/src/resume.rs`); the old game has no such stop. **The
title comes up on every boot of a day that has a save to come back to**, with the street outside her own front
door running behind it exactly as it does for a fresh run. Pressing start with a save on disk brings up the day brief instead of starting the day
outright — the summary screen (`game/crates/screens/src/summary.rs`) draws between days, carrying the day, the
nerves and the morning's own line for the calendar day, plus the line that a day was lost to leaving it when the
load itself charged the nerve above. Continuing from the day brief is the moment the day actually starts, and
the moment the first of the two writes above says so. If the load spends a hard run's last nerve, the day brief
never shows at all — the ending does, the same screen and the same continue any other run-ending reaches. If it
spends a normal run's, the day brief shows the checkpoint's day, with five stars and the line *"Left before the
day ended. That was the last nerve — back to day 8."* A save written once a day has already ended at its own
summary, or at a day brief before it is ever continued past, costs nothing: opening it again finds the same
nerve count and shows the same screen, and pressing on from there is what actually spends anything.

**A save written inside the escape comes up the same way.** The escape's own boot always knows which section a
save named — `run.facts().escape_section()`, restored before the section is built, is what decides whether the
building or the city is built at all, not only where she stands inside it — and a save closed mid-city-section
reopens in the city rather than being rebuilt underneath her from the hallway. What is asked first is whether
this boot is **reading that section off a file** rather than carrying it forward from a won day 14 handed over
earlier in the same process: the two reach the same boot with the same non-empty `escape_section`, and the only
thing that tells them apart is whether the value was already on the run its sitting carried before the save was
read or only arrived from the file — see `Opening::EscapeResumed` (`game/crates/day-flow/src/flow.rs`). A
genuine resume answers the title first, the same screen a resumed day answers first — paused rather than run
behind, since the section it stands in front of has no city day's worth of scenery to keep moving for its own
sake — and pressing start raises that section's own brief over the world already built behind it rather than
building anything anew; the handover from a won day 14 (`Opening::EscapeHandedOver`) opens straight on the
brief, since nothing about walking into the escape she just earned should feel like reopening a save.

**A save a newer build cannot read is dropped for a fresh title screen, never half-loaded.** `FORMAT_VERSION` is
what a build compares — an ordinary release never bumps it, so a newer build still finds an older one's save,
and only a change to the shape a save carries, or to the city a seed generates (a save names the blocks, tiles
and arcs of its seed's city), drops one. The build that wrote a save is recorded alongside it for a person to
read, never compared against; releasing a newer build must not by itself throw an old save away. **A save with a
number no game writes, a day after the last or more nerves than a run has, is as little a save as one that was cut
short** (`RunState::is_one_the_game_writes()`, `game/crates/facts/src/run/run_state.rs`), and a new run begins in
its place; a checkpoint with one is left out, and the run goes on without it.

**The held restart clears the save.** Both the pause screen and the day summary offer it, and
starting over is what it has always meant — no new control is drawn for clearing it
([PLAYTEST-80](playtests/PLAYTEST-80.md) asked for none), but the deletion shows the save symbol
below like any other change in the save state.

A small symbol appears in a corner at each change in the save state, on whatever screen is up — twice in an
ordinary day: once when it starts, once when the day ends, which is as the day brief or the end-of-day message
comes up for the next one, or, on a day lost to the baby crying or to a hard fail, as the beat that shows the
loss's cause begins, the symbol showing over the frozen frame. It names no key and is not a danger cue; it is
the only thing that ever tells the player a save changed at all, since saving itself is otherwise silent.
**Every change shows it from the moment the change starts, fully shown for at least one second, counted from
when it appears, and for as long as any change is still unanswered; it then fades over 1.5s, with no hold after
the answer** *(cozy-pelican: "we should show it until it is fully confirmed saved", and "okay always show it.
but show it for at least a second")*. **Deleting the save file is a change too** *("show deleting the save file
with a save symbol as well. every change in the save state needs to show the symbol")*: a run's end deletes it
(`RunCalendar::end_run()`: a day that ends a hard run, the charge a reopened hard run's save pays when it was
the last nerve, a hard run's last nerve lost in the escape, and the escape walked out), and so does the held
restart, and each shows the symbol with the same timings and the same strike. A deletion is answered like a
write (`GameSave::clear()`). The held restart starts the world anew, and so does the hand-over from a won day 14
to the escape; the symbol (`SaveSign`, `game/crates/screens/src/save_sign.rs`) lives as long as the sitting,
over every new start, so it stays up through either and settles on the freshly booted title or escape with its
minimums running. A restart with no save left to delete — the run had already ended and deleted it — changes
nothing, so it shows nothing. **`GameSave` tells of every write and deletion itself (`Told::SaveWritten`,
`Told::SaveDeleted` and their answers), and the symbol is what listens**, so an answer reaches it even after a
new start has dropped the part of the game that saved — an end-of-day save while the restart is held, day 14's
own save at the hand-over to the escape — and the symbol fades once every change is answered. Each write and
each deletion carries its own id, on its announcement and on its answer, so an answer settles the change it
belongs to and no other: a change announced before a reload, to a symbol that did not live through it, settles
nothing on the one that replaced it. A save beginning while the symbol fades or is gone brings it back to full
and restarts the second; one beginning while it is fully shown does not restart it, though the symbol still
waits for that save's answer. The browser's `localStorage` answers each change as it is made, kept or refused
(`game/crates/shell/src/kept.rs`); a second save while one is still unanswered keeps the symbol fully shown
until both are answered, whichever of them is still out.

**When a save cannot be kept, the symbol shows with a strike through it** *("if saving is unavailable it should
show up with a strike through")*, fully shown for at least ten seconds counted from the moment it became struck,
however fast the failure came back, and then faded the same way *("if it fails it show for at least 10s")*.
**Only the newest save decides the picture** *(golden-otter: "if a new save succeeds it doesn't really matter if
an old save failed. only the latest save action matters")*: the save or deletion started last strikes it when it
is not kept, at once even while an older one is still out, and clears the strike when it is kept, even with an
earlier failure's ten seconds unspent, after which the plain symbol owes only its second. An older save's answer
decides nothing, in whichever order it arrives: an older failure answered after the newest was kept strikes
nothing, and an older success answered after the newest failed clears nothing. Every failure of the newest save
restarts its ten seconds, and a new save still unanswered does not hide a failure already known. A save is not
kept when the browser refuses it (its store is full or not allowed, or the browser lets a page keep nothing), in
which case the game plays on from memory and nothing survives a reload. A run `uses_save()` refuses on purpose —
a dev flag, a run without a window, a web page that used a debug parameter — is not a save that failed, and
draws nothing at all.