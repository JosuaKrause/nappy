//! What sitting down on the swing does beside being counted is held by the walk with it (`tasks/old_walks.rs`) and by the
//! rules of the park (`happenings/park/tests.rs`); here, that a town with no swing has no such task.

use super::*;
use crate::ResistanceHappenings;
use crate::tasks::pursuers::Pursuers;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::{Stage, town};
use base::Random;
use ports::{FakeConfirms, FakePark, FakeSweep};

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
