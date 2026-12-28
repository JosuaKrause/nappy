//! The meters over her walk: they come with the controls as she becomes the player's, and not before and not at once.

use super::*;

/// How solid the excitement meter's name is, 0 where it is not drawn.
fn the_meters_strength(page: &Page) -> f32 {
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
