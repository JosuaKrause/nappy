//! **The order of a step.** One function in the root walks this list; nothing else decides who steps before whom.
//!
//! Settled by two runs of the old game with a printed line at each step: a day (day 3, seed 4243) and the escape's
//! building with a pause in it. What they showed that the code alone leaves open:
//!
//! - **The camera has followed her when its place is noted.** Her step sets where the camera wants to be, the camera
//!   eases there in the same step, and the place is noted after. Whoever steps after [`StepPart::CameraPlace`] reads
//!   this step's picture; the resistance and the day, which step before her, read the last one's.
//! - **In the escape's building** the building's own clock (its flashes) steps before her, then she, the baby, the
//!   camera's place and the events. There are no posters, no crowd, no blackout and no hints ([`BUILDING_STEP`]).
//! - **A paused step does nothing at all**: no clock goes on, no draw is taken, nothing is told. The exceptions are the
//!   scenes that play over a stopped world ([`Pause`]).

/// One part of a step.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum StepPart {
    /// The run's count of played steps, and the doorstep's hold on the cars, which reads where she is.
    Header,
    /// The resistance, its cordon included. It reads her as she was after the step before.
    Resistance,
    /// The day's clock; a day that ends here ends before she moves.
    Day,
    /// The building's own clock: when the windows flash.
    BuildingClock,
    /// What is solid near her is listed ([`crate::SolidThings`]), from where everything stood after the step before.
    SolidNearHer,
    /// She: what the crowd told her in the last step, a hold, her keys, her slide, the shove that is left, her figure's
    /// stride. Then [`crate::HerNow`] is made.
    Her,
    /// The baby's meter, over the sources as they were after the step before and her place of now.
    Baby,
    /// The camera has eased after her; its place and how far the drawn one can stand off it are noted.
    CameraPlace,
    /// The posters she presses against.
    Posters,
    /// The events, in the order of [`EVENTS_STEP`].
    Events,
    /// What the events told her is carried out, and [`crate::HerNow`] is made again: a door that lets her out has put
    /// her on its far side before the crowd reads her.
    HerOrders,
    /// The crowd: the lights and the lanes, the field round her, her and those she touches, then every body's own step.
    /// What it tells her waits for her next step.
    Crowd,
    /// The last night's lights.
    Blackout,
    /// What she thinks.
    Hints,
    /// The run log's own look at the step.
    Observers,
    /// What happened in the step is read and handed to who listens ([`crate::Told`]).
    ToldIsRead,
}

/// A step of a day in the city.
pub const CITY_STEP: [StepPart; 15] = [
    StepPart::Header,
    StepPart::Resistance,
    StepPart::Day,
    StepPart::SolidNearHer,
    StepPart::Her,
    StepPart::Baby,
    StepPart::CameraPlace,
    StepPart::Posters,
    StepPart::Events,
    StepPart::HerOrders,
    StepPart::Crowd,
    StepPart::Blackout,
    StepPart::Hints,
    StepPart::Observers,
    StepPart::ToldIsRead,
];

/// A step of the escape's building.
pub const BUILDING_STEP: [StepPart; 11] = [
    StepPart::Header,
    StepPart::Day,
    StepPart::BuildingClock,
    StepPart::SolidNearHer,
    StepPart::Her,
    StepPart::Baby,
    StepPart::CameraPlace,
    StepPart::Events,
    StepPart::HerOrders,
    StepPart::Observers,
    StepPart::ToldIsRead,
];

/// What a stopped game still steps.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Pause {
    /// The game runs: [`CITY_STEP`] or [`BUILDING_STEP`].
    No,
    /// Nothing: a pause, a brief, a summary, a loss held still.
    Still,
    /// Behind the title the city moves and she stands aside: everything of the city's list but [`StepPart::Header`],
    /// [`StepPart::Resistance`], [`StepPart::Day`], [`StepPart::Her`] and [`StepPart::Baby`].
    CityAlone,
    /// She steps out of a door, led, before the day runs: as [`Pause::CityAlone`] with [`StepPart::Her`]; the baby's
    /// meter stands.
    HerAndTheCity,
}

