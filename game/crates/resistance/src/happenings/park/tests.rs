use super::{GROUND_AHEAD, Park};
use crate::testing::{Stage, moved_on, town_with};
use base::{BlockCause, BlockPurpose, Cell, Vec2};
use facts::{BlockPlan, WorldMap};
use rows::resistance_steps;

const PARK: Cell = Cell::new(1, 1);

fn stage() -> Stage {
    let map = town_with(|draft, _| {
        let mut plan = BlockPlan::of(BlockPurpose::Park).then(
            BlockPurpose::Requisitioned,
            20,
            BlockCause::Taken,
        );
        plan.force_open_on(resistance_steps::swing_day());
        draft.plan_block(PARK, plan);
    });
    let mut stage = Stage::on(map);
    stage.run.start_run(7);
    let day = resistance_steps::swing_day();
    let plans = stage.city.map.plans_by_block().clone();
    let mut trace = base::RunTrace::new();
    stage
        .run
        .attempt_spend_mut()
        .block_arcs_mut()
        .begin_day(&plans, day, &mut trace);
    stage.her.place = Vec2::new(-4000.0, -4000.0);
    stage
}

fn look(stage: &mut Stage, park: &mut Park, day: i64) {
    stage.lend(|around, beside| park.look_ahead(day, around, beside.park_ground));
}

fn step(stage: &mut Stage, park: &mut Park) {
    stage.lend(|around, beside| park.step(0.1, around, beside));
}

fn swept(stage: &Stage) -> usize {
    stage.park.laid.len()
}

#[test]
fn on_the_swings_day_the_ground_outside_the_park_is_swept_as_the_day_starts() {
    let mut stage = stage();
    let mut park = Park::default();
    look(&mut stage, &mut park, resistance_steps::swing_day() - 1);
    assert!(park.ahead.is_none());
    assert_eq!(swept(&stage), 0);
    look(&mut stage, &mut park, resistance_steps::swing_day());
    let rect = stage.city.map.calm_area_rect(PARK);
    assert_eq!(park.ahead, Some((PARK, rect)));
    assert_eq!(stage.park.laid, [(rect.position, Vec::new())]);
}

#[test]
fn it_is_made_current_again_as_she_nears_it_once_more_ground_is_shut() {
    let mut stage = stage();
    let mut park = Park::default();
    look(&mut stage, &mut park, resistance_steps::swing_day());
    stage.park.laid.clear();
    let rect = stage
        .city
        .tile_rect_to_world(stage.city.map.calm_area_rect(PARK));
    let plan = facts::EventPlan::new(
        &stage.rows.by_id("busker").expect("a row"),
        Vec2::new(50.0, 50.0),
        &[],
    );
    let shut = |stage: &mut Stage, plan: &facts::EventPlan| stage.reach.laid.push(plan.clone());
    shut(&mut stage, &plan);
    stage.reach.shut.push(Cell::new(3, 3));
    stage.her.place = Vec2::new(rect.position.x() - GROUND_AHEAD - 1.0, rect.center().y());
    step(&mut stage, &mut park);
    assert_eq!(swept(&stage), 0, "not yet near");
    stage.her.place = Vec2::new(rect.position.x() - GROUND_AHEAD + 1.0, rect.center().y());
    step(&mut stage, &mut park);
    step(&mut stage, &mut park);
    assert_eq!(swept(&stage), 1, "once for what was shut");
    assert_eq!(stage.park.laid[0].1, [Cell::new(3, 3)]);
    shut(&mut stage, &plan);
    step(&mut stage, &mut park);
    assert_eq!(swept(&stage), 2);
}

