//! Day 12's park closed by the police, as the root holds it: the cordon, the walk home round the park that is kept swept for
//! it, and how it is drawn. **The resistance commands it and steps it** inside its own part of a step; what is left to the root is who else
//! asks about it (what is solid near her, the picture), the walk home handed over once it is up, and its end.

use crate::Made;
use base::{Json, Rect};
use facts::{Moves, PlanId, Today};
use figures::CrowdLook;
use paint::{DrawList, Look as _, Pictures};
use park_people::ParkPeople;
use ports::{Cordon, CordonSeen, KeptWalk, SolidNearHer, SolidThings};
use the_cordon::{CordonHands, CordonLook, KeptWalkField, ParkCordon};

/// Where an officer's hands are in each of his pictures, as the bake of them measured it. In the page's program and not in a file of
/// its own, which a phone would have to fetch.
const HANDS: &str = include_str!("../../../../assets/cordon_hands.json");

/// The cordon of a city, which goes up round one park on one day at the most and is down on every other.
#[derive(Default)]
pub(crate) struct CordonedPark {
    cordon: ParkCordon,
    /// The walk home outside the park, swept at dawn.
    ground: KeptWalkField,
    /// The cordon that is up was handed it.
    has_the_ground: bool,
}

impl CordonedPark {
    /// What the resistance is lent of it: the cordon and the ground it keeps swept for it.
    pub fn lent(&mut self) -> (&mut dyn Cordon, &mut dyn KeptWalk) {
        (&mut self.cordon, &mut self.ground)
    }

    /// Has a cordon that has just gone up take over the walk home already swept, or its first step sweeps the whole city.
    pub fn hand_over_the_ground(&mut self) {
        if self.cordon.is_up() && !self.has_the_ground {
            self.cordon.use_ground(&self.ground);
            self.has_the_ground = true;
        }
    }

    /// The plans that were drawn for her walk as the park was cleared, each once.
    pub fn take_what_her_walk_is_owed(&mut self) -> Vec<PlanId> {
        self.cordon.take_what_her_walk_is_owed()
    }

    /// Its day is over: nothing of it is on the ground or on the list of who stands where when the next one is planned.
    pub fn come_down(&mut self, today: &mut Today, moves: &mut Moves) {
        self.cordon.come_down(today, moves);
        self.has_the_ground = false;
    }

    #[cfg(test)]
    pub fn has_handed_over(&self) -> bool {
        self.has_the_ground
    }

    pub fn seen(&self) -> &CordonSeen {
        self.cordon.seen()
    }
}

impl SolidThings for CordonedPark {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        self.cordon.solid_within(within, out);
    }
}

/// The look of the cordon, handed what it asks of the crowd's and the park's: who is walked out is drawn as they were. What is
/// wrong with it goes on `problems`.
pub(crate) fn cordon_look(pictures: &dyn Pictures, problems: &mut Vec<String>) -> CordonLook {
    let hands = Json::parse(HANDS).ok();
    let hands = hands.as_ref().and_then(CordonHands::read);
    if hands.is_none() {
        problems.push("where the officers' hands are cannot be read".to_owned());
    }
    let look = CordonLook::new(
        Box::new(hands.unwrap_or_default()),
        Box::new(CrowdLook::new(pictures)),
        Box::new(ParkPeople::new(pictures)),
        pictures,
    );
    let lacks = |name: &String| format!("no sheet has the picture {name}");
    problems.extend(look.missing().iter().map(lacks));
    look
}

/// Writes the cordon `between` its last two steps.
pub(crate) fn draw(park: &CordonedPark, between: f64, made: &Made, list: &mut DrawList) {
    made.cordon.draw(park.seen(), between, &made.pictures, list);
}

#[cfg(test)]
mod tests;