impl StepPart {
    /// Whether the part steps under `pause`.
    pub fn steps_under(self, pause: Pause) -> bool {
        let is_of_the_run = matches!(
            self,
            Self::Header | Self::Resistance | Self::Day | Self::Baby
        );
        match pause {
            Pause::No => true,
            Pause::Still => false,
            Pause::CityAlone => !is_of_the_run && self != Self::Her,
            Pause::HerAndTheCity => !is_of_the_run,
        }
    }
}

/// One part of the events' step, which the manager walks in this order.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum EventsPart {
    /// The loudspeakers' shared clock.
    Broadcast,
    /// Rows that come again after their pause.
    Repeats,
    /// [`crate::SendsToHer::draw_what_comes_near`].
    DrawWhatComesNear,
    /// [`crate::SendsToHer::site_what_is_on_her_way`]; neither this nor the owed under a scene's fixed plan.
    SiteWhatIsOnHerWay,
    /// Plans come into the world near her and leave it far from her.
    Stream,
    /// [`crate::SendsToHer::place_what_is_owed`].
    PlaceWhatIsOwed,
    /// A thing she has seen calls in the one it announces.
    Summon,
    PelicansInView,
    /// Which encounters she sees and passes, for the counts.
    Encounters,
    /// [`crate::SendsToHer::watch_what_sets_off`].
    SetOff,
    /// The warnings at the edge run down, and what they warned of comes.
    Warnings,
    /// Every live event is told where she is and steps, in the order they came into the world.
    EveryEvent,
    /// They meet her: bumps and shoves.
    MeetHer,
    /// [`crate::SendsToHer::let_the_officers_out`].
    LetTheOfficersOut,
    /// What an opening shot has going on.
    ShotEvents,
    /// The mark over her head, for the ground she stands on.
    WarnHer,
    /// The checkpoints: who takes her in, holds her, lets her out.
    Doors,
    /// What ends the day.
    HardFails,
}

/// The events' step. Without her in the city (behind the title) only the parts that ask nothing of her run:
/// [`EventsPart::Broadcast`], [`EventsPart::Repeats`], [`EventsPart::EveryEvent`], [`EventsPart::ShotEvents`],
/// [`EventsPart::Doors`] and [`EventsPart::HardFails`].
pub const EVENTS_STEP: [EventsPart; 18] = [
    EventsPart::Broadcast,
    EventsPart::Repeats,
    EventsPart::DrawWhatComesNear,
    EventsPart::SiteWhatIsOnHerWay,
    EventsPart::Stream,
    EventsPart::PlaceWhatIsOwed,
    EventsPart::Summon,
    EventsPart::PelicansInView,
    EventsPart::Encounters,
    EventsPart::SetOff,
    EventsPart::Warnings,
    EventsPart::EveryEvent,
    EventsPart::MeetHer,
    EventsPart::LetTheOfficersOut,
    EventsPart::ShotEvents,
    EventsPart::WarnHer,
    EventsPart::Doors,
    EventsPart::HardFails,
];

#[cfg(test)]
mod tests {
    use super::{BUILDING_STEP, CITY_STEP, Pause, StepPart};

    fn place(list: &[StepPart], part: StepPart) -> usize {
        list.iter()
            .position(|here| *here == part)
            .expect("the part is in the list")
    }

    #[test]
    fn the_crowd_reads_her_only_after_the_events_orders_were_carried_out() {
        assert!(place(&CITY_STEP, StepPart::Events) < place(&CITY_STEP, StepPart::HerOrders));
        assert!(place(&CITY_STEP, StepPart::HerOrders) < place(&CITY_STEP, StepPart::Crowd));
    }

    #[test]
    fn what_reads_her_picture_of_now_steps_after_the_camera_was_noted() {
        for list in [&CITY_STEP[..], &BUILDING_STEP[..]] {
            assert!(place(list, StepPart::Her) < place(list, StepPart::CameraPlace));
            assert!(place(list, StepPart::CameraPlace) < place(list, StepPart::Events));
        }
    }

    #[test]
    fn a_stopped_game_steps_nothing_and_no_scene_over_it_moves_a_meter_or_the_day() {
        for part in CITY_STEP.into_iter().chain(BUILDING_STEP) {
            assert!(!part.steps_under(Pause::Still));
        }
        for part in [StepPart::Day, StepPart::Baby, StepPart::Resistance] {
            assert!(!part.steps_under(Pause::CityAlone) && !part.steps_under(Pause::HerAndTheCity));
        }
    }
}
