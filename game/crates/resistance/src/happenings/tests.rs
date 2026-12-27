use super::{COLUMN_DAY, MARKET_DAY, ResistanceHappenings, every_days_pages, pages_of};
use crate::testing::{Stage, lattice, town_with};
use base::{BlockCause, BlockPurpose, Cell, Vec2, tuning};
use facts::{BlockPlan, WorldMap};
use ports::{Comes, ComesBy, FrontOrder, Owed, OwnsWarnings, Warned, WarnedBy, WarningId};
use rows::{picture_names, resistance_steps};

/// A town with a station, a main road and one block whose market is waiting to board up.
fn stage() -> Stage {
    let map = town_with(|draft, _| {
        let lattice = lattice();
        let door = crate::testing::station_tile(&lattice);
        let street = base::StreetId {
            junction: Cell::new(4, 1),
            runs_up: false,
        };
        draft.record_power_station(
            base::CellRect::new(4, 0, 2, 1),
            street,
            base::CellRect::new(door.x, door.y, 2, 1),
        );
        draft.lay_main_road(3);
        let shop = BlockPlan::of(BlockPurpose::Commercial).then(
            BlockPurpose::BoardedUp,
            MARKET_DAY + 2,
            BlockCause::Scheduled,
        );
        draft.plan_block(Cell::new(1, 2), shop);
    });
    let mut stage = Stage::on(map);
    stage.run.start_run(7);
    stage
}

fn begin(stage: &mut Stage, happenings: &mut ResistanceHappenings, day: i64, with: bool) {
    stage.lend(|around, beside| happenings.begin_day(day, with, around, beside));
}

/// Steps with her going `velocity`.
fn walk(stage: &mut Stage, happenings: &mut ResistanceHappenings, seconds: f64, velocity: Vec2) {
    stage.her.velocity = velocity;
    stage.lend(|around, beside| happenings.step(seconds, around, beside));
}

/// Her on the main road, half way down it.
fn set_her_out(stage: &mut Stage) {
    let middle = stage.city.map.lattice().up().middle_px(3);
    let deep = stage.city.world_size().y();
    stage.her.place = Vec2::new(middle, deep * 0.5);
}

const WALKING: Vec2 = Vec2::new(90.0, 0.0);

fn sent(stage: &Stage) -> Vec<String> {
    let rows = stage.events.spawned.iter();
    rows.map(|(_, spawn)| spawn.row.id().to_owned()).collect()
}

#[test]
fn the_neighbor_leaves_on_every_morning_before_the_raids_day() {
    for day in [1, resistance_steps::NEIGHBOR_DAY - 1] {
        let mut stage = stage();
        begin(&mut stage, &mut ResistanceHappenings::new(), day, true);
        assert_eq!(sent(&stage), ["neighbor"], "day {day}");
        assert!(stage.fronts_do.is_empty());
    }
    for day in [resistance_steps::NEIGHBOR_DAY, MARKET_DAY, 14] {
        let mut stage = stage();
        begin(&mut stage, &mut ResistanceHappenings::new(), day, true);
        assert!(sent(&stage).is_empty(), "day {day}");
    }
}

#[test]
fn the_neighbors_window_is_boarded_from_the_morning_after_the_raid() {
    for day in 1..=14 {
        let mut stage = stage();
        begin(&mut stage, &mut ResistanceHappenings::new(), day, true);
        let boarded = stage.fronts_do == [FrontOrder::BoardNeighborWindow];
        assert_eq!(boarded, day >= MARKET_DAY, "day {day}");
    }
}

#[test]
fn the_raid_waits_for_its_day_and_comes_once_she_is_away() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(
        &mut stage,
        &mut happenings,
        resistance_steps::NEIGHBOR_DAY,
        true,
    );
    walk(&mut stage, &mut happenings, 0.1, WALKING);
    assert!(sent(&stage).is_empty(), "she is at her door");
    let door = stage.city.map.doorstep_world_position();
    stage.her.place = door + Vec2::new(0.0, tuning::OUT_OF_SIGHT + 1.0);
    walk(&mut stage, &mut happenings, 0.1, WALKING);
    assert_eq!(sent(&stage), ["night_raid", "night_raid", "police_patrol"]);
}

#[test]
fn a_day_begun_without_its_events_owes_none_of_them() {
    for day in [1, resistance_steps::NEIGHBOR_DAY, MARKET_DAY, COLUMN_DAY] {
        let mut stage = stage();
        let mut happenings = ResistanceHappenings::new();
        begin(&mut stage, &mut happenings, day, false);
        set_her_out(&mut stage);
        walk(&mut stage, &mut happenings, 200.0, WALKING);
        assert!(sent(&stage).is_empty(), "day {day}");
        assert!(stage.fronts_do.is_empty() && stage.warnings.badges().is_empty());
    }
}

