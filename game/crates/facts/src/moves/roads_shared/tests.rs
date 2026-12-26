//! The road an event's car and the crowd's cars share, and the way a driving car means to take (the old
//! `test_road_share.gd`).

use super::*;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn crowd_car() -> VehicleFootprint {
    VehicleFootprint::of("crowd_car")
}

fn car(at: Vec2, heading: Vec2) -> CarOnTheRoad {
    CarOnTheRoad::new(at, heading, crowd_car().half_extents(heading))
}

/// Straight on to the right from the origin for `length` px.
fn straight(length: f64) -> DrivenWay {
    let mut way = DrivenWay::new(&crowd_car());
    way.goes_straight(Vec2::ZERO, Vec2::RIGHT, length);
    way
}

fn told(cars: &[CarOnTheRoad]) -> RoadShare {
    let mut share = RoadShare::default();
    share.asks(&car(Vec2::ZERO, Vec2::RIGHT), &straight(300.0));
    share.tell(cars, &OrderedMap::new());
    share
}

#[test]
fn the_room_along_a_straight_way_ends_at_the_bumper_of_the_car_before() {
    let truck = VehicleFootprint::of("fire_truck");
    for (on, vertical) in [(Vec2::RIGHT, false), (Vec2::DOWN, true)] {
        let mut way = DrivenWay::new(&truck);
        way.goes_straight(Vec2::ZERO, on, 500.0);
        let bumpers = truck.half_length(vertical) + crowd_car().half_length(vertical);
        let ahead = told(&[car(on * 300.0, on)]);
        let room = ahead.room_along(&way, 500.0);
        assert!((room - (300.0 - bumpers)).abs() < 0.01, "{room}");
        // A car in the other lane, one behind it, and one further off than it looks are no matter.
        let lane = on.orthogonal() * if vertical { 64.0 } else { 48.0 };
        let beside = told(&[car(on * 300.0 + lane, -on)]);
        assert_eq!(beside.room_along(&way, 500.0), f64::INFINITY);
        let behind = told(&[car(-on * (bumpers - 4.0), on)]);
        assert_eq!(behind.room_along(&way, 500.0), f64::INFINITY);
        assert_eq!(ahead.room_along(&way, 100.0), f64::INFINITY);
    }
}

/// Behind it by less than what counts as touching, the car is one it has to mind.
#[test]
fn one_behind_that_touches_it_is_in_its_way() {
    let way = straight(500.0);
    let overlapping = told(&[car(at(-20.0, 0.0), Vec2::RIGHT)]);
    assert_eq!(
        overlapping.room_along(&way, 500.0),
        f64::INFINITY,
        "behind its middle"
    );
    let ahead = told(&[car(at(1.0, 0.0), Vec2::RIGHT)]);
    assert_eq!(ahead.room_along(&way, 500.0), 0.0);
}

#[test]
fn a_way_of_no_pieces_has_all_the_room() {
    let share = told(&[car(at(100.0, 0.0), Vec2::RIGHT)]);
    assert_eq!(
        share.room_along(&DrivenWay::new(&crowd_car()), 500.0),
        f64::INFINITY
    );
}

/// Cars that graze each other's ground by no more than a pixel are past each other.
#[test]
fn a_car_that_only_grazes_is_past() {
    let half = crowd_car().half_extents(Vec2::RIGHT);
    let just_in = 2.0 * half.y() - 0.5;
    let way = straight(500.0);
    let grazed = told(&[car(at(300.0, just_in), Vec2::RIGHT)]);
    assert_eq!(grazed.room_along(&way, 500.0), f64::INFINITY);
    let met = told(&[car(at(300.0, 2.0 * half.y() - 1.5), Vec2::RIGHT)]);
    assert!(met.room_along(&way, 500.0).is_finite());
}

