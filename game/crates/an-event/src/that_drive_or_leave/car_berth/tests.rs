use super::*;
use base::VehicleFootprint;

#[test]
fn it_comes_to_another_pace_as_the_crowds_cars_do() {
    let mut berth = CarBerth::default();
    assert_eq!(
        berth.pace(60.0, 0.1),
        60.0,
        "its own where nothing holds it down"
    );
    berth.go_at(10.0);
    assert_eq!(berth.pace(60.0, 0.01), 60.0 - tuning::CAR_BRAKE * 0.01);
    let was = berth;
    berth.go_at(f64::INFINITY);
    assert_eq!(berth.pace(60.0, 0.01), was.pace + CAR_ACCELERATE * 0.01);
}

#[test]
fn a_step_taken_back_leaves_it_as_far_over_and_no_faster_than_it_is_to_go() {
    let mut berth = CarBerth::default();
    berth.keep(6.0);
    berth.faces(Vec2::RIGHT);
    berth.drives(20.0);
    let was = berth;
    berth.drives(20.0);
    berth.go_at(5.0);
    berth.pace(60.0, 0.1);
    berth.take_back(&was);
    assert_eq!(
        (berth.over.over, berth.pace, berth.wanted),
        (was.over.over, 5.0, 5.0)
    );
}

#[test]
fn it_keeps_toward_the_middle_of_the_road_and_on_that_side_when_it_turns_round() {
    let over = |heading: Vec2, against: bool| {
        let mut berth = CarBerth::default();
        berth.faces(heading);
        berth.lies_in_its_lane(heading, against);
        berth.keep(6.0);
        for _ in 0..200 {
            berth.drives(1.0);
        }
        berth
    };
    let toward = Berth::toward_the_middle(Vec2::RIGHT);
    assert_eq!(over(Vec2::RIGHT, false).beside(), toward * 6.0);
    let mut against = over(Vec2::RIGHT, true);
    assert_eq!(against.beside(), toward * -6.0);
    against.lies_in_its_lane(Vec2::RIGHT, false);
    assert_eq!(
        against.beside(),
        toward * -6.0,
        "one that is over is on the side it went to"
    );
    let mut turned = over(Vec2::RIGHT, false);
    turned.faces(-Vec2::RIGHT);
    assert_eq!(turned.beside(), toward * 6.0);
}

#[test]
fn the_way_it_lays_is_as_far_over_as_it_is() {
    let mut berth = CarBerth::default();
    berth.keep(6.0);
    berth.faces(Vec2::RIGHT);
    berth.drives(2000.0);
    let mut way = DrivenWay::new(&VehicleFootprint::of("police_car"));
    let from = Vec2::new(100.0, 100.0);
    berth.lay(&mut way, from, Vec2::RIGHT, 50.0);
    let first = way.pieces().first().expect("a piece").place(0.0);
    assert!((first - from - berth.beside()).length() < 0.01);
    assert!(berth.beside() != Vec2::ZERO);
}

#[test]
fn a_way_laid_the_other_way_round_lies_on_the_side_it_is_on() {
    let mut berth = CarBerth::default();
    berth.keep(6.0);
    berth.faces(Vec2::RIGHT);
    berth.drives(2000.0);
    let mut way = DrivenWay::new(&VehicleFootprint::of("police_car"));
    let from = Vec2::new(100.0, 100.0);
    berth.lay(&mut way, from, -Vec2::RIGHT, 50.0);
    let first = way.pieces().first().expect("a piece").place(0.0);
    assert!((first - from - berth.beside()).length() < 0.01, "{first:?}");
}