#[test]
fn reaching_the_swing_takes_the_park_for_the_rest_of_the_run_and_sends_the_cordon() {
    let mut stage = stage();
    let day = resistance_steps::swing_day();
    let mut park = Park::default();
    look(&mut stage, &mut park, day);
    stage.said();
    let arcs = stage.run.attempt_spend().block_arcs();
    stage.city.today.recompute_calm(&stage.city.map, arcs);
    assert!(
        stage.city.today.calm_blocks_now().contains(&PARK),
        "a calm block until it is taken"
    );
    let taken = stage.lend(|around, beside| park.take(day, &[], around, beside.cordon));
    assert!(taken);
    assert_eq!(moved_on(&stage, PARK), Some(day));
    assert_eq!(stage.cordon.round, Some(PARK));
    let arcs = stage.run.attempt_spend().block_arcs();
    assert_eq!(
        arcs.purpose_of(stage.city.map.plans_by_block(), PARK),
        BlockPurpose::Requisitioned
    );
    assert!(
        stage
            .city
            .today
            .calm_blocks_now()
            .iter()
            .all(|&calm| calm != PARK)
    );
    assert_eq!(
        stage.said().last().expect("a line"),
        "the park at block (1, 1) is being taken: the police are sent to cordon it"
    );
    assert!(park.ahead.is_none());
    step(&mut stage, &mut park);
    step(&mut stage, &mut park);
    assert_eq!(
        stage.cordon.steps,
        [0.1, 0.1],
        "the cordon steps from then on, by the step's own time"
    );
    let again = stage.lend(|around, beside| park.take(day, &[], around, beside.cordon));
    assert!(!again, "a park is taken once");
}

#[test]
fn a_day_the_park_is_not_forced_open_takes_nothing() {
    let mut stage = stage();
    let day = resistance_steps::swing_day();
    stage.run.attempt_spend_mut().block_arcs_mut().begin_day(
        &stage.city.map.plans_by_block().clone(),
        day + 1,
        &mut base::RunTrace::new(),
    );
    let taken =
        stage.lend(|around, beside| Park::default().take(day + 1, &[], around, beside.cordon));
    assert!(!taken && stage.cordon.round.is_none());
}

#[test]
fn the_cordon_is_told_what_the_day_keeps_shut_and_it_is_near_five_tiles_out() {
    let mut stage = stage();
    let day = resistance_steps::swing_day();
    let mut park = Park::default();
    look(&mut stage, &mut park, day);
    stage.park.laid.clear();
    stage.reach.laid.push(facts::EventPlan::new(
        &stage.rows.by_id("busker").expect("a row"),
        Vec2::new(50.0, 50.0),
        &[],
    ));
    let rect = stage
        .city
        .tile_rect_to_world(stage.city.map.calm_area_rect(PARK));
    stage.her.place = Vec2::new(rect.position.x() - 161.0, rect.center().y());
    step(&mut stage, &mut park);
    assert_eq!(swept(&stage), 0);
    let shut = [Cell::new(2, 3), Cell::new(4, 5)];
    assert!(stage.lend(|around, beside| park.take(day, &shut, around, beside.cordon)));
    assert_eq!(stage.cordon.shut, shut);
}

#[test]
fn another_days_start_drops_the_ground_swept_for_the_swing() {
    let mut stage = stage();
    let mut park = Park::default();
    look(&mut stage, &mut park, resistance_steps::swing_day());
    assert_eq!(swept(&stage), 1);
    look(&mut stage, &mut park, 1);
    assert_eq!(swept(&stage), 0);
}

#[test]
fn near_is_within_five_tiles_of_the_parks_edge_and_no_nearer() {
    let mut stage = stage();
    let mut park = Park::default();
    look(&mut stage, &mut park, resistance_steps::swing_day());
    stage.park.laid.clear();
    stage.reach.laid.push(facts::EventPlan::new(
        &stage.rows.by_id("busker").expect("a row"),
        Vec2::new(50.0, 50.0),
        &[],
    ));
    let rect = stage
        .city
        .tile_rect_to_world(stage.city.map.calm_area_rect(PARK));
    stage.her.place = Vec2::new(rect.position.x() - 159.0, rect.center().y());
    step(&mut stage, &mut park);
    assert_eq!(swept(&stage), 1);
}
