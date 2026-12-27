//! The one order in which every walk starts, the fourteen days, an authored scene's day and both sections of the
//! escape: what differs is the spec's settings and never which walk this is. The root walks the list and matches
//! every step. Replaces the starting half of `src/run/day_director.gd` (`start()`).

use rows::{DaySpec, day_spec::Start as StartsAt};

/// What is true of the walk beside its spec.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct WalkStart {
    /// The world has streets, a crowd and parks; the building has its events alone.
    pub in_a_city: bool,
    /// An authored scene installs its own day in place of the plan.
    pub is_authored: bool,
    /// The boot's first walk, the one the developer's start flags decide, and then only from her doorstep.
    pub is_the_first: bool,
}

/// One step of a walk's start.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Start {
    /// The run holds what the dawn found, which a lost day gives back.
    PhotographTheDawn,
    /// [`ports::Told::DayStarted`]: listeners clear yesterday's state before anything is placed.
    AnnounceTheDay,
    StandTheWorld,
    /// [`ports::Told::WorldStood`].
    AnnounceTheWorld,
    /// The ways out of the world go into the spec (`DaySpec::use_exits`).
    TakeTheExits,
    DressTheCity,
    /// The thought bubbles begin the walk afresh.
    StartTheHints,
    /// The events are planned round where she starts, on the spec's stream.
    PlanTheEvents,
    RefreshTheStreetTrees,
    PutOutTheGarbage,
    PeopleTheParks,
    /// A walk handed in is tinted once it is planned; a day's tree is tinted as it is grown.
    TintTheRoute,
    StartTheResistance,
    /// The developer's `--spawn` says where she starts.
    TakeTheStartFromTheFlags,
    /// The events round her start are drawn and stream in, before the crowd is put down.
    BringInWhatIsNear,
    /// Day 1's cars are held before the morning is populated, then the crowd and the day's gates.
    StartTheCrowd,
    PutHerDown,
    PrepareTheSceneryRoundHer,
    ResetTheBaby,
    PutTheBabyToSleep,
    /// [`crate::Day::new`]: the clock starts.
    StartTheDay,
    /// The developer's `--meters`, after the day runs, since it may put the baby to sleep.
    TakeTheMetersFromTheFlags,
    /// The scene installs its events, actors, crowd and her start over the running clock.
    InstallTheScene,
    /// [`ports::Told::DayPlanned`]; an authored scene's day is installed and never announced planned.
    AnnounceThePlan,
}

/// The steps of the walk `spec` describes, in the order they are taken.
pub fn start_of_a_walk(spec: &DaySpec, walk: WalkStart) -> Vec<Start> {
    let mut steps = Vec::new();
    if spec.photographs_the_dawn() {
        steps.push(Start::PhotographTheDawn);
    }
    steps.extend([
        Start::AnnounceTheDay,
        Start::StandTheWorld,
        Start::AnnounceTheWorld,
        Start::TakeTheExits,
    ]);
    if walk.in_a_city {
        steps.extend([Start::DressTheCity, Start::StartTheHints]);
    }
    if walk.is_authored {
        steps.extend([
            Start::StartTheDay,
            Start::InstallTheScene,
            Start::PrepareTheSceneryRoundHer,
        ]);
        return steps;
    }
    steps.push(Start::PlanTheEvents);
    if walk.in_a_city {
        steps.extend([Start::RefreshTheStreetTrees, Start::PutOutTheGarbage]);
        if spec.crowd_share() > 0.0 {
            steps.push(Start::PeopleTheParks);
        }
        if !spec.closes_the_streets() {
            steps.push(Start::TintTheRoute);
        }
    }
    let flags_decide = walk.is_the_first && spec.start_point() == StartsAt::Doorstep;
    if spec.runs_the_resistance() {
        // Before her start is read, since `--spawn` may name the mark it offers.
        steps.push(Start::StartTheResistance);
    }
    if flags_decide {
        steps.push(Start::TakeTheStartFromTheFlags);
    }
    steps.push(Start::BringInWhatIsNear);
    if walk.in_a_city {
        steps.push(Start::StartTheCrowd);
    }
    steps.extend([
        Start::PutHerDown,
        Start::PrepareTheSceneryRoundHer,
        Start::ResetTheBaby,
    ]);
    if spec.starts_with_the_baby_asleep() {
        steps.push(Start::PutTheBabyToSleep);
    }
    steps.push(Start::StartTheDay);
    if flags_decide {
        steps.push(Start::TakeTheMetersFromTheFlags);
    }
    steps.push(Start::AnnounceThePlan);
    steps
}

#[cfg(test)]
mod tests;
