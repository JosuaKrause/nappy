# tall-chipmunk — The three scripted scenes that failed their own checks are brought up to date · 2026-12-26


The entry's own scene is `scene-recipes/trailer-park-circle.json`; `fire-truck.json` and `trailer-dog.json` failed their checks beside it and are part of the same record. Each scene went out of date by a change to the game, so each is given a new place or time and keeps its checks. No fault of the game was found.

**What had failed, and since when**, found by running the one recipe at earlier commits:

| Scene | Failing check | First failing commit | What changed in the game |
|---|---|---|---|
| `trailer-park-circle.json` | she ends the circle within 10 px of the point | 477fdabd6, the playground (#2755) | the park's things stand in her way on the circle's first leg, and she ends about 24 px off |
| `trailer-dog.json` | `left_walk_2` is moving at the dog's charge | 8016c7142, leafy-magpie (#2766) | a walker looks before the first step onto a road, so this one waits at the curb |
| `fire-truck.json` | the engine is in the picture | 35be4be6e, the fire truck at real size (#2796) | the engine comes along the street from the west and parks in the lane it comes down, the far one from the fire |

**What each scene is now.**

- **The park circle** starts 172 px west of where it started, on a part of the same park where the whole circle is free of solids, and its last check is the same 160 px east of the new start, within the same 10 px. The walk is unchanged. The camera's zoom is 2.1 in place of 2.4: the camera trails her by up to 42 px on the way north, which at 2.4 carries the top of her head out of the picture. Over the trailer's cut of the shot, looked at every tenth of a second, no tree stands over her or the pram and both stay inside the picture ([the clip](../evidence/tall-chipmunk-the-park-circle-in-view-2026-12-26/)). The shot shows the same kind of place: lawn, trees, paths, benches and flower beds, and neither the playground nor the bare ground outside the scene.
- **The dog** puts `left_walk_2` at y 3290 in place of 3324, a few px onto the crosswalk, where a scene's walker is on his way over. Walkers of the shot pass through one another on the crossing here and there, as two others of them do.
- **The fire truck** walks `2.07w1.4p2.37n2.1s`: she stands until the engine has driven into view, retreats north, and comes back further south than before. The engine is asked for in the picture at tick 78, as before, and moving at tick 103, and it is asked to stand at the place it parks, `parked`, with the same 24 px. At the capture moment the long engine is cut by the picture's left edge.

**Rejected.**

- **Changing the park, the crowd or the truck.** Each is what the player asked for or a recorded reading of it.
- **Writing the park circle's walk anew round the things in its way.** A start where the walk as written is clean keeps the shot's timing and every check on it.
- **The first clean start found near the park's north side**: its picture showed the ground outside the scene.
- **A start clean of solids that was only looked at in a few stills**: between the stills, she walked behind a column of trees for almost a second. A scene that is filmed is looked at over its whole cut.
- **Leaving the park circle's start and widening its 10 px**, and **moving a check to an earlier tick**: weaker checks.

**Why nothing was red.** No suite and no CI job plays a scene of full or bounded extent to its end: `tests/test_scene_recipe_lifecycle.gd` boots every recipe and leaves it before its checks, and `tests/test_scene_recipe_stretch_crowd.gd` plays the stretch scenes only. `tools/scene-recipes.sh` ran them all by hand and stopped at the first that failed. It now plays every scene and names the failed ones at the end, and **verify** says which changes owe that run. A CI job was not added: the run takes minutes, and a hand run is enough.

**Still open**, elsewhere: `trailer-city.json` runs longer than the 90 seconds the tool allows a scene on a loaded machine and passes with more time (sunny-lark).
