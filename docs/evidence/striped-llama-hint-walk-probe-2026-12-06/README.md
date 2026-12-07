# The tutorial hint walk: the investigation and its probe

**The claim.** The investigation (`investigation.md`, written 2026-12-06 against `main` at 887877e41) reproduces, headless, that the use-the-crosswalk bubble and the cross-the-street bubble stand while she is on the crosswalk's stripes, that the walk-wide bubble has no early end, and that the yeller and the dog walker of the tutorial's day 1 almost never get a bubble. It backs the two entries striped-llama and sunny-tapir (dappled-hawk #2040, #2041, #2042, #2043).

**Its limits.** The probe walks the straight polyline between route-cell centres, so she can cut across road tiles that a sidewalk-hugging player would not touch, which overstates how often the road is touched before the stripes. There is no crowd and no meter. It re-implements the order of `HintWatch._physics_process` in about eight lines. Three seeds (4400, 5152, 71717), days 1 and 2. `tools/test.sh` reports a node leak for the probe; its printed output is unaffected.

**The probe.** `zz_hint_walk.gd.txt` is a GDScript test probe, kept as text so the engine does not load it from here. To run it, copy it to `tests/probes/zz_hint_walk.gd` and run `tools/test.sh probes/zz_hint_walk.gd`; it uses the shared rig `tests/tutorial_walk_rig.gd`. Do not commit the copy.

**Retained.** The investigation in full, since every number in the entries comes from it, and the probe, so a design can re-measure.
