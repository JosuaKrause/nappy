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

/// Who works at a van: whether he sells, and the round of one who has a set one.
fn crews() -> Vec<(&'static str, bool, &'static VehicleKit)> {
    let kit = |name: &str| VehicleKit::of(name).expect("a kit");
    vec![
        ("the seller", true, kit("ice_cream_truck")),
        ("the man in the manhole", false, kit("repair_van")),
        ("the cable crew", false, kit("repair_van_cable")),
        ("the power crew", false, kit("repair_van_power")),
    ]
}

#[test]
fn every_step_of_whoever_works_at_a_van_has_its_picture_and_only_the_sewers_man_goes_out_of_sight()
{
    for (who, sells, kit) in crews() {
        let way = if sells { "south" } else { "east" };
        let mut out_of_sight = false;
        for van in 0..20 {
            let mut crew = ports::VanCrew::new(sells, van, kit.worker_round());
            for tenth in 0..1200 {
                crew.go_on_to(f64::from(tenth) * 0.1);
                let step = crew.step();
                if step.is_empty() {
                    out_of_sight = true;
                } else {
                    assert!(shown(kit.people(way), way, step).is_some(), "{who}: {step}");
                }
            }
        }
        assert_eq!(out_of_sight, who == "the man in the manhole", "{who}");
    }
}

#[test]
fn a_set_round_takes_six_seconds_or_more() {
    for (who, sells, kit) in crews() {
        let beats = kit.worker_round().len();
        if beats == 0 {
            continue;
        }
        // Go through it once from where it is taken up, and time the steps until the same order begins again.
        let mut crew = ports::VanCrew::new(sells, 0, kit.worker_round());
        let mut steps: Vec<(String, f64)> = Vec::new();
        for tick in 0..6000 {
            let now = f64::from(tick) * 0.02;
            crew.go_on_to(now);
            if steps.last().is_none_or(|last| last.0 != crew.step()) {
                steps.push((crew.step().to_owned(), now));
            }
        }
        // Whole steps only: the first is the one it was taken up in.
        assert!(steps.len() > beats + 1, "{who}: {steps:?}");
        let round = steps[beats + 1].1 - steps[1].1;
        assert!(round >= 6.0, "{who}: {round}");
    }
}
