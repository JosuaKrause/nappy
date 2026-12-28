use super::*;
use base::{CitySizes, StreetLattice};
use facts::CrowdLanes;

/// The way worked out is the way the box is moved along until it covers her.
#[test]
fn the_way_straight_on_is_the_boxs_own() {
    let car = VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR);
    let across = [
        0.0,
        car.half_width(false) - 0.5,
        car.half_width(false) + 0.5,
    ];
    for beside in across {
        let here = Vec2::new(200.0, beside);
        let until = CarStrike::straight_on_until(&car, false, 200.0, beside, 1.0);
        let covers = |on: f64| CarStrike::covers(&car, Vec2::new(on, 0.0), Vec2::RIGHT, here, 1.0);
        let first = (0..=200).map(f64::from).find(|on| covers(*on));
        match first {
            Some(first) => assert!((first - until).abs() <= 1.0, "{beside}: {first} {until}"),
            None => assert_eq!(until, f64::INFINITY),
        }
    }
    assert_eq!(
        CarStrike::straight_on_until(&car, false, -1.0, 0.0, 1.0),
        f64::INFINITY
    );
}

/// On its lane's line a car never strikes anybody who stands on a sidewalk of the game's streets: its box stops short of
/// both curbs, or somebody who never left the sidewalk is run over.
#[test]
fn a_cars_strike_box_never_reaches_over_the_curb() {
    let car = VehicleFootprint::of(base::vehicle_footprint::CROWD_CAR);
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for runs_up in [true, false] {
        let street = lattice.streets(runs_up);
        let road_from = street.start_px(1) + street.px_of(street.road_start());
        for way in [1.0, -1.0] {
            let line = CrowdLanes::lane_center(street, 1, CrowdLanes::road_lane(street, way));
            let at = |across: f64, along: f64| {
                if runs_up {
                    Vec2::new(across, along)
                } else {
                    Vec2::new(along, across)
                }
            };
            let heading = if runs_up { Vec2::DOWN } else { Vec2::RIGHT } * way;
            let covers = |across: f64, ahead: f64| {
                let here = at(across, 1000.0 + way * ahead);
                CarStrike::covers(&car, at(line, 1000.0), heading, here, 1.0)
            };
            for ahead in (0..60).map(f64::from) {
                for curb in [road_from, road_from + street.road_px()] {
                    assert!(!covers(curb, ahead), "{runs_up} {way}: {curb}, {ahead} on");
                }
            }
            assert!(covers(line, 0.0), "{runs_up} {way}: and it does strike");
        }
    }
}
