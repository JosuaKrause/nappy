//! What happened: the one way a part tells the rest of the game something.
//!
//! The old game had 57 signals on its bus and 33 on single classes. A part puts a [`Told`] on the list it was lent; the
//! root reads the list at the end of the step ([`crate::StepPart::ToldIsRead`]) and hands it to who listens (the run
//! log, the page's counts, the screens, the save, the day), in the order it was told. Nobody is called in the middle of
//! a step. Where the old game acted on a signal at once inside the step, that is an order to her
//! ([`crate::HerOrder`]) or a fixed place in the order of a step, and no line here.

use base::{BabyState, Cell, DayResult, Ending, Vec2};
use facts::{EventId, WalkPlace};
use rows::ThingSign;

/// One thing that happened. Each variant says which signal it stands for by its name; where an event is meant, the row
/// stands beside the number, since the event may be gone when the line is read.
#[derive(Clone, Debug, PartialEq)]
pub enum Told {
    // The run and the day.
    RunBegun {
        day: u32,
        resumed: bool,
    },
    RunRestarted {
        day: u32,
    },
    RunEnded(Ending),
    RunModeChosen {
        hard: bool,
        day: u32,
    },
    WentBackToACheckpoint {
        day: u32,
        lost_day: u32,
    },
    /// A day's plan stands, and then its world, and then its brief is open.
    DayPlanned,
    WorldStood {
        restarted: bool,
    },
    BriefOpened,
    DayStarted,
    DayEnded {
        day: u32,
        result: DayResult,
        cause: String,
        elapsed: f64,
    },
    NervesChanged(i32),
    /// The baby sleeps: the walk home begins.
    ReturnBegan,

    // The save, each by the number of its writing.
    SaveWritten(u32),
    SaveSettled {
        operation: u32,
        kept: bool,
    },
    SaveDeleted(u32),
    SaveDeletionSettled {
        operation: u32,
        kept: bool,
    },

    // The baby. The meters themselves are read off [`crate::BabyNow`] once a picture and are no line here.
    BabyStateChanged(BabyState),

