# misty-koala — Nobody is sent at her from behind something shut, and a badge once up brings him · 2026-12-23

The player's words, three times: "the biker shouldn't get placed that way to begin with. when placing something ahead of the player it should take possible paths into account. (the areas behind) blocked off streets should not be considered for placement" (inbox #2481 in cozy-puffin); "I saw a dog stuck behind a barrier trying to run to me" (inbox #2666 in fluffy-panda); "this is a spawning issue not a dog pathing issue" and "you saved that bug report before" (inbox #2709). This is the open-way half of misty-koala for everything that is not a row down her sidewalk (the record merry-owl) or the charging dog (the record golden-bunny).

## Everything created near her, ahead of her or at her

| what she meets | what places it | is its way to her asked |
|---|---|---|
| cyclist (badge) | `EventsAhead._warn_down_her_line()`, `PendingWarning.down_her_line()` | yes, `SpawnSiting.comes_to_her()` (merry-owl) |
| loose dog, schoolchildren, street chase, sent dog walker | `EventDirector._toward_her()`, the same search | yes (merry-owl) |
| charging dog, and day 3's lesson dog (badge) | `EventsAhead._warn_down_her_heading()` | yes (golden-bunny) |
| patrol car, army convoy, day 13's column, unmarked van | `EventDirector.leg_in_the_lane()`, `PendingWarning.in_its_lane()` | yes: the road it is created on is one a car may drive (`WayOn.driven()`) |
| fire engine (badge) | `EventSpawner._summon_the_sighted_row()`, `PendingWarning.on_its_route()` | **now**: its way to the fire's kerb |
| a task's robber or van guard, day 13's guard sent from out of her view (badge) | `ResistanceDirector._send_at_her()`, `SpawnSiting` | **now**: a clear run at her, or his own chase reaching her across a front door's street; no start stands in without one |
| a torn poster's pursuer (badge) | `EventsAhead.send_a_pursuer()`, `SpawnSiting.start_out_of_sight()` | **now**, the same |
| the men out of a patrol car or a van | `EventsAhead.let_the_officers_out()` | **now**: the first door with a clear way to her |
| the checkpoint's guard | `CheckpointController._set_a_guard_on_her()` | not asked, see below |
| day 13's guard set on her in her view; a roadblock's posted guard | `EventInstance.notice_her_at()`, his post | not placed: he comes round by a way of his own (`ChaseWay`) |
| the dog and the men who wait on the map | the dawn and the units | their chase starts only on a notice along a clear line (`EventPursuit`) |
| cats and birds, things that stand still | the units | not sent at her |

## What was built

- **No start without an open way.** `SpawnSiting.start_out_of_sight()` answers none where no start has one, where it had taken the first legal one. With none, no badge goes up and he is owed (`WarningBoard`): asked again a second later at the soonest, once she has walked a tile, until the day ends.
- **The place is chosen at the badge and held** (`PendingWarning.held_start()`, `EventSpawner._on_its_road()`). He is created there when the badge ends, though she has turned or something has shut since; the chase takes its own short way round. Where she has walked it into sight he is created further along the same line, just out of sight; where that line is shut, at a start asked again; failing that on the nearest legal ground out of her sight. The fire engine's road is asked to be open for as much further up as her view can come meanwhile.
- **A vehicle's man gets out at the first door with a clear way to her.**

## Measured

`tests/probes/misty_koala_chases_held.gd`, 20 generated cities; golden-bunny's change touches the dog alone, so its build and main answer alike for these.

**Where each would start** (`MISTY_KOALA_MODE=starts`, 20 sidewalk places a city), before and after:

| | asked | no place, before -> after | something shut on its way, before -> after |
|---|---|---|---|
| poster's pursuer | 400 | 2 -> 21 | 28 -> 1 |
| fire engine | 300 | 0 -> 44 | 35 -> 0 |
| day 13's column | 400 | 26 (unchanged) | 0 |

The one left shut is a body on her own tile, which a chaser's run ends at and so does not ask about.

**No task's trap is lost** (`GRASSY_GOOSE_LATE=1 tests/probes/grassy_goose_target_traps.gd`, 30 cities, the five kinds of target, her walking off afterwards): all 150 traps came. His badge was up at once in 141, and 1 to 3 s later in the other 9. A trap she stands still on is asked again once she has walked a tile.

**Each badge run to its end** (`MISTY_KOALA_MODE=badges`, her running toward the place, away or across while it is up):

| | badges | down with nobody | started where the badge chose / further along the same line / elsewhere |
|---|---|---|---|
| poster's pursuer | 393 | 0 | 196 / 174 / 23 |
| fire engine | 264 | 0 | on its road every time |

**Whole days** (`MISTY_KOALA_MODE=days`, nothing forced, her walking the main road), how often each kind started, main -> here: loose dog 34 -> 34, dog walker sent ahead 46 -> 45, patrol car 24 -> 25, cyclist 14 -> 14, charging dog 13 -> 12 (and its lesson 2 -> 2), schoolchildren 4 -> 4, street chase 2 -> 2. Started with something shut on the way: 1 -> 0 (a charging dog, golden-bunny's). That walker tears no poster and does no task, which the two probes above and below cover.


## Tried and not kept

- **Asking a chaser's start the question a passer is asked** (`SpawnSiting.comes_to_her()`): it counts a solid on her own tile, so every start was refused while she stood at the van.
- **Asking the search again when the badge ends**, as before: a start that had shut by then took the badge down with nobody, and one that had not could move him to another side.
- **Asking the line to run on open past a chaser's start before his badge goes up**, as the charging dog's is: it refuses starts all day for a case that comes only when she runs at the place, which the steps after it answer.

## Picks, open to the player's overturn

- **He starts where the badge said, even where she has since run round a corner**, so his straight run at her is not clear as he is created: 26 of 393 forced sends with her running all through the badge. With her then standing, 22 reached her and 4 gave up, as a chaser does who has no short way round in her view.
- **The fire engine's badge is refused more often**, 44 of 300 asks where 5 would be with only the chosen point asked: its road is asked open for as much further up as she could bring her view, since without that 17 of 291 forced engines were created behind something shut. It calls again while she keeps the fire in sight.
- **The checkpoint's guard is left as he is.** 2 of 158 forced crossings (she running on and turning under his warning) created him with no straight line to her, and both times he reached her standing.
