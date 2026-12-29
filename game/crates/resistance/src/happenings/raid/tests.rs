use super::Raid;
use crate::testing::{Siting, Stage, baked_sizes, door_tile, town, town_with};
use base::{Cell, Vec2, tuning};
use facts::{CrowdLanes, WorldMap};
use ports::FrontOrder;

/// A stage on the raid's day with the raid planned, her at her door.
fn planned() -> (Stage, Raid) {
    let mut stage = Stage::on(town());
    let mut raid = Raid::default();
    stage.lend(|around, _| raid.plan(around));
    (stage, raid)
}

fn walk_her_off(stage: &mut Stage, far: f64) {
    let door = stage.city.map.doorstep_world_position();
    stage.her.place = door + Vec2::new(0.0, far);
}

fn door(stage: &Stage) -> Vec2 {
    stage.city.map.doorstep_world_position()
}

#[test]
fn the_patrol_paces_the_lane_seven_tiles_either_side_of_her_door() {
    let (stage, raid) = planned();
    let street = stage.city.map.lattice().across();
    let doorstep = stage.city.world_to_tile(door(&stage));
    let below = Cell::new(doorstep.x, door_tile(&crate::testing::lattice()).y + 1);
    let lane = CrowdLanes::road_lane(street, -1.0);
    let line = CrowdLanes::lane_center(street, street.index_at(i64::from(below.y)), lane);
    let at = |tiles: i32| stage.city.tile_to_world(below + Cell::new(tiles, 0)).x();
    assert_eq!(raid.beat, [Vec2::new(at(-7), line), Vec2::new(at(7), line)]);
    assert_eq!(raid.vans.len(), 2);
}

#[test]
fn it_comes_once_she_is_out_of_sight_of_her_door_and_stays() {
    let (mut stage, mut raid) = planned();
    for far in [0.0, tuning::OUT_OF_SIGHT - 1.0] {
        walk_her_off(&mut stage, far);
        stage.lend(|around, _| raid.step(around));
        assert!(
            stage.events.spawned.is_empty(),
            "not while she is {far} from her door"
        );
    }
    walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
    stage.lend(|around, _| raid.step(around));
    let spawned: Vec<_> = stage
        .events
        .spawned
        .iter()
        .map(|(_, spawn)| spawn.clone())
        .collect();
    let ids: Vec<&str> = spawned.iter().map(|spawn| spawn.row.id()).collect();
    assert_eq!(ids, ["night_raid", "night_raid", "police_patrol"]);
    assert_eq!([spawned[0].at, spawned[1].at], [raid.vans[0], raid.vans[1]]);
    let patrol = &spawned[2];
    assert_eq!(patrol.at, raid.beat[0]);
    assert_eq!(patrol.route, raid.beat);
    assert!(patrol.row.drives() && patrol.row.paces_a_beat() && patrol.row.answers_a_call(false));
    assert_eq!(stage.fronts_do, [FrontOrder::SealHomeDoor]);
    let scars = stage.run.attempt_spend().scars();
    assert_eq!(scars.len(), 1);
    assert_eq!(scars[0].id, rows::picture_names::SEALED_DOOR_SCAR);
    assert_eq!(scars[0].position, door(&stage));
    assert_eq!(
        stage.said(),
        ["the raid is at her building: 2 vans and a patrol"]
    );
    stage.lend(|around, _| raid.step(around));
    assert_eq!(stage.events.spawned.len(), 3, "it comes once");
}

#[test]
fn it_waits_while_any_van_or_either_end_of_the_beat_would_be_seen() {
    let (stage, raid) = planned();
    let places = [raid.vans[0], raid.vans[1], raid.beat[0], raid.beat[1]];
    drop(stage);
    for seen in places {
        let (mut stage, mut raid) = planned();
        stage.ways.refused.push(seen);
        walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
        stage.lend(|around, _| raid.step(around));
        assert!(stage.events.spawned.is_empty(), "{seen:?} is in view");
        stage.ways.refused.clear();
        stage.lend(|around, _| raid.step(around));
        assert_eq!(stage.events.spawned.len(), 3, "and comes once it is not");
    }
}

