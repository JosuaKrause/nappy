# Odd street width probe

A copy of main at 26f9d0cb7 (git archive, outside the repository) with the one change in odd-street-width.patch: STREET_WIDTH 6 -> 7 on both axes (N's lattice of 7-tile streets; Q's streets running up are the same width). Run: tools/test.sh test_reachability_grid test_generator test_blocks test_routes_lattice test_city_map test_routes_closures_a test_street_network test_city_map_kerb (the filter matched the test_city_map* suites too).

```
-- test_blocks.gd                         34417 ms
-- test_city_map.gd                        7376 ms
-- test_city_map_blocked_segments.gd         22 ms
-- test_city_map_cache.gd                  2539 ms
-- test_city_map_calm_reach.gd               29 ms
-- test_city_map_ground.gd                   34 ms
-- test_city_map_kerb.gd                    578 ms
-- test_city_map_stepping_out.gd           3366 ms
-- test_generator.gd                     158384 ms
-- test_reachability_grid.gd              14507 ms
-- test_routes_closures_a.gd             150721 ms
-- test_routes_lattice.gd                  8055 ms
-- test_street_network.gd                    36 ms
511568 checks, 617 failures
```

Failures, by kind (seeds collapsed):

```
    601 FAIL  test_generator.gd: seed N: alley [P:(..), S: (x,y)] starts on an even tile coordinate
     16 FAIL  test_generator.gd: seed N lot (x,y): the footing [P:(..), S: (x,y)] stands at the centre of the square [P:(..), S: (x,y)]
```

One script error, in test_city_map.gd (_test_a_copy_of_an_authored_scene_map_carries_its_recipe): an authored scene recipe's tiles are a seeded city's, which a new lattice no longer builds.

Read: the reachability grid's two-tile cells stay an exact contraction of the tile graph with odd corridors (test_reachability_grid sweeps flood() against CityMap.walk_field over its seeds, 0 failures), the closures rig and the lattice's route redundancy hold, and the blocks' arcs keep the walkable set. What breaks is the two places that assume every lot starts on an even tile: an alley's even offset (CityGenerator._alley_rect, 601 alleys) and a monument footing at the exact centre of a square 23 tiles wide (16 squares).
