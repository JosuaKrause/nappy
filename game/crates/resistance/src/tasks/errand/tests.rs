//! How long he stays when he took the note.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, town};
use base::Cell;
use facts::WorldMap;
use ports::EventNow;
use rows::resistance_steps;

fn a_man(stage: &mut Stage, at: Vec2) -> EventId {
    let row = stage.rows.by_id("homeless_yeller").expect("a row");
    stage.events.stand(EventNow::standing(&row, at))
}

#[test]
fn a_man_with_the_note_shouts_on_for_two_and_a_half_seconds_and_leaves_once() {
    let mut stage = Stage::on(town());
    let man = a_man(&mut stage, Vec2::ZERO);
    let mut errand = Errand {
        lingering: Some((man, LINGERS_FOR)),
        ..Errand::default()
    };
    let mut bench = Bench::where_a_way(true);
    for _ in 0..4 {
        bench.lend(&mut stage, |lent| errand.after(0.5, lent));
    }
    // Two seconds and seven sixteenths: still short of it.
    bench.lend(&mut stage, |lent| errand.after(0.4375, lent));
    assert!(stage.events.told.is_empty());
    for _ in 0..2 {
        bench.lend(&mut stage, |lent| errand.after(0.0625, lent));
    }
    let told: Vec<EventId> = stage.events.told.iter().map(|(id, _)| *id).collect();
    assert_eq!(told, [man]);
    assert!(matches!(
        stage.events.told[0].1,
        EventWord::LeaveForACompletedTask
    ));
}

/// Where nothing on the circle round her takes him, he stands in the nearest place to the mark, not to her.
#[test]
fn a_thing_with_no_place_on_the_circle_stands_in_nearest_the_mark() {
    let mut stage = Stage::on(town());
    let mark_tile = stage.city.world_to_tile(stage.her.place) + Cell::new(3, 0);
    let mark = stage.city.tile_to_world(mark_tile);
    // Off the map, so that no path of hers reaches any circle.
    stage.her.place = Vec2::new(-500.0, -500.0);
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.day == 7 && !step.is_pickup)
        .expect("day 7 has a task");
    let mut errand = Errand::default();
    let offer = Bench::where_a_way(true).lend(&mut stage, |lent| errand.place(&step, mark, lent));
    assert_eq!(offer.expect("a task").ground, mark_tile);
    // What is handed on as it is put down: the way an unplanned one of its row faces there.
    let (_, spawn) = &stage.events.spawned[0];
    let city = facts::CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let faces = facts::unplanned_heading(&city, &spawn.row, spawn.at);
    assert_eq!(spawn.facing, faces);
    assert_ne!(faces, Vec2::ZERO);
}
