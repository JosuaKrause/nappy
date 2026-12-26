//! **The order of a step.** One function in the root walks this list; nothing else decides who steps before whom.
//!
//! **Run** with a printed line at each step: a day (day 3, seed 4243) and the escape's building with a pause in it. They
//! settle the order of the root, her, the baby, the camera, the posters, the events, the crowd, the blackout and the
//! hints. **Read from the old code and not run:** the contact, who leads her, the scenes, what steps while the game is
//! stopped under a scene, and what is done once a picture. What the runs showed that the code alone leaves open:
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
    /// The run's count of played steps, and the hold on the sidewalk before her door: it keeps people off there, not cars,
    /// and is given back in the first step in which she stands off it, from her place after the step before.
    Header,
    /// The resistance, its cordon included. It reads her as she was after the step before.
    Resistance,
    /// The cars on ground where the part before this one laid a body are taken off: what was noted with
    /// [`crate::HoldsGround::clear_of_cars`] goes to [`crate::CarsMakeWay::recycle_cars_on`]. It stands behind each part
    /// that lays plans, so that a car is judged unseen by the picture that part saw, the body is there already when the
    /// car's new place is rolled, and the crowd steps only after.
    CarsMakeWay,
    /// The day's clock; a day that ends here ends before she moves.
    Day,
    /// The scenes that lead her: into the building at the day's end, out of her door at its beginning. They stand before
    /// her, so she is led in the step they begin.
    LedByAScene,
    /// The building's own clock: when the windows flash.
    BuildingClock,
    /// What is solid near her is listed ([`crate::SolidThings`]), from where everything stood after the step before.
    SolidNearHer,
    /// She: a hold, her keys, her slide, the shove that is left, her figure's
    /// stride. Then [`crate::HerNow`] is made, and the event manager tells each live event of it before the baby steps
    /// ([`crate::LiveEvent::mind_her`]).
    Her,
    /// The baby's meter, over the sources as they were after the step before and her place of now.
    Baby,
    /// The camera has eased after her; its place and how far the drawn one can stand off it are noted.
    CameraPlace,
    /// The mark or the person she goes to for the resistance: whether she touches it **in this step**, from her place of
    /// now.
    Contact,
    /// What she completed there is done, in the same step: the resistance is called again, with
    /// [`crate::AroundHer`], and begins the next task, has the neighbor run, silences the mast, takes the park, sends the
    /// pursuer. So a warning it puts up runs down from this step's [`EventsPart::Warnings`] on. Nothing where nothing was
    /// completed.
    TaskDone,
    /// The house fronts do what the part before was told to have them do ([`crate::FrontOrder`]).
    FrontOrders,
    /// The posters she presses against.
    Posters,
    /// The events, in the order of [`EVENTS_STEP`].
    Events,
    /// What the events told her is carried out, and [`crate::HerNow`] is made again: a door that lets her out has put
    /// her on its far side before the crowd reads her.
    HerOrders,
    /// The first day's start without cars, which the crowd steps itself, within its own step: after the lights and the
    /// lanes are of now and before any car moves (`Crowd._advance_the_world()`). From her place of now, after what a
    /// door did to her, it has new cars held in its first step and let in once she is past the lesson at the crossing or a
    /// block off her way ([`crate::CarsMakeWay`]), and cars let in come in this same step. **A day with no title before it
    /// is held before its crowd is made**, so that its cars never were on the street; one behind a title in its first step
    /// played.
    CarFreeStart,
    /// The crowd: the lights and the lanes, the field round her, her and those she touches, then every body's own step.
    Crowd,
    /// What the crowd told her is carried out: the mark over her stands in this step's picture, a shove moves her in her
    /// next step.
    CrowdsOrders,
    /// The last night's lights.
    Blackout,
    /// What she thinks.
    Hints,
    /// The scenes over the world: the door that opens, the opening picture, the loss held still, the blast's light.
    Scenes,
    /// The run log's own look at the step.
    Observers,
    /// What happened in the step is read and handed to who listens ([`crate::Told`]).
    ToldIsRead,
}

/// A step of a day in the city.
pub const CITY_STEP: [StepPart; 27] = [
    StepPart::Header,
    StepPart::Resistance,
    StepPart::CarsMakeWay,
    StepPart::FrontOrders,
    StepPart::Day,
    StepPart::LedByAScene,
    StepPart::SolidNearHer,
    StepPart::Her,
    StepPart::Baby,
    StepPart::CameraPlace,
    StepPart::Contact,
    StepPart::TaskDone,
    StepPart::CarsMakeWay,
    StepPart::FrontOrders,
    StepPart::Posters,
    StepPart::Events,
    StepPart::CarsMakeWay,
    StepPart::FrontOrders,
    StepPart::HerOrders,
    StepPart::CarFreeStart,
    StepPart::Crowd,
    StepPart::CrowdsOrders,
    StepPart::Blackout,
    StepPart::Hints,
    StepPart::Scenes,
    StepPart::Observers,
    StepPart::ToldIsRead,
];

/// A step of the escape's building.
pub const BUILDING_STEP: [StepPart; 13] = [
    StepPart::Header,
    StepPart::Day,
    StepPart::LedByAScene,
    StepPart::BuildingClock,
    StepPart::SolidNearHer,
    StepPart::Her,
    StepPart::Baby,
    StepPart::CameraPlace,
    StepPart::Events,
    StepPart::HerOrders,
    StepPart::Scenes,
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
    /// Behind the title the city moves and she stands aside, seen by nobody ([`crate::AroundAnEvent::her`] is `None`).
    /// Nothing of the run steps, nor she, nor her camera, whose noted place stays where it was.
    CityAlone,
    /// She steps out of a door, led, before the day runs: she and her camera step, the city plays on, the run and the
    /// baby's meter stand.
    HerAndTheCity,
}

