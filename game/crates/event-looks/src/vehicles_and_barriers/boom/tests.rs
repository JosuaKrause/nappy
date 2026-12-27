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

#[test]
fn a_swing_ends_on_the_last_picture_and_never_runs_past_it() {
    let last = barrier_kit::boom_steps() - 1;
    let whole = last as f64 * barrier_kit::BOOM_STEP_SECONDS;
    for moved in [-whole, 0.0] {
        for share in [0.0, 0.25, 0.5, 0.999, 1.0, 1.001, 3.0] {
            let at = moved + whole * share;
            assert!((0..=last).contains(&boom(true, moved, at)), "{share}");
            assert!((0..=last).contains(&boom(false, moved, at)), "{share}");
        }
        assert_eq!(boom(true, moved, moved + whole), last);
        assert_eq!(boom(false, moved, moved + whole), 0);
    }
}

#[test]
fn the_foot_of_a_boom_up_the_street_is_what_lies_below_and_right_of_its_corner() {
    let whole = Rect::new(-100.0, -90.0, 200.0, 180.0);
    let corner = barrier_kit::BOOM_FOOT;
    let foot: Vec<Rect> = parts_of(whole, 1, true).into_iter().flatten().collect();
    assert_eq!(foot.len(), 1);
    assert_eq!((foot[0].position, foot[0].end()), (corner, whole.end()));
    for arm in parts_of(whole, 0, true).into_iter().flatten() {
        assert!(arm.end().y() <= corner.y() || arm.end().x() <= corner.x());
    }
    // The arm sorts farther back than the foot does.
    let one = seen("checkpoint_gate");
    let feet = plan(&one, true);
    assert!(feet.len() == 2 && feet[0].y() < feet[1].y());
}
