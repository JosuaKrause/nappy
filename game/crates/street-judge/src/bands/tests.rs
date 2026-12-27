//! Whether a run of a street is walked from end to end.

use super::{body_of, closes_a_sidewalk_band, closes_the_run};
use crate::drawn::{a_street, far_off};
use base::CellRect;
use facts::{ClosureKind, EventPlan, RoadClosure};

#[test]
fn a_run_is_shut_by_what_costs_on_both_sidewalks_however_free_the_road() {
    let street = a_street();
    let rect = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("it")
        .tile_rect();
    let last = street.map.lattice().across().width() as i32 - 1;
    let above = street.plan("leaf_blower", street.tile(far_off(), 4, 0));
    let below = street.plan("leaf_blower", street.tile(far_off(), 4, last));
    let closed = |rows: &[&EventPlan]| closes_the_run(street.city(), rect, true, rows, &[]);
    assert!(!closed(&[]));
    assert!(!closed(&[&above]));
    assert!(closed(&[&above, &below]));
}

#[test]
fn a_closed_sidewalk_has_no_lane() {
    let mut street = a_street();
    let rect = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("it")
        .tile_rect();
    let band: CellRect = street.map.lattice().sidewalk_bands(rect, true)[0];
    assert!(!closes_a_sidewalk_band(street.city(), band, true, &[]));
    let segments = street.map.street_network().segments();
    let shut = segments
        .iter()
        .find(|one| one.key() == far_off())
        .expect("it");
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, *shut);
    street.today.close_streets(&street.map, &[closure], &[]);
    assert!(closes_a_sidewalk_band(street.city(), band, true, &[]));
}

#[test]
fn bodies_alone_shut_a_run_and_the_road_is_no_way_past_them() {
    let street = a_street();
    let rect = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("it")
        .tile_rect();
    let last = street.map.lattice().across().width() as i32 - 1;
    let body = |across: i32| {
        let plan = street.plan("food_cart", street.tile(far_off(), 4, across));
        body_of(street.city(), &plan).expect("a body")
    };
    let closed = |bodies: &[_]| closes_the_run(street.city(), rect, true, &[], bodies);
    assert!(!closed(&[body(0), body(1)]));
    assert!(closed(&[body(0), body(1), body(last - 1), body(last)]));
}

#[test]
fn a_row_is_gathered_from_as_far_as_its_body_keeps_her_off() {
    let street = a_street();
    let mut asked = 0;
    for row in street.rows.all() {
        if row.obstructs_within() > 0.0 && !row.body().stands_on_its_ground() {
            let keeps_her_off = row.obstructs_within() + base::tuning::PLAYER_BODY_RADIUS;
            assert!(super::lane_reach_of(row) >= keeps_her_off, "{}", row.id());
            asked += 1;
        }
    }
    assert!(asked > 0);
}
