# The houses and their shade

**What there is,** in the crates `houses` and `shadows` (pull request #2946, and #2969, by which a house loses a wall into the street). A script planted a fault at every number, comparison, sign and bound of the two crates that it could write, one at a time, on the tests without the old game's answers, and rules were written for what a player could see. The list below covers numbers, signs and comparisons alone, not a line left out or a value that is not handed on. It is held by the old game's answers alone:

- **A courtyard's color in a stretch laid by hand** (`share_the_tint` and `has_stretch` in `put_up.rs`; only in an authored scene), and how deep a roof's reach catches a shadow, which changes nothing in the three recorded cities.
- **Where a picture sits on another:** the vent's rotor on its housing, and the notched edge's corner under the roof's last row (`CORNER_REACHES`). A rule would be the number written out again.
- **Which of the equally likely layouts a house gets:** the order of the roof's shuffle and where a duct starts. A rule would be a recording of one seed.
- **Not planted in the last round:** the unnamed numbers of `dressed.rs`, `sheets.rs`, `stone.rs`, `front.rs`, `laid.rs`, `kept.rs`, `home_door.rs` and `roof_outlines.rs`, the last of those of `house.rs`, the crate `shadows`, and what is only handed on (the second, the power, the view, the day). An earlier, smaller round went over every function of these.
- **Not planted again:** faults in `put_up.rs` and `house.rs` that got through the tests as they stood before the newest rules of those two. The rules are written at them, so how many still pass is not known.

**Two more that the reviews found:**

- In `Kept::write` (`houses/src/kept.rs`), a part of a picture taken from the picture's upper left corner and not from its own (`part` as `Rect::at(Vec2::ZERO, part.size)`) passes: every part of the power station in the test begins at 0, 0, and the comparison with the old game stops before that step. A duct would show the wrong piece of its picture. A duct on the roof of `kept/tests.rs` with its parts written out would hold it (review 6518310901 of #2946).
- A house whose **front** fell can lose its way in, or its body, with every test passing: the rule `two_walls_fallen_on_one_day_open_their_two_houses_and_leave_every_body_and_way_in` (`houses/src/houses/tests.rs`) asks both with a side wall and a back wall down. An open front as a third fall in it would hold them (review 6518502643 of #2969).

**Built when:** what a player could see of this fails a test of its own with the recordings taken away, and the record of the work names what is left to no test, with why.
