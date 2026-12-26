use super::*;

#[test]
fn a_patch_holds_what_lies_on_it_its_edges_included() {
    let hold = CarEntryHold::On(vec![Rect::new(10.0, 20.0, 30.0, 40.0)]);
    for (x, y) in [(10.0, 20.0), (40.0, 60.0), (25.0, 30.0)] {
        assert!(hold.holds_the_entry_at(Vec2::new(x, y)), "{x} {y}");
    }
    for (x, y) in [(9.0, 30.0), (41.0, 30.0), (25.0, 19.0), (25.0, 61.0)] {
        assert!(!hold.holds_the_entry_at(Vec2::new(x, y)), "{x} {y}");
    }
    assert!(!hold.holds_every_entry());
    assert!(!CarEntryHold::Everywhere.holds_the_entry_at(Vec2::ZERO));
}
