//! Which crossing is of the day's door.

use super::*;
use crate::testing::{Stage, town};

fn crossed(offset: Vec2, axis: Vec2) -> bool {
    let mut stage = Stage::on(town());
    let at = stage.her.place;
    let task = DistrictDoor {
        door: Some(Door {
            at,
            axis: Vec2::new(0.0, 1.0),
        }),
    };
    stage.lend(|around, _| task.door_crossed(at + offset, axis, around) == Some(at))
}

#[test]
fn a_crossing_counts_on_the_doors_own_line_either_way_and_on_no_other() {
    let down = Vec2::new(0.0, 1.0);
    assert!(crossed(Vec2::ZERO, down));
    assert!(crossed(Vec2::ZERO, Vec2::new(0.0, -1.0)));
    assert!(crossed(Vec2::new(40.0, 0.5), down));
    assert!(!crossed(Vec2::new(0.0, 1.5), down), "another line");
    assert!(!crossed(Vec2::ZERO, Vec2::new(1.0, 0.0)), "across it");
    assert!(!crossed(Vec2::new(2000.0, 0.0), down), "another street");
}

#[test]
fn a_task_with_no_door_is_done_by_no_crossing() {
    let mut stage = Stage::on(town());
    let at = stage.her.place;
    let task = DistrictDoor::default();
    let door = stage.lend(|around, _| task.door_crossed(at, Vec2::DOWN, around));
    assert_eq!(door, None);
}
