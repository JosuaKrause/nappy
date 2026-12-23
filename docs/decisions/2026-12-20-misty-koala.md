# misty-koala — Nobody is sent at her from behind something shut, and a badge keeps its place while it is a place · 2026-12-23

The player's words, three times: "the biker shouldn't get placed that way to begin with. when placing something ahead of the player it should take possible paths into account. (the areas behind) blocked off streets should not be considered for placement" (inbox #2481 in cozy-puffin); "I saw a dog stuck behind a barrier trying to run to me" (inbox #2666 in fluffy-panda); "this is a spawning issue not a dog pathing issue" and "you saved that bug report before" (inbox #2709). This is the open-way half of misty-koala for everything that is not a row down her sidewalk (the record merry-owl) or the charging dog (the record golden-bunny).

## Everything created near her, ahead of her or at her

| what she meets | what places it | is its way to her asked |
|---|---|---|
| cyclist (badge) | `EventsAhead._warn_down_her_line()`, `PendingWarning.down_her_line()` | yes, `SpawnSiting.comes_to_her()` (merry-owl) |
| loose dog, schoolchildren, street chase, sent dog walker | `EventDirector._toward_her()`, the same search | yes (merry-owl) |
| charging dog, and day 3's lesson dog (badge) | `EventsAhead._warn_down_her_heading()` | yes (golden-bunny) |
| patrol car, army convoy, unmarked van | `EventDirector.leg_in_the_lane()` | yes: the road it is created on is one a car may drive (`WayOn.driven()`) |
| day 13's column (badge) | `ResistanceHappenings._send_the_column()`, `PendingWarning.in_its_lane()` | not asked, measured open: its lane is the main road's own, which nothing closes, and none of 374 columns was shut off from her level or from its road's end |
| fire engine (badge) | `EventSpawner._summon_the_sighted_row()`, `PendingWarning.on_its_route()` | **now**: its way to the fire's kerb |
| a task's robber or van guard, day 13's guard sent from out of her view (badge) | `ResistanceDirector._send_at_her()`, `SpawnSiting` | **now**: a clear run at her, or his own chase reaching her across a front door's street; no start stands in without one |
| a torn poster's pursuer (badge) | `EventsAhead.send_a_pursuer()`, `SpawnSiting.start_out_of_sight()` | **now**, the same |
| the men out of a patrol car or a van | `EventsAhead.let_the_officers_out()` | **now**: the first door with a clear way to her |
| the checkpoint's guard | `CheckpointController._set_a_guard_on_her()` | not asked, see below |
| day 13's guard set on her in her view; a roadblock's posted guard | `EventInstance.notice_her_at()`, his post | not placed: he comes round by a way of his own (`ChaseWay`) |
| the dog and the men who wait on the map | the dawn and the units | their chase starts only on a notice along a clear line (`EventPursuit`) |
| the cat that dashes across her line | the director | not sent at her: its run is cut at what is solid |
| the masked man on the escape's stairs | a planned place (`SetOffWatch`) | not placed near her: he runs his own shaft |
| cats and birds, things that stand still | the units | not sent at her |

## What was built

- **No start without an open way.** `SpawnSiting.start_out_of_sight()` answers none where no start has one, where it had taken the first legal one. With none, no badge goes up and he is owed (`WarningBoard`): asked again a second later at the soonest, once she has walked a tile, until the day ends.
- **The place is chosen at the badge and held while it is a start** (`SpawnSiting.still_stands()`, `EventSpawner._on_its_road()`). He is created there when the badge ends, though she has turned or something has shut since; the chase takes its own short way round. **A place in her view is no place**, nor one from which his run at her now goes through the region's wall or a door: his whole search is asked again from where she is, the one every start uses. With none the badge stays up and asks again each tile she walks, for at most its own length once more (`PendingWarning.tick()`, for every warning); then it comes down and he is owed.
- **The fire engine comes round the next crossing where its street is shut** (`RoadToAStop`), from either side, after both ends of the street. A fire with no road open is asked again a second later at the soonest and a tile on, not each tick (`AskedAgain`, which the owed pursuers wait by too).
- **Day 13's column is owed again** where its badge came down with nobody.
- **A vehicle's man gets out at the first door with a clear way to her**, and where neither has one, as with a raid's van parked on her sidewalk between its doors and her, at the first his own chase comes round to her from.
- **A man a vehicle let out takes a way round up to twice as long as anyone else's** (`EventPursuit.OUT_OF_A_VEHICLE_TIMES`), seen whole by her as every way round he takes is.

