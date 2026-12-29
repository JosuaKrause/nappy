//! What the tests of a task's own module lend it, beside the stage: every way confirmed or none, and sweeps that answer
//! what a test says.

use super::*;
use crate::testing::Stage;
use facts::WorldMap;
use ports::{FakeConfirms, FakePark};

/// A sweep whose answers are written before it is done, and that keeps from what it was begun.
#[derive(Clone, Debug, Default)]
pub(super) struct Sweep {
    pub(super) begun_from: Vec<Vec<(u32, Vec<Cell>)>>,
    /// The number of the nearest goal and how far it is, wherever it is asked.
    pub(super) says: Option<(u32, u32)>,
    /// How many tiles it takes before it is done, and how many it has taken.
    pub(super) size: u32,
    pub(super) taken: u32,
}

impl SweptWalks for Sweep {
    fn sweep(&mut self, _: &dyn WorldMap, goals: &[(u32, Vec<Cell>)]) {
        self.begun_from.push(goals.to_vec());
        self.taken = 0;
    }
    fn advance(&mut self, _: &dyn WorldMap, cells: u32) -> u32 {
        let took = cells.min(self.size - self.taken);
        self.taken += took;
        took
    }
    fn is_done(&self) -> bool {
        self.taken == self.size
    }
    fn length_at(&self, _: Cell) -> Option<u32> {
        self.says.map(|(_, far)| far)
    }
    fn nearest_at(&self, _: Cell) -> Option<u32> {
        self.says.map(|(number, _)| number)
    }
}

pub(super) struct Bench {
    pub(super) confirms: FakeConfirms,
    pub(super) chance: Random,
    pub(super) ways: Ways,
    pub(super) pursuers: Pursuers,
    pub(super) scene: OfAScene,
    pub(super) day: i64,
    pub(super) sweeps: [[Sweep; 2]; 2],
    /// Begun by a test that takes day 12's park.
    pub(super) happenings: ResistanceHappenings,
}

impl Bench {
    pub(super) fn where_a_way(stands: bool) -> Self {
        Self {
            confirms: FakeConfirms(stands),
            chance: Random::new(7),
            ways: Ways::default(),
            pursuers: Pursuers::default(),
            scene: OfAScene::default(),
            day: 13,
            sweeps: Default::default(),
            happenings: ResistanceHappenings::new(),
        }
    }

    pub(super) fn lend<T>(
        &mut self,
        stage: &mut Stage,
        call: impl FnOnce(&mut Lent<'_, '_, '_>) -> T,
    ) -> T {
        let mut confirms = self.confirms;
        self.lend_with(stage, &mut confirms, call)
    }

    /// The same with another answer to whether a way stands.
    pub(super) fn lend_with<T>(
        &mut self,
        stage: &mut Stage,
        confirms: &mut dyn ConfirmsAWay,
        call: impl FnOnce(&mut Lent<'_, '_, '_>) -> T,
    ) -> T {
        let [[all, all_next], [one, one_next]] = &mut self.sweeps;
        stage.lend(|around, beside| {
            call(&mut Lent {
                around,
                task: &mut ForTheTask {
                    confirms,
                    sender: &mut *beside.sender,
                    happenings: &mut self.happenings,
                    cordon: &mut *beside.cordon,
                    neighbors_walks: [&mut FakePark::default(), &mut FakePark::default()],
                    districts: None,
                    sweeps: [[all, all_next], [one, one_next]],
                },
                chance: &mut self.chance,
                ways: &mut self.ways,
                pursuers: &mut self.pursuers,
                scene: &mut self.scene,
                day: self.day,
            })
        })
    }
}