    // The events.
    EventTelegraphed(EventId, &'static str),
    EventActivated(EventId, &'static str),
    EventSighted(&'static str),
    EventLitUnmet(&'static str),
    HardFail(String),
    PursuitWarned(&'static str),
    PursuitBegan(&'static str),
    PursuitCaught(&'static str),
    PursuitCutShort(&'static str),
    PursuitEnded {
        row: &'static str,
        shaken_off: bool,
    },
    EncounterSeen {
        day: u32,
        name: String,
    },
    EncounterInfluenced {
        day: u32,
        name: String,
        seen: bool,
    },
    EncounterPassed {
        day: u32,
        name: String,
    },
    PelicanSpawned(EventId, &'static str),
    PelicanSighted(EventId, &'static str),
    PelicanExcitedHer(EventId, &'static str),
    PelicanStruckHer(EventId, &'static str),
    PlayerDetained(&'static str),
    /// A hut has let her out ([`crate::HerOrder::ShowAfterInspection`]), told before the [`Told::DoorCrossed`] of the same
    /// door. The root hands it to the on-screen controls, which drop a way that was locked in and has no finger on it any
    /// more, so that she stands until the player chooses again.
    LetOutOfTheHold,
    PasserByTaken,
    PosterTorn,
    PosterPursuitSent,
    /// She went through a checkpoint: where, which way, and whether she was looked over.
    DoorCrossed {
        at: Vec2,
        way: Vec2,
        inspected: bool,
    },

    // What the events tell the run and the building, by no signal of the old game: its spawner and its streaming wrote it
    // there themselves. The root carries each out as it reads it.
    /// A marble was drawn from the pelican's bag for one that came, whatever came up. The root counts it in the run, so
    /// that the bag goes on where it was after a save; every later rider goes on drawing.
    PelicanDrawn,
    /// An event leaves something standing here for the days that come. **For the events alone**, whose manager is not lent
    /// the run. The resistance is ([`crate::AroundHer::run`]): it calls [`facts::RunState::add_scar`] itself and says
    /// nothing here, since the front it has burnt is shown by the run's scars in the same step
    /// ([`crate::FrontOrder::ShowTheBurnt`]), before this list is read.
    ScarLeft(&'static str, Vec2),
    /// A row that comes once in a run is spent.
    OneShotSpent(&'static str),
    /// A bang outside of the building: its windows flash.
    BangOutside,

    // The crowd and where she is.
    RunBoutBegan {
        day: u32,
    },
    /// She walked into somebody, or a car sounded its horn at her: where she was, and what the whole crowd gave her as it
    /// was told, before the crowd went on. The log writes that figure in its line. An event's own bump holds none, since
    /// the events cannot ask the crowd: the root fills it in after the events' step and before the crowd's.
    CrowdBumped(Vec2, Option<f64>),
    CarNearMiss(Vec2, f64),
    /// A car's strike, told just before its [`Told::HardFail`], with what the whole crowd gave her then.
    CarStruck(f64),
    RoadEntered,
    CalmGroundEntered,
    TutorialPlaceEntered(WalkPlace),

    // The resistance.
    ResistanceProgress(i32),
    ResistanceStepCompleted(u32),
    ResistanceStepFailed(u32),
    ResistanceContactAvailable(u32),
    ResistanceMarkSeen(u32),

    // The city's nights and the escape.
    CityWentQuiet,
    CityWentDark,
    EscapeBegun,
    EscapeCityEntered,
    EscapeLost {
        section: u32,
        result: DayResult,
    },
    EscapeOut(base::CityExit),
    /// In the building: she came out at a door, turned this way, after so many seconds of black.
    CameThroughADoor {
        at: Vec2,
        look: Vec2,
        black: f64,
    },
    ReachedTheExit,

    // What she thinks.
    ThoughtPutUp(Thought),
    ThoughtTakenDown,
    ThoughtLeaving {
        seconds: f64,
    },

    // The screens and the keys.
    ControlsChosen {
        joystick: bool,
        by_key: bool,
    },
    /// A screen, the page or an authored scene asks for something of the run.
    Asked(ScreenAsk),
}

impl Told {
    /// The old signal's name, for the recordings and for nothing else. What the old game told on no bus has the name of
    /// the class's own signal; what it told by no signal at all has an empty one and is in no recording.
    pub fn signal(&self) -> &'static str {
        match self {
            Self::RunBegun { .. } => "run_begun",
            Self::RunRestarted { .. } => "run_restarted",
            Self::RunEnded(_) => "run_ended",
            Self::RunModeChosen { .. } => "run_mode_chosen",
            Self::WentBackToACheckpoint { .. } => "went_back_to_a_checkpoint",
            Self::DayPlanned => "day_planned",
            Self::WorldStood { .. } => "world_stood",
            Self::BriefOpened => "brief_opened",
            Self::DayStarted => "day_started",
            Self::DayEnded { .. } => "day_ended",
            Self::NervesChanged(_) => "nerves_changed",
            Self::ReturnBegan => "return_phase_started",
            Self::SaveWritten(_) => "save_written",
            Self::SaveSettled { .. } => "save_write_settled",
            Self::SaveDeleted(_) => "save_deleted",
            Self::SaveDeletionSettled { .. } => "save_deletion_settled",
            Self::BabyStateChanged(_) => "baby_state_changed",
            Self::EventTelegraphed(..) => "event_telegraphed",
            Self::EventActivated(..) => "event_activated",
            Self::EventSighted(_) => "event_sighted",
            Self::EventLitUnmet(_) => "event_lit_unmet",
            Self::HardFail(_) => "hard_fail_triggered",
            Self::PursuitWarned(_) => "pursuit_warned",
            Self::PursuitBegan(_) => "pursuit_began",
            Self::PursuitCaught(_) => "pursuit_caught",
            Self::PursuitCutShort(_) => "pursuit_cut_short",
            Self::PursuitEnded { .. } => "pursuit_ended",
            Self::EncounterSeen { .. } => "encounter_seen",
            Self::EncounterInfluenced { .. } => "encounter_influenced",
            Self::EncounterPassed { .. } => "encounter_passed",
            Self::PelicanSpawned(..) => "pelican_spawned",
            Self::PelicanSighted(..) => "pelican_sighted",
            Self::PelicanExcitedHer(..) => "pelican_excited_her",
            Self::PelicanStruckHer(..) => "pelican_struck_her",
            Self::PlayerDetained(_) => "player_detained",
            Self::LetOutOfTheHold => "let_out_of_the_hold",
            Self::PasserByTaken => "passer_by_taken",
            Self::PosterTorn => "poster_torn",
            Self::PosterPursuitSent => "poster_pursuit_sent",
            Self::DoorCrossed { .. } => "door_crossed",
            Self::PelicanDrawn
            | Self::ScarLeft(..)
            | Self::OneShotSpent(_)
            | Self::BangOutside
            | Self::CarStruck(_) => "",
            Self::RunBoutBegan { .. } => "run_bout_began",
            Self::CrowdBumped(..) => "crowd_bumped",
            Self::CarNearMiss(..) => "car_near_miss",
            Self::RoadEntered => "road_entered",
            Self::CalmGroundEntered => "calm_ground_entered",
            Self::TutorialPlaceEntered(_) => "tutorial_place_entered",
            Self::ResistanceProgress(_) => "resistance_progress_changed",
            Self::ResistanceStepCompleted(_) => "resistance_step_completed",
            Self::ResistanceStepFailed(_) => "resistance_step_failed",
            Self::ResistanceContactAvailable(_) => "resistance_contact_available",
            Self::ResistanceMarkSeen(_) => "resistance_mark_seen",
            Self::CityWentQuiet => "city_went_quiet",
            Self::CityWentDark => "city_gone_dark",
            Self::EscapeBegun => "escape_begun",
            Self::EscapeCityEntered => "escape_city_entered",
            Self::EscapeLost { .. } => "escape_lost",
            Self::EscapeOut(_) => "escape_out",
            Self::CameThroughADoor { .. } => "arrived_through_a_door",
            Self::ReachedTheExit => "exit_requested",
            Self::ThoughtPutUp(_) => "thought_put_up",
            Self::ThoughtTakenDown => "thought_taken_down",
            Self::ThoughtLeaving { .. } => "thought_leaving",
            Self::ControlsChosen { .. } => "controls_chosen",
            Self::Asked(ask) => match ask {
                ScreenAsk::Start { .. } => "start_requested",
                ScreenAsk::Continue { .. } => "continued",
                ScreenAsk::Restart => "restart_requested",
                ScreenAsk::Quit => "quit_requested",
                ScreenAsk::ScreenChanged => "screen_changed",
                ScreenAsk::LeftTheGame => "left_the_game",
                ScreenAsk::SceneFinished { cut_short: true } => "cut_short",
                ScreenAsk::SceneFinished { cut_short: false } => "finished",
                ScreenAsk::WentBlack => "went_black",
            },
        }
    }

    /// The first word the signal carried, or where it carried none its first whole number written out; empty where it
    /// carried neither (a place, a yes or no, a kind). Of an event it is the row's id.
    pub fn about(&self) -> String {
        match self {
            Self::DayEnded { day, cause, .. } if cause.is_empty() => day.to_string(),
            Self::DayEnded { cause, .. } => cause.clone(),
            Self::HardFail(why) => why.clone(),
            Self::EncounterSeen { name, .. }
            | Self::EncounterInfluenced { name, .. }
            | Self::EncounterPassed { name, .. } => name.clone(),
            Self::EventTelegraphed(_, row)
            | Self::EventActivated(_, row)
            | Self::PelicanSpawned(_, row)
            | Self::PelicanSighted(_, row)
            | Self::PelicanExcitedHer(_, row)
            | Self::PelicanStruckHer(_, row)
            | Self::EventSighted(row)
            | Self::EventLitUnmet(row)
            | Self::PursuitWarned(row)
            | Self::PursuitBegan(row)
            | Self::PursuitCaught(row)
            | Self::PursuitCutShort(row)
            | Self::PursuitEnded { row, .. }
            | Self::PlayerDetained(row) => (*row).to_owned(),
            Self::ThoughtPutUp(thought) => thought.hint.to_owned(),
            Self::RunBegun { day, .. }
            | Self::RunRestarted { day }
            | Self::RunModeChosen { day, .. }
            | Self::WentBackToACheckpoint { day, .. }
            | Self::RunBoutBegan { day } => day.to_string(),
            Self::SaveWritten(number)
            | Self::SaveSettled {
                operation: number, ..
            }
            | Self::SaveDeleted(number)
            | Self::SaveDeletionSettled {
                operation: number, ..
            }
            | Self::ResistanceStepCompleted(number)
            | Self::ResistanceStepFailed(number)
            | Self::ResistanceContactAvailable(number)
            | Self::ResistanceMarkSeen(number)
            | Self::EscapeLost {
                section: number, ..
            }
            | Self::Asked(ScreenAsk::Continue { raised_in: number }) => number.to_string(),
            Self::NervesChanged(number) | Self::ResistanceProgress(number) => number.to_string(),
            _ => String::new(),
        }
    }
}

/// A thought in the cloud over her, and its words.
#[derive(Clone, Debug, PartialEq)]
pub struct Thought {
    /// Which hint.
    pub hint: &'static str,
    /// The way its arrow points, zero for no arrow.
    pub arrow: Cell,
    /// The case and the number of the thing it is about, and what she calls it.
    pub about: &'static str,
    pub thing: Option<EventId>,
    pub called: &'static str,
}

/// The bubble as it is drawn while a thought stands. Made by `hints`, drawn by `figures`.
#[derive(Clone, Debug, PartialEq)]
pub struct ThoughtSeen {
    /// What it is about, and what to do about it: the second never lies on the first.
    pub thing: ThingSeen,
    pub action: Option<ActionSign>,
    /// 1 while it stands, less as it fades.
    pub strength: f64,
}

/// What a thought is about, as its bubble shows it.
#[derive(Clone, Debug, PartialEq)]
pub enum ThingSeen {
    Sign(ThingSign),
    /// The thing as the street draws it, for one that has no sign yet: the names of its pictures, back to front, each
    /// over the whole canvas of `size`.
    FromTheStreet {
        layers: &'static [String],
        size: Vec2,
    },
}

/// **What to do about it**, a blue round of its own beside the thing. A way is one of the four screen steps.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ActionSign {
    /// Walk on that way.
    GoOn(Cell),
    /// Turn round: the way back is that way.
    TurnBack(Cell),
    /// She comes by the one step and takes the turn to the other, a quarter turn from it.
    TakeTheTurn { came: Cell, way_on: Cell },
    /// What is this: go and look.
    Look,
}

/// What a screen or a scene asks for once it is done.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum ScreenAsk {
    Start {
        hard: bool,
        by_key: bool,
    },
    Continue {
        raised_in: u32,
    },
    Restart,
    Quit,
    ScreenChanged,
    /// The page was left.
    LeftTheGame,
    /// An authored scene (the door, the opening picture, a loss) ran to its end, or was cut short.
    SceneFinished {
        cut_short: bool,
    },
    /// The morning's fade is at black: the world may change unseen.
    WentBlack,
}

#[cfg(test)]
mod tests;
