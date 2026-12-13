priority: later

# coral-llama — A car mid-box when she waits at the far zebra stands inside the box · filed 2026-12-13

**Where this comes from.** A reviewer of pull request #2168 (a test change) found a patrol car standing
inside a junction box, at y 546 of a box spanning 448 to 648, in a test whose lane happened to start
inside the box. That test's cause was its own setup. Whether the same thing happens in play was checked
here, and it does: see the item. It is filed by the orchestrator with no inbox note.

*Not asked for:* the item is a defect found in review, not the player's request. The band `later` is the
filer's proposal, open to the player's correction. What the player sees is rare and small: a patrol car (or
any event car that drives) caught in a junction box as she waits at the far zebra, off its lane, stands on the
crossing street's carriageway for as long as she waits, and the crossing traffic drives through it.

**What is there.** `EventCarDriving._room_to_its_line()` in
`src/events/simulation/behaviours/event_car_driving.gd` decides a far zebra at the box's entry line, but only
while the nose is still short of the box (`to_the_box >= 0`, from `Tuning.CAR_JUNCTION_SIGHT` out). A car whose
nose is already in the box is called committed in a code comment, and falls to the ordinary zebra line, which
for a zebra on the far side of the box is a point inside the box.

**Items.** [clear-the-box-when-committed](clear-the-box-when-committed.md).