#[test]
fn a_car_in_the_street_it_turns_into_is_met_on_its_arc() {
    let truck = VehicleFootprint::of("fire_truck");
    let mut way = DrivenWay::new(&truck);
    way.goes_straight(Vec2::ZERO, Vec2::RIGHT, 100.0);
    // A quarter turn of 80 px radius to the right, then on down the screen.
    let arc = [
        (at(100.0, 0.0), at(1.0, 0.0)),
        (at(131.0, 6.0), at(0.92, 0.38)),
        (at(156.0, 23.0), at(0.71, 0.71)),
        (at(174.0, 49.0), at(0.38, 0.92)),
        (at(180.0, 80.0), at(0.0, 1.0)),
        (at(180.0, 112.0), at(0.0, 1.0)),
    ];
    for (place, heading) in arc {
        way.passes(place, heading);
    }
    let passed = told(&[car(at(400.0, 0.0), Vec2::LEFT)]);
    assert_eq!(passed.room_along(&way, 400.0), f64::INFINITY);
    let there = told(&[car(at(180.0, 190.0), Vec2::DOWN)]);
    let room = there.room_along(&way, 400.0);
    assert!(room > 100.0 && room < 300.0, "{room}");
}

#[test]
fn a_box_held_by_the_crossing_street_is_in_the_way_of_one_going_straight_on() {
    let bounds = Cell::new(3, 4);
    let mut share = RoadShare::default();
    share.asks(&car(Vec2::ZERO, Vec2::RIGHT), &straight(300.0));
    let held: OrderedMap<Cell, i64> = [(bounds, RoadShare::HELD_ACROSS)].into_iter().collect();
    share.tell(&[], &held);
    assert!(share.is_in_the_way_in(bounds, true, false));
    assert!(
        !share.is_in_the_way_in(bounds, false, false),
        "its own street's"
    );
    assert!(
        share.is_in_the_way_in(bounds, false, true),
        "but is of one that turns"
    );
    assert!(!share.is_in_the_way_in(Cell::new(3, 5), true, true));
    assert_eq!((RoadShare::HELD_UP, RoadShare::HELD_ACROSS), (1, 2));
}

/// The crowd is told of its cars while an event's car asks, for three of its ticks after the last ask.
#[test]
fn what_was_told_is_let_go_three_ticks_after_the_last_ask() {
    let mut share = RoadShare::default();
    assert!(!share.is_asked());
    share.asks(&car(Vec2::ZERO, Vec2::RIGHT), &straight(300.0));
    let held: OrderedMap<Cell, i64> = [(Cell::ZERO, RoadShare::HELD_UP)].into_iter().collect();
    let cars = [car(at(150.0, 0.0), Vec2::RIGHT)];
    for tick in 0..2 {
        share.tell(&cars, &held);
        assert!(share.is_asked(), "tick {tick}");
        assert!(share.is_in_the_way_in(Cell::ZERO, true, true));
        assert!(share.room_along(&straight(300.0), 300.0).is_finite());
    }
    share.tell(&cars, &held);
    assert!(!share.is_asked());
    assert!(!share.is_in_the_way_in(Cell::ZERO, true, true));
    assert_eq!(share.room_along(&straight(300.0), 300.0), f64::INFINITY);
}

#[test]
fn no_car_is_set_down_on_the_one_that_asks_nor_right_behind_it() {
    let half = crowd_car().half_extents(Vec2::RIGHT);
    let gap = 8.0;
    let mut share = RoadShare::default();
    let clear =
        |share: &RoadShare, x: f64, y: f64| share.is_clear_of_it(at(x, y), Vec2::RIGHT, half, gap);
    assert!(clear(&share, 0.0, 0.0), "nobody asks at first");
    share.asks(&car(Vec2::ZERO, Vec2::RIGHT), &straight(300.0));
    let behind = -2.0 * half.x() - gap;
    assert!(!clear(&share, behind + 2.0, 0.0));
    assert!(clear(&share, behind - 1.0, 0.0));
    assert!(clear(&share, 0.0, 48.0), "the lane beside it");
    assert!(!clear(&share, 250.0, 0.0), "in its lane before it");
    assert!(share.is_clear_of_it(at(250.0, 48.0), Vec2::LEFT, half, gap));
    assert!(
        clear(&share, 300.0 + 2.0 * half.x() + 1.0, 0.0),
        "past where it goes"
    );
}

