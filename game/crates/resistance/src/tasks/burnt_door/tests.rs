//! The door is touched from the shell of the fire the run had: the day's own shell where it stands there.

use super::*;
use crate::ResistanceHappenings;
use crate::tasks::pursuers::Pursuers;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::{Stage, town};
use base::Random;
use facts::EventPlan;
use ports::{DaysPlans, FakeConfirms, FakePark, FakeSweep, LiveEvents};

fn place(stage: &mut Stage) -> Option<OnOffer> {
    let steps = rows::resistance_steps::all();
    let step = steps.iter().find(|step| step.day == 8 && !step.is_pickup);
    stage.lend(|around, beside| {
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
        BurntDoor.place(step.expect("day 8 has a task"), Vec2::ZERO, &mut lent)
    })
}

#[test]
fn the_task_rides_on_the_days_own_shell_and_stands_on_the_door_behind_it() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    let shell_at = stage.her.place;
    stage.run.add_scar("burnt_shell", shell_at);
    let row = stage.rows.by_id("burnt_shell").expect("a row");
    let plan = stage.plans.add(EventPlan::new(&row, shell_at, &[]));
    let door = shell_at + Vec2::new(0.0, -30.0);
    stage.fronts.way_in = Some(door);
    let offer = place(&mut stage).expect("a task");
    assert_eq!(offer.at, door);
    assert_eq!(offer.off_the_rider, door - shell_at);
    assert_eq!(stage.events.ids().len(), 1, "no second shell");
    assert!(stage.events.streamed.contains(&(plan, true)) || !stage.events.spawned.is_empty());
    assert!(stage.fronts_do.is_empty(), "nothing burns anew");
}
