# Each bubble goes away about a second after it is obsolete, and never goes up, while she already does what it asks

**The ask** (inbox #2042 in dappled-hawk, inbox #2043 in dappled-hawk): no thought bubble shows while the player is doing the right thing, since it would tell them to correct in the wrong direction.

**The second sentence of the player's words** (inbox #2043 in dappled-hawk): a bubble "shouldn't abruptly go away", but "after like a second obsolete bubbles can go away". **Read as:** a bubble that becomes obsolete (she now does what it asks) goes away after about a second, never at once; and none goes up while she already does what it asks, since a new bubble has no second to grace.

**What to build.** Section 4 of [the plan](../2026-12-06-sunny-tapir/plan.md), with the files of its build 1 (section 11: `hint_watcher.gd`, `hint_watch.gd`, `thought_bubble.gd`, `use_zebra_watcher.gd`, `cross_street_watcher.gd`, `turn_back_watcher.gd`, `back_to_route_watcher.gd`, `event_bus.gd`, `hud.gd`, their suites, `docs/EVENTS.md`, `docs/TELEMETRY.md` and the cues skill). Its rules, for every day and every bubble:

- **Not asked while she already does it**: each watcher owns its test (the plan's 4.2) and does not ask while it holds.
- **Obsolete, then a second, then gone**: when a standing bubble's test starts to hold, its time left becomes at most 1.0 s; if the test stops holding before the fade begins, the bubble has its time back.
- **Every bubble ends in a fade**: the last 0.4 s of any bubble's time, timed out or obsolete, the cloud and her words fade together.
- **An arrow is true or it is not there**: an arrow that becomes untrue comes off that tick and the bubble becomes obsolete; an arrow she is following stays to the end.
- **Unchanged**: a bubble stands 4.0 s, a higher thought replaces a lower one at once, the exclamation mark hides the bubble at once, and a bubble down before 1.0 s gives its show back.

By hint, the plan's 4.2: use-the-crosswalk is not asked and goes obsolete when she is off the carriageway or on it headed onto the stripes; cross-the-street when she is on the carriageway or the stripes or stepping toward the carriageway the arrow's way, its arrow untrue on the far sidewalk; turn-back and wrong-way as built; walk-wide and the other thoughts about a thing are build 2's own cases; the way-to-park start thought is not asked once she has left her doorstep (the eight seconds on the doorstep that make it go up at all are build 3's, plan 5.3); the chalk-mark, harmless-thing, park-in-view and guard-hut thoughts ask no move and stand their time.

**What this overturns in EVENTS.md.** The thought-bubble row's "a bubble whose arrow stops being true comes down at once" (inbox #1830 in jolly-llama) becomes: the arrow comes off at once, the bubble a second later, as the player's second sentence asks (inbox #2043 in dappled-hawk); and the row's sentence that on the stripes and on the road the arrow is still true and the bubble stays up goes. The build rewrites both with the code.

**Proposed, not asked for.** The per-hint tests above are the two planners' pick (the plan's 4.2), open to the player's overturn; the player's words state only the rule. The plainer alternative (one general "she moved the way the bubble's arrow points" test for all eight) fits the arrow-carrying bubbles and not the ones with no arrow, which is why the list is per hint.

**Open to the player's overturn:** the rule is read as holding for every bubble, not only the crosswalk one ((inbox #2043 in dappled-hawk) gives a reason, not a list). The way-to-park start bubble is the one where "already doing the right thing" is least clear, since the walk has just begun; the filer reads the rule as applying.

**To look at by eye** (nothing here can judge it): that the bubble is gone on the stripes with a keyboard or a joystick path, not only the probe's straight path. The probe is `tools/test.sh probes/zz_hint_walk.gd` once copied into `tests/probes/` (the evidence folder's README says how).