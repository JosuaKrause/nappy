//! Nobody stands where a parked vehicle is drawn over him.

use super::NobodyHidden;
use crate::drawn::{Street, a_street, allows, far_off};
use base::Rect;
use facts::{DrawnBox, EventPlan};
use ports::FakeDrawnBoxes;
use std::rc::Rc;

/// Whether the candidate is allowed beside one who stands, the van row standing for every vehicle and the busker for
/// everybody. The boxes are given from the foot of whoever they are of, the two standing on one line.
fn said(vehicle: Option<DrawnBox>, person: Option<DrawnBox>, candidate: &str, other: &str) -> bool {
    let street: Street = a_street();
    let boxes = FakeDrawnBoxes {
        vehicles: vehicle
            .into_iter()
            .map(|drawn| ("delivery_van", drawn))
            .collect(),
        people: person.into_iter().map(|drawn| ("busker", drawn)).collect(),
    };
    let plan =
        |id: &str, along: i32| -> EventPlan { street.plan(id, street.tile(far_off(), along, 1)) };
    let mut rule = NobodyHidden(Rc::new(boxes));
    allows(
        &mut rule,
        street.city(),
        &plan(candidate, 2),
        &[&plan(other, 8)],
    )
}

#[test]
fn a_vehicle_drawn_after_a_man_hides_him_and_one_drawn_before_him_does_not() {
    let man = DrawnBox::new(Rect::new(-10.0, -40.0, 20.0, 40.0), 0.0, 0.0);
    let cases = [
        (Rect::new(-300.0, -10.0, 600.0, 60.0), 30.0, false),
        (Rect::new(-300.0, -10.0, 600.0, 60.0), -20.0, true),
        (Rect::new(-300.0, 1.0, 600.0, 60.0), 30.0, true),
    ];
    for (bounds, stands, allowed) in cases {
        let van = DrawnBox::new(bounds, stands, 0.0);
        let man_second = said(
            Some(van.clone()),
            Some(man.clone()),
            "busker",
            "delivery_van",
        );
        assert_eq!(man_second, allowed, "{bounds:?} {stands}");
        let van_second = said(
            Some(van.clone()),
            Some(man.clone()),
            "delivery_van",
            "busker",
        );
        assert_eq!(van_second, allowed, "{bounds:?} {stands}");
    }
}

#[test]
fn what_is_part_of_a_place_may_be_covered_up_to_its_share() {
    let part = DrawnBox::new(Rect::new(-10.0, -40.0, 20.0, 40.0), 0.0, 0.5);
    let little = DrawnBox::new(Rect::new(-300.0, -10.0, 600.0, 60.0), 30.0, 0.0);
    let much = DrawnBox::new(Rect::new(-300.0, -30.0, 600.0, 80.0), 30.0, 0.0);
    assert!(said(
        Some(little),
        Some(part.clone()),
        "busker",
        "delivery_van"
    ));
    assert!(!said(Some(much), Some(part), "busker", "delivery_van"));
}
