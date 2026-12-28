//! **What a walker is told of the game**, lent for one call: the city as it stands, the live events and the day's plans
//! through their ports, where she is, and what the resistance's tasks offer. The tasks are a value here since no port
//! says them yet; whoever runs the game fills it.

use base::{CityExit, OrderedMap, Vec2};
use facts::CityNow;
use ports::{Contact, DaysPlans, LiveEvents};

/// The step of the resistance that is on offer.
#[derive(Clone, Debug, PartialEq)]
pub struct Offer {
    pub index: i64,
    pub is_pickup: bool,
    pub is_one_place: bool,
    /// The row of an any-instance task.
    pub event: String,
}

/// What today's resistance says.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct Tasks {
    pub offer: Option<Offer>,
    /// Where the offered step's contact is, `INF` for none.
    pub contact: Vec2,
    /// The steps the run has recorded completed.
    pub completed: Vec<i64>,
}

/// Where a `spawn:` word's name starts her; `INF` for a name nobody knows.
pub trait Spawns {
    fn start_of(&self, name: &str) -> Vec2;
}

/// The game as a walker reads it in one step.
#[derive(Clone, Copy)]
pub struct Seen<'a> {
    pub city: CityNow<'a>,
    pub events: &'a dyn LiveEvents,
    pub plans: &'a dyn DaysPlans,
    pub her: Vec2,
    /// Absent in the escape, which has no subquest.
    pub tasks: Option<&'a Tasks>,
    /// The escape city's ways out.
    pub exits: &'a OrderedMap<CityExit, Vec2>,
    pub spawns: &'a dyn Spawns,
    /// The radius of a precinct's post.
    pub post_radius: f64,
}

/// What the route walk reads beside that.
#[derive(Clone, Copy)]
pub struct Moment<'a> {
    pub seen: Seen<'a>,
    /// A door or somebody who stops her holds her.
    pub is_detained: bool,
    /// What her last own step met.
    pub met: &'a [Contact],
    pub baby_sleeps: bool,
    /// How long the day is, in seconds, and whether its clock stands still (`--invincible`).
    pub day_length: f64,
    pub is_invincible: bool,
}