#[test]
fn nobody_sets_out_over_the_road_it_comes_along() {
    let mut share = RoadShare::default();
    let curb = at(200.0, 50.0);
    assert!(!share.comes_over(curb, Vec2::UP), "nobody coming");
    share.asks(&car(Vec2::ZERO, Vec2::RIGHT), &straight(300.0));
    assert!(share.comes_over(curb, Vec2::UP));
    assert!(!share.comes_over(curb, Vec2::DOWN), "away from it");
    assert!(
        !share.comes_over(curb - at(400.0, 0.0), Vec2::UP),
        "behind it"
    );
    share.is_held(true);
    assert!(!share.comes_over(curb, Vec2::UP), "a red light holds it");
    share.is_held(false);
    assert!(share.comes_over(curb, Vec2::UP));
}

/// Somebody sets out over half of the widest road, 64 px, to each side of the middle of his way, 8 px wide to either
/// side of it.
#[test]
fn the_crossing_is_a_road_long_and_a_walker_narrow() {
    let mut share = RoadShare::default();
    let mut way = DrivenWay::new(&crowd_car());
    way.goes_straight(at(-200.0, 100.0), Vec2::RIGHT, 400.0);
    share.asks(&car(at(-200.0, 100.0), Vec2::RIGHT), &way);
    let half = crowd_car().half_extents(Vec2::RIGHT);
    // His ground reaches 64 px past its middle, itself 64 px on: it meets the car's side but for the pixel of a graze.
    let first = 100.0 - half.y() + 1.0 - 128.0;
    assert!(share.comes_over(at(0.0, first + 0.5), Vec2::DOWN));
    assert!(!share.comes_over(at(0.0, first - 0.5), Vec2::DOWN));
    // As far as the way goes and the car's nose and his own width past that.
    let last = 200.0 + half.x() + 8.0;
    assert!(share.comes_over(at(last - 0.5, 50.0), Vec2::DOWN));
    assert!(!share.comes_over(at(last + 0.5, 50.0), Vec2::DOWN));
}

#[test]
fn a_box_is_taken_or_cleared_for_one_tick() {
    let mut share = RoadShare::default();
    share.takes(Cell::ONE);
    share.takes(Cell::ONE);
    share.clears(Cell::new(2, 2), Vec2::RIGHT);
    assert_eq!(share.boxes_taken(), [Cell::ONE]);
    assert!(share.boxes_taken().is_empty());
    let cleared = share.boxes_cleared();
    assert_eq!(cleared.get(&Cell::new(2, 2)), Some(&Vec2::RIGHT));
    assert_eq!(cleared.len(), 1);
    assert!(share.boxes_cleared().is_empty());
}

#[test]
fn a_way_tells_its_length_and_where_it_turns() {
    let mut way = straight(100.0);
    assert_eq!(way.turns_after(), f64::INFINITY);
    way.passes(at(100.0, 0.0), Vec2::RIGHT);
    way.passes(at(104.0, 1.0), Vec2::RIGHT);
    assert_eq!(DrivenWay::PLACES_EVERY, 4.0);
    assert_eq!(way.length(), 100.0 + 2.0 * DrivenWay::PLACES_EVERY);
    assert_eq!(way.turns_after(), 100.0, "its first arc");
    assert_eq!(way.pieces()[2].begins_after(), 104.0);
    assert_eq!(way.pieces()[2].length(), 0.0);
    assert_eq!(way.pieces()[0].place(5.0), at(5.0, 0.0));
    assert!(!way.is_turning_onto(true) && !way.is_turning_onto(false));
    way.turns_onto(true);
    assert!(way.is_turning_onto(true) && !way.is_turning_onto(false));
    way.turns_onto(false);
    assert!(way.is_turning_onto(true) && way.is_turning_onto(false));
}

/// The places along an arc count only near the ground where one lies; far off, the straight pieces are all of it.
#[test]
fn far_from_its_arcs_only_the_straight_pieces_can_be_over_ground() {
    let mut way = straight(100.0);
    way.passes(at(400.0, 0.0), Vec2::RIGHT);
    way.passes(at(410.0, 4.0), Vec2::RIGHT);
    let ground = |x: f64| Rect {
        position: at(x, -10.0),
        size: at(20.0, 20.0),
    };
    assert_eq!(way.pieces_near(ground(400.0)).len(), 3);
    assert_eq!(way.pieces_near(ground(2000.0)).len(), 1);
}

