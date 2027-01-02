//! **Day 12's swing**: she sits down in one park's playground, and the park is taken round her.

use super::pick::{self, Wanted};
use super::{Lent, OnOffer, Task, contact, way};
use base::Vec2;
use ports::StartRule;
use rows::resistance_steps::Step;

pub(super) struct Swing;

impl Task for Swing {
    fn place(&mut self, step: &Step, _mark: Vec2, lent: &mut Lent<'_, '_, '_>) -> Option<OnOffer> {
        let candidates = facts::narrow_target_tiles(step, lent.around.on.ground.city()?, None);
        let ground = way::openly_first(|by| {
            let wanted = Wanted {
                legal: StartRule::LegalGround,
                by,
                while_she_walks: true,
                row: None,
            };
            pick::pick_reachable(
                &candidates,
                wanted,
                lent.chance,
                lent.ways,
                lent.around,
                lent.task.confirms,
            )
        })?;
        let around = &mut *lent.around;
        around.reach.keep_a_way_to(None);
        let map = around.on.ground.city()?.map;
        let at = map.swing_position(map.swing_park()?);
        let (touch, reach) = contact::of_a_place(step, None, map.lattice());
        Some(OnOffer::of_a_place(step.clone(), at, ground, touch, reach))
    }

    fn done(&mut self, _offer: &OnOffer, lent: &mut Lent<'_, '_, '_>) {
        let shut = lent.around.reach.shut().to_vec();
        let (task, around) = (&mut *lent.task, &mut *lent.around);
        task.happenings.take_the_park(&shut, around, task.cordon);
    }
}

#[cfg(test)]
mod tests;
