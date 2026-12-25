# A noise's reach: the plan

For the queue entry azure-elk, "the timings and the noise scale with the city", its item "a noise's reach grows with the city". **A noise is a circle a quarter larger than today's**, as the city is a quarter larger: the radii of a row's noise are multiplied by one number, `Tuning.NOISE_REACH_SCALE`. The plan is the entry curly-marmot's (`docs/todo/2026-12-19-curly-marmot/plan.md`, sections 6 and 7), whose streets grow by the same quarter as the blocks. The shape this entry's first plan gave a noise, a distance that counts a px of block as a share and a px of street as 1, is not built: at these widths it is the same game as one scale for six more pull requests, and what was decided and set aside for it is the record `tools/decisions.sh azure-elk` finds, with its plans, critiques and probes in `docs/evidence/azure-elk-the-shape-of-a-noise-2026-12-19/`.

**Where the numbers come from.** Arithmetic on the figures of the cost table (`docs/COSTS.md`) and on the probes of the entry curly-marmot (`docs/evidence/curly-marmot-tiles-plans-2026-12-19/opus/noise_tiles.out.txt`). All peaks are start values: T3 sets each from the real cost table (**balance**: a number is measured, never derived).

**Words.** A **row** is one entry of the event catalogue. A **noise** is a row's field of excitement, what raises the baby's bar near it. A **junction box** is the rectangle where two streets cross, its four sidewalk corners included. A **period** is one block and one box along a street: 608 px along a street running across the screen, 560 px along one running up. A **pass** is what walking past a thing costs, in points of the bar's 100: **near** at 20 px on her own sidewalk, **far** from the middle of the far sidewalk. The **fall** is what walking takes off the bar each second (6.0 today, 5.1 from T3). **T3** is the pull request for noise of the plan of sandy-penguin (`docs/todo/2026-12-14-sandy-penguin/plan.md`), **G** its flip to blocks of 10. The **wall line** is 36: a row whose cost through its middle reaches it is a wall and is taken off every route (`EventScheduler.WALL_WORTH_OF_COST`).

## 1. The rule

**A noise is priced by plain px. The radii of a row's noise are multiplied by `Tuning.NOISE_REACH_SCALE`, 1.0 until T3 and 1.25 from it, when the catalogue drafts the row.** Every reader then reads px, as today. A noise reaches as far up and down the screen as sideways: the entry snowy-ferret keeps its shares at 1, and T3 does not wait for it.

- A deadly core, the leaf blower's loud core (the wider sidewalk's width, 80 px, since it reaches across the sidewalk he stands on), a body, a catch and a hold are not multiplied; nor is a row that chases her (seven rows) or the last day's explosion, which keep their reach, and a row with no noise stays as it is. The crowd's own fields stay.
- At 1.0 the game runs today's arithmetic from the step that adds the number.

The man who shouts (reach 210 today) is heard 262 px in every direction from T3.

- **The player's bound holds**: from the far sidewalk no noise costs more than today, on either kind of street (a period counts 448 along a street up, as today, and 486 along one across; crossing a street across counts 134 against 128 today, one up 166). In px a noise reaches a quarter further, as the street is a quarter wider.
- **A long body not lying along an axis of the screen** is measured from its nearest point in plain px, as today.

## 2. Who holds it, who asks it

- **The number** is `Tuning.NOISE_REACH_SCALE`, read by the catalogue when it drafts a row. No reader asks it, and no lattice carries it.
- **Every reader reads the row's px**, as today: her meter, the glow round a thing, the caret, the mark over her head, the rules of the dawn that deny a route's line, the ground a field may not reach, the contracts checked on load. The far lane and the way across are asked of the lattice for the direction (36 and 40 px, 150 and 188 px: the plan of sandy-penguin, 4.2), and a scaled reach stays under both: T3's check holds it row by row.

## 3. Every reader

None changes: each reads a row's reach in px, and the row holds the scaled radii. The contracts of **events** that ask a row's reach (the telegraph, when a thing warned of first can reach her, the stream radius against the widest field) hold the scaled radii as they are.

