# A queued car is not pushed back into the picture

**Seen** in city 4242, run seed 4242, day 6, after 15.8 s: a car that stands in a queue just out of the picture jumps 50 px back into it, from y 4174.8 to 4224.7.

**The cause:** the spacing of a queue moves a car back in one step and does not ask whether that is in the picture (`CrowdAgent.nudge_back()` in the old game; the new one does the same). Here the car ahead is itself moved from y 4091.5 to 4122.7 and passes the push on.

**How often:** 50 times in 50 cities, by 21 to 94 px, into the picture and out of it. In 21 of the 22 played in both games the old one does it in the same step. The last, city 27, day 13, after 99.3 s, is **not settled**: the old game had not pushed that car when the walk ended 0.7 s later, and the two walks were a few hundredths of a px apart by then. The same push at the same place, at 81.8 s, is in both.

**Smallest mend** (the assistant's proposal): a push that would show is not made at once; the car waits, or gives the room back as it drives.

**Done when** no car of a queue is moved into the picture, nor jumps within it.

**The test for it** is `not_even_a_queued_car_or_a_given_up_dog_appears_or_goes_in_the_picture` (`game/crates/the-game/src/play/tests/no_pop_in.rs`). It is ignored today, since this and the dog that gave up both fail it, and it runs once both are mended.
