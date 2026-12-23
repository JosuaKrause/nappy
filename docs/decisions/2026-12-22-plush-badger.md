# plush-badger — Whoever walks in the events is bumped into · 2026-12-22

plush-badger's half outside the parks. The parks' people, children and benches are its other half and stay in the entry, with day 12's officers and the crash's onlookers.

**The player's words**, direct quote: "another thing some people (eg park people / kids / etc.) don't have a collision. they should the same way pedestrians have if they're walking around or blocking the player if they're stationary -- same with benches" (inbox #2669 in fluffy-panda)

**Everybody drawn outside the parks**, walked into at their middle by `tests/probes/plush_badger_everybody_has_a_body.gd` on `main` at 05fce8c45 and with this change. "Nearest" is how near her middle came to theirs.

| Who | Does | Before | Now |
|---|---|---|---|
| the neighbor; the man who shouts; the man with his dog; the schoolchildren; the robber and the policeman who run past; the talking mother after her talk | walk | walked through, nearest 0.5 to 2 px, costs nothing of its own | bumped into, nearest about 11 px, one startle a contact |
| the unmarked van's man who is after a passer-by | walks and runs | walked through | bumped into (by his row's data; not walked into by the probe) |
| the street musician, the man with the leaf blower, both poster crews | stand | solid, stopped 33 px from their middle | the same |
| the café's guests, the market stall, the food cart, the workers of the road works and of the repair van, the protest | sit or stand in a scene | solid with the scene, 36 to 77 px | the same |
| the man at the checkpoint post, the guards at a roadblock and in a hut | stand | solid with their barrier; the post and the hut hold her | the same |
| the cyclist, the firefight, the robbers, the guards and policemen who come for her, the masked man | come for her or stand in a fight | touching them ends the day | the same |
| the patrol car's man who stops her | runs at her | his catch is a stop | the same |
| the two onlookers of the crash | stand | walked through: only the two cars are solid | **the same, left in the entry** |
| day 12's officers and those they lead out | walk and stand | walked through | **the same, left in the entry** |

The list of who stands with what is read from the rows; the escape and the first days' lessons put out the same rows and draw nobody of their own. No fixture of a street is a person. **A walker of the crowd** walks round whoever has a solid body by its tiles, gives way to everybody under way, and walks through a person who stands still for a moment (inbox #905 in freckled-moose). That is as it was: the player's words here are about her, and those of #905 about the crowd.

**Built.** `BodySpec.walked_into()` says that a row's figure walks and is no danger to touch, and `EventBump` is what then happens; `Bump` is the crowd's own rule for a contact and its direction, taken out of `Crowd._bump()` and used by both. `EventDef.validate()` refuses it on a row that is solid, ends the day, is a flock or stands. `tests/test_events_solid.gd` fails for a new row that walks and does not say it.

**How far aside he goes, and how he comes back.** A walker of the crowd is the measure: it steps aside one distance (`Tuning.BUMP_STEP_ASIDE`, 32 px) inside its footway and walks back. Whoever walks in the events goes no further off his way, never onto more of a road than his way is on, and walks back at `LaneMover.STEER_SPEED`. Where the ground beside his way ends, at a corner, a curb or a wall, his way waits while he comes back to it. At the bound, or once he has had to come back, he is moved no more until she is clear of him. A first form without the bound, measured by the review with the real stroller and the keys held toward the man who shouts, pushed him 213 px across the street for one bump and put him back in one tick, and the neighbor missed the station's door in 5 of 10 walks in which she pushed him. How the startle fades is one function for both, `Bump.startle_left()`.

**Measured.**
- 20 cities on days 1, 4, 8 and 13, a minute along the home's sidewalk each (`tests/probes/plush_badger_bumps_on_a_walk.gd`, without the crowd): 14 bumps in 80 walks, all with the man who shouts, and none in the first five seconds at her door.
- What a day places, row by row, over 18 cities on days 1 to 14 (`tests/probes/placement_rows.gd`): the same in every line as on `main` as it stood before 0b5884bd6, 1068 of them. No place of the day is asked about this change: it adds nothing solid, so every way and every tile she reaches is as it was.

**Leaned on** (`tests/probes/plush_badger_leaned_on.gd`, 5 cities, a stand-in for her who keeps walking at his middle for five seconds or all the way, from behind him and from his side; the neighbor, the man with the dog, the man who shouts, the schoolchildren and the running pair): off his way at most 32 px in every walk, no tick on a road his way was not on, back on his way at most 3.6 s after her last touch, and the neighbor at the station's door in all 20 walks in which he was leaned on, as in the 5 with nobody near. With the real stroller and the keys held (2 cities): 0 to 2 bumps, at most 5.2 px in one tick. A walker of the crowd under the same keys, at its slowest and its fastest pace: 5 and 1 bumps, 12 px aside, up to 8.1 px in one tick.

The talking mother, leaned on the same ways as she leaves after her talk, steps 32 px aside, moves at most 7.7 px more than her own step in a tick, takes one or two bumps and is gone at the same time as with nobody near. The unmarked van's man, leaned on from when he gets out, takes his passer-by in every walk and goes back in at the van's door: after 2.2 s alone, 2.3 s leaned on from his side and 3.1 s from behind, at most 32 px off the ground he covers alone and never on a road it did not cover.

**The lesson of day 1** (the man with the dog, who comes toward her), measured in the running game without a window on a seed whose street runs down and one whose runs up; the figures are the top of the meter's bar in points, `main` at 9f534b2ae in brackets.

| She | up | down |
|---|---|---|
| walks on | 24.7 (18.0) | 24.7 (17.9) |
| crosses 0.5 s after the thought | 0 | 0 |
| crosses 1.0 s after | 0, no bump; she misses him by 38 px between middles (a contact begins at 14) | 0, no bump; 77 px |
| crosses 1.3 s after | 10.2 with a bump (6.2) | 0 |
| crosses 1.5 s after | 16.9 with a bump (11.2) | 2.7 (2.7) |

**Decided here, open to overturning:**
- **Whoever walks is never solid.** On a sidewalk two tiles wide a body that moves holds her against a wall (`docs/EVENTS.md`, "Solid things are solid"). He steps aside, and where there is no ground for it, at a wall or at the curb, he walks on and only she is pushed. Off the curb he would hold up the cars.
- **Walking on in the lesson of day 1 costs about 7 points more than without the bodies**, since the man with the dog is now somebody she bumps into. This is kept, on the orchestrator's pick: she has been told to cross, and crossing within a second of the thought costs nothing, up or down.
- **The cost is the crowd's bump**, one a contact, on top of what the row's noise costs. A pass that touches nobody costs what it did, so `docs/COSTS.md` does not move.
- **The schoolchildren are one contact**, however many of them touch her on the way past. The ones behind step aside after the first.
- **The talking mother is bumped into only once she has talked**: before that she stops her from further away.
- **Animals are run past**: the loose dog, the cat and the mouse. The player's words name people.
- **He is bumped on his way off too**, a person who leaves being drawn like any other.

**Rejected:** a solid body that steps back when it meets her, which needs a check of its own at every wall; and a push by the event onto her alone, which looks as if he were made of stone.
