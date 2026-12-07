priority: now

# lilac-hare — The caret's projection from a calm bar under-reads what will land · filed 2026-12-07

**Where it comes from.** The review of the halo's accounting (the record bouncy-walrus, pull request #2056) measured that from a calm bar the amber caret's projection reads lower than the halo. The halo now counts the decay the bar took; the projection still subtracts the whole walking decay over its five-second horizon (30 points while walking), whatever the bar holds.

**The player's words it rests on.** "the halo will match roughly the caret" (PLAYTEST-115 7): the caret is the net gain she very likely gets if she keeps doing what she is doing, and the halo, once she does, roughly matches it. **Read as:** a rim and a caret on the same thing agree within a few points, not that they are equal.

**The facts** (`docs/evidence/bouncy-walrus-halo-rim-2026-12-07/`): at the dog walker on day 1's route line the projected gross is 29.1 on every seed and the top projected net is 0.0 (seeds 4400, 4431), 1.0 to 1.8 (71717, 5165, 71808) and 15.4 (5152), against 17.4 landed on the bar and shown by his rim. Nothing differs on screen on day 1, since the amber caret needs 40 projected (`Tuning.EXPECTED_IMPACT_POINTS`).

**A second gap, the same question.** On calm-bar passes measured on day 8 with the crowd (`calm-bar-passes-40-to-70-caret-and-halo.txt`), a thing already on her (the pigeon flock, the police patrol, the charging dog) lands up to 57 points: a full red rim and no caret, in both builds. The projection's gross is the gain above a source's present rate, which is zero for a thing already on her, so the caret shows nothing over the loudest thing in reach. That is the larger disagreement with PLAYTEST-115 7, and the step-by-step option changes it too (the net becomes the bar's projected rise, which includes what such a source already lands). **The design's question covers both gaps**, each with its plainer alternative: for the dog walker, the caret under-reading a late arrival (leave it reading lower than the halo); for the day 8 passes, a caret that shows nothing over what is already landing (leave it, since the caret is about what she can still change, and the rim already says what lands).

**Why a floor does not fix it.** `expected_impact_at()` nets `net_landed(gross, total, decay)` = `max(0, gross − decay × gross / total)`. Capping the decay at what the bar holds plus what arrives (`held + total`) changes nothing: if `decay ≤ held + total` it is the same number, and if `decay > held + total` then `decay > total` and the net was already zero, while the capped net is `gross × (1 − (held + total) / total)`, at most zero, which also reads zero. Measured: the net with the decay limited that way equals the as-built net on every projected tick of the probe. The decay wasted while the bar is empty is a property of the path over the horizon, not of its total.

**Proposed, not asked for.** The step-by-step projection (the item) is the filer's proposal; the plainer alternative is to leave the caret as it is, reading lower than the halo from a calm bar, which the cues reference says.

**Order.** It waits for nothing. It needs a design by two planners (Fable and Opus) before a build, since it changes what the caret's net means.

**Items:**

- [step-the-bar-through-the-horizon.md](step-the-bar-through-the-horizon.md): the option, its files and what it changes.
