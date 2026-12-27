use super::*;
use base::Rect;

#[test]
fn a_patch_holds_the_places_on_it_and_the_whole_city_is_a_question_of_its_own() {
    let hold = CarEntryHold::On(HeldGround {
        area: Rect::new(10.0, 20.0, 30.0, 40.0),
        drive: 5.0,
    });
    assert!(hold.holds_the_entry_at(Vec2::new(45.0, 30.0)));
    assert!(!hold.holds_the_entry_at(Vec2::new(46.0, 30.0)));
    assert!(!hold.holds_every_entry());
    assert!(CarEntryHold::Everywhere.holds_every_entry());
    assert!(!CarEntryHold::Everywhere.holds_the_entry_at(Vec2::new(25.0, 30.0)));
    assert!(!CarEntryHold::Free.holds_every_entry());
}
