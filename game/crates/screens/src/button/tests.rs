use super::*;
use crate::text::tests::drawn;

#[test]
fn a_hold_fills_once_at_a_second_and_a_second_finger_takes_no_hold() {
    let mut button = ModeButton::new(Symbol::Restart, "", Vec2::new(100.0, 100.0));
    assert!(button.begin_hold(Pointer::Finger(1)));
    assert!(!button.begin_hold(Pointer::Finger(2)));
    assert!(!button.step(0.9));
    assert!(button.step(0.1));
    assert!(!button.step(1.0));
    button.end_hold(Pointer::Finger(2));
    assert!(button.is_held());
    button.end_hold(Pointer::Finger(1));
    assert!(!button.is_held());
}

/// The disc's color and the sweep over it, if one is drawn.
fn looks(button: &ModeButton) -> (Color, Option<Vec<Vec2>>) {
    let shown = drawn(|paper, list| button.draw(paper, list));
    let sweep = shown.iter().find_map(|one| match &one.what {
        Shape::Outline(points) if one.tint == HOLD_FILL => Some(points.clone()),
        _ => None,
    });
    (shown[0].tint, sweep)
}

#[test]
fn a_held_restart_sweeps_from_twelve_oclock_clockwise_as_far_as_it_is_held() {
    let middle = Vec2::new(100.0, 200.0);
    let top = Vec2::new(100.0, 200.0 - RADIUS);
    for (held_for, end) in [
        (0.25, Vec2::new(100.0 + RADIUS, 200.0)),
        (0.5, Vec2::new(100.0, 200.0 + RADIUS)),
        (0.75, Vec2::new(100.0 - RADIUS, 200.0)),
    ] {
        let mut button = ModeButton::new(Symbol::Restart, "", middle);
        assert_eq!(looks(&button).1, None, "not before it is held");
        button.begin_hold(Pointer::Mouse);
        assert_eq!(looks(&button).1, None, "nor before the hold has run");
        button.step(held_for);
        let points = looks(&button).1.expect("a sweep");
        assert_eq!(points[0], middle);
        assert!(points[1].distance_to(top) < 1e-3, "{:?}", points[1]);
        let last = points[points.len() - 1];
        assert!(last.distance_to(end) < 1e-3, "{last:?} {end:?}");
        for point in &points[1..] {
            assert!((point.distance_to(middle) - RADIUS).abs() < 1e-3);
        }
        // Clockwise: the first quarter lies right of the middle and above it.
        let early = points[2];
        assert!(
            early.x() > middle.x() && early.y() < middle.y(),
            "{early:?}"
        );
    }
    let mut other = ModeButton::new(Symbol::Continue, "", middle);
    other.begin_hold(Pointer::Mouse);
    other.step(0.5);
    assert_eq!(looks(&other).1, None, "the restart alone is held to fill");
}

/// Whoever holds it, the disc under the sweep is the lit one: a finger sends no hovering.
#[test]
fn a_held_disc_is_lit_the_same_for_a_finger_as_for_the_mouse() {
    for by in [Pointer::Finger(3), Pointer::Mouse] {
        let mut button = ModeButton::new(Symbol::Restart, "", Vec2::ZERO);
        assert_eq!(looks(&button).0, palette::BUTTON_FILL);
        button.begin_hold(by);
        assert_eq!(looks(&button).0, palette::BUTTON_PRESSED);
        button.step(0.5);
        assert_eq!(looks(&button).0, palette::BUTTON_HOVER, "{by:?}");
        button.end_hold(by);
        assert_eq!(looks(&button).0, palette::BUTTON_FILL);
    }
}

/// The symbol is light on the dark disc, in its middle and well inside it.
#[test]
fn a_button_carries_its_symbol_in_its_middle() {
    let middle = Vec2::new(100.0, 200.0);
    let button = ModeButton::new(Symbol::Tap, "", middle);
    let shown = drawn(|paper, list| button.draw(paper, list));
    let symbol = shown.iter().find_map(|one| match &one.what {
        Shape::Picture { on, .. } => Some((*on, one.tint)),
        _ => None,
    });
    let (on, tint) = symbol.expect("a symbol");
    assert_eq!(tint, palette::BUTTON_SYMBOL);
    assert_eq!(on.center(), middle);
    assert!(on.size.length() < 2.0 * RADIUS, "{on:?}");
}