/// What is done once a picture and not in a step, before the picture is drawn, in this order.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PicturePart {
    /// Behind the title alone: plans come into the world round where she stands, since no step of the events does it.
    StreamBehindTheTitle,
    /// In the escape's building, unless the game is stopped: whether she stands in a door or at the exit, and what follows
    /// from it. So she can be through a door between two steps.
    BuildingsDoors,
    /// The city's daylight, by what is left of the day.
    Daylight,
    /// What glows, before any look draws: [`crate::all_that_lands`] is made anew and kept for the carets of the next steps,
    /// and `screens` chooses from what charges her now which few things glow, how strongly and in which color, easing each
    /// from the picture before. It answers with a list of [`crate::SourceId`]s, each with its halo, in the order they were
    /// chosen; the root holds it for this one picture and traces the halo of each round what that thing's look has drawn.
    /// Something that is on its way out of the world is let go of first, so that its halo is free for another.
    Glows,
    /// Every look draws, between the last two steps, and the list is sorted.
    Drawing,
}

impl StepPart {
    /// Whether the part steps under `pause`.
    pub fn steps_under(self, pause: Pause) -> bool {
        let is_of_the_run = matches!(
            self,
            Self::Header
                | Self::Resistance
                | Self::Day
                | Self::Baby
                | Self::Contact
                | Self::CarFreeStart
                | Self::TaskDone
        );
        let is_hers = matches!(
            self,
            Self::LedByAScene | Self::SolidNearHer | Self::Her | Self::CameraPlace
        );
        match pause {
            Pause::No => true,
            Pause::Still => false,
            Pause::CityAlone => !is_of_the_run && !is_hers,
            Pause::HerAndTheCity => !is_of_the_run,
        }
    }
}

/// One part of the events' step, which the manager walks in this order.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub enum EventsPart {
    /// The loudspeakers' shared clock.
    Broadcast,
    /// What is over leaves the list of live events, its successor joins at the end, and rows that come again after their
    /// pause come. Every later part walks the list in the order this leaves it.
    Repeats,
    /// [`crate::SendsToHer::draw_what_comes_near`].
    DrawWhatComesNear,
    /// [`crate::SendsToHer::site_what_is_on_her_way`]; neither this nor the owed under a scene's fixed plan.
    SiteWhatIsOnHerWay,
    /// Plans come into the world near her and leave it far from her. Behind the title it is done once a picture
    /// ([`PicturePart::StreamBehindTheTitle`]).
    Stream,
    /// [`crate::SendsToHer::place_what_is_owed`].
    PlaceWhatIsOwed,
    /// A thing she has seen calls in the one it announces: a burning house the fire engine. The manager does it itself and
    /// puts the warning up as its own ([`crate::WarnedBy::Manager`]).
    Summon,
    PelicansInView,
    /// Which encounters she sees and passes, for the counts.
    Encounters,
    /// [`crate::SendsToHer::watch_what_sets_off`].
    SetOff,
    /// The warnings at the edge run down, and what they warned of comes ([`crate::run_the_warnings`]).
    Warnings,
    /// Every live event steps ([`crate::LiveEvent::step`]), in the order they came into the world, over the list as it was
    /// when this part began. What one says to others they hear before the next one steps.
    EveryEvent,
    /// They meet her ([`crate::LiveEvent::meet_her`]): bumps, and one shove of all their pushes together.
    MeetHer,
    /// [`crate::SendsToHer::let_the_officers_out`].
    LetTheOfficersOut,
    /// What an opening shot has going on.
    ShotEvents,
    /// The mark over her head, for the ground she stands on.
    WarnHer,
    /// The checkpoints: who takes her in, holds her, lets her out. **A door that lets her out has its order carried out on
    /// the spot** ([`crate::TakesOrders`]) and [`crate::HerNow`] made again: the latches of the doors, the next one that
    /// would hold her and [`EventsPart::HardFails`] read her on the far side.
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
    fn the_cars_are_off_new_ground_before_her_picture_moves_and_before_the_crowd_steps() {
        let lays = [StepPart::Resistance, StepPart::TaskDone, StepPart::Events];
        for part in lays {
            let next = CITY_STEP[place(&CITY_STEP, part) + 1];
            assert_eq!(next, StepPart::CarsMakeWay);
            assert!(place(&CITY_STEP, part) < place(&CITY_STEP, StepPart::Crowd));
        }
    }

    #[test]
    fn what_she_completes_is_done_before_the_events_of_the_same_step() {
        assert!(place(&CITY_STEP, StepPart::Contact) < place(&CITY_STEP, StepPart::TaskDone));
        assert!(place(&CITY_STEP, StepPart::TaskDone) < place(&CITY_STEP, StepPart::Posters));
        assert!(place(&CITY_STEP, StepPart::TaskDone) < place(&CITY_STEP, StepPart::Events));
    }

    #[test]
    fn the_first_days_cars_are_held_or_let_in_from_her_place_of_now_and_before_the_crowd_steps() {
        let start = place(&CITY_STEP, StepPart::CarFreeStart);
        assert_eq!(start, place(&CITY_STEP, StepPart::HerOrders) + 1);
        assert_eq!(start + 1, place(&CITY_STEP, StepPart::Crowd));
        assert!(!StepPart::CarFreeStart.steps_under(Pause::CityAlone));
    }

    #[test]
    fn a_mark_the_crowd_raises_stands_in_the_steps_own_picture() {
        assert!(place(&CITY_STEP, StepPart::Crowd) < place(&CITY_STEP, StepPart::CrowdsOrders));
        assert!(place(&CITY_STEP, StepPart::CrowdsOrders) < place(&CITY_STEP, StepPart::Observers));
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
