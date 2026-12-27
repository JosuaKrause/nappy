//! The rules of who shows at a van.

use super::*;
use paint::Shape;

#[test]
fn the_seller_shows_on_the_side_of_the_houses_and_stands_where_a_step_has_no_picture() {
    let people: Vec<Overlay> = [
        "van_seller_left_still",
        "van_seller_right_still",
        "van_seller_right_blink",
        "van_hatch_blink",
    ]
    .iter()
    .map(|name| Overlay::new((*name).to_owned(), Vec2::ZERO))
    .collect();
    let name = |way, step| shown(&people, way, step).map(Overlay::picture);
    assert_eq!(name("north", "blink"), Some("van_seller_right_blink"));
    assert_eq!(name("north", "looks"), Some("van_seller_right_still"));
    assert_eq!(name("south", "looks"), Some("van_seller_left_still"));
    assert_eq!(name("south", "blink"), Some("van_hatch_blink"));
    assert_eq!(name("south", ""), None);
    // Nobody is shown for a step of which nothing is painted, where nobody stands end on either.
    assert_eq!(name("south", "waves").map(|_| ()), Some(()));
    let hatch = [Overlay::new("van_hatch_blink".to_owned(), Vec2::ZERO)];
    assert!(shown(&hatch, "south", "waves").is_none());
}

#[test]
fn a_vehicle_picture_ends_where_its_ground_ends_to_the_south() {
    use crate::vehicles_and_barriers::tests::laid;
    let mut one = crate::tests::seen("police_patrol");
    let kit = VehicleKit::driving_as(one.row.look().picture()).expect("a kit");
    let mut south_of_it = |way: u8, axis: Vec2, name: &str| {
        (one.way, one.facing, one.axis) = (way, axis, axis);
        let all = laid(&VehicleLook, &one);
        let body = all.iter().find(|(its, _)| *its == kit.body(name));
        let Shape::Picture { on, .. } = body.expect("the body").1.what else {
            panic!("a picture");
        };
        on.end().y() - one.place.y()
    };
    let (end_on, side_on) = (
        south_of_it(2, Vec2::DOWN, "south"),
        south_of_it(0, Vec2::RIGHT, "east"),
    );
    // A car is longer than it is wide, so heading south its ground reaches farther down than side on.
    assert!(end_on > side_on && side_on > 0.0, "{end_on} {side_on}");
}

#[test]
fn a_parked_one_seen_end_on_reaches_farther_south_than_side_on() {
    use crate::vehicles_and_barriers::tests::laid;
    use facts::BodyStance;
    use std::rc::Rc;
    let mut one = crate::tests::seen("delivery_van");
    let kit = VehicleKit::of(one.row.body().vehicles()[0]).expect("a kit");
    let stance = BodyStance::by_the_lattice(&one.row, one.place, Vec2::RIGHT);
    one.stance = Some(Rc::new(stance));
    // Where its long shadow has the point it stands on: the southern end of its ground.
    let mut south_of_it = |way: u8, facing: Vec2, name: &str| {
        (one.way, one.facing) = (way, facing);
        let all = laid(&VehicleLook, &one);
        let cast = all.iter().find(|(its, _)| *its == kit.shadow(name));
        let Shape::Picture { on, .. } = cast.expect("a shadow").1.what else {
            panic!("a picture");
        };
        on.position.y() + kit.ground_point_on_the_shadow().y() - one.place.y()
    };
    let end_on = south_of_it(2, Vec2::DOWN, "south");
    let side_on = south_of_it(0, Vec2::RIGHT, "east");
    // Half its length, against half its width.
    assert!(
        end_on > side_on * 1.5 && side_on > 0.0,
        "{end_on} {side_on}"
    );
}