## 4. The numbers

**The figures come from `docs/COSTS.md`, and T3 takes every peak from it and from nowhere else.** **The passes named in this plan are of a walk of 92 px/s**; at her 124 the table gives less for each, and T3 reads them again. At 92 the cost table gave the curfew's announcement 54.6 near and 23.3 far, the loudspeaker 14.4 and 1.2, the man who shouts 11.0 and 1.0, the man walking his dog 15.3 and 0, and the protest 26.0 and 13.7, the far figure being the column of the middle of the far sidewalk. Two rows change in loudness as they last (`FieldSpec.swelling_by()`): the curfew's announcement fades to a fifth of itself over its 26 s, and the protest grows to 1.9 times itself over its 150 s (the pigeon flock fades to 0.4).

**What the table measures.** `M174Pass._pass_net()` steps the row through its telegraph, 0.05 s
and a phase of the pulse, then walks her in from `LEAD` (500 px) at her 124 px/s, so she is closest
about 4.0 s after that: the figure is read some seconds into the row's life, not at its start.
For the curfew that is about 6.6 s of its 26, a factor of about 0.80 of its peak (the swell is
`lerpf(1.0, swell, age / lasts)`), and for the protest 4 to 9 s of its 150, a factor of about
1.02 to 1.05. **For a row that changes in loudness T3 sets the peak, the value at age 0, so that
the pass read as the table reads it is the figure above**: it runs `M174Pass` itself with the new
peak and never divides by a factor by hand, and its description says for each such row the age
of the closest approach and the factor there. T3 measures each factor against the cost table's figures.

**A row's peak** is set by T3 from the cost table with the fall of 5.1, about 0.81 to 0.88 of today's, so that its pass from its own sidewalk costs about what it does today although its reach is a quarter further.

- **The protest** is read at its start: `EventDef.walk_through_cost()` integrates the field at its start, before the swell, and the protest ends 1.9 times as loud. T3 says in the row's description what a pass costs at the start and at the end of the 150 s, and pins the role (a row friction at its start that is a wall at its end) by name in `tests/test_events_catalogue.gd`, so that a later peak is not set by the start alone.
- **The man walking his dog** is the dearest line under the wall line. **T3 pins his role by name**, as `tests/test_events_catalogue.gd` pins the protest's; if the measured table puts him at 36 or over, his peak comes down until he is 1.0 under, and his pass is told.
- **Telegraphs**: a row whose reach grows owes a longer telegraph; T3 measures each, and the truck backing in owes what its plain core asks.
- **Loud reaches** stay inside their limits: the far lane (36 and 40 px) and the way across (150 and 188 px). **The food cart's way out**: T3 sets its peak under 36 px of loud reach and a check holds it; if the cost table gives no peak that keeps both its pass and the 36 px, the food cart keeps its own radii, unscaled, and its loud reach is then 31.4 px at today's peak.
- **The cyclist**: a suite pins his full pass at 16.0.
- **The loose dog** needs no special cut: the running-past suite (`tests/test_events_costs.gd`) holds it against its line.
- **The leaf blower** stays a wall.

## 5. What she learns

No new cue. The glow and the caret read the same distance as the meter. A noise reaches a quarter further than today, in every direction.

## 6. The steps

One mechanism a pull request, one fresh builder each. Each brief reads its file list again from `origin/main`. **Pull request #2341 (men pop out of a vehicle) is parked until step J of the golden-pelican plan and no step here waits for it.** It writes `event_excitement.gd`, `event_instance.gd`, `warning_board.gd`, `test_excitement_source.gd`, `test_events_catalogue.gd` and `event_catalogue.gd`, which T3 changes too, and it takes them in with its own merge of `main` when it is picked up.

**N0 (the cost table prints the pass from the far sidewalk) and N1 (the caret asks its field at both projected places) are built. N2 to N7 are not built**: they carry a distance object whose answer is now a multiplication. The contracts N5 would have changed (`furthest()`, `bound()`) read the row's own radii and so hold the scaled ones as they are.

