//! Whether a run of a street is walked from end to end.

use super::{body_of, closes_a_sidewalk_band, closes_the_run};
use crate::drawn::{a_street, far_off};
use base::{BlockerRole, Cell, CellRect, StreetId, TileType};
use facts::{ClosureKind, EventPlan, RoadClosure};
use rows::event_def::Pavement;
use rows::event_rules::role_for;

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

/// The other side of the rule the seals are measured by (`seals`, `sites/tests/shut.rs`), after the old
/// `tests/test_sidewalk_is_shut.gd`: what stands as a wall by its body is read by the day as shutting its sidewalk,
/// and a row that says it leaves a lane as leaving it, on both sidewalks of a street of each direction.
#[test]
fn the_day_reads_a_wall_row_as_shutting_its_sidewalk_and_a_lane_leaving_one_as_open() {
    let street = a_street();
    let (mut walls, mut lanes) = (0, 0);
    for row in street.rows.all() {
        let stands = row.has_a_body() && !row.moves() && row.stands_on(TileType::Sidewalk);
        let is_a_wall =
            !row.body().is_somebody() && role_for(row, row.own_first_day()) == BlockerRole::Wall;
        if !stands || !(is_a_wall || row.leaves_a_lane()) {
            continue;
        }
        walls += i32::from(is_a_wall);
        lanes += i32::from(row.leaves_a_lane());
        for runs_up in [true, false] {
            // What backs into a wall is put against the east and west walls alone.
            if !runs_up && row.sidewalk_lane() == Pavement::AgainstTheBuilding {
                continue;
            }
            let key = StreetId {
                junction: Cell::new(8, 4),
                runs_up,
            };
            let segment = street.map.street_network().by_key(key).expect("a street");
            let lattice = street.map.lattice();
            let section = if runs_up {
                lattice.up()
            } else {
                lattice.across()
            };
            for high in [false, true] {
                let mut across = section.curb_lanes()[usize::from(high)] as i32;
                if row.sidewalk_lane() == Pavement::AgainstTheBuilding {
                    across = if high { section.width() as i32 - 1 } else { 0 };
                }
                let rect = segment.tile_rect();
                let tile = rect.position
                    + if runs_up {
                        Cell::new(across, rect.size.y / 2)
                    } else {
                        Cell::new(rect.size.x / 2, across)
                    };
                let mut plan = EventPlan::new(row, street.map.grid().middle_of(tile), &[]);
                facts::park_along(&street.city(), &mut plan);
                let band = lattice.sidewalk_bands(rect, !runs_up)[usize::from(high)];
                let bodies: Vec<_> = body_of(street.city(), &plan).into_iter().collect();
                let shut = closes_the_run(street.city(), band, !runs_up, &[&plan], &[])
                    || closes_a_sidewalk_band(street.city(), band, !runs_up, &bodies);
                assert_eq!(
                    shut,
                    !row.leaves_a_lane(),
                    "{} runs up {runs_up}, high {high}",
                    row.id()
                );
            }
        }
    }
    assert!(walls >= 5 && lanes == 2, "{walls} {lanes}");
}
