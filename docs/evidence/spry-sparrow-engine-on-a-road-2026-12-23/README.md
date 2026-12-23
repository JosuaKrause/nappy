# spry-sparrow: the fire engine on a road

Two stills of one city (seed 15), day 3, 2.6 seconds after the burning building is first seen.

- `before.png`: the branch with its two new checks switched off (`RowGround._is_a_fire_by_paving()` answering false, `RoadToAStop.short_of_paving()` answering the road whole), which is what the game did without them: the fire catches on a house front along a pedestrian street, and the engine drives up the paving to it.
- `now.png`: the branch as it is: in the same city the fire catches on a front of a street with a road, and the engine drives up the road.

The two fire places are where the probe `tests/probes/spry_sparrow_engine_road.gd` found the day's fire sited on her walk in this city, without and with the checks. Each scene is then staged by hand: she stands 200px east of the fire, nothing else is placed. So the stills show where the engine drives, and nothing about how she comes to the fire or where the fire is likely to catch.

Source revision: commit 70dd2347d1b77000899c5c3d98411253f87b2837 of branch `feature-spry-sparrow-the-engine-stays-on-a-road`.

Command, one for each scene file:

```sh
tools/shot.sh before.png 2.6 --recipe before-scene.json --recipe-mode scripted --player-view --no-save
```

The recipe seed (11) is the run's; the city's is `city.context_seed` (15).
