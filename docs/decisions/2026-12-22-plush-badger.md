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

**Measured.**
- 20 cities on days 1, 4, 8 and 13, a minute along the home's sidewalk each (`tests/probes/plush_badger_bumps_on_a_walk.gd`, without the crowd): 14 bumps in 80 walks, all with the man who shouts, and none in the first five seconds at her door.
- What a day places, row by row, over 18 cities on days 1 to 14 (`tests/probes/placement_rows.gd`): the same in every line as on `main`, 1068 of them. No place of the day is asked about this change: it adds nothing solid, so every way and every tile she reaches is as it was.

**Decided here, open to overturning:**
- **Whoever walks is never solid.** On a sidewalk two tiles wide a body that moves holds her against a wall (`docs/EVENTS.md`, "Solid things are solid"). He steps aside, and where there is no ground for it, at a wall or at the curb, he walks on and only she is pushed. Off the curb he would hold up the cars.
- **The cost is the crowd's bump**, one a contact, on top of what the row's noise costs. A pass that touches nobody costs what it did, so `docs/COSTS.md` does not move.
- **The schoolchildren are one contact**, however many of them touch her on the way past. The ones behind step aside after the first.
- **The talking mother is bumped into only once she has talked**: before that she stops her from further away.
- **Animals are run past**: the loose dog, the cat and the mouse. The player's words name people.
- **He is bumped on his way off too**, a person who leaves being drawn like any other.

**Rejected:** a solid body that steps back when it meets her, which needs a check of its own at every wall; and a push by the event onto her alone, which looks as if he were made of stone.
