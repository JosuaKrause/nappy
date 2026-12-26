//! Carries over `tests/test_drawn_step.gd`: how far a figure drawn from a model has walked in the frame that is
//! drawn. Which picture that is, is `Stride`'s.

use super::*;

#[test]
fn it_counts_what_every_tick_covered_back_as_well_as_on() {
    let mut step = DrawnStep::default();
    step.take(3.0);
    step.take(2.0);
    assert_eq!((step.at_the_tick(), step.shown()), (5.0, 5.0));
    step.take(-4.0);
    assert_eq!(step.at_the_tick(), 1.0);
    step.restart();
    assert_eq!((step.at_the_tick(), step.shown()), (0.0, 0.0));
    step.show_between_ticks(0.0);
    assert_eq!(step.shown(), 0.0);
}

/// A tick shows from where the one before ended to where it ends, and the tick's own count stays what it is.
#[test]
fn between_two_ticks_it_is_between_them() {
    for last in [4.0, -4.0, 0.0] {
        let mut step = DrawnStep::default();
        step.take(10.0);
        step.take(last);
        for into in [0.0, 0.25, 1.0] {
            step.show_between_ticks(into);
            assert_eq!(
                step.shown(),
                10.0 + into * last,
                "a tick of {last} at {into}"
            );
        }
        assert_eq!(step.at_the_tick(), 10.0 + last);
    }
}
