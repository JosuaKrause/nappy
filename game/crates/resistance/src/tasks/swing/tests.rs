//! What sitting down on the swing does beside being counted is held by the walk with it (`tasks/old_walks.rs`) and by the
//! rules of the park (`happenings/park/tests.rs`); here, that a town with no swing has no such task.

use super::*;
use crate::ResistanceHappenings;
use crate::tasks::lending::Bench;
use crate::tasks::pursuers::Pursuers;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::town_with;
use crate::testing::{Stage, town};
use base::Random;
use base::{BlockCause, BlockPurpose, Cell};
use facts::BlockPlan;
use ports::{FakeConfirms, FakePark, FakeSweep};
use rows::resistance_steps;

#[test]
fn a_town_with_no_swing_has_no_such_task() {
    let mut stage = Stage::on(town());
    let steps = rows::resistance_steps::all();
    let step = steps.iter().find(|step| step.day == 12 && !step.is_pickup);
    let placed = stage.lend(|around, beside| {
        let mut lent = Lent {
            around,
            task: &mut ForTheTask {
                confirms: &mut FakeConfirms(true),
                sender: &mut *beside.sender,
                happenings: &mut ResistanceHappenings::new(),
                cordon: &mut *beside.cordon,
                neighbors_walks: [&mut FakePark::default(), &mut FakePark::default()],
                sweeps: [
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                ],
                districts: None,
            },
            chance: &mut Random::new(7),
            ways: &mut Ways::default(),
            pursuers: &mut Pursuers::default(),
            day: 8,
        };
        Swing.place(step.expect("day 12 has a task"), Vec2::ZERO, &mut lent)
    });
    assert!(placed.is_none());
}

#[test]
fn sitting_down_takes_the_park_with_what_is_shut_handed_to_the_cordon() {
    let day = resistance_steps::swing_day();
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
    let plans = stage.city.map.plans_by_block().clone();
    let arcs = stage.run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(&plans, day, &mut base::RunTrace::new());
    let mut bench = Bench::where_a_way(true);
    stage.lend(|around, beside| bench.happenings.begin_day(day, true, around, beside));
    stage.reach.shut = vec![Cell::new(2, 3)];
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.day == day && !step.is_pickup)
        .expect("day 12 has a task");
    let at = stage.her.place;
    let offer = OnOffer::of_a_place(step, at, Cell::default(), contact::Touch::Near, 1.0);
    bench.lend(&mut stage, |lent| Swing.done(&offer, lent));
    assert_eq!(stage.cordon.shut, [Cell::new(2, 3)]);
}