## Measured

`tests/probes/misty_koala_chases_held.gd`, 20 generated cities; golden-bunny's change touches the dog alone, so its build and main answer alike for these. The figures are from the city before the blocks of 10 by 12, but where a paragraph says otherwise. On the blocks of 10 by 12 the fires count the same (387, 2, 11), and by a wall or a door on days 10 and 13 there are 1309 badges, 0 made with his run through a body, on a held street or in her view, and 34 down with nobody.

**Where each would start** (`MISTY_KOALA_MODE=starts`, 20 sidewalk places a city), before and after:

| | asked | no place, before -> after | something shut on its way, before -> after |
|---|---|---|---|
| poster's pursuer | 400 | 2 -> 21 | 28 -> 1 |
| fire engine | 300 | 0 -> 14 | 35 -> 0 |
| day 13's column | 400 | 26 (unchanged) | 0 |

The one left shut is a body on her own tile, which a chaser's run ends at and so does not ask about.

**No task's trap is lost** (`GRASSY_GOOSE_LATE=1 tests/probes/grassy_goose_target_traps.gd`, 30 cities, the five kinds of target, her walking off afterwards): all 150 traps came. His badge was up at once in 141, and 1 to 3 s later in the other 9. A trap she stands still on is asked again once she has walked a tile.

**Each badge run to its end** (`MISTY_KOALA_MODE=held`, 20 cities, her running toward the place, away or across while it is up):

| | badges | down with nobody | started where the badge chose / the same way, another place / elsewhere |
|---|---|---|---|
| poster's pursuer | 388 | 2, then owed | 195 / 134 / 57 |
| fire engine | 292 | 0 | on its road every time |