**G**, as signed in the plan of golden-pelican and the entry curly-marmot's. It does not touch the scale.

**T3, noise on the bigger city.** Balance.
- The scale 1.25, the fall 5.1, the peaks of section 4 taken from `docs/COSTS.md` and measured row by row (a row that fades or swells, the curfew's announcement and the protest, at the age its description names), the telegraphs, the roles pinned.
- Files: `src/autoload/tuning.gd`, `src/events/data/event_catalogue.gd`, `tests/test_events_catalogue.gd`, `docs/COSTS.md`, `docs/EVENTS.md`, `docs/MECHANICS.md`.
- Waits for K, T2 and T4 of the plan of sandy-penguin.
- Checks: the cost table, both passes of every row beside today's; no row changes its role; **no row's pass from the far sidewalk costs more than today's, on either kind of street**; no loud reach crosses the far lane or the way across; all six masts find a place; no mark shows over her where she steps out; what a day places is measured beside main's. Must not change: what chases her, the explosion, a deadly core, a body, a catch, a hold.

## 7. Weighed and set aside

- **The first plan's shape** (a share of 0.8 for a px of block and 1 for a px of street, a distance object, steps N2 to N7): the same game as one scale at these widths, for six more pull requests.
- **A noise as signed before the streets grew** (a px of street at 1): the pass from the far sidewalk falls to a quarter, and crossing answers nearly everything.
- **A road that swallows noise**: section 8.
- **Stretching what chases her**: the plan of sandy-penguin ties a chase to the screen and a person's time.
- **A drawn edge for a noise**: the ring the skill **cues** refuses.

## 8. Told to the player, built on the pick

**No question blocks a step.** The player's words leave two choices open. Both are built on the pick below and told as open to their overturn, in T3's description and in the entry's "Proposed, not asked for"; neither goes on the board.

### Crossing the street (noise-over-the-road)

- **The choice:** should crossing the street take her further out of a noise than it does today?
- **Your words:** "We can make the noise not travel as far over the street" (inbox #2389 in jolly-otter); "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69).
- **As built:** a noise is round and a quarter larger, as the city is. Crossing a street running across gets her as far out of a noise as today, and a street running up further.
- **The other answer, a road that swallows noise** (a px of road counts half again): from over there the man who shouts is a rest (the bar falls 4), the curfew costs 13, the protest 4 where it costs 11.
- **What it costs:** crossing then answers nearly everything, so the loud things that make her pick another street stop doing so.
- **Later:** either is one number, with the peaks of what drives on the road measured again.
- **Pick:** the round noise a quarter larger, the orchestrating session's pick, open to the player's overturn.

### What chases her (chases-on-longer-blocks)

- **The choice:** should the things that chase her be heard further along the longer blocks, like every other noise?
- **What chases her:** seven things come after her: the dog that charges, the guard at a door, the robber waiting in his alley, and the four who give chase. Each warns her inside one round distance, and the man notices her inside that same distance.
- **Your words:** the question you answered named "what runs at her or chases her, the pigeons and the last day's explosion" among what would keep its reach, and you answered "Let's shape the influence of the noise in the way that suits the game" (inbox #2389 in jolly-otter). Reading a kept reach as such a shape is the filer's reading.
- **As built:** a chase plays exactly as it does now. These, and the explosion of the last day, whose reach is sized to a screen and a half, are then the only noises that do not grow a quarter.
- **The other answer, further like the rest:** she is warned earlier. The warning and the distance at which he notices her come apart; each chase is measured and tuned again; no figures exist yet.
- **Pick:** as today.

**Told:**
1. Crossing a street running across gets her as far out of a noise as today, a street running up further.
2. What chases her, and the explosion of the last day, keep their reach.
3. Peaks come down, to about 0.81 to 0.88 of today's, because a noise reaches a quarter further.
4. Things whose noise reaches further warn for longer; T3 measures how much.
5. A noise is round, a quarter larger.
6. The same man is heard 262 px off in every direction (210 today).
