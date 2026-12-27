//! The box a thing on its own ground is drawn in: that ground, and as high over it as it stands.

use crate::the_event::testing::*;
use ports::LiveEvent;

#[test]
fn a_parked_car_is_drawn_from_above_its_ground_down_to_the_near_side_of_it() {
    let row = row_of(|d| d.body = rows::BodySpec::vehicle(&["police_car"]));
    let mut street = Street::new();
    let event = street.with(&row, Vec::new());
    let (drawn, ground) = (event.now().drawn, event.now().solid_box.expect("solid"));
    let high = base::VehicleFootprint::of("police_car").high_as_seen();
    assert!(high > 0.0);
    assert!((ground.position.y() - drawn.position.y() - high).abs() < 1e-3);
    assert_eq!(drawn.end(), ground.end());
    assert_eq!(drawn.position.x(), ground.position.x());
}