**By a wall or a door** (`MISTY_KOALA_MODE=walls`, days 10 and 13, 20 cities each, her 60 to 420px from a body of the region's wall or a door and running at the place): 1404 badges, 0 made with his run at her through such a body, 0 on a held street or other ground no start may stand on, 0 in her view. 32 came during the second wait, 34 badges came down with nobody and he was owed. With the steps this replaces the review counted 30 of 727 through a body and 90 of 775 on a held street.

**A fire in her view, she wandering for a minute** (`MISTY_KOALA_MODE=fires`, day 3, 20 cities, 400 fires): engine at once 387, later 2 (1 s and 11 s), never 11. With the straight street alone the review counted 56 of 400 refused and 22 never.

**The cyclist** (`MISTY_KOALA_MODE=bikes`, 20 cities, sent as the director sends him, she running toward him, away, across and round a corner): 402 badges, 0 down with nobody, 0 with his way shut.

**The men out of a vehicle** (`MISTY_KOALA_MODE=men`, day 10, 10 cities, she standing): 56 out of patrol cars, 5 with no straight way and all five reached her. 113 out of raids' vans parked on her sidewalk, 82 with no straight way since the van stands between; 4 of them, out of two vans, gave up. The review counted 18 of 224 over 20 other cities, nine vans with both men each, and 26 out of vehicles with the first door he may stand on. Mostly the van's own body blocks them, with a way round wholly in her view and just over what golden-bunny counts as short (13 to 15 tiles against a straight 3 to 7).

**What the longer way round does** (`MISTY_KOALA_MODE=leaves`, days 10 and 12, 8 cities each, on the blocks of 10 by 12, the same men with the short way alone and with twice it). Men out of raids' vans who gave up:

| she | men | the short way | twice it |
|---|---|---|---|
| stands | 259 | 27 | 13 |
| turns corners | 272 | 34 | 30 |
| walks across | 258 | 26 | 26 |
| walks off | 277 | 20 | 20 |

So it halves them where she stands, which is what it is for, and does next to nothing once she walks. Of 185 men out of patrol cars 3 gave up either way. It makes nobody leave her view who did not before: the counts below are the same with both.

**A chaser who leaves her view and comes back** (the same runs, each chase followed for 16 s, the camera's lead swinging as hers does; in view is any of his drawing):

| | chases | left her view | came back | from another side |
|---|---|---|---|---|
| men out of raids' vans | 1066 | 164 | 144 | 0 |
| men out of patrol cars | 185 | 34 | 33 | 0 |
| a torn poster's pursuer | 305 | 0 | 0 | 0 |
| the dog sent down her heading | 230 | 0 | 0 | 0 |
| the dog that waits | 302 | 26 | 0 | 0 |

All who came back did so within 14 degrees of where she last saw them, after half a second out of view in the middle case and 2.1 s at the longest; 56 of the 177 were gone for a second or more. In 4 of the cities on day 10, 41 of 49 left with a hand still up: she walks away from a man who stands out his notice, he goes under the picture's edge, and he comes when it is over. Two of the 177 were on a way round. An earlier run of the same mode, over other places, had one of 1770 chases come back from another side, a raid's man after 1.25 s. **Nothing forced** (`corners`, 36 days walked from home): 21 chases by dogs and checkpoint guards, one dog left her view and came back where it had gone.

**Whole days** (`MISTY_KOALA_MODE=days`, nothing forced, her walking the main road), how often each kind started, main -> here: loose dog 34 -> 34, dog walker sent ahead 46 -> 45, patrol car 24 -> 25, cyclist 14 -> 14, charging dog 13 -> 12 (and its lesson 2 -> 2), schoolchildren 4 -> 4, street chase 2 -> 2. Started with something shut on the way: 1 -> 0 (a charging dog, golden-bunny's). That walker tears no poster and does no task, which the two probes above and below cover.


## Tried and not kept

- **Asking a chaser's start the question a passer is asked** (`SpawnSiting.comes_to_her()`): it counts a solid on her own tile, so every start was refused while she stood at the van.
- **Steps of its own after the held place** (further along the same line, then any legal ground out of sight): they asked fewer rules than a start is held to, so he came through a checkpoint or out of a held street.
- **Asking the search again when the badge ends whatever she did**, as before: a start that had shut by then took the badge down with nobody, and one that had not could move him to another side.
- **Asking the line to run on open past a chaser's start before his badge goes up**, as the charging dog's is: it refuses starts all day for a case that comes only when she runs at the place, which the steps after it answer.

## Picks, open to the player's overturn

- **A man a vehicle let out takes twice the short way**, a patrol car's man too, and whatever blocks him. The plainer alternative is the short way alone, with which twice as many of a raid's men stare at a standing walker over their own van and leave.
- **He starts where the badge said, even where she has since run round a corner**, so his straight run at her is not clear as he is created: 26 of 393 forced sends with her running all through the badge. With her then standing, 22 reached her and 4 gave up, as a chaser does who has no short way round in her view.
- **A fire may burn without its engine** where every road to it is shut as far up as she could bring her view: without asking the road beyond the place, 17 of 291 forced engines were created behind something shut.
- **A badge may be up for a second time its own length** where it has nobody to bring yet, two seconds at the most, before it comes down.
- **The checkpoint's guard is left as he is.** 2 of 158 forced crossings (she running on and turning under his warning) created him with no straight line to her, and both times he reached her standing.

## Open

**A man out of a vehicle whom she walks away from, mostly while his hand is still up, can come back into her view with no badge**: 177 of 1251, all from the side he was last seen on. Both ways to mend it go against the player's words, so neither is built. That he counts as gone once out of view would let a walk end his chase: "pursuers should never (or a long time) stop pursuing if she walks" (inbox #598 in olive-hedgehog). That his badge comes up again would badge a charger who is already in the world: "on-screen don't show a badge but give a warning when the player comes too close" (inbox #1774 in bouncy-owl). His raised hand, which she saw, is that warning.

**What is left of misty-koala is half (b) for the cyclist alone**: his street and sidewalk chosen at the badge and kept when she turns.
