//! The rules of who shows at a van.

use super::*;

#[test]
fn the_seller_shows_on_the_side_of_the_houses_and_stands_where_a_step_has_no_picture() {
    let people: Vec<Overlay> = [
        "van_seller_left_still",
        "van_seller_right_still",
        "van_seller_right_blink",
        "van_hatch_blink",
    ]
    .iter()
    .map(|name| Overlay::new((*name).to_owned(), Vec2::ZERO))
    .collect();
    let name = |way, step| shown(&people, way, step).map(Overlay::picture);
    assert_eq!(name("north", "blink"), Some("van_seller_right_blink"));
    assert_eq!(name("north", "looks"), Some("van_seller_right_still"));
    assert_eq!(name("south", "looks"), Some("van_seller_left_still"));
    assert_eq!(name("south", "blink"), Some("van_hatch_blink"));
    assert_eq!(name("south", ""), None);
}
