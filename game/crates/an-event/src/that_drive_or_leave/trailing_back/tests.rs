use super::*;
use base::{CitySizes, StreetLattice};

fn back() -> TrailingBack {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    TrailingBack::new(*lattice.ground_rule().drawn())
}

#[test]
fn it_faces_along_a_straight_way_and_swings_round_behind_a_corner() {
    let corner = [Vec2::ZERO, Vec2::new(200.0, 0.0), Vec2::new(200.0, 900.0)];
    let mut back = back();
    assert_eq!(back.facing(&corner, 1, 100.0), Vec2::RIGHT);
    assert!(back.is_straight(&corner, 1, 200.0) && !back.is_straight(&corner, 2, 0.0));
    let at_the_corner = back.facing(&corner, 2, 0.0);
    assert!(
        (at_the_corner - Vec2::RIGHT).length() < 0.001,
        "{at_the_corner:?}"
    );
    let mut was = at_the_corner;
    for on in [20.0, 60.0, 120.0] {
        let now = back.facing(&corner, 2, on);
        assert!(
            now.y() > was.y() && now.x() < was.x() && now.x() >= 0.0,
            "{on}"
        );
        was = now;
    }
    assert!(back.is_straight(&corner, 2, 890.0));
    assert_eq!(back.facing(&corner, 2, 890.0), Vec2::DOWN);
}

#[test]
fn turned_round_on_the_spot_it_faces_the_new_way_at_once_and_another_route_is_worked_out_anew() {
    let there_and_back = [Vec2::ZERO, Vec2::new(200.0, 0.0), Vec2::ZERO];
    let mut back = back();
    assert_eq!(back.facing(&there_and_back, 2, 0.0), -Vec2::RIGHT);
    let corner = [Vec2::ZERO, Vec2::new(200.0, 0.0), Vec2::new(200.0, 900.0)];
    assert!(!back.is_straight(&corner, 2, 0.0));
    let longer = [
        Vec2::ZERO,
        Vec2::new(200.0, 0.0),
        Vec2::new(500.0, 0.0),
        Vec2::new(200.0, 900.0),
    ];
    assert!(back.is_straight(&longer, 2, 0.0));
}
