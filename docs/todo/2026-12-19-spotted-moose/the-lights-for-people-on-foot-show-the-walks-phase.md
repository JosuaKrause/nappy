# The lights for people on foot show the walk's phase

**Step 6 of the plan** (sections 1.2 and 2.3). **She sees:** the lights for people on foot at the main road's crossings, four to a crossing, showing green while the walk over the main road is open to walkers and red otherwise, dark in the blackout.

**The player's words:** "I like the new additions (pedestrian traffic light for the main road, street lights, etc) we need to be careful about placing them" (inbox #2445 in plush-yak); at the main road's crossings only.

**What it is:** the lights stand at both ends of each of the two walks over the main road, beside the walk, facing the walker, 54 px high, with no body. Rule 5 (8 px kept from every foot) begins for the main road's lights here: today's traffic lights are refused nothing until this step.

**Files:** `traffic_light.gd`, `traffic_light_drawer.gd`, `fixture_kinds.gd`. Each light casts the shadow `walk_<way>` of `art/illustrated/long-shadows/`, one for all its states, through `GroundShadow.cast_picture()` called from `traffic_light.gd` in place of an oval, as the traffic light does (`tools/decisions.sh leafy-alpaca`); the lit figure is in the picture, so nothing paints it. **Waits for:** nothing. **crowd-traffic**, **cues** and **godot** govern the files.

**Checks:** a figure green while the walk is open to walkers and red otherwise, dark in the blackout; the day's count beside main with rule 5 on for the eight poles of a crossing of the main road. Shown: a crossing of the main road with its eight poles.
