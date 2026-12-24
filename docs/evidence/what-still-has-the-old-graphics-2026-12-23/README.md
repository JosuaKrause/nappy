# What in the game still has the old graphics

**Why:** the player wants what still has the old graphics converted before more kinds of things that have their model: "a lot of elements in the game have still the old graphics -- maybe let's focus on converting those first before going horizontal. for example the playground is still a super primitive drawing" (inbox #2736). After playing day 1 they named what comes first: "almost all of the stree blockers (market stall, restaurant, dumpster, etc.) that come up in the tutorial don't read as blocking the sidewalk. we need to properly model them and size them like we did with the van and construction" (inbox #2736). Of the end of it: "in the end nothing in the game should be flat -- everything should have a blender model for it", and of this list: "I think you forgot the whole escape in your list of things to model" (inbox #2736), which has a group, a sheet and a step of its own.

**Where:** the game at `6f12e9db4377d46fa378e4315d93255f8a1fe5b1`; the open pull requests as they stood on 2026-12-23.

**Claim:** everything the game draws on days 1 to 14, in the escape and on its screens that is not rendered from a model. **Limits:** the list comes from `assets/atlases/membership.json`, `docs/GRAPHICS.md` and the code that names each picture, not from watching every scene; every name in the membership file was gone through. "In no plan until now" means that no entry of the queue names a new model for it.

## The sheets

Cut from the game's own pages, at the size on the screen; the escape's sheet is one and a half times that. The dot is the state: green, modelled and waiting to go in; blue, being built now; yellow, agreed or planned and not modelled; red, in no plan until now; gray, a sign or symbol, which stays as it is at the player's word. The water of the south has no picture file, so no sheet shows it.

![Streets](old-graphics-1-street.png)
![Vehicles, checkpoints and army](old-graphics-2-vehicles-and-army.png)
![People and animals](old-graphics-3-people-and-animals.png)
![Parks, city and screens](old-graphics-4-parks-city-screens.png)
![The escape](old-graphics-5-escape.png)

## The list

**Seen** is the share of a walk's time with one of them on her screen, on days 1, 3, 5, 8, 11 and 13. **Walks** is on how many of the 60 walks at least one came on the screen. A thing the game sends at her has walks only, since the measurement does not move it. **From day** is the first day the game's table of events gives, or, where it gives none, the first of the six days on which one was met.

### Green: modelled, waiting to go in

| What it is | From day | Seen, % | Walks | Files | Waits in |
|---|---|---|---|---|---|
| Street trees, and trees of squares, courtyards and woods | 1 | 9 8 8 6 9 6 | 55 | `art/props/tree_{a,b}` | spotted-moose steps 16 to 18, minty-ibis (squares, woods) |
| Bed under a street tree | 1 | as the trees | | `art/props/tree_pit` | the grate is in `park-things/pit.png` |
| Delivery van | 1 | 7 5 7 9 4 3 | 52 | `art/events/delivery_van*` | pull request #2714 |
| Pair of moving vans that shuts a street | 1 | 4 3 4 2 1 2 | 35 | `moving_van*` | #2714 |
| Ice cream truck | 2 | 0 2 3 3 1 2 | 29 | `ice_cream_van*` | #2714 |
| Repair van at an open manhole, and its cones | 2 | 0 3 1 2 2 1 | 23 | `repair_van_sewer*`, `repair_site` | #2714 |
| Burnt-out cars that shut a street | 4 | 0 0 3 2 2 1 | 17 | `burnt_out_car*` | #2714 |
| Truck that backs into a building | 3 | under 1 | 3 | `lorry*` | #2714 |
| Riot van | the night raid | not met | | `riot_van*` | #2714 |
| Crash with its people; crashed cars that shut a street | 2 | 0 2 2 2 1 0 | 25; 4 | `car_accident*`, `art/closures/crashed_car*` | #2342, sunny-trout, golden-pelican step K |
| Fire truck | 3 | day 3 only | | `fire_engine*` | golden-pelican step J, no pull request |
| Unmarked van that takes people | 8 | sent at her | 29 | `unmarked_van*` | step J, no pull request |
| Army truck | 13 | sent at her | 7 | `army_truck*` | step J, no pull request |
| Playground: the swing (the slide, seesaw and sandbox are not in the game) | 1 | under 1 | 19 | `art/props/swing_frame` | minty-ibis, spotted-moose step 19d, no pull request |
| Fountain or statue in a paved square | 1 | under 1 | 5 | `art/props/{fountain,statue}` | minty-ibis (squares), no pull request |
| Roofs with their edges, and what stands on them, the turning fan too | 1 | not counted; on most screens | | `art/buildings/{roof,wall_edge}*`, `art/props/industrial_vent_rotor*`, `art/illustrated/roof-equipment/` | sandy-penguin steps M3 and P, quiet-gecko |

The traffic's cars and taxis are models already, at the old small size; #2713 brings the real size.

### Blue: being built now

| What it is | From day | Seen, % | Walks | Files | Built in |
|---|---|---|---|---|---|
| Market stall | 1 | 9 7 6 5 3 2 | 52 | `stall` | the sidewalk's blockers, stall and restaurant |
| Restaurant tables with their guests | 1 | 18 13 14 14 6 7 | 57 | `cafe_table`, `cafe_sitter_*` | the same |
| Dumpster on the sidewalk | 1 | 3 2 2 1 1 1 | 37 | `skip` | the sidewalk's blockers, dumpster and scaffolding |
| Scaffolding | 1 | 3 2 2 1 1 1 | 35 | `scaffolding` | the same |
| Construction barriers on the sidewalk | 2 | 0 4 7 9 4 4 | 39 | `barrier_segment*`, `barrier_end` | the sidewalk's blockers, with the dumpster and the scaffolding |
| Repair van, cable crew and power crew | 2, with the sewer van | 0 3 1 2 2 1, all crews | 23 | `repair_van_{cable,power}*` | draft #2733 |

The branch of the parks' middles brings a new fountain, statue, beds, bins and lamps into parks. It leaves the playground and the paved squares as they are.

### Yellow: agreed or planned, not modelled

| What it is | From day | Seen, % | Walks | Files | Planned in |
|---|---|---|---|---|---|
| Food cart | 2 | 0 2 5 0 0 0 | 13 | `food_cart*` | sandy-penguin 3.8 |
| Fence round works | 3 | under 1 | 3 | `works_fence*` | sandy-penguin 3.8 |
| Checkpoint hut | 11 | 0 0 0 0 16 13 | 20 | `art/checkpoints/hut_*` | sandy-penguin 3.8 |
| Crane that shuts a street | 13 on these walks | under 1 | 1 | `art/closures/crane_*` | sandy-penguin, the kit |
| Dog walker (the man) | 1 | sent at her | 58 | `person_*` | crisp-chipmunk |
| Mother who stops her to chat | 1 | 2 2 2 4 2 3 | 36 | `chatting_mother_*` | crisp-chipmunk |
| Schoolchildren | 2 | sent at her | 20 | `schoolchild_*` | crisp-chipmunk |
| Neighbor | on his days | not counted | | `neighbor_*` | crisp-chipmunk |
| Passer-by a van's man drags off | 8 | with the van | | `held_passer_by_*` | crisp-chipmunk |
| Grass, sand, forest floor, spoiled parks, mountain, scree, the fence along the city's west and east edges, sea wall with rail and lantern | 1 | not counted | | `art/tiles/`, `art/props/quay_*` | sandy-penguin steps M2, O and R1 |
| Power station | the finale | not counted | | `art/buildings/power_station_*` | sandy-penguin steps M4 and R2 |

### Red: in no plan until now

| What it is | From day | Seen, % | Walks | Files |
|---|---|---|---|---|
| Garbage sacks, single and in piles | 5 | 0 0 3 82 92 92 | 39 | `art/props/garbage_sack*` |
| Litter | 5 | 0 0 28 76 93 95 | 40 | `art/props/litter_*` |
| Man who shouts | 1 | 15 11 14 18 12 12 | 60 | `yeller_*` |
| Man with a leaf blower | 1 | 11 10 15 11 4 10 | 56 | `leaf_blower_*` |
| Roadblock of the police or the army | 8 | 0 0 0 5 9 21 | 27 | `roadblock_*`, `closing_roadblock_{segment,segment_vertical,end}` |
| Boom of a checkpoint | 11 | 0 0 0 0 15 12 | 20 | `art/checkpoints/boom_gate_*` |
| The walked dog | 1 | sent at her | 58 | `dog*` |
| Loose dog; dog that charges | 1; 3 | sent at her | 57; 20 | `dog*`, `charging_dog*` |
| Cat that dashes across | 1 | sent at her | 59 | `cat_*` |
| Pigeons | 1 | 4 4 3 5 3 3 | 44 | `pigeon*` |
| Burst water main | 1 | 4 2 2 2 1 1 | 32 | `burst_water_main*` |
| Post at a pedestrian street | 1 | 1 2 5 2 1 2 | 22 | `art/props/bollard` |
| Barrier and sign of a shut street | 3 on these walks | 0 2 2 1 2 2 | 22 | `art/closures/barrier_*`, `sign_closed` |
| Musician | 2 | 0 2 2 2 1 2 | 26 | `busker_*` |
| Fallen house front | 5 | 0 0 2 1 1 1 | 19 | `collapsed_frontage` |
| Cyclist | 2 | sent at her | 42 | `cyclist*` |
| Loudspeaker mast | 5 | 0 0 1 1 1 1 | 13 | `mast` |
| Mouse in an alley; squirrel | 1 | 1 or less | 23; 14 | `mouse*`, `squirrel_*` |
| Fallen tree, roadworks, fallen wall in a street | 1 | 1 or less | 4 | `fallen_tree*`, `art/closures/{roadworks,rubble,fallen_tree}*` |
| Protesters; barricade | 12; 13 | 1 | 4; 3 | `protester*`, `barricade_pile` |
| Poster crew; police tape and the fence round a shut park | their days | not met or not counted | | `poster_crew*`, `art/closures/{cordon,park}_*` |
| The two gunmen of the firefight | 13 | not met | | `gunman`; the escape places none |
| Rubble before the house that burnt down | 3 | not counted | | `art/events/rubble` |
| Water at the city's south, and its splash on the sea wall | 1 | not counted | | none: shaders draw it flat (`south_water`, `sea_wall_*`). It lies in the world, so it counts |

### The escape

What the escape draws, by name, from `src/interior`, `src/finale` and the escape's rows in the table of events. Only the parent has an entry that asks for the model (golden-magpie, and bouncy-lark for its turning); everything else was in no plan until now. Files without a folder are in `art/interior/`.

| Where | What it is | Files |
|---|---|---|
| All of it | Parent carrying the baby, mother or father, from the front, the back, the side and both diagonals, three steps each | `art/rig/{mother,father}_carrying_*` |
| Hallways and lobby | Wall; wall with a window; the same window lit by a flash outside | `hallway_wall`, `hallway_wall_window`, `hallway_wall_window_flash` |
| | Floor, with its two edges | `hallway_floor_edge_{n,s}` |
| | Wall lamp and chandelier, both dark | `wall_lamp`, `chandelier` |
| | Dead elevator | `lift_door_dead` |
| | Shut apartment door, open doorway, both seen from above | `apartment_threshold`, `open_threshold` |
| | Entrance door, and the furniture piled before it | `entrance_door`, `entrance_barricade` |
| | Ceiling that came down across the top floor | `hallway_rubble` |
| Stairwell | Door | `stairwell_door` |
| | Flights that go up and down to each side, and the block under them | `m158_stair_side_{upper,lower,continue}_{e,w}`, `m158_stair_side_block`, `stair_down` |
| | Landings, which are the plain floor | `stairwell_floor` |
| | Wall of the shaft and its top | `stairwell_segment_backdrop`, `stairwell_shaft_cap_top` |
| | Fire that bars the way: five flat tongues | `art/events/flame` |
| Basement | Brick wall; floor with its two edges | `basement_wall_brick`, `basement_floor`, `basement_floor_edge_{n,s}` |
| | Debris, puddle, rat | `basement_debris`, `puddle`, `rat` |
| | Grate in the floor, and the steam that blows from it | `art/events/steam_grate`, `art/events/steam*` |
| | Mouse, the one of the alleys | `art/events/mouse*` |
| | Emergency exit | `emergency_exit_door` |
| Outside | Crater in one lane, crater across a street | `art/props/impact_crater_{1x1,2x2}` |
| | Barricade and fallen house front, as on the last days | `art/events/barricade_pile`, `art/events/collapsed_frontage` |
| | Tunnel and bridge, the two ways out | `art/props/{tunnel_mouth,bridge_deck}` |

- **No picture draws a rail or a newel.** Files for them, for a landing and for a plain hallway floor lie in `art/interior/`, and no page holds them. A modelled stairwell would bring rails.
- **An explosion has no picture in the street:** it is drawn in its badge at the edge of the screen alone, and what it leaves is the light and the crater. Whether it gets one to see is a new thing to decide.
- **Modelled already:** the masked man and the guards who chase her, and the houses. The burnt-out cars, the unmarked van and the army trucks are in the list above.

### Left as they are

Four things stay without a model, at the player's word. Asked about these four, they said: "those are textures so yeah they don't need models. also agree on the easter egg" and "we can keep it like it is" (inbox #2736). Everything else gets a model.

- **The signs on the screen:** those over her and the baby, the thought bubble with its little signs, and the danger badges at the edge, the escape's explosion and the two of a roadblock (`checkpoint_block`, `closing_roadblock_block`) among them. The mark over a danger, the arrow home and the pointer at the screen's edge are drawn by code; the entry gentle-finch makes them picture files.
- **The buttons, the meters and the title**, with the sign that the game is saved.
- **Chalk marks and sprayed signs**, which are flat paint on a wall in the story too.
- **The pelican on the bicycle**, the easter egg (also inbox #437 in minty-hedgehog).

Light and shadow are no things either: the light a lamp lays on the ground, the shadows, the flash of a gun, and the rings that show a loudspeaker's sound. That is the assistant's reading. The dog's leash is a line drawn by code and goes with the dogs.

## What shuts a way, and which of it has a model

What shuts a sidewalk is the player's first group. Read off the table of what closes a street (`SealPlanner`) and the table of events.

| What it is | Shuts | From day | Model |
|---|---|---|---|
| Market stall; restaurant tables; dumpster with scaffolding across from it | both sidewalks | 1 | being built |
| Delivery van; pair of moving vans | both sidewalks | 1 | yes, #2714 |
| Repair van and its work site | one sidewalk | 2 | yes, #2714 and #2733 |
| Construction barriers on the sidewalk | a sidewalk | 2 | being built |
| Burst water main; works fence; fallen tree | the whole street | 1 | no |
| Crash of two cars | the whole street | 2 | yes, #2342 |
| Burnt-out cars | the whole street | 4 | yes, #2714 |
| Fallen house front | the whole street | 5 | no |
| Barricade | the whole street | 13 | no |
| Barrier and sign, with roadworks, a fallen tree, a crash, a fallen wall or a crane behind | the whole street | 3 on these walks | only the crash |

## The order

This is the order the player was shown on the page of pictures (#2231). **Step 1 is the player's word** (what shuts a sidewalk, those of the tutorial first). The playground was their example of an old drawing, and that the escape belongs on the list is their word too. **That the playground comes second, and the place of everything from step 2 on, is a proposal**, open to their change.

1. **What blocks a sidewalk: market stall, cafe tables with guests, dumpster, scaffolding, construction barriers.** Being built, each as wide as its sidewalk.
2. **Playground, and the fountain and statue in paved squares.** Modelled, and in the game's art. Needs: the parks' middles branch in first, since it changes the same files.
3. **Parked vans and trucks at real size.** Built: #2714, on the traffic's cars, #2713.
4. **What shuts a whole street: fallen tree, crashed cars, burst water main, fence round works, fallen house front, barriers.** The crash has its model (#2342). Needs: one new kit for the rest, with what lies behind a barrier (roadworks, fallen wall, crane).
5. **Street trees and the trees of squares**, with their beds and the woods' trees. Modelled. Needs: the street trees' models made into game pictures, and spotted-moose's steps 16 and 17 (no tree before a door, marks drawn over crowns).
6. **Fire truck, unmarked van, army truck.** Modelled, and in the game's art. Needs: step 3.
7. **Shouting man, man with the leaf blower, dog walker, and all the dogs.** Needs: new figures on the pedestrian's body with its walk, and a first dog for all of them.
8. **Garbage sacks and litter.** Needs: a small new kit; the trash modelled round the bins is a start.
9. **Roofs**, with the new water tower. Modelled. Needs: the models made into game pictures, and the roofs' layout and shadows read from their table.
10. **Roadblocks, checkpoint hut and boom.** Needs: one new kit, on the bodies they have.
11. **The whole escape**, as listed above: the parent carrying the baby, the hallways, the stairwell with its fire, the basement, and outside the craters, the barricades, the tunnel and the bridge, with the gunmen of day 13. Needs: the parent on the modelled parents' bodies, one kit for the house from inside and one for outside; that is three pull requests or more. The fallen house front comes with step 4.
12. **The other people and animals, food cart, grass and sand, mountains, sea wall, the fence at the city's edge, power station**, and whatever else this list has: the other grounds, the water, loudspeaker masts, posts, burnt rubble, police tape and the fence round a shut park. This is several pull requests too.

## How

- `uv run python docs/evidence/what-still-has-the-old-graphics-2026-12-23/sheets.py` makes the sheets from the baked pages (`tools/bake-atlases.sh` first).
- `census.gd` counts. Copy it to `tests/probes/old_graphics_census.gd`, run `tools/test.sh probes/old_graphics_census.gd`, and delete the copy. Its lines are `census.txt`. It walks 10 cities on 6 days, the day's longest route out from her door and home again, and counts a thing while its middle is inside her view. It is a planned day and no played one: how many things were sent at her is higher than in play, since nothing sent stays alive in it, so the tables give only on how many walks one was sent.
