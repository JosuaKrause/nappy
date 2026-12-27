//! A run across her path, on open ground all round her: the fake way-finder cuts it at a shut tile.

use super::*;
use crate::sent_to_her::testing::{Street, at, open_ground};
use facts::EventPlan;
use ports::DaysPlans;

/// Sends a cat across her path as she walks right, with a tile shut so many tiles above (below, where negative) the
/// place the run crosses her line. Returns the way, where it crosses and how near it may start.
fn run(street: &mut Street, shut: &[i32]) -> (Option<Sited>, Vec2, f64) {
    let row = street.row("cat_dash");
    let her = street.her.place;
    let crosses = her + Vec2::RIGHT * row.ahead_of_player_lead();
    let column = (crosses.x() / TILE).floor() as i32;
    street.ways.shut = shut.iter().map(|k| Cell::new(column, 30 - k)).collect();
    let (queue, ways) = (&mut Queue::default(), ClearWays::of_the_day(&street.plans));
    let found = find(&row, her, Vec2::RIGHT, queue, &ways, &street.around());
    (found, crosses, row.nearest_crouch())
}

#[test]
fn a_run_starts_no_nearer_her_line_than_its_row_crouches() {
    let mut street = open_ground();
    // Two tiles away on both sides leaves a run of 40 px or so each way, which is under its crouch.
    let (found, _, nearest) = run(&mut street, &[2, -2]);
    assert!(nearest > 3.0 * TILE);
    assert_eq!(found, None);
    for (shut, side) in [(2, 1.0), (-2, -1.0)] {
        let (found, crosses, nearest) = run(&mut street, &[shut]);
        let way = found.expect("the other side has room");
        let start = way.path[0];
        assert!((start.y() - crosses.y()) * side >= nearest, "{start:?}");
        assert_eq!(way.crosses_at, Some(crosses));
    }
}

#[test]
fn a_way_past_a_door_of_the_day_is_not_taken() {
    let mut street = open_ground();
    let (open, crosses, _) = run(&mut street, &[]);
    assert!(open.is_some());
    let hut = street.row("checkpoint_hut");
    let id = street.plans.add(EventPlan::new(&hut, crosses, &[]));
    street.plans.plan_mut(id).stand_as_a_door();
    assert_eq!(run(&mut street, &[]).0, None);
    assert_eq!(at(Cell::new(10, 30)), street.her.place);
}
