//! Shared enums.
//!
//! These live outside the autoloads because autoload names cannot also be `class_name` types, and
//! signals/exports need real types to annotate.
//!
//! Replaces `src/game_enums.gd`.

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BabyState {
    Awake,
    Asleep,
    /// Day is lost.
    Crying,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum DayPhase {
    /// Getting the baby to sleep.
    Walking,
    /// Baby asleep; carry her home without waking her.
    Returning,
    Over,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum DayResult {
    Won,
    LostCrying,
    LostTimeout,
    LostHardFail,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Ending {
    None,
    /// Nerves ran out.
    Bad,
    /// Survived the run, resistance incomplete.
    Neutral,
    /// Resistance complete and the day-14 sabotage succeeded.
    Good,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum EventKind {
    /// Always present, part of the map.
    Ambient,
    /// Can be rolled on any eligible day.
    Recurring,
    /// Fires on exactly one day per run, then never again.
    OneShot,
    /// The scheduler is told exactly which day it fires.
    Scripted,
}

/// What the scheduler placed a blocker **for** — the third of the three axes in docs/CITY.md, "The words for
/// it".
///
/// The three are stated relative to the day's **corridor** and none of them means anything without one, so they
/// only make sense alongside `RouteTree`. `NONE` is not a fourth kind: it is everything the day puts down for a
/// reason that is not about the route at all, so an ambient playground, a scar the run left and the spoilers of
/// a park she used carry it.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BlockerRole {
    /// Not placed against the corridor.
    None,
    /// Placed to bound it: off the routes, ideally on a turning off one.
    Wall,
    /// Placed inside it, on the route she is meant to take.
    Friction,
    /// Placed so that she meets it, whichever way she goes.
    SetPiece,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum TileType {
    Building,
    Sidewalk,
    Road,
    Crossing,
    Park,
    Square,
    Alley,
    Playground,
    Home,
    /// Denser, darker, no playground. Calm.
    Forest,
    /// A paved square nobody trades in. Calm, unlike SQUARE.
    QuietSquare,
    /// The court inside a residential block. Calm.
    Courtyard,
    /// Calm ground that has been taken or burnt. Walkable, not calm.
    Spoiled,
}

/// What a street corridor is, as opposed to how it is laid out.
///
/// The lattice is uniform — every corridor is `sidewalk | road | sidewalk` and the layout maths is a modulo —
/// so a kind never moves a tile. What it changes is the **decision**: with one kind of street the only route
/// question is *which way*, and with three it is also *which kind*, which is the trade the whole game is made
/// of.
///
/// Fixed for the run, like everything else about the lattice. A player learns where the spine is on day 1 and
/// it is still there on day 14.
///
/// **Two of the three are places rather than classes.** There is one main road, running north to south, and
/// there are two precincts of three blocks each — not a kind every corridor is asked to be. A spine that
/// crosses itself is two spines and a precinct on every third street is what a street is, and either way the
/// hierarchy this exists to build is gone.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum StreetKind {
    /// Two lanes, a zebra at every junction, traffic that gives way at it.
    Ordinary,
    /// The spine. Dense, fast, signalled, and it does not stop for anybody mid-block.
    Main,
    /// A retail precinct. No carriageway at all: loud with people, and safe.
    Pedestrian,
}

/// What a block *is* on a given day, as opposed to how it is laid out.
///
/// The street lattice and the block boundaries are fixed for the run; this is not. Each block is generated with
/// an arc — an ordered list of the purposes it may pass through — and presents whichever one the run's history
/// has brought it to. See docs/CITY.md, "Block purposes", and `CityState`.
///
/// The four calm purposes are the reason the route is a choice: a day can only be won on calm ground, so which
/// kinds of calm are left, and where, is the run's real difficulty curve.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BlockPurpose {
    /// Grass, trees, a playground. Contested calm.
    Park,
    /// Denser trees, no playground. The quietest ground in the city.
    Forest,
    /// Paved, with a statue or a fountain at its centre. Calm without being green.
    QuietSquare,
    /// A calm court inside a residential block. Hidden calm.
    Courtyard,
    Residential,
    Commercial,
    Industrial,
    Civic,
    /// Calm ground taken by the regime. Same ground, no longer calm.
    Requisitioned,
    /// A commercial block gone dark. Still built, still not calm.
    BoardedUp,
    /// A built block that burned and stayed burnt.
    BurntOut,
    /// One solid mass with no street around it. A hard blocker and a landmark.
    BigBuilding,
}

/// Why a block moved to the next purpose in its arc. A step is only taken when its cause actually happens, so a
/// block never invents a plausible next state at runtime.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BlockCause {
    /// The day arrived. Requisitions and boardings work this way.
    Scheduled,
    /// Something burned here.
    Fire,
    /// The army came down this street.
    Military,
    /// She reached the swing in the park day 12 sent her to, and the park was taken.
    Taken,
}