#[test]
fn only_what_she_spends_going_somewhere_counts_as_on_her_way() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(&mut stage, &mut happenings, COLUMN_DAY, true);
    set_her_out(&mut stage);
    let slow = Vec2::new(tuning::AHEAD_MIN_SPEED - 1.0, 0.0);
    for _ in 0..3 {
        walk(&mut stage, &mut happenings, 10.0, slow);
    }
    assert!(
        stage.warnings.badges().is_empty(),
        "standing and creeping is no way"
    );
    walk(&mut stage, &mut happenings, 17.0, WALKING);
    assert!(stage.warnings.badges().is_empty());
    walk(&mut stage, &mut happenings, 1.0, WALKING);
    assert_eq!(stage.warnings.badges().len(), 1);
}

#[test]
fn the_market_goes_on_its_day_and_on_no_other() {
    for day in [MARKET_DAY - 1, MARKET_DAY, MARKET_DAY + 1] {
        let mut stage = stage();
        let mut happenings = ResistanceHappenings::new();
        begin(&mut stage, &mut happenings, day, true);
        stage.fronts_do.clear();
        stage.her.place = Vec2::new(-5000.0, -5000.0);
        walk(&mut stage, &mut happenings, 100.0, WALKING);
        let gone = stage
            .fronts_do
            .contains(&FrontOrder::PresentBlock(Cell::new(1, 2)));
        assert_eq!(gone, day == MARKET_DAY, "day {day}");
        // The arc keeps the day it moved on.
        let kept = stage.run.attempt_spend().block_arcs().to_data();
        let changed = format!(
            "{:?}",
            kept.get("changed_on").expect("the days of the moves")
        );
        assert_eq!(changed.contains("11"), gone, "day {day}: {changed}");
    }
}

#[test]
fn a_new_day_forgets_the_day_before() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(&mut stage, &mut happenings, COLUMN_DAY, true);
    set_her_out(&mut stage);
    walk(&mut stage, &mut happenings, 17.0, WALKING);
    begin(&mut stage, &mut happenings, COLUMN_DAY, true);
    walk(&mut stage, &mut happenings, 1.0, WALKING);
    assert!(
        stage.warnings.badges().is_empty(),
        "what she walked is the new day's own"
    );
    begin(&mut stage, &mut happenings, 1, true);
    walk(&mut stage, &mut happenings, 200.0, WALKING);
    assert!(stage.warnings.badges().is_empty(), "and so is what it owes");
}

#[test]
fn nothing_of_the_day_before_is_carried_into_the_next() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(
        &mut stage,
        &mut happenings,
        resistance_steps::NEIGHBOR_DAY,
        true,
    );
    begin(&mut stage, &mut happenings, 2, false);
    let door = stage.city.map.doorstep_world_position();
    stage.her.place = door + Vec2::new(0.0, tuning::OUT_OF_SIGHT + 1.0);
    walk(&mut stage, &mut happenings, 99.0, WALKING);
    assert!(sent(&stage).is_empty(), "no raid is planned any more");
    begin(&mut stage, &mut happenings, COLUMN_DAY, true);
    set_her_out(&mut stage);
    walk(&mut stage, &mut happenings, 2.0, Vec2::ZERO);
    assert!(
        stage.warnings.badges().is_empty(),
        "the day has run two seconds"
    );
    walk(&mut stage, &mut happenings, 98.0, Vec2::ZERO);
    assert_eq!(stage.warnings.badges().len(), 1);
}

#[test]
fn the_market_looks_along_the_way_she_is_going() {
    for (velocity, block) in [(WALKING, Cell::new(4, 2)), (-WALKING, Cell::new(1, 2))] {
        let map = town_with(|draft, _| {
            for block in [Cell::new(1, 2), Cell::new(4, 2)] {
                let shop = BlockPlan::of(BlockPurpose::Commercial).then(
                    BlockPurpose::BoardedUp,
                    MARKET_DAY + 2,
                    BlockCause::Scheduled,
                );
                draft.plan_block(block, shop);
            }
        });
        let mut stage = Stage::on(map);
        let lattice = lattice();
        let row = crate::testing::across_start(&lattice, 2)
            + i32::try_from(lattice.across().width()).expect("tiles")
            - 1;
        let tiles: Vec<Cell> = (0..crate::testing::up_start(&lattice, 6))
            .rev()
            .map(|x| Cell::new(x, row))
            .collect();
        stage.routes = crate::testing::route_along(&stage.city.map, &stage.city.today, &tiles);
        let sidewalk = i32::try_from(stage.city.map.lattice().sidewalk()).expect("tiles");
        let west = stage.city.map.lot_rect(Cell::new(1, 2)).grow(sidewalk);
        let east = stage.city.map.lot_rect(Cell::new(4, 2)).grow(sidewalk);
        let low = stage.city.tile_rect_to_world(west).end().x();
        let high = stage.city.tile_rect_to_world(east).position.x();
        let y = stage.city.tile_to_world(Cell::new(0, row)).y();
        stage.her.place = Vec2::new((low + high) * 0.5, y);
        let mut happenings = ResistanceHappenings::new();
        begin(&mut stage, &mut happenings, MARKET_DAY, true);
        walk(&mut stage, &mut happenings, 20.0, velocity);
        assert!(
            stage.fronts_do.contains(&FrontOrder::PresentBlock(block)),
            "{:?}",
            stage.fronts_do
        );
    }
}

