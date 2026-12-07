# Each bubble goes away about a second after it is obsolete, and never goes up, while she already does what it asks

**The ask** (2026-12-06-dappled-hawk #2042), (2026-12-06-dappled-hawk #2043): no thought bubble shows while the player is doing the right thing, since it would tell them to correct in the wrong direction.

**The second sentence of the player's words** (dappled-hawk #2043): a bubble "shouldn't abruptly go away", but "after like a second obsolete bubbles can go away". **Read as:** a bubble that becomes obsolete (she now does what it asks) goes away after about a second, never at once; and none goes up while she already does what it asks, since a new bubble has no second to grace.

**What to build.** For each of the eight hints (`HintKind.Kind`, `hint_kind.gd:13`), a test of "she is already doing what it asks", applied twice: the watcher does not ask while it holds, and a bubble that is up goes away about a second after it starts to hold, never at once (the turn-back and wrong-way bubbles, which come down at once today, are the model for what ends a bubble, not for the timing; whether `is_over()` carries the delay or `HintWatch` does is the builder's). A bubble taken down before it has stood a second gives its show back (`hint_watch.gd:33`). By hint:

- **use-the-crosswalk:** goes away about a second after she stands on the stripes (and not asked there); a step into the road still shows it.
- **cross-the-street:** goes away about a second after she steps off the sidewalk onto the corner square, the stripes or the road toward the far side, where today the arrow is "still true and the bubble stays up" (the EVENTS.md sentence above). Not asked again for the street she is crossing.
- **walk-wide:** goes away about a second after the amber caret on its source is gone or she has swerved wide of it.
- **way-to-park's start bubble:** not shown while she already walks toward the park; read from the route's first step, not from her facing.
- **chalk-mark and checkpoint-hut:** not shown while she already heads for the mark or the door.

**Proposed, not asked for.** The per-hint tests above are the filer's proposal; the player's words state only the rule. The plainer alternative (one general "she moved the way the bubble's arrow points" test for all eight) fits the arrow-carrying bubbles and not the ones with no arrow, which is why the list is per hint.

**Open to the player's overturn:** the rule is read as holding for every bubble, not only the crosswalk one ((2026-12-06-dappled-hawk #2043) gives a reason, not a list). The way-to-park start bubble is the one where "already doing the right thing" is least clear, since the walk has just begun; the filer reads the rule as applying.

**To look at by eye** (nothing here can judge it): that the bubble is gone on the stripes with a keyboard or a joystick path, not only the probe's straight path. The probe is `tools/test.sh probes/zz_hint_walk.gd` once copied into `tests/probes/` (the evidence folder's README says how).