#[test]
fn a_day_with_no_raid_brings_none() {
    let mut stage = Stage::on(town());
    let mut raid = Raid::default();
    walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
    stage.lend(|around, _| raid.step(around));
    assert!(stage.events.spawned.is_empty() && stage.fronts_do.is_empty());
}

#[test]
fn what_is_asked_of_every_place_is_that_nothing_is_drawn_in_her_view() {
    let (mut stage, mut raid) = planned();
    walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
    stage.siting = Some(Siting::that_allows(ports::StartRule::OutOfSight));
    stage.lend(|around, _| raid.step(around));
    assert!(stage.events.spawned.is_empty());
    stage.siting = Some(Siting::that_allows(ports::StartRule::DrawingOffTheView));
    stage.lend(|around, _| raid.step(around));
    assert_eq!(stage.events.spawned.len(), 3);
    let patrol = &stage.events.spawned[2].1.row;
    let police = stage.rows.by_id("police_patrol").expect("the patrol");
    assert_eq!(patrol.vehicle_ground(), police.vehicle_ground());
}

#[test]
fn the_camera_is_asked_about_the_whole_drawing_of_each_van_and_of_the_car_at_both_ends_of_its_beat()
{
    let (mut stage, mut raid) = planned();
    stage.sizes = baked_sizes();
    walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
    stage.siting = Some(Siting::that_allows(ports::StartRule::DrawingOffTheView));
    stage.lend(|around, _| raid.step(around));
    let drawing = |stage: &Stage, id: &str| {
        let row = stage.rows.by_id(id).expect("a row");
        rows::event_boxes::footprint_of(&stage.sizes, &row)
    };
    let (van, car) = (
        drawing(&stage, "night_raid"),
        drawing(&stage, "police_patrol"),
    );
    assert!(van.has_area() && car.has_area() && van != car);
    let asked = stage.siting.as_ref().expect("set").asked.borrow().clone();
    let want = [
        (van, raid.vans[0]),
        (van, raid.vans[1]),
        (car, raid.beat[0]),
        (car, raid.beat[1]),
    ];
    assert_eq!(asked.len(), want.len());
    for ((rules, ask, at), (drawing, place)) in asked.iter().zip(want) {
        assert_eq!(rules, &[ports::StartRule::DrawingOffTheView]);
        assert_eq!((ask.drawing, *at), (drawing, place));
        assert_eq!(ask.her, stage.her.place);
        assert!(ask.mover.is_none());
    }
}

#[test]
fn what_is_sent_faces_as_it_would_stand_there_and_the_vans_along_their_street() {
    let (mut stage, mut raid) = planned();
    walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
    stage.lend(|around, _| raid.step(around));
    for (_, spawn) in &stage.events.spawned[..2] {
        assert_eq!(
            spawn.facing,
            Vec2::RIGHT,
            "as the lane beside the far sidewalk goes"
        );
    }
}

#[test]
fn with_either_end_of_the_beat_in_a_house_no_patrol_drives_there() {
    for along in [-7, 7] {
        let plain = Stage::on(town());
        let doorstep = plain.city.world_to_tile(door(&plain));
        let map = town_with(|draft, lattice| {
            let street = lattice.across();
            let lane = CrowdLanes::road_lane(street, -1.0);
            let top = i64::from(doorstep.y) - street.offset_at(i64::from(doorstep.y));
            let row = i32::try_from(top + lane).expect("a row of the map");
            draft.set_tile(Cell::new(doorstep.x + along, row), base::TileType::Building);
        });
        let mut stage = Stage::on(map);
        let mut raid = Raid::default();
        stage.lend(|around, _| raid.plan(around));
        assert!(raid.beat.is_empty(), "{along}");
        walk_her_off(&mut stage, tuning::OUT_OF_SIGHT + 1.0);
        stage.lend(|around, _| raid.step(around));
        let ids = stage.events.spawned.iter().map(|(_, spawn)| spawn.row.id());
        assert_eq!(ids.collect::<Vec<_>>(), ["night_raid", "night_raid"]);
    }
}
