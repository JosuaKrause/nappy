//! The meters over her walk: they come with the controls as she becomes the player's, and not before and not at once.

use super::*;

/// How solid the excitement meter's name is, 0 where it is not drawn.
pub(super) fn the_meters_strength(page: &Page) -> f32 {
    let drawn = page.over.drawn().iter();
    let names = drawn.filter(|drawn| {
        matches!(&drawn.what, paint::Shape::Text { words, .. } if words.starts_with("EXCITEMENT"))
    });
    names.map(|drawn| drawn.tint.a).fold(0.0, f32::max)
}

/// From her door on: none while she is inside it, faint in the first picture she is the player's, whole soon after.
fn come_in_after_the_door(page: &mut Page, desk: &mut Desk) {
    for _ in 0..3 {
        desk.show(page, 1, 0.0, &[]);
        assert_eq!(the_meters_strength(page), 0.0, "she is not out yet");
    }
    desk.until(page, 300, is_walked);
    let first = the_meters_strength(page);
    for _ in 0..30 {
        desk.show(page, 1, 0.0, &[]);
    }
    let later = the_meters_strength(page);
    for _ in 0..60 {
        desk.show(page, 1, 0.0, &[]);
    }
    let whole = the_meters_strength(page);
    assert!(whole > 0.6, "they are there: {whole}");
    assert!(
        first < 0.1 * whole && first < later && later < whole,
        "they fade in: {first}, then {later}, then {whole}"
    );
}

#[test]
fn the_meters_fade_in_as_she_comes_out_of_her_door() {
    let (mut page, mut desk) = at_the_title("day=5");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    come_in_after_the_door(&mut page, &mut desk);
}

#[test]
fn the_meters_fade_in_again_on_the_day_after() {
    let (mut page, mut desk) = Desk::walked("day=5&daylight=0.01", WIDE, false);
    desk.until(&mut page, 900, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    come_in_after_the_door(&mut page, &mut desk);
}

/// What the clock over her walk says, its one line with a colon.
fn the_clock(page: &Page) -> String {
    let clock = page
        .over
        .drawn()
        .iter()
        .find_map(|drawn| match &drawn.what {
            paint::Shape::Text { words, .. } if words.contains(':') => Some(words.clone()),
            _ => None,
        });
    clock.expect("the clock is drawn")
}

#[test]
fn the_clock_over_her_walk_counts_down() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[]);
    let whole = the_clock(&page);
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_ne!(the_clock(&page), whole);
}

/// A line that teaches her something is not used up behind the pause.
#[test]
fn a_lesson_waits_behind_the_pause() {
    let (mut page, mut desk) = Desk::walked("day=1&at=3500,3870", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Tap to walk"));
    desk.press(&mut page, Key::Escape);
    for _ in 0..600 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Tap to walk"));
}
