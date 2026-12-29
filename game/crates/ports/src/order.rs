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
//!
//! **A step in which the day ends is cut short** ([`StepPart::still_runs_once_the_day_is_over`]). Whatever ends it stops
//! the game in the same call, and the old game asks each part whether it may step only when its turn comes. So the part it
//! ends in runs to its own end, and of those behind it only what the end leaves going. The root asks the day after each
//! part that may have ended it ([`StepPart::may_end_the_day`]), and not the list of what is told: with `--invincible` a
//! catch is told and the day goes on. Read from the old code and not run.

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
    /// The day's clock. It ends the day at dusk, or because she stands at her goal; then she moves no more, but where she
    /// is led out of the city ([`Pause::SheAlone`]).
    Day,
    /// The scenes that lead her: into the building at the day's end, out of her door at its beginning. They stand before
    /// her, so she is led in the step they begin.
    LedByAScene,
    /// The building's own clock: when the windows flash.
    BuildingClock,
    /// What is solid near her is listed ([`crate::SolidThings`]), from where everything stood after the step before.
    SolidNearHer,
    /// She: a hold, her keys, her slide, the shove that is left, her figure's
    /// stride. Then [`crate::HerNow`] is made. **No live event is told of it here**: they hear where she is at one place
    /// alone, in the events' step ([`EventsPart::TellWhereSheIs`]).
    Her,
    /// The baby's meter, over the sources as they were after the step before and her place of now. What an event gives by
    /// where she is and how she goes, it gives by what it was told in the events' step before. Then [`crate::HerNow`] is
    /// made again, since whether the baby is awake stands in it.
    Baby,
    /// The camera has eased after her; its place and how far the drawn one can stand off it are noted (`her`'s
    /// `Her::note_the_camera`).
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
    /// door did to her, it has new cars held in its first step and let in once she is past the street she crosses with cars
    /// about or a block off her way ([`crate::CarsMakeWay`]), and cars let in come in this same step. At that crossing one
    /// held car at a time waits for her or comes by, which it asks for in this step too. **A day with no title before it
    /// is held before its crowd is made**, so that its cars never were on the street; one behind a title in its first step
    /// played.
    CarFreeStart,
    /// The crowd: the lights and the lanes, the field round her, her and those she touches, then every body's own step.
    Crowd,
    /// What the crowd told her is carried out: the mark over her stands in this step's picture, a shove moves her in her
    /// next step.
    CrowdsOrders,
    /// The camera eases a second time, toward where every order has left her, and **that place is what pictures are drawn
    /// toward until the next step ends** (`her`'s `Her::end_the_step`, which the root calls here). Left out, nothing fails:
    /// the picture stands still, and the noted place trails her by more than the old one did.
    CameraDrawnTo,
    /// The last night's lights.
    Blackout,
    /// What she thinks.
    Hints,
    /// The scenes over the world: the door that opens, the opening picture, the loss held still, the blast's light. A loss
    /// is held from the step on that it happens in, and its time counts from the next one.
    Scenes,
    /// The run log's own look at the step.
    Observers,
    /// What happened in the step is read and handed to who listens ([`crate::Told`]).
    ToldIsRead,
}

/// A step of a day in the city.
pub const CITY_STEP: [StepPart; 28] = [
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
    StepPart::CameraDrawnTo,
    StepPart::Blackout,
    StepPart::Hints,
    StepPart::Scenes,
    StepPart::Observers,
    StepPart::ToldIsRead,
];

/// A step of the escape's building.
pub const BUILDING_STEP: [StepPart; 14] = [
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
    StepPart::CameraDrawnTo,
    StepPart::Scenes,
    StepPart::Observers,
    StepPart::ToldIsRead,
];

/// What a stopped game still steps.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Pause {
    /// The game runs: [`CITY_STEP`] or [`BUILDING_STEP`].
    No,
    /// A pause, a brief, a summary, a loss held still: nothing but [`StepPart::Scenes`], where a loss runs down the time it
    /// is held and an open door goes on; the blast's light stands.
    Still,
    /// Behind the title the city moves and she stands aside, seen by nobody ([`crate::AroundAnEvent::her`] is `None`).
    /// Nothing of the run steps, nor she, nor her camera, whose noted place stays where it was.
    CityAlone,
    /// She steps out of a door, led, before the day runs: she and her camera step, the city plays on, the run and the
    /// baby's meter stand.
    HerAndTheCity,
    /// She is led out of the city, into the tunnel or over the bridge, once the escape is won there: she, her camera and
    /// what leads her step. The city, the baby and the run stand, so nothing catches her on the way.
    SheAlone,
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
    /// Whether the day can end in this part: she is shut in by the cordon, dusk or her goal, the baby that cries or falls
    /// asleep on the doorstep, a catch, a car's strike. After each of these the root asks the day whether it is over. The
    /// one end that is in no step is the building's exit ([`PicturePart::BuildingsDoors`]).
    pub fn may_end_the_day(self) -> bool {
        matches!(
            self,
            Self::Resistance | Self::Day | Self::Baby | Self::Events | Self::Crowd
        )
    }

    /// Whether the part still runs in a step in which the day was over before its turn came. `then` is what the end leaves
    /// going: [`Pause::SheAlone`] for an escape won at a way out of the city, [`Pause::Still`] for every other end.
    ///
    /// Beside what steps under that pause, it is what carries out the orders that were given before the end, since the old
    /// game did each in the call that gave it, and the reading of what was told. No new order comes, for whoever gives one
    /// does not step.
    ///
    /// So a chaser's catch leaves every walker and car where it stood, a baby that cries keeps the events from stepping,
    /// and one whom the cordon shuts in does not move. A car that strikes ends the day in the middle of the crowd's step:
    /// nobody shoves or warns her any more, but every body of the crowd takes its step.
    pub fn still_runs_once_the_day_is_over(self, then: Pause) -> bool {
        let carries_out = matches!(
            self,
            Self::CarsMakeWay
                | Self::FrontOrders
                | Self::HerOrders
                | Self::CrowdsOrders
                | Self::ToldIsRead
        );
        carries_out || self.steps_under(then)
    }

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
            Self::LedByAScene
                | Self::SolidNearHer
                | Self::Her
                | Self::CameraPlace
                | Self::CameraDrawnTo
        );
        match pause {
            Pause::No => true,
            Pause::Still => self == Self::Scenes,
            Pause::CityAlone => !is_of_the_run && !is_hers,
            Pause::HerAndTheCity => !is_of_the_run,
            Pause::SheAlone => is_hers || self == Self::Scenes,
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
    /// Each live event is told where she is ([`crate::LiveEvent::mind_her`]), **the one place in a step where they hear
    /// it**, and which of several barriers counts. She and the baby have stepped by now, so what an event gives to the
    /// baby's meter goes by what it heard here one step before.
    ///
    /// **The manager first fills [`crate::HerNow::is_held_at_a_door`]** in the value it hands round here and in
    /// [`EventsPart::MeetHer`]: whether she stands within the reach of a hut whose hold runs, asked of its own checkpoints,
    /// which alone know (the old `CheckpointController.door_holding_her_at()`).
    TellWhereSheIs,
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
pub const EVENTS_STEP: [EventsPart; 19] = [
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
    EventsPart::TellWhereSheIs,
    EventsPart::EveryEvent,
    EventsPart::MeetHer,
    EventsPart::LetTheOfficersOut,
    EventsPart::ShotEvents,
    EventsPart::WarnHer,
    EventsPart::Doors,
    EventsPart::HardFails,
];

#[cfg(test)]
mod tests;
