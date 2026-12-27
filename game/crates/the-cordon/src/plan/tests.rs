//! Which stretch the last gap is.

use crate::rig::Closing;
use base::Vec2;
use facts::EventPlan;
use ports::{Cordon, DaysPlans};
use std::rc::Rc;

/// The gap of a cordon set out with her at the park's middle, after `lay` has put down what it puts.
fn gap(lay: impl FnOnce(&mut Closing)) -> Vec2 {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -100.0);
    lay(&mut park);
    park.step();
    park.cordon.last_gap
}

/// A barricade a tile out from `gap`, across the line from the park's middle.
fn barricade_beyond(park: &mut Closing, gap: Vec2) -> facts::PlanId {
    let lattice = Rc::new(park.city.map.lattice().clone());
    let rows = rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("barricade").expect("a row");
    park.plans
        .add(EventPlan::new(&row, gap - Vec2::new(0.0, 44.0), &[]))
}

#[test]
fn the_gap_is_never_one_with_a_body_outside_it_until_that_body_is_spent() {
    let open = gap(|_| {});
    let moved = gap(|park| {
        barricade_beyond(park, open);
    });
    assert!(moved.distance_to(open) > 32.0, "{open:?} {moved:?}");
    let spent = gap(|park| {
        let id = barricade_beyond(park, open);
        park.plans.today_mut(id).spend();
    });
    assert_eq!(spent, open);
}

#[test]
fn the_gap_opens_onto_ground_that_reaches_home_under_what_the_day_has_shut() {
    let open = gap(|_| {});
    // The sidewalk the whole way along outside that side is shut by the day.
    let moved = gap(|park| {
        let area = park.city.map.calm_area_rect(park.block);
        let shut: Vec<base::Cell> = (-3..area.size.x + 3)
            .flat_map(|x| [-1, -2, -3].map(|y| area.position + base::Cell::new(x, y)))
            .collect();
        let city = facts::CityNow {
            map: &park.city.map,
            today: &park.city.today,
        };
        park.cordon.go_up(city, park.block, &shut);
    });
    assert!(open.y() < moved.y(), "{open:?} {moved:?}");
}
