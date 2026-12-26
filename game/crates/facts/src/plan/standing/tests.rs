//! A piece that leaves its lane open, what a save carries over, and which of two pictures hides the other.

use crate::below::*;

#[test]
fn a_piece_that_leaves_its_lane_open_takes_no_tile() {
    let grid = TileGrid::even();
    let piece = StandingPiece::new(
        Vec2::new(48.0, 48.0),
        &GroundShape::point(20.0),
        Vec2::RIGHT,
    );
    assert_eq!(piece.tiles(&grid).first(), Some(&Cell::new(1, 1)));
    assert!(piece.leaves_its_lane_open().tiles(&grid).is_empty());
}

#[test]
fn a_save_at_another_age_keeps_all_else() {
    let mut behaviors = OrderedMap::new();
    behaviors.insert("EventFlock".to_owned(), Json::Bool(true));
    let save = EventSave::new(3.0, 40.0, 2.5, behaviors).at_age(9.0);
    assert_eq!(
        (save.age(), save.travelled(), save.noticed_at()),
        (9.0, 40.0, 2.5)
    );
    assert!(save.state_of("EventFlock").is_some() && save.state_of("EventHold").is_none());
    assert_eq!(EventSave::aged(9.0).noticed_at(), f64::INFINITY);
}

#[test]
fn a_vehicle_hides_only_who_stands_further_up_the_screen() {
    let person = DrawnBox::new(Rect::new(0.0, 0.0, 10.0, 20.0), 20.0, 0.5);
    let over = |share: f64, sorts_at: f64| {
        DrawnBox::new(Rect::new(0.0, 0.0, 10.0 * share, 20.0), sorts_at, 0.0)
    };
    assert!(person.is_hidden_by(&over(0.6, 21.0)));
    assert!(!person.is_hidden_by(&over(0.5, 21.0)), "as much as it may");
    assert!(!person.is_hidden_by(&over(1.0, 20.0)), "drawn no later");
}
