//! The rules of a boom's arm and of the slices it is drawn in.

use super::*;
use crate::tests::seen;
use ports::GuardNow;

fn boom(is_raised: bool, moved_at: f64, clock: f64) -> i64 {
    let mut one = seen("cat_dash");
    one.clock = clock;
    one.guard = Some(GuardNow {
        is_a_boom: true,
        is_raised,
        moved_at,
        detains_her: false,
        detains_again: false,
        inspects_her: false,
        is_chatting: false,
        has_chatted: false,
        is_warning: false,
        is_gone: false,
        detain_distance: 0.0,
        detains_for: 0.0,
        feet: Vec2::ZERO,
    });
    step(&one)
}

#[test]
fn an_arm_goes_up_picture_by_picture_and_down_the_same_way() {
    let last = barrier_kit::boom_steps() - 1;
    let each = barrier_kit::BOOM_STEP_SECONDS;
    assert_eq!(boom(false, f64::NEG_INFINITY, 5.0), 0);
    assert_eq!(boom(true, f64::NEG_INFINITY, 5.0), last);
    assert_eq!(boom(true, 5.0, 5.0), 1);
    assert_eq!(boom(true, 5.0, 5.0 + each * 1.5), 2);
    assert_eq!(boom(false, 5.0, 5.0), last - 1);
    assert_eq!(boom(false, 5.0, 5.0 + each * 1.5), last - 2);
}

#[test]
fn the_slices_of_a_boom_cover_its_picture_and_no_more() {
    let whole = Rect::new(-100.0, -90.0, 200.0, 180.0);
    for runs_up in [false, true] {
        let slices = if runs_up { 2 } else { 3 };
        let area: f64 = (0..slices)
            .flat_map(|index| parts_of(whole, index, runs_up).into_iter().flatten())
            .map(|part| part.size.x() * part.size.y())
            .sum();
        assert_eq!(area, whole.size.x() * whole.size.y(), "runs up: {runs_up}");
    }
}
