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

/// The door of a street across: a hut to each side and the boom between them, on the street's own tiles.
fn a_door(stage: &Stage, with_a_boom: bool) -> (RegionPlan, Cell, [Vec2; 2], Vec2) {
    let network = stage.city.map.street_network();
    let tile = stage.city.world_to_tile(stage.her.place) + Cell::new(6, 0);
    let segment = *network.segment_containing(tile).expect("a street");
    let middle = stage.city.tile_rect_to_world(segment.tile_rect()).center();
    let huts = [middle - Vec2::new(40.0, 0.0), middle + Vec2::new(40.0, 0.0)];
    let mut districts = RegionPlan::new();
    districts.add_door(segment);
    let mut add = |is_it: fn(&rows::EventDef) -> bool, at: Vec2| {
        let row = stage.rows.all().iter().find(|row| is_it(row));
        let row = std::rc::Rc::clone(row.expect("a row"));
        let mut plan = EventPlan::new(&row, at, &[]);
        plan.face(Vec2::DOWN);
        districts.add_door_plan(plan);
    };
    // The east one is told of first: the order is by where they stand.
    add(rows::EventDef::detains_again, huts[1]);
    add(rows::EventDef::detains_again, huts[0]);
    if with_a_boom {
        add(rows::EventDef::is_a_boom, middle);
    }
    (districts, segment.tile_rect().position, huts, middle)
}

#[test]
fn either_hut_may_be_the_one_pointed_at_and_the_boom_is_the_doors_own_line() {
    let stage = Stage::on(town());
    for with_a_boom in [true, false] {
        let (districts, tile, huts, middle) = a_door(&stage, with_a_boom);
        let mut chance = Random::new(5);
        let mut seen = [0, 0];
        for _ in 0..40 {
            let found = a_gatehouse_at(tile, &districts, &stage.city, &mut chance);
            let (at, door) = found.expect("a door with huts");
            seen[usize::from(at == huts[1])] += 1;
            assert!(huts.contains(&at));
            assert_eq!(door.at, if with_a_boom { middle } else { huts[0] });
        }
        assert!(seen[0] > 5 && seen[1] > 5, "{seen:?}");
    }
}
