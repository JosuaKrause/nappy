//! The order of a dawn. Replaces `EventScheduler.build_day()` of `src/events/model/event_scheduler.gd`.

use crate::roadblocks::Roadblocks;
use crate::{
    Given, Made, ambient, draw, kept_clean, masts, owed, roadblocks, scars, scripted, spoilers,
    tutorial,
};

/// One phase: reads what the day is given and what was made before it, and adds its own part.
#[derive(Clone, Copy)]
enum Phase {
    AtOnce(fn(&Given<'_>, &mut Made)),
    /// The roadblocks, one at a time ([`Roadblocks`]).
    Roadblocks,
}

/// **The phases of a dawn, in the order they run**, which is the order rows enter the day's plan. The city's fixed parts
/// come first, each holding its place so that no draw happens there; the calm area kept clean is decided before anybody
/// asks the street's rules; the lessons and the roadblocks take their places before the draw; the last phase only counts.
const PHASES: [Phase; 14] = [
    Phase::AtOnce(ambient::stand_the_ambient_rows),
    Phase::AtOnce(scars::stand_the_scars),
    Phase::AtOnce(masts::stand_the_masts),
    Phase::AtOnce(masts::hold_the_walls_places),
    Phase::AtOnce(kept_clean::keep_one_calm_area_clean),
    Phase::Roadblocks,
    Phase::AtOnce(tutorial::stand_the_lessons),
    Phase::AtOnce(scripted::stand_the_scripted_rows),
    Phase::AtOnce(owed::owe_the_one_shots),
    Phase::AtOnce(spoilers::spoil_the_used_parks),
    Phase::AtOnce(owed::owe_the_moments),
    Phase::AtOnce(draw::prepare_the_draw),
    Phase::AtOnce(owed::owe_the_run_lesson),
    Phase::AtOnce(roadblocks::count_the_route_without_one),
];

/// **A dawn as far as it has come**, for whoever may not wait for the whole of it: the next day is made behind the
/// evening's screen, a piece a picture. What it is lent has to be the same at every piece, the ground of the city included.
pub struct Dawning {
    made: Made,
    /// Which phase is next.
    at: usize,
    /// The phase of the roadblocks while it is under way.
    roadblocks: Option<Roadblocks>,
}

impl Dawning {
    /// The day `given` describes with nothing placed yet.
    pub fn begin(given: &Given<'_>) -> Self {
        Self {
            made: Made::new(given),
            at: 0,
            roadblocks: None,
        }
    }

    /// Goes one piece on, a phase or one roadblock, and answers whether more is to come.
    pub fn go_on(&mut self, given: &Given<'_>) -> bool {
        match PHASES.get(self.at) {
            None => return false,
            Some(Phase::AtOnce(phase)) => phase(given, &mut self.made),
            Some(Phase::Roadblocks) => {
                if self.roadblocks.is_none() {
                    self.roadblocks = Roadblocks::begin(given, &self.made);
                }
                let under_way = self.roadblocks.as_mut();
                if under_way.is_some_and(|phase| phase.go_on(given, &mut self.made)) {
                    return true;
                }
                self.roadblocks = None;
            }
        }
        self.at += 1;
        self.at < PHASES.len()
    }

    /// The day once no more is to come.
    ///
    /// # Panics
    /// Before that: a day with half its phases is none.
    pub fn done(self) -> Made {
        assert!(self.at >= PHASES.len(), "the dawn is under way");
        self.made
    }
}

/// **Plans the day `given` describes.** The same seed and day give the same plan, and nothing is read but what is given.
pub fn plan_the_dawn(given: &Given<'_>) -> Made {
    let mut dawning = Dawning::begin(given);
    while dawning.go_on(given) {}
    dawning.done()
}

#[cfg(test)]
mod tests;