#[test]
fn a_vehicle_touches_her_where_its_front_or_side_would_reach_within_its_road() {
    let way = straight(300.0);
    let her = HerGround::new(at(200.0, 0.0));
    assert!(way.touches(&her, 300.0, her.middle(), her.stroller()));
    assert!(
        !way.touches(&her, 100.0, her.middle(), her.stroller()),
        "not as far as that"
    );
    let beside = HerGround::new(at(200.0, 100.0));
    assert!(!way.touches(&beside, 300.0, beside.middle(), beside.stroller()));
    assert!(
        way.touches(&beside, 300.0, her.middle(), her.stroller()),
        "asked of another place"
    );
    assert!(way.stays_clear_of(&beside, Vec2::ZERO, 300.0));
    assert!(!way.stays_clear_of(&her, Vec2::ZERO, 300.0));
    assert!(
        way.stays_clear_of(&her, Vec2::ZERO, -1.0),
        "no piece begins within no road"
    );
}

/// One behind it that is within 12 px of touching it waits for it, however its way comes round to that car; one
/// further back is in its way.
#[test]
fn one_behind_counts_as_beside_it_within_twelve_px() {
    let mut way = straight(10.0);
    way.goes_straight(Vec2::ZERO, Vec2::LEFT, 400.0);
    let half = crowd_car().half_extents(Vec2::RIGHT);
    let back = |gap: f64| told(&[car(at(-2.0 * half.x() - gap, 0.0), Vec2::RIGHT)]);
    assert_eq!(back(11.0).room_along(&way, 500.0), f64::INFINITY);
    assert!(back(13.0).room_along(&way, 500.0).is_finite());
}

/// A turn longer than its vehicle reaches is asked of the whole box round its places: ground beside its first place
/// finds it, as far off as any of the vehicle's ground is seen and no further.
#[test]
fn the_places_of_an_arc_count_as_far_from_every_one_of_them_as_the_vehicle_reaches() {
    let truck = VehicleFootprint::of("fire_truck");
    let mut way = DrivenWay::new(&truck);
    way.goes_straight(Vec2::ZERO, Vec2::RIGHT, 100.0);
    for place in [at(400.0, 0.0), at(500.0, 40.0), at(600.0, 300.0)] {
        way.passes(place, Vec2::RIGHT);
    }
    let reach = truck.reach();
    assert!(reach < 200.0, "the last place is out of its reach: {reach}");
    let pieces = |left: f64, top: f64| {
        way.pieces_near(Rect {
            position: at(left, top),
            size: at(10.0, 10.0),
        })
        .len()
    };
    assert_eq!(pieces(395.0, -5.0), 4, "on its first place");
    assert_eq!(
        pieces(400.0 - reach - 9.0, -5.0),
        4,
        "just inside, before it"
    );
    assert_eq!(pieces(400.0 - reach - 11.0, -5.0), 1, "just outside");
    assert_eq!(
        pieces(595.0, 300.0 + reach - 1.0),
        4,
        "just inside, past the last"
    );
    assert_eq!(pieces(595.0, 300.0 + reach + 1.0), 1);
}

#[test]
fn a_piece_of_a_way_tells_what_it_was_made_of() {
    let way = straight(100.0);
    assert_eq!(way.vehicle(), &crowd_car());
    let piece = WayPiece::new(&crowd_car(), at(5.0, 6.0), Vec2::DOWN, 40.0, 12.0);
    assert_eq!((piece.begins_after(), piece.length()), (12.0, 40.0));
    assert_eq!(piece.heading(), Vec2::DOWN);
    assert_eq!(piece.place(10.0), at(5.0, 16.0));
    assert_eq!(
        piece.there(),
        VehicleThere::new(&crowd_car(), at(5.0, 6.0), Vec2::DOWN)
    );
}

/// Two cars' ground overlaps by as much as the least they would have to move apart, and is below nothing with room
/// between them.
#[test]
fn the_overlap_of_two_cars_is_the_least_way_out() {
    let half = crowd_car().half_extents(Vec2::RIGHT);
    let one = car(at(3.0, 7.0), Vec2::RIGHT);
    assert_eq!(one.at(), at(3.0, 7.0));
    let along = |x: f64| one.overlap(at(3.0 + x, 7.0), Vec2::RIGHT, half);
    assert!((along(2.0 * half.x() - 5.0) - 5.0).abs() < 0.001);
    assert!((along(2.0 * half.x() + 3.0) + 3.0).abs() < 0.001);
}
