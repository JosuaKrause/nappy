//! The order of a dawn. Replaces `EventScheduler.build_day()` of `src/events/model/event_scheduler.gd`.

use crate::roadblocks::Roadblocks;
use crate::{
    Given, Made, ambient, draw, kept_clean, masts, owed, roadblocks, scars, scripted, spoilers,
    tutorial,
};
use facts::WorldMap as _;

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

/// What tells the day a dawn was begun with from another one that could be lent for a later piece: its number, seed and
/// heat, and the versions of the city's records and of its bodies.
#[derive(Clone, Copy, PartialEq, Eq)]
struct Begun {
    day: i64,
    seed: i64,
    heat: i64,
    records: i64,
    bodies: i64,
}

impl Begun {
    fn of(given: &Given<'_>) -> Self {
        Self {
            day: given.day(),
            seed: given.seed,
            heat: given.heat,
            records: given.city.day_record_version(),
            bodies: given.city.obstruction_version(),
        }
    }
}

/// **A dawn under way**, for whoever may not wait for the whole of it: the next day is made behind the evening's screen,
/// a piece a picture. It keeps no borrow, so what it is given is lent anew at every piece.
pub struct Dawning {
    begun: Begun,
    made: Made,
    /// Which phase is next, always one of them: the piece that runs the last hands the day out.
    at: usize,
    /// The phase of the roadblocks while it is under way.
    roadblocks: Option<Box<Roadblocks>>,
}

/// How far a dawn is after a piece.
#[must_use]
pub enum Dawn {
    /// More is to come.
    GoingOn(Dawning),
    /// Every phase has run: the day.
    Whole(Made),
}

impl Dawning {
    /// The day `given` describes with nothing placed yet.
    pub fn begin(given: &Given<'_>) -> Self {
        Self {
            begun: Begun::of(given),
            made: Made::new(given),
            at: 0,
            roadblocks: None,
        }
    }

    /// Goes one piece on, a phase or one roadblock.
    ///
    /// **Lent another day than it was begun with, or a city whose ground was written since, it begins what is lent**:
    /// what it hands out is one day's, never a mix of two.
    pub fn go_on(mut self, given: &Given<'_>) -> Dawn {
        if self.begun != Begun::of(given) {
            self = Self::begin(given);
        }
        match PHASES.get(self.at) {
            None => {}
            Some(Phase::AtOnce(phase)) => phase(given, &mut self.made),
            Some(Phase::Roadblocks) => {
                if self.roadblocks.is_none() {
                    self.roadblocks = Roadblocks::begin(given, &self.made).map(Box::new);
                }
                let under_way = self.roadblocks.as_mut();
                if under_way.is_some_and(|phase| phase.go_on(given, &mut self.made)) {
                    return Dawn::GoingOn(self);
                }
                self.roadblocks = None;
            }
        }
        self.at += 1;
        if self.at < PHASES.len() {
            Dawn::GoingOn(self)
        } else {
            Dawn::Whole(self.made)
        }
    }
}

/// **Plans the day `given` describes.** The same seed and day give the same plan, and nothing is read but what is given.
pub fn plan_the_dawn(given: &Given<'_>) -> Made {
    let mut dawning = Dawning::begin(given);
    loop {
        match dawning.go_on(given) {
            Dawn::GoingOn(further) => dawning = further,
            Dawn::Whole(made) => return made,
        }
    }
}

#[cfg(test)]
mod tests;
