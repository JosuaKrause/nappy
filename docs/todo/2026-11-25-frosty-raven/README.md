priority: later
after: 2026-12-29-leafy-quail

# frosty-raven — The crowd tick costs more than before the refactor · filed 2026-11-25

**It is about the old game** (what a tick of the old game's crowd costs), which gets no more work: it closes when that code goes (leafy-quail), unless the game in Rust has the same.

**The ask.** None: the player accepted this cost for now. Asked about the crowd tick's cost, the player: "let's eat the cost for now and think about optimizing later" (minty-dolphin #852). The end remeasure's reading is "later" arriving as a number.

**Read as:** the crowd tick (`Crowd` stepping the pedestrians and cars once per 30 Hz physics tick) may be optimized now that the refactor's remeasure has measured it, and polite-plover's rule holds: attribute the remaining slow frames before another optimization.

**Evidence.** The attribution of the extra cost to the refactor's steps, its trees, its paired readings and its limits are in the record frosty-raven and in `docs/evidence/frosty-raven-crowd-tick-attribution-2026-12-03/README.md`; the end remeasure's first reading is in `docs/evidence/minty-quail-end-timings-2026-11-25/README.md` and the record minty-quail-downy-finch.

**Proposed, not asked for:** the band `later` and the bar (slower than the earlier tree in every side-by-side round, beyond both trees' spread, and by more than a tenth of the system's tick) are the filer's proposal (the remeasure's planner, minty-quail-downy-finch), open to the player's correction; the plainer alternative is to file no entry and let a phone's frame record (polite-plover) decide first.

**What would close it.** The player's answer, asked by the orchestrator, on whether a part of the attributed cost is worth cutting; a part cut is measured with the same probe (`tools/test.sh probes/m159_crowd_tick_cost.gd`) against v0.29.0 in paired runs started together. A headless debug build overstates GDScript call costs (minty-quail-brisk-lark) and no release build is measured, so whether a phone shows the cost is decided by the frame record first.
