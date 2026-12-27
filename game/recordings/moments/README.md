# The signs the moments are told by

[moments.tsv](../moments.tsv) lists the moments the recorded walks have to meet, [walks.tsv](../walks.tsv) the walks.
`count.gd` reads a run of the old game, `signs.gd` says what a reading comes to, and `count.sh --help` says how to ask.
A sign is wrong when something else in the old game makes it true as well: the walk then says it holds a moment
that is not on it.

**How far each sign is held.** Those of steps 1 and 2 were gone through as a whole: below stands for each what it
reads and what else could make it true. Each such case that one step can show is one of the cases in `not_by` that
`count.sh check` tries; those that take two steps (put down anew, a new morning, out of sight for a while) are told by
what `count.gd` keeps from the step before, and only the walks hold them.
**Those of steps 3 to 5 were each held to one case only.** Whoever records the walks of a step goes through that
step's signs in the same way just before, adds them here, and counts that step's walks again.

## Steps 1 and 2, sign by sign

A car, a walker or somebody in a park is read only where he is in her sight, or she hears or touches him.
"Nothing" means that the old game has no second way to it.

### Her and the closed streets

| Moment | The sign reads | What else could make it true, and what tells it apart |
|---|---|---|
| `her_walks` | her own step covered ground, by her keys, at a walk | a shove moves her, or she is held or led: the step itself is measured, without the shove, and one held or led does not count |
| `her_stands` | nothing pressed, no speed, no ground covered | a hold, or a wall she pushes against: neither counts; nor does one a shove still moves |
| `her_runs` | the same as a walk, faster than a walk | being led fast, or the run key against a wall: neither covers ground of her own |
| `her_slides_building` | she pushes into a building and goes on, at least 10 degrees off the way she pushes, for 8 steps in a row | the last step before she stands square against it, a turn beside a wall (7 steps), a wall she only walks along: the angle, the count and the push tell them |
| `her_slides_thing` | the same along anything else that stands | an event's body, and the walls round the map: each has a name of its own |
| `her_blocked_building` | she pushes into a building and covers nothing | a hold; another body that stops her while she stands beside the building: the push has to go into the one that is named |
| `her_blocked_thing` | the same against anything else that stands | the same, and the walls round the map |
| `her_shoved` | a shove is on her and moves her | a shove against a wall, which leaves her on her line: the ground covered beyond her own step is measured |
| `her_alert_soon` | the mark over her head as it is drawn | nothing: whoever raises it, it is this mark |
| `her_crosses_road` | her own step from a tile that is no road onto one that is, a crosswalk among them | a day that begins on a road, a door that puts her on one: no step of hers leads there |
| `her_reaches_calm` | her own step from other ground onto calm ground | a day that begins on calm ground, and the log's line of where the baby settled |
| `her_on_sidewalk`, `her_on_road`, `her_on_crossing`, `her_on_park`, `her_on_square`, `her_on_alley`, `her_on_playground`, `her_on_home`, `her_on_forest`, `her_on_quiet_square`, `her_on_courtyard` | the tile under her after a step of her own | standing there, or being shoved or led over it: no step of her own |
| `closure_roadworks`, `closure_fallen_tree`, `closure_accident`, `closure_cordoned_off`, `closure_collapsed`, `closure_crane` | some of the ground a barrier of that closing stands on is in view | the log's line, which comes within 200 px whether it is in view or not |

### The baby

| Moment | The sign reads | What else could make it true, and what tells it apart |
|---|---|---|
| `baby_awake` | its state | nothing |
| `baby_asleep` | asleep, and awake a step ago | put to sleep before the walk, as the escape and a recipe do: there was no step before |
| `baby_woken` | awake, and asleep a step ago | the next morning, or crying: neither is a waking on the walk |
| `baby_crying` | its state, and the signal that it changed to it | nothing: only a full meter makes it cry; a day lost to something else leaves it as it was |
| `baby_unsettled` | the cue over the pram | nothing |
| `baby_nearly_crying` | the cue, while it does not cry | crying itself, which has the same cue |
| `baby_stirring` | the cue | nothing |
| `baby_stall_too_excited` | the reason the game gives | nothing: it is asked first, and sleep stands whatever she does |
| `baby_stall_standing` | the reason, and less sleep than a step ago | no sleep to lose, and somebody who holds her |
| `baby_stall_running` | the reason | nothing: it is the speed she has, not the key |
| `baby_fed_by_running_or_alley` | what she herself put on the meter in this step | what she put on it some seconds ago, which the game keeps for a while; what others feed is counted apart |
| `baby_soothed_in_park` | awake, on calm ground, the meter lower than a step ago | the fall off calm ground; a new day's empty meter is not compared with the last one's |

