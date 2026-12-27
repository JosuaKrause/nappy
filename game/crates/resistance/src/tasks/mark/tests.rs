use super::*;

const AT: Vec2 = Vec2::new(1000.0, 1000.0);

fn near(by: f64) -> Vec2 {
    AT + Vec2::new(by, 0.0)
}

#[test]
fn a_mark_is_seen_after_a_whole_second_near_and_in_view_and_a_break_starts_over() {
    let mut notice = Notice::default();
    assert!(!notice.look(0.5, AT, near(150.0), true));
    assert!(!notice.look(0.25, AT, near(150.0), true));
    // Too far for a step: the look starts over.
    assert!(!notice.look(0.25, AT, near(151.0), true));
    assert!(!notice.look(0.75, AT, near(0.0), true));
    // Out of view for a step: the same.
    assert!(!notice.look(0.25, AT, near(0.0), false));
    assert!(!notice.look(0.5, AT, near(0.0), true));
    assert!(!notice.is_seen());
    assert!(notice.look(0.5, AT, near(0.0), true));
    assert!(notice.is_seen());
}
