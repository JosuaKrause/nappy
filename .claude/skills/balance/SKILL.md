---
name: balance
description: Rules for changing any balance or density number — event density, crowd density, Tuning constants — and the measured facts about what a route actually costs. Load this BEFORE editing game/crates/base/src/tuning.rs, max_per_day, the declared table of the event density (rows::placement_density) or a row's weight, CROWD_*_PER_ACT, or any number a player can feel.
---

# Balance

This is about the game in Rust; the old game in `src/` keeps these rules under its own names,
still ships and gets nothing new.
A path below that begins with a crate's name is under `game/crates/`.

**The rules not to miss:**

- **Every balance number is a named constant**, never a literal where gameplay can feel it.
- **Regenerate `docs/COSTS.md` in the same commit as any number that moves**: `tools/cost-table.sh`,
  then read `git diff docs/COSTS.md`. CI fails a balance change without it.
- **Never derive a density: measure what a day places**, over several seeds.
- **When a test pushes back, decide whether the relationship or the number is wrong.** Do not just
  update the test, and never assert what a setting is (inbox #1173 in gray-dolphin).
- **A new free row, or a new row cheaper to run past, is a design decision**, not a number.
- **No city-wide "background noise" number**: the noise floor is the people and cars she can see.
- **A measurement that carries an argument is taken again**, not quoted.

**Every balance number is a named constant, never a literal where gameplay can feel it.** Where it lives
is decided by who reads it: only the game's own code under `game/crates/` counts, and a comment or a test is no
reader. A number two or more files read, or that a function or constant of `base`'s `tuning` itself reads, lives
in `tuning` (`base/src/tuning.rs`), which every part may name, a part naming no other part. A number exactly one
file reads is a `const` in that file (`REQUISITION_CHANCE` in `city-making/src/arcs.rs`,
`SEAL_THINNING_FRACTION` in `seals/src/plan.rs`), so a test read never makes it shared; a number only tests read
goes, or is a `const` of the test (**writing-tests**, "In Rust"). Use `rg "\bNAME\b" game/crates` to find
where one lives.

**Expect tests to push back.** Several encode *relationships*, not values — traffic noise must stay
under the walking decay; a fast mover must telegraph across its whole radius. If a test fails,
decide whether the relationship or the number is wrong. **Do not just update the test.**

A test never asserts what a setting is, and the relationship tests that encode any guarantee between settings
(fairness, the difficulty ramp, a derived number kept in step with its setting) stay (inbox #1173 in gray-dolphin;
**writing-tests**).

## Never derive a density — measure it

**Change the event density:** the cells of the declared table (`rows/src/placement_density.rs`: the events a
unit's bag holds for every hundred draw locations, by view, kind of ground and act, and the
moments an act owes her), then a row's `weight` and its weight on a kind of ground
(`EventDraft::weighed_on()`, on the catalogue row). A cell is what the bag holds, not what the day
places, and no number corrects another (`docs/EVENTS.md`, "The density, and why it is a declared
table"). **`max_per_day` does not move a row the units draw**: no daily cap bounds one, a unit
holding at most one of a row instead; it still bounds the moments, the director's marbles and the
rows of a scene recipe that no unit draws, and is changed first for those, because **a share the
catalogue cannot fill is not density**. Then **measure what a day places**, over several seeds,
on main and on the branch, since the day's rules leave out whatever would close a route or reach
unused calm (the `street-judge` crate): **`tools/game.sh placements`** counts how
many of each row each day places over 18 cities (`placements CITIES` for another number), by view
and by kind of ground, with every unit drawn; it takes minutes.
`tools/compare-placement-rows.py` lays two such logs beside each other and names what moved by more
than two standard deviations, the log itself being the role table it asks for:
`tools/compare-placement-rows.py --roles head.log --sample 90210+31i 18 main.log head.log`. No command counts by
cell of the declared table. To see where a number reaches a walked day, a walk of
`game/recordings/steps/small/` is played again (`tools/game.sh steps play`) and laid beside the recording
(`steps compare`), which names the first step, thing and number that differ; `game/recordings/steps/README.md`
says how.

A count per day is the only honest way to set a density; where no command prints the
count in question, a throwaway test takes two minutes to write
(**rust**, "Tests of a part, and recordings"). **Measure four things and not one:**

- **placed per day**
- **live inside `EVENT_STREAM_RADIUS`**
- **on screen at once**
- **met on a route**

They move by different multiples, and only the last is what the player is complaining about.

## Two levers, and which one binds differs by day

Where a cap still applies (the moments, the director's marbles, the rows of a scene recipe that
no unit draws), a **cap** binds when the day reaches it. A **weight** binds when it does not, because a
row is only drawn as often as its weight, and a row the units draw has the weight alone. **Raising a
cap the day never reaches does nothing at all** — that is "a share the catalogue cannot fill is not
density" at the other end.

## Ask what a number is *per*

The declared table's cells are per location, because the target is per block: a bigger lattice
lays out more locations and draws more events. A flat count would be a statement about one lattice size and
nothing else: grow the city and the same events spread thinner, which is the density silently
falling while every constant still reads as correct.

The crowd is the deliberate opposite — it is a population of the **field** around the player rather
than of the city, so it does **not** scale with the lattice.

## Crowd density

`tuning::CROWD_PEDESTRIANS_PER_ACT` / `CROWD_CARS_PER_ACT`, and the main road's weight among the streets the
player can see, not of the whole city: `CrowdLanes::ARTERIAL_BUSYNESS` for people and
`CrowdLanes::ARTERIAL_CAR_BUSYNESS` for cars. **A longer car or a longer gap between cars costs her gaps to
cross in**, so either is measured, on main and on the branch.

Then **measure it**, with a throwaway test over a minute of a real day (`the-game/tests/real_days/` makes real
days):

- how often there is a safe gap to cross the arterial, and an ordinary street
- the mean wait at the kerb
- contacts in a forty-second walk down a lane centre **and** holding the midline between two lanes
  (the test steers her back to her line: each contact pushes her off it, and once pushed clear of a
  lane she meets nobody in it, so with her drifting two runs compare two different lines)
- whether any two cars share a lane closer than a car's length

A lane has a **capacity**, and past it the arterial jams solid and no controller helps. The
junctions have a capacity too, so the car number is not only a noise number — **measure the mean
speed and the stopped fraction alongside the floor**, or a road that reads as "busy" in a screenshot
is a car park in motion. The honest answer to "the main road is too quiet" can be **fewer cars**.

## What a route actually costs

**[`docs/COSTS.md`](../../../docs/COSTS.md) is the generated, checked-in table** — one line per
catalogue row: its geometry and role, the net rate while walking a fixed distance away, and the
net points from a real pass at `tuning::WALK_SPEED`, awake and asleep. `tools/cost-table.sh` writes
it from the rows, the constants and the live events of the game (`rigs/src/cost_table.rs`),
never a second copy of the falloff or the decay.

**This is how a balance change is read and reviewed.** Regenerate the table in the *same commit*
as any number that moves — `tools/cost-table.sh`, then `git diff docs/COSTS.md` — and read the
diff before asking anyone else to: it names every row a rate change touched and by how much.
`tools/cost-table.sh --check` is wired into CI and fails, naming what moved, if a balance change
lands without a regenerated table.

**The table prices a row *if you meet it*.** Whether a day makes you meet it, and how often, is the
four measurements under "Never derive a density — measure it" above.

**The measured facts behind the table are `references/route-costs.md`**, read before arguing from
it: why walking through an event costs (the falloff's shoulder), the two lists of rows allowed to be
free and the one row cheaper to run past (each a design decision to extend, held in
`rows/tests/catalogue_rules.rs`), what a rise in the walking decay does to a wide row, and the costs
the table does not cover (a contact, a horn, a solid body, the ground's own multiplier).

## The noise floor is emergent, never a constant

A street is loud because there are people and cars on it, which the player can see. **If you find
yourself adding a city-wide "background noise" number, that is the thing this rule exists to stop.**

## Re-measure rather than quote

A measurement in a doc has a shelf life, and a stale one reads exactly like a live one. **When a
number is load-bearing for an argument, take it again.**
