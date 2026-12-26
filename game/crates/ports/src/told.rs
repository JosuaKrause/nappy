//! What happened: the one way a part tells the rest of the game something.
//!
//! The old game had 57 signals on its bus and 33 on single classes. A part puts a [`Told`] on the list it was lent; the
//! root reads the list at the end of the step ([`crate::StepPart::ToldIsRead`]) and hands it to who listens (the run
//! log, the page's counts, the screens, the save, the day), in the order it was told. Nobody is called in the middle of
//! a step. Where the old game acted on a signal at once inside the step, that is an order to her
//! ([`crate::HerOrder`]) or a fixed place in the order of a step, and no line here.

use crate::EventId;
use base::{BabyState, Cell, DayResult, Ending, Vec2};
use facts::WalkPlace;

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
    PelicanSpawned(EventId),
    PelicanSighted(EventId),
    PelicanExcitedHer(EventId),
    PelicanStruckHer(EventId),
    PlayerDetained(&'static str),
    PasserByTaken,
    PosterTorn,
    PosterPursuitSent,
    /// She went through a checkpoint: where, which way, and whether she was looked over.
    DoorCrossed {
        at: Vec2,
        way: Vec2,
        inspected: bool,
    },

    // The crowd and where she is.
    RunBoutBegan {
        day: u32,
    },
    CrowdBumped(Vec2),
    CarNearMiss(Vec2),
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

/// The word the log has for a way: the nearest of the four. Replaces `CheckpointController.heading_name()`.
pub fn heading_name(way: Vec2) -> &'static str {
    let _ = way;
    todo!()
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
    /// The pictures laid over each other, back to front: name, place in the bubble, tint.
    pub layers: Vec<(&'static str, base::Rect, base::Color)>,
    pub size: Vec2,
    pub sign: Option<SignSeen>,
    /// 1 while it stands, less as it fades.
    pub strength: f64,
}

/// The one sign beside or on the picture.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SignSeen {
    pub picture: &'static str,
    pub quarter_turns: u8,
    pub sits_left: bool,
    pub is_on_the_picture: bool,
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
