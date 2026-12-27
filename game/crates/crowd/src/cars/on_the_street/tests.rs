use super::*;
use crate::cars::tests::a_crosswalk::{JUNCTION, across, car, its_lane, streets};

/// Its turn is kept as it goes on in it, and where it is in it is what it says now.
#[test]
fn a_car_goes_on_in_the_turn_it_was_seen_to_take() {
    let streets = streets();
    let turn = streets
        .lays()
        .into_an_arm(its_lane(&streets), across(&streets), 4, 1.0);
    let mut now = car(&streets, 200.0, 60.0);
    now.turn = Some(turn.now());
    let mut kept = CarOnTheStreet::new(&now, &streets);
    let covered = |kept: &CarOnTheStreet| kept.turn.as_ref().map(CarTurn::travelled);
    assert_eq!(covered(&kept), Some(0.0));
    now.turn = Some(TurnNow {
        covered: 12.5,
        ..turn.now()
    });
    now.is_in_the_arc = true;
    kept.is_now(&now, &streets);
    assert_eq!(covered(&kept), Some(12.5));
    assert_eq!(kept.turning_in(), Some(JUNCTION));
    now.turn = None;
    kept.is_now(&now, &streets);
    assert_eq!(covered(&kept), None);
}

/// The junction behind it counts until its tail and the room somebody keeps are past the far crosswalk.
#[test]
fn a_junction_is_left_behind_a_tail_and_some_room_past_it() {
    let streets = streets();
    let far_edge = streets.lattice.across().end_px(4);
    let behind = |past: f64| {
        let mut now = car(&streets, 0.0, 60.0);
        now.place = Vec2::new(now.place.x(), far_edge + past);
        now.junction_ahead = None;
        CarOnTheStreet::new(&now, &streets).left_behind(&streets.lattice, 14.0)
    };
    let half = streets.car.half_length(true);
    assert_eq!(behind(half - 1.0), Some(JUNCTION));
    assert_eq!(behind(half + 10.0), Some(JUNCTION));
    assert_eq!(behind(half + 15.0), None);
}

/// A turn that was moved over for her is another one, and the others go by where that ends.
#[test]
fn a_turn_moved_over_ends_where_it_ends_now() {
    let streets = streets();
    let mut turn = streets
        .lays()
        .into_an_arm(its_lane(&streets), across(&streets), 4, 1.0);
    let mut now = car(&streets, 200.0, 60.0);
    now.turn = Some(turn.now());
    let mut kept = CarOnTheStreet::new(&now, &streets);
    turn.land_off_its_line(6.0);
    now.turn = Some(turn.now());
    kept.is_now(&now, &streets);
    let ends = kept.turn.as_ref().map(CarTurn::lands_at);
    let off = ends.expect("it turns").distance_to(turn.lands_at());
    assert!(off < 0.001, "{off} px off");
}
