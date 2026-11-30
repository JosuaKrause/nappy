priority: next

# leafy-heron — The turn-back probe's check that every arrow can be followed fails on main · filed 2026-11-30

**The defect.** The probe `tests/probes/woolly_owl_turn_back.gd` fails its check "every arrow can be followed to the next junction box without being held off (7)": seven arrows are held off. It fails on main as well as on the head of pull request 1863 (the review of 1863 found it on both), so the turn-back arrows' own work did not introduce it.

**Find** which arrows are held off and by what, and whether the arrow (it points where she cannot go) or the check (it holds off an arrow that can be followed) is wrong; fix the one that is.

**Source:** the review of pull request 1863.

**Proposed, not asked for:** the band `next`, the filer's: an arrow that points where she cannot walk is a wrong cue on the route decision.
