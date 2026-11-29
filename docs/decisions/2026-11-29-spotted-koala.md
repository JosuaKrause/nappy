# spotted-koala — The park cordon's way out never starts on ground the day has shut · 2026-11-29

**Found.** #1842's first build (the works fence offered on every street) shifted the seal draw so that on seed 4242's day 12 the street musician walked out of the cordoned park stood in her view for good, failing `tests/test_park_cordon.gd` ("leaves her sight"). Two readings were filed with the entry: a way out through where she stands, or `_route_away()` falling back to one point beside the gap.

**The cause was neither.** A gap is two stretches wide; `_choose_the_gap()` accepted one when some tile outside each stretch reached home, but the way out crosses the park's edge on one tile and starts `_route_away()` on the tile outside it. On that seed the tile, (19, 136), lay under the day's obstruction: he walked into the solid, his way was dropped, and he stood. She was about 70 px from the way, not on it; the fallback is never reached and stays as it was.

**Built** (#1848). A candidate gap is asked one more thing, through `_crossing_reaches()`: the tile outside its crossing tile reaches home with the park and the day's obstruction blocked. `_way_out_through_the_gap()` and the chooser share one `_crossing_tile()`. A gap whose way would start on shut ground ranks below one whose way does not; the nearest that qualifies wins; where the crossing tile is open the choice is as before. `tests/test_park_cordon.gd` shuts the outside of every other edge tile and holds that his way never crosses shut ground and he leaves her view; it fails without the fix. With the fence offered on every street, the suite passes.

**What changes in play.** Only where a day's obstruction shuts the tile outside the nearest gap: the officers' last gap stands elsewhere on that park.
