# coral-llama — An event car caught inside a junction box drives out of it when she waits at the far crosswalk · 2026-12-13

**What was wrong.** An event car that drives (the patrol car and every row that drives) with its nose already inside a junction box as she came to wait at the zebra on the box's far side, beside its lane, drove on to the ordinary line short of that zebra's paint. That line lies inside the box, so the car stood on the crossing street for as long as she waited, and the crossing traffic, which cannot see an event car's body, drove through it. A code comment stated it as the rule ("has committed, and stands short of the paint"). A reviewer of #2168 met it in a test.

**What is built.** `EventCarDriving._room_to_its_line()` gives such a car no line for that zebra, so it drives on until it is out of the box and asks again from there. The box's own near zebra, and a car still short of the box, are as they were. A car she stands in the lane of stays where it is, in the box, until she leaves it: no car drives out through her.

**The fork, on the filer's pick and open to the player** (the review item of the same name): the car passes over paint she is waiting at, and if she steps out as it clears she steps into a moving car's path, the one strike without a horn the cars' contract already accepts and the crowd's own cars share. **Rejected:** the car standing where it is, since a standing body the traffic drives through is on the screen every time, against "nothing enters a box it cannot leave" (**crowd-traffic**).

**Measured** (the nose, in px past the box's near edge, one reading a second; the box is 192px deep). Her 96px and 64px out, before: 40, then 114 for good. After: 40, 114, 188, 262, 336, 410, 484. Her in its lane, before and after: 40 throughout.

**Held by** two cases of `tests/test_police_car.gd` on a drawn street with one box (`tests/one_box_street.gd`, no generated map and no seed), each heading east and west: her beside the lane, where the car's tail leaves the box and it never moves back, and her in the lane, where it holds and strikes nobody. The old branch put back fails the first; a car no longer held by her standing in its way fails the second.

**Not caught on film.** Three staged recordings, with her reaching the far kerb earlier, between and later, were the same frame for frame on both versions: the car had held short of the box or had already left it. The recipe and what each arrival gave are in `docs/evidence/coral-llama-clear-the-box-2026-12-13/`.

**A car can be born with its nose in a box.** The convoy is placed level with her by what she can see and not by where the boxes are (`PendingWarning.in_its_lane()`). What is built holds for it too.
