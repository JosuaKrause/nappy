use super::*;
use crate::testing::{Stage, across_start, lattice, town_with, up_start};
use base::{CellRect, TileType};
use facts::WorldMap;
use ports::FakeConfirms;

/// The alley that leads through the house block in the second column and the second row, a tile wide.
fn alley() -> CellRect {
    let lattice = lattice();
    let wide = i32::try_from(lattice.across().width()).expect("tiles");
    let from = across_start(&lattice, 1) + wide;
    let x = up_start(&lattice, 1) + i32::try_from(lattice.up().width()).expect("tiles") + 3;
    CellRect::new(x, from, 1, across_start(&lattice, 2) - from)
}

/// A town with one alley that leads through, and so with a mark's tile at either end of it.
pub(super) fn with_an_alley() -> Stage {
    let lot = alley();
    let mut stage = Stage::on(town_with(|draft, _| {
        for y in lot.position.y..lot.position.y + lot.size.y {
            draft.set_tile(Cell::new(lot.position.x, y), TileType::Alley);
        }
        draft.add_alley(lot);
    }));
    stage.run.start_run(7);
    stage
}

fn begun(stage: &mut Stage, day: i64, a_way_stands: bool) -> ResistanceTasks {
    let mut tasks = ResistanceTasks::new();
    stage.lend(|around, _| tasks.begin_day(day, around, &mut FakeConfirms(a_way_stands)));
    tasks
}

#[test]
fn a_task_day_begins_with_a_mark_one_tile_into_an_alley_its_guard_past_it_and_no_arrow() {
    let mut stage = with_an_alley();
    let tasks = begun(&mut stage, 6, true);
    let lot = alley();
    let mark = tasks.mark_on_offer().expect("a mark");
    let tile = stage.city.world_to_tile(mark);
    let last = lot.position.y + lot.size.y - 1;
    assert_eq!(tile.x, lot.position.x);
    assert!([lot.position.y + 1, last - 1].contains(&tile.y), "{tile:?}");
    assert_eq!(tasks.arrow_points_at(&stage.events), None);
    let [(guard, spawn)] = &stage.events.spawned[..] else {
        panic!("one guard");
    };
    assert_eq!(tasks.guard_of_the_mark(), Some(*guard));
    assert_eq!(spawn.row.id(), "alley_robbery");
    let far = if tile.y == lot.position.y + 1 {
        last
    } else {
        lot.position.y
    };
    let far = stage.city.tile_to_world(Cell::new(tile.x, far));
    assert!(spawn.at.distance_to(far) < mark.distance_to(far));
    assert!(spawn.at.distance_to(mark) >= spawn.row.core_within() + REACH);
}

#[test]
fn before_day_six_nothing_is_offered_and_nothing_is_drawn_from_the_street() {
    let mut stage = with_an_alley();
    let tasks = begun(&mut stage, 5, true);
    assert!(tasks.on_offer().is_none());
    assert!(stage.events.spawned.is_empty() && stage.told.is_empty());
}

#[test]
fn a_mark_done_or_failed_is_not_offered_again() {
    let offered = begun(&mut with_an_alley(), 6, true);
    let index = offered.on_offer().expect("a mark").step.index;
    let mut done = with_an_alley();
    done.run
        .complete_resistance_step(index, false, &mut Vec::new());
    assert!(begun(&mut done, 6, true).on_offer().is_none());
    let mut failed = with_an_alley();
    failed.run.fail_resistance_step(index, &mut Vec::new());
    assert!(begun(&mut failed, 6, true).on_offer().is_none());
}

#[test]
fn a_mark_no_way_leads_to_is_no_mark_and_has_no_guard() {
    let mut stage = with_an_alley();
    let tasks = begun(&mut stage, 6, false);
    assert!(tasks.on_offer().is_none());
    assert!(stage.events.spawned.is_empty() && stage.told.is_empty());
}

#[test]
fn a_day_begun_again_offers_the_same_mark_and_puts_the_package_down() {
    let mut stage = with_an_alley();
    let first = begun(&mut stage, 7, true).mark_on_offer();
    stage.run.resistance_mut().pick_up_package();
    assert_eq!(begun(&mut stage, 7, true).mark_on_offer(), first);
    assert!(first.is_some() && !stage.run.resistance().is_carrying_package());
}

#[test]
fn a_guard_with_no_ground_is_none_and_the_mark_stays() {
    let mut stage = with_an_alley();
    let mark = begun(&mut stage, 6, true).mark_on_offer().expect("a mark");
    let mut shut = with_an_alley();
    // The fake's own tiles are 32 px, which the town's are not: all of the mark's column but its own place.
    let column = Cell::new((mark.x() / 32.0) as i32, (mark.y() / 32.0) as i32);
    shut.ways.shut = (0..200)
        .map(|y| Cell::new(column.x, y))
        .filter(|&cell| cell != column)
        .collect();
    let tasks = begun(&mut shut, 6, true);
    let offered = tasks.mark_on_offer().expect("the mark stays");
    assert_eq!(offered.x(), mark.x());
    assert_eq!(tasks.guard_of_the_mark(), None);
    assert_eq!(
        shut.said().last().map(String::as_str),
        Some("chalk mark unguarded: no walkable ground for the robber in 24 draws")
    );
}

#[test]
fn every_task_a_mark_names_has_one_line_of_rules() {
    for step in resistance_steps::all() {
        if step.is_pickup || step.target_kind() == TargetKind::StationDoor {
            continue;
        }
        let lines = TASKS.iter().filter(|line| (line.is_of)(&step)).count();
        assert_eq!(lines, 1, "day {}", step.day);
    }
}