### Cars

| Moment | The sign reads | What else could make it true, and what tells it apart |
|---|---|---|
| `car_near` | in her sight, and it moves | a car that stands, and one only heard |
| `car_brakes_for_her` | it stops for her, goes slower than a step ago, and nothing else asks more of it | a car that stops for a light, a gate, a crosswalk or the one ahead while she is on its way too; one that has seen her and is still too far to brake |
| `car_passes_without_braking` | within 128 px, fast, going away from her, no slower than a step ago, never having stopped for her | a car that still comes and then brakes; one that stopped for her and drives on; one that brakes for something else |
| `car_stands` | its speed | nothing: whatever it stands for |
| `car_waits_for_people` | somebody of the crowd on the crosswalk is what lets it go slowest | a red light, and she herself on the road |
| `car_waits_at_red` | the light is what lets it go slowest | a car ahead of it, before the light |
| `car_turns` | on the arc of a turn | the arc on which it turns round |
| `car_turns_round` | the other way along the same street within a step | a car put down anew: it is further away than it can drive |
| `car_gives_way` | the junction is what lets it go slowest | a red light, people on the crosswalk, and she herself on the crosswalk beyond |
| `car_waits_at_gate` | the gate is what lets it go slowest | she herself before it |
| `car_queues` | a standing car is where the gap ahead of it ends | the gap kept free for a car that turns into the lane: nobody stands there |
| `car_horn` | the signal | nothing: only the crowd's cars send it, and once a horn |
| `car_comes_in` | put down anew out of her sight, and now in it | one put down in her sight, one only heard, and a new morning, when everybody is put down |

### Walkers and the people of the parks

| Moment | The sign reads | What else could make it true, and what tells it apart |
|---|---|---|
| `walker_near` | in her sight | one only heard, and one inside a hut, who is not drawn |
| `walker_close` | within 40 px | one inside a hut |
| `walker_bumped` | a walker of the crowd she touches and did not a step ago | the signal and the log's line come for the figure of an event too, such as a dog walker |
| `walker_stands` | no speed, and no ground covered | one who has no speed and is pushed or steers to his line |
| `walker_waits_at_curb` | he has a place at the curb and his step covers nothing | one who walks up to it or steps back from it to let somebody by |
| `walker_steps_aside` | he moves over, and it is for her | the same for the figure of an event; going round a body; one who cannot move |
| `walker_hurries` | he hurries, and it is for her | the same for the figure of an event; one held at the curb or a hut, whose hurry waits |
| `walker_lets_her_by` | he stands for her | the same for the figure of an event; one who stands at the curb or in a hut's queue anyhow |
| `walker_detours` | he goes round a body and moves | the step aside, which has a clock; one who stands before it |
| `walker_way_shut` | the other way along the same street within a step | a walker put down anew, and one who will not go through a door though he could |
| `walker_startled` | his mark | nothing: only her bump startles a walker, a horn startles the car |
| `walker_door_waits` | he has a place in the queue and stands | one who still walks up to it |
| `walker_door_inside` | his state at the hut | nothing |
| `walker_door_emerges` | his state at the hut | nothing |
| `walker_comes_in` | put down anew out of her sight, and now in it | as for a car, and one a hut lets out |
| `park_sitting`, `park_standing`, `park_child`, `park_child_swinging`, `park_child_pushing` | who was put there, in view | one who got up and went: the bench and the swing stay |
| `park_moves` | their clock has gone on since the step before, both in view | one who moved while she looked elsewhere, and a swing that swings out with nobody on it |

**For whom a walker makes way the game does not say.** The sign takes it for her where she touches him, or where she
comes toward him within his notice and no figure of an event is that near to him. Where both are, it stays silent.

## What is known of the signs of steps 3 to 5

These say too much or too early. Each is mended before its step is recorded.

| Step | Moment | What is loose |
|---|---|---|
| 3 | `does_barrier_post` | said as the guard's warning goes up, before he walks: on `escape-tunnel` he walks 53 steps later |
| 3 | `does_grab_holding` | also comes by a line of the log that is written out of her sight |
| 3 | `baby_fed_by_event` | she is in the event's field and the meter is fed, by whomever: a walker beside her does too |
| 4 | `closure_park_closed` | the log's line, which comes within 200 px whether it is in view or not |

**The edge of the city** stops her as well, and no moment names it; the counter says `her:blocked edge`.
