# golden-bunny — A chase never stands running against something shut · 2026-12-22

"I saw a dog stuck behind a barrier trying to run to me" (inbox #2666 in fluffy-panda). It also builds misty-koala's
open-way half for the charging dog, after "when placing something ahead of the player it should take possible paths into
account" (inbox #2481 in cozy-puffin).

## Which dog it was

**The one sent at her from off screen.** Its place was asked only for being open and out of sight, so four in ten stood
behind something shut. The dog that waits on the map notices her only along a clear line and was never held in 247 chases.
The loose dog runs a route cut where it is shut, so it turns away there and does not run against it.

## What was built

- **The place** (`PendingWarning.along_her_heading()`): the first place it may stand on counts only where its way straight
  to her is open (`SpawnSiting.comes_to_her()`, the cyclist's question of the same navigator). With none it is owed and
  asked again as she walks on.
- **The chase** (`EventPursuit`), for everyone who chases: no ground made for half a second and it looks for a way round
  (`ChaseWay`, swept a slice a frame) and takes it. No way, and after about a second it stops, faces her for 1.2 s and
  turns away; it emits nothing from then on. She has not outrun it, so the count is `-outlasted`.
- **A held lunge** (within its stand-off, a wall between them) keeps its own rule while a way round is open, and ends where
  there is none.

## Measured

Main and this change, `tests/probes/misty_koala_chases_held.gd`. Held is a chaser that keeps less than a quarter of its step.

| Whole days, nothing forced, 40 city-days | main | now |
|---|---|---|
| chases by a dog | 21 | 22 |
| held longer than 1.2 s | 8 | 0 |
| longest held | 27.3 s | 0.65 s |

| Dog sent at 400 places on sidewalks, 20 cities, 10 s each | main | now |
|---|---|---|
| has a place | 397 | 234 |
| of those, its way to her shut | 175 | 0 |
| held longer than 1.2 s | 118 | 0 |

A single ask is refused more often, and is asked again as she walks, so the days hold as many chases. The tick on whole days:
median 1.2 to 1.6 ms on main and 1.2 to 2.0 ms now, p95 2.6 to 3.0 and 2.3 to 4.0, on a machine whose load moved as much. No
cap on asks in one tick was needed: a sent dog asks one way, and a sweep is 500 tiles a frame.

## Decided without the player

- **A way round is taken however long it is.** The entry says both that a chaser goes round and that "a way that is open but
  long is no reason to stop"; the brief said a short way. A limit would let a walker shake a dog off at any long wall, against
  "No pursuer gives up on a walker". The cost: a dog may leave her view and come back from another side with no new warning, as
  the roadblock's guard does. In a city nearly every place has a way round, so the staring is seldom seen.
- **The barking** is the dog's alert pose; no sound and no bark drawn.

## Rejected

- **Giving up at every barrier**: a walker would lose a dog at each corner.
- **`Navigator.path()` for the way**: one search of up to 4096 tiles in a single tick, where `ChaseWay` spreads it.

## Left

Half (b) of misty-koala (the place kept from the badge on) and its list of rows still to read, the fire engine among them.
