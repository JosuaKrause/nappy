priority: now

# tall-raven — The convoy's siting costs several frames each time the director sites it · filed 2026-11-29

**What was measured** (the review of #1845, tawny-goose, headless on desktop, a machine under load): sitting the army truck that comes down the lane beside her (`EventDirector._in_the_lane_beside_her()`, `_down_the_lane()` and `_holds_while_its_badge_is_up()`) takes, on main, a median 92 ms and p95 195 ms in a natural day 13 and 14 over 12 cities, and a median 45 ms, p95 172 ms and at worst 377 ms in a forced walk (six cities, 300 s each); a refused turn alone is a median 18.5 ms and up to 186 ms. That is several frames each time the director sites a convoy. #1845 adds about a quarter, since its shared reach (`PendingWarning.reach_during_the_badge()`, 260 px against 200) asks more shifts per way: a forced median 56 ms, p95 243 ms, worst 338 ms; natural median 97 ms, p95 216 ms.

**The player's words it answers:** the game "is now very laggy" and it should be sorted out (inbox #1811 in speckled-elk), and it is laggy on the laptop as well, so it can be measured (inbox #1811 in speckled-elk).

**Proposed, not asked for:** the band `now`, that the convoy's siting is one cause of that lag, and that it is worth its own entry. Whether it is the cause the player feels is not measured: the lag may have other sources. **Items.** `time-the-convoys-siting.md`.
