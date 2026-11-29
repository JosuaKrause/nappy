# tall-raven — The convoy's siting is asked as one sweep and costs a few milliseconds, not several frames · 2026-11-29

**Found.** The army truck sent in the lane beside her (the convoy) is sited by
`EventDirector._in_the_lane_beside_her()`, whose hold (`_holds_while_its_badge_is_up()`) asks the leg it would
drive from every place she may stand while its badge is up: every half tile of `PendingWarning.reach_during_the_badge()`
(260 px) either side of her along her street and, for a lane across it, along the crossing street too. The
review of #1845 (tawny-goose) measured it at a median 45 to 92 ms and p95 172 to 195 ms; the player's words are
"it is now very laggy we need to sort that out" and that it lags on the laptop as well, so it can be measured here,
on the desktop build and not the web export (inbox #1811 in speckled-elk). Whether this is the lag the player feels is
not measured: the lag has other sources (merry-walrus lists them).

**Where the time went** (temporary timers, not kept, on the probe below): each of the 17 to 34 shifts of a siting
rebuilt, from nothing, everything its neighbour had just worked out. About 130,000 `WayOn.driven()` calls over the probe's
sitings, each making a mover, asking the lane's tiles every half tile and then the navigator's whole swept walk
(`Navigator.trim()`), and ~110,000 asks of the day's rule (`clear_to_go_on()`) and 22,000 of `clear_to_send()`, each of
which scanned every placed plan of the day (about 100) and built an `EventPlan`. Per shift the way out of a junction box was
worked out again, its next leg too (`_down_the_road()` asks one leg further to see whether a way out goes on), the lane's
tiles over a stretch that moved half a tile, and the plans.

**Built** (the answers are not changed: the probe's 341 convoys handed out and 213 turns refused are the same sitings, each
at the same place with the same route, on main and here). The director opens a sweep round the one asking
(`EventDirector._sited()`, `WayOn.begin_a_sweep()`, `NearbyPlans`) and everything below keeps what it has found for the sweep:

- `WayOn._down_the_road()` keeps the leg it gives by what it depends on (the row, where it starts, its way, which turns come
  first, whether the day is asked): her place decides only which turn comes first, so the neighbouring shifts share each
  way out's own next leg.
- A tile a car may drive over, a tile the row may stand on and the stretch of a line of tiles found whole are asked once
  (`_drives_over()`, `_stands_on()`, `_line_of_tiles_is()`); a straight leg asks the first and last tile of its stretch, the
  tiles between being what its half-tile asks reach.
- `Navigator.trim()` is not asked of a leg along an axis whose tiles, a tile either side of its ends included, may all be stood
  on (`_plainly_open()`): its swept step is open where every tile it crosses is. The rest of a path from its first turn on is
  asked of `trim()` once for the sweep, since `trim()` answers it as it would that stretch alone when the point it starts from may
  be stood on.
- `NearbyPlans` holds the day's placed plans with the box round each (`EventPlan.bounds()`) and its reach, and the few within
  reach of the stretch of ground the sweep's routes lie in; a route is asked of those. A plan is left out only where it is at least
  its reach from a box round every route asked so far plus a street or two, so the answer is the whole list's, and a route outside the box widens it.
- `clear_to_send()` and `clear_to_go_on()` build their `EventPlan` only when a plan is near enough to ask.

**Not built.** Asking fewer shifts (a tile rather than half a tile apart, as #1845 asked alternate tiles of the cyclist's
sweep): measured as unnecessary once the above held, and it would change what is asked, where this changes nothing. Caching
`trim()` leg by leg: the legs of a sweep are each their own (the shifts move every endpoint). Changing the navigator: outside the
convoy's siting.

**The measurement** (`tests/probes/tall_raven_convoy_siting.gd`: the desktop build, headless, the engine's own `Time` of each
director turn that sites a convoy, on generated cities from seed 772041; the forced walk is day 13 over six cities, the director
forced to the convoy every 5 s for 300 s each; the natural walk is the whole of days 13 and 14 over twelve cities with the day's own
plan; the walk's `WayOn` is handed in at the start as the event manager hands it in; the machine was not quiet, at a load of 0.34 to
0.41 per core from other work, so the figures compare the two runs of one machine and one hour, not an absolute):

| | main | here |
|---|---|---|
| forced, convoys handed (322) | median 48.4 ms, p95 204 ms, worst 299 ms | median 4.5 ms, p95 11.0 ms, worst 15.2 ms |
| forced, turns refused (153) | median 18.2 ms, p95 212 ms, worst 250 ms | median 2.0 ms, p95 11.6 ms, worst 13.9 ms |
| natural, convoys handed (19) | median 47.5 ms, p95 178 ms | median 4.1 ms, p95 10.5 ms |
| natural, turns refused (60) | median 0.29 ms, p95 10.3 ms, worst 150 ms | median 0.29 ms, p95 8.6 ms, worst 12.7 ms |

The median is about a tenth of its cost and the worst a twentieth, all under one 60 frames a second frame (16.7 ms). The
probe's `TRF` lines, one for each handed convoy (where she stood, its first and last point and its point count) and each
refused turn, are identical on main and here (554 lines).

**A cost seen on the way and not part of this.** A director that is handed no `WayOn` makes its own on its first siting, whose
`ThroughRoads` over the whole map costs 35 to 40 ms; the game hands one in at the walk's start
(`EventManager`), so it is a cost of starting a walk and not of a siting. Not measured there.

**Picks.** None the player's words leave open: the answers are unchanged.
