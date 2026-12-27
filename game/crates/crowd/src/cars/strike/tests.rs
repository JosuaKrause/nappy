use super::*;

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
