priority: now

# bouncy-walrus — The halo's strength counts the decay the bar took, so a rim shows what landed · filed 2026-12-07

**Where it comes from.** The two planners who amended sunny-tapir's glow line (the record `2026-12-06-sunny-tapir-feathery-panda`) measured the rim of the dog walker on day 1's
route line: she walks into him, the bar climbs from 0 to 17.4, and his rim stays at its floor strength (0.2 of full) the whole time. The cause is the halo's accounting,
not the route. It is its own entry because it is a fix of a few files that changes a rim's strength and never whether one is drawn, and sunny-tapir's build 3 does not wait for it.

**The player's words it rests on.**

- A deep red halo means the bar is rising (PLAYTEST-112 2), and what a rim shows is the amount actually received, not distance (PLAYTEST-38 3). That a rim is drawn only for a cost being charged now is the halo's own rule (the cues skill), not a citation of the player's words.
- The caret and the halo are meant to agree roughly (PLAYTEST-115 7).
- The player must *learn* that a halo means noise (inbox #2041 in dappled-hawk); a rim that stays faint while the bar climbs 17 points teaches little.

**The facts** (the planners' reruns of `tests/probes/curly_puffin_sight.gd`, in `docs/evidence/sunny-tapir-glow-plans-2026-12-07/`): `Baby._record_decay()` records the walking decay at its nominal rate (6 a
second) every frame, while the bar is empty too, and `ExcitementSource.net_landed()` subtracts a source's share of that window (about 30 points) from what it landed.
From a calm bar a source therefore reads a net of zero until it has landed more than about 30 points in five seconds: the dog walker lifts the bar 17.4 points and his rim never leaves
its floor (the line `RIM ... dog_walker`: landed 28.4, decay 30.6, net 0.0, bar 17.4). The halo's own doc says the nets sum to the bar's rise.

**What it collides with.** The two M174 records set how the halo shares the decay and how the caret nets against it: `2026-09-20-M174-the-rows-are-corrected-for-the-decay-and-the-halo-and-the-caret-say-what-the-bar-does` (found with `tools/decisions.sh M174`; it answers PLAYTEST-112 2's "which of the two moves is the player's to say" by correcting the rows and making the halo say what the bar does) and `2026-09-23-M174-the-caret-follows-a-pulse-across-its-horizon-and-shares-the-decay` (every live source joins one shared decay, `ExcitementSource.net_landed()`, and each caret takes its share of the horizon's decay by the same arithmetic). **The fix keeps their arithmetic**: the shares, the floor at zero and the horizon are untouched, and only what the window records changes (the decay the bar took, not the nominal rate). The caret and the halo stay in rough agreement (PLAYTEST-115 7: "the halo will match roughly the caret"): the caret's projection reads the same shared decay, so a probe checks both before and after the fix, and a caret that now reads high against a halo that reads right is a finding of this entry, not of the amendment.

**Proposed, not asked for.** That the fix is to record the decay the bar actually took, after the clamp at zero, is the planners' proposal; the plainer alternative is to leave the accounting as it is and let a
rim stay at its floor from a calm bar. The nominal rate was kept on purpose ("the clamp is an edge of the bar, not a fact about what walking gave back"), so the builder reads the halo's records before changing it.

**Order.** It sits beside sunny-tapir and waits for nothing. Sunny-tapir's build 3 does not wait for it; the one thing that waits is the by-eye check of the rim under the glow's line, whose stills are taken once this is
fixed (if build 3 merges first, its two stills are kept as before-the-fix pictures and retaken with the pull request of this entry). The planners' pick for the order: this first, if it is ready.

**Items:**

- [count-the-decay-the-bar-took.md](count-the-decay-the-bar-took.md): the fix, its files and its measurement.