#[test]
fn a_column_whose_warning_is_withdrawn_is_owed_again_and_another_warnings_end_is_nothing_to_it() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(&mut stage, &mut happenings, COLUMN_DAY, true);
    set_her_out(&mut stage);
    walk(&mut stage, &mut happenings, 100.0, WALKING);
    let warning: Warned = stage.warnings.get(WarningId(1)).expect("up").clone();
    assert_eq!(warning.by, WarnedBy::Resistance);
    let mut other = warning.clone();
    other.way = ComesBy::HerLine {
        direction: Vec2::RIGHT,
    };
    stage.lend(|around, _| happenings.was_withdrawn(&other, WarningId(2), around));
    stage.warnings.clear();
    walk(&mut stage, &mut happenings, 1.0, WALKING);
    assert!(stage.warnings.badges().is_empty());
    stage.lend(|around, _| {
        let owed = Owed {
            row: warning.row.clone(),
            by: WarnedBy::Resistance,
            which: 0,
            again: ports::AskedAgain::default(),
        };
        happenings.search_again(owed, around);
        happenings.was_withdrawn(&warning, WarningId(1), around);
    });
    walk(&mut stage, &mut happenings, 1.0, WALKING);
    assert_eq!(stage.warnings.badges().len(), 1);
    let came = stage.lend(|around, _| happenings.comes(&warning, WarningId(3), around));
    assert!(matches!(came, Comes::Came(ids) if ids.len() == 3));
}

#[test]
fn a_column_a_scene_brings_is_asked_whether_it_fits_first() {
    let mut stage = stage();
    let street = stage.city.map.lattice().up();
    let x = facts::CrowdLanes::lane_center(street, 3, facts::CrowdLanes::road_lane(street, 1.0));
    let city = facts::CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    assert!(ResistanceHappenings::column_fits_at(
        city,
        Vec2::new(x, 600.0),
        1.0
    ));
    assert!(!ResistanceHappenings::column_fits_at(
        city,
        Vec2::new(x, 100.0),
        1.0
    ));
    let brought = stage.lend(|around, _| {
        ResistanceHappenings::bring_the_column_at(Vec2::new(x, 600.0), 1.0, around)
    });
    assert_eq!(brought.len(), 3);
}

#[test]
fn a_scene_boards_a_block_up_whatever_the_day_owes() {
    let mut stage = stage();
    let mut happenings = ResistanceHappenings::new();
    begin(&mut stage, &mut happenings, MARKET_DAY, false);
    let moved =
        stage.lend(|around, beside| happenings.board_up(Cell::new(1, 2), around, beside.sender));
    assert!(moved);
    assert!(
        stage
            .fronts_do
            .contains(&FrontOrder::PresentBlock(Cell::new(1, 2)))
    );
}

#[test]
fn a_park_is_taken_on_the_swings_day_and_its_cordon_steps_from_then_on() {
    let map = town_with(|draft, _| {
        let mut plan = BlockPlan::of(BlockPurpose::Park).then(
            BlockPurpose::Requisitioned,
            20,
            BlockCause::Taken,
        );
        plan.force_open_on(resistance_steps::swing_day());
        draft.plan_block(Cell::new(1, 1), plan);
    });
    let mut stage = Stage::on(map);
    stage.run.start_run(7);
    let day = resistance_steps::swing_day();
    let plans = stage.city.map.plans_by_block().clone();
    let arcs = stage.run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(&plans, day, &mut base::RunTrace::new());
    let mut happenings = ResistanceHappenings::new();
    begin(&mut stage, &mut happenings, day, true);
    assert!(
        !stage.park.laid.is_empty(),
        "the ground is swept as the day starts"
    );
    walk(&mut stage, &mut happenings, 0.1, WALKING);
    assert_eq!(stage.cordon.steps, 0);
    let mut cordon = ports::FakeCordon::default();
    let taken = stage.lend(|around, _| happenings.take_the_park(&[], around, &mut cordon));
    assert!(taken && cordon.round == Some(Cell::new(1, 1)));
    walk(&mut stage, &mut happenings, 0.1, WALKING);
    assert_eq!(stage.cordon.steps, 1);
}

#[test]
fn a_day_holds_the_pages_it_alone_draws() {
    let van = rows::VehicleKit::of("riot_van").expect("a van").page();
    for day in 1..=14 {
        let pages = pages_of(day);
        let mut expected = Vec::new();
        if day == resistance_steps::NEIGHBOR_DAY {
            expected.push(van);
        }
        if day == resistance_steps::swing_day() {
            expected.push(picture_names::ATLAS_GROUP);
        }
        assert_eq!(pages, expected, "day {day}");
    }
    let mut both = every_days_pages();
    both.sort_unstable();
    let mut want = vec![van, picture_names::ATLAS_GROUP];
    want.sort_unstable();
    assert_eq!(both, want);
}
