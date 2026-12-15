# A guard posted at a roadblock sorts at his own feet (polite-owl)

The pictures are from a **rig**, not a played day, so they are not natural: `rig.gd` and `rig.tscn` stand a
heated roadblock across a street on open ground in a y-sorted entity layer, drawn through the real drawer from the
real atlas, with a person (the street musician's picture) just behind each guard's feet, to the left of him, and one
just in front of them, to the right. A person cannot stand in that strip in a played day with her own stroller (the
barrier's body fills it); crowd walkers can, which is how the fault was met (`docs/evidence/plaid-puffin-height-trial-2026-12-14/`,
third row of `pictures/birds-and-guard.png`). The recipe route with her stroller put in the same place showed the same
order on both sides and so proved nothing.

Run it from a checkout: copy `rig.gd` and `rig.tscn` to `tests/probes/polite_owl_posted_guard_rig.gd` and `.tscn`, then
`"$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/polite_owl_posted_guard_rig.tscn -- --no-save`
with a display. It saves `posted.png` and `off-1.png` to `off-3.png` in `user://posted-guard`. The "before" pictures are the
same run on the commit this branch was made from (`d1f39f3dc35b81582b6e62984e2e80e29bd57453`), the "after" ones on the branch's code commit (`9e419f00c0ab13975695072ad6fae9c1ba504142`).

- `pictures/posted-before-after.png`: the guard south of the barrier, posted, with a person behind his feet (left of him) and one
  in front (right). Before, the person behind him is drawn over him; after, he is drawn over the person behind and the
  person in front is over him, both as feet say.
- `pictures/setting-off.png`: the guard on her side setting off, her standing within his notice south of the barrier: posted, then
  the frame he sets off, then 20 and 40 ticks later (one frame per row column, 60 ticks a second). After, the person behind him
  stays behind him and the one in front stays in front in every frame; before, the order changes with the frame (his alert
  pose and the warning mark come in over the person behind him).

Not shown: the north guard (the same, mirrored: before, a person between his feet and the barrier's line was drawn
behind him), and the glow while the roadblock charges the meter (`tests/test_roadblock_look.gd` holds that its stand
sorts before the barrier and both guards).
