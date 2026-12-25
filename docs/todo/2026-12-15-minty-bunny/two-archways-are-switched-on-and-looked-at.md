# Two archways are switched on, and looked at

**The change:** `Tuning.COURTYARD_ARCHWAYS` from 1 to 2, in a pull request of its own, before the next release. It waits for nothing. Everything that reads a courtyard's archways takes two already (`tools/decisions.sh minty-bunny`), and a run is played on two with `--archways 2`.

**What the player gets:** a courtyard she can enter from one street and leave onto another, so that it is a way through the block and a place to calm the baby on the way: "inner court yards should have two entrances" (PLAYTEST-24 1).

**What the build looks at**, with the number at 2:
- the suites that count on one archway or on one seed's city: `test_routes_lattice.gd` ("the city still has calm with a single way in" finds none), `test_city_buildings.gd` (a wall over the station's yard), `test_home_block.gd` (blocks of different heights), `test_resistance_traps.gd` (day 11), and whatever the full run shows;
- the roof's seams over a court of five or six pieces (`Building.mark_courtyard_seams()`), in a picture, and the comments in `city.gd` and `building.gd` that say "up to four rectangles";
- the ground a day's routes cover, 9 to 12% more streets than at one archway, by the balance rules;
- `docs/CITY.md`'s counts of courts and calm, and `docs/NARRATIVE.md`'s sentence that a mark in a courtyard's passage has no other end;
- the escape planned on many cities on day 14's ground (`tests/probes/escape_courts.gd`): the escape's suites plan on day 1's but for one case, whose nine seeds are cities of one archway with a seal in front of a court's mouth and have to be found again at two, or it holds nothing; and with one archway a city of the plan's fixture was found where the tunnel's route takes every way out and the bridge gets none.

**What is judged:** by the player in the game: whether a courtyard reads as a way through and is still a quiet place, and whether the robber at a mark there still has to be lured out, since she can come in behind him.
