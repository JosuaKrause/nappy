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

#[test]
fn a_piece_on_the_road_shuts_its_lane_to_cars_unless_it_leaves_it_open() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let street = Segment::new(&lattice, Cell::new(3, 3), true);
    let middle = lattice.grid().rect_of(street.tile_rect()).center();
    let piece = StandingPiece::new(middle, &GroundShape::point(24.0), Vec2::RIGHT);
    let shut_by = |piece: &StandingPiece| {
        let mut shut = ShutLanes::new(&lattice);
        piece.shut_lanes(&mut shut);
        shut.up().is_empty() && shut.across().is_empty()
    };
    assert!(!shut_by(&piece));
    assert!(shut_by(&piece.leaves_its_lane_open()));
    assert_eq!((piece.center(), piece.axis()), (middle, Vec2::RIGHT));
    assert_eq!(piece.ground_shape(), &GroundShape::point(24.0));
}

#[test]
fn a_picture_says_where_it_is_and_how_it_sorts() {
    let bounds = Rect::new(1.0, 2.0, 3.0, 4.0);
    let drawn = DrawnBox::new(bounds, 7.0, 0.5);
    assert_eq!((drawn.bounds(), drawn.sorts_at()), (bounds, 7.0));
    let beside = DrawnBox::new(Rect::new(4.0, 2.0, 3.0, 4.0), 9.0, 0.0);
    assert!(
        !DrawnBox::new(bounds, 7.0, 0.0).is_hidden_by(&beside),
        "side by side"
    );
}
