# A guard posted at a roadblock sorts at his own feet (polite-owl)

The pictures are from a **rig**, not a played day, so they are not natural: `rig.gd` and `rig.tscn` stand a
heated roadblock across a street on open ground in a y-sorted entity layer, drawn through the real drawer from the
real atlas, with a person (the street musician's picture) just behind each guard's feet, to the left of him, and one
just in front of them, to the right. Crowd walkers can stand in that strip in a played day, which is how the fault was met
(`docs/evidence/plaid-puffin-height-trial-2026-12-14/`, third row of `pictures/birds-and-guard.png`). Her own stroller
can stand in it too, from 39 pixels south of the barrier's middle line (the barrier's body reaches 24 from it and hers 14),
his feet being at 46, so 7 pixels of the strip are hers, and she is drawn behind him there. **No picture here has her stroller
in it**: three tries to put the real stroller beside him in the rig (its scene, with physics off, at a place in that strip)
left it standing off to either side of him, where it overlaps none of him, so what it shows of the order is nothing; the
test holds the order (`tests/test_roadblock_look.gd`).

Run it from a checkout: copy `rig.gd` and `rig.tscn` to `tests/probes/polite_owl_posted_guard_rig.gd` and `.tscn`, then
`"$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/polite_owl_posted_guard_rig.tscn -- --no-save`
with a display. It saves `posted.png` and `off-1.png` to `off-3.png` in `user://posted-guard`, and `compose.py` cuts them into
the two pictures (`uv run python compose.py BEFORE_DIR AFTER_DIR OUT_DIR`). The "before" pictures are the same run in a throwaway checkout of `main` with every file of `src/` as on it
(`25914d4d1f15f8f1fe952a0cf72eb382b296a7a7`), so the
barrier is drawn as `main` draws it, once; the "after" ones are the branch's head named in the description.

- `pictures/posted-before-after.png`: the guard south of the barrier, posted, with a person behind his feet (left of him) and one
  in front (right). Before, the person behind him is drawn over him; after, he is drawn over the person behind and the
  person in front is over him, both as feet say.
- `pictures/setting-off.png`: the guard on her side setting off, her standing within his notice south of the barrier: posted, then
  the frame he sets off, then 20 and 40 ticks later (60 ticks a second). Posted, after: the person behind him is behind him and
  the person in front of him is in front. **From the frame he sets off, he is drawn over both**, before and after: while he warns he
  is on the warning layer, over every figure in the street (`PursuitSpec.is_drawn_over_the_street()`), so the person in front
  of him, who covered him, goes under him for the length of his warning, and the one behind him stays behind. Before, the person
  behind him was over him while he stood posted and under him from the frame he set off.

`posted-guard-cost` (`tests/probes/polite_owl_posted_guard_cost.gd`): what a live roadblock costs a drawn frame, 200 of them,
best of five passes of 50 rounds, headless, on a machine at a load of about eight, so read as a ratio:

| | off screen | in view |
|---|---|---|
| `main` | 8.2 to 8.4 us | 19 to 25 us |
| the reviewed head, which looked at the guards every frame | 22 us | 37 us |
| now | 8.9 to 9.0 us | 19 to 20 us |

Not shown: the north guard (the same, mirrored: before, a person between his feet and the barrier's line was drawn
behind him), and the glow, which no roadblock lights (its field has no peak) and which this change leaves as it was.
