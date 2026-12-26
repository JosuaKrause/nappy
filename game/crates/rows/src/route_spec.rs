//! Replaces `src/events/data/parts/route_spec.gd`.

use base::Cell;

/// **How the scheduler builds a moving row's route.**
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    None,
    /// Down the corridor it starts on.
    AlongStreet,
    /// **Across the alley it landed in**, built by the instance itself from the alley it stands in
    /// (`EventInstance::_alley_crossing_path()`), cut to the ground it fits on: `alley_mouse`, placed on the
    /// map with no route of its own (`PlanBuilder::build()`'s default case).
    AcrossItsAlley,
}

/// The length of a route along its street when none is written, in tiles.
pub const DEFAULT_TILES: i64 = 24;

/// **How a row travels, as one value**: whether it moves along a route of its own, how fast, how the route is
/// built and how long it is, whether it paces a beat on it, and whether it stops where it arrives. A row holds
/// one (`EventDef::route()`); nothing changes it once it exists (a refinement returns a new value), so a row's
/// copies share it by reference, and the code that walks a route (`EventRouteWalk`, the car, the departure, the
/// investigation, the notice run) is handed it. `none()` is a row that stays where it is placed.
///
/// **A route is one thing**: a row that moves has a speed and a kind of route, so a speed on a row that does
/// not move, or a stop at the end of a route that does not exist, cannot be written. The scheduler builds the
/// path (`PlanBuilder::build()`) from the kind and the tiles.
#[derive(Clone, Debug)]
pub struct RouteSpec {
    /// Whether it moves along a route of its own. Starts as `false`.
    moves: bool,
    /// How fast it moves, in px/s. The scheduler builds the path. Starts as `0.0`.
    speed: f64,
    /// How its route is built. Starts as `Kind::None`.
    kind: Kind,
    /// Route length for `ALONG_STREET`, in tiles, at most: a route a unit draws is also bounded by its
    /// location's run (`Location::run()`, inbox #1460 in silky-lemur: such as the far side of the junction box
    /// at its street's end, the box itself for a row drawn in a box, or a square's lot), so a long row always
    /// stops sooner there. A short beat (the shouting man, the chatting mother, a block's side) keeps its
    /// length only where the run's edge is that far off: one drawn in a junction box is at most 5 tiles, and
    /// one on the last tiles of a street before the box it heads for is cut at the box's far side. Starts as
    /// `DEFAULT_TILES`.
    tiles: i64,
    /// The same on a street running up the screen, whose blocks may be deeper than they are wide. Starts as
    /// `DEFAULT_TILES`.
    tiles_up: i64,
    /// **Walks its route and turns round at the ends, for ever.**
    ///
    /// The difference between a **journey** and a **beat**. A dog walker is going somewhere: sent ahead of her
    /// (`EventDef::as_sent_ahead()`), it walks down her sidewalk toward her and past her, it is gone at the end
    /// of its route, and it costs the stretch of sidewalk it owns while you are there. A man shouting is *at* a
    /// place, and without this the only way to say so is to make him stationary, which reads from the street as
    /// "it didn't move". A paced event never reaches the end of its path, so it never departs and never
    /// expires. Starts as `false`.
    paces: bool,
    /// **Stops where its route ends and stays there for the rest of the day**, instead of driving on out of
    /// sight as everything else that runs out of route does. The fire engine and day 10's neighbor, who stops
    /// at the door, are the rows that carry it.
    ///
    /// **It is a decision about cost, not about motion** (PLAYTEST-119 24). A standing 26/s field out to 340px
    /// beside a fire she was led to is the wall the day puts across the street she is on, and the answer it
    /// asks for is to turn round or go another way. The pair is why a site is only accepted where the home and
    /// a calm area she has not used stay reachable outside both fields; see `WalkSiting`.
    ///
    /// Three things in `EventInstance` read it: `_be_done()` neither finishes nor leaves such a row,
    /// `EventRouteWalk::advance()` stops adding to the distance it has covered (a gait is driven by distance,
    /// so a parked engine would bob for ever), and `travel_velocity()` answers zero (the exclamation mark over
    /// her reads that as a closing speed). Starts as `false`.
    parks: bool,
}

impl RouteSpec {
    /// A row that stays where it is placed.
    pub fn none() -> Self {
        Self {
            moves: false,
            speed: 0.0,
            kind: Kind::None,
            tiles: DEFAULT_TILES,
            tiles_up: DEFAULT_TILES,
            paces: false,
            parks: false,
        }
    }

    /// A route walked at `speed` px/s, built as `kind` says (no kind: the instance's own path).
    ///
    /// Where a caller has none of its own: `kind` is `Kind::None`.
    pub fn at(speed: f64, kind: Kind) -> Self {
        debug_assert!(
            speed > 0.0,
            "a route is walked at a speed; a row that stays put is none()"
        );
        Self {
            moves: true,
            speed,
            kind,
            ..Self::none()
        }
    }

    /// The same route at most `count` tiles long (`ALONG_STREET`), whichever way its street runs.
    pub fn up_to_tiles(&self, count: i64) -> Self {
        self.up_to_a_side_of(Cell::new(count as i32, count as i32))
    }

    /// The same route at most as long as the side of `block` its street runs along: its width on a street
    /// running across the screen, its depth on one running up.
    pub fn up_to_a_side_of(&self, block: Cell) -> Self {
        let mut next = self.clone();
        next.tiles = i64::from(block.x);
        next.tiles_up = i64::from(block.y);
        next
    }

    /// The same route walked as a beat: to and fro, for ever.
    pub fn pacing(&self) -> Self {
        debug_assert!(self.moves, "a beat is walked on a route");
        let mut next = self.clone();
        next.paces = true;
        next
    }

    /// The same route, stopping where it ends and standing there.
    pub fn parking_where_it_arrives(&self) -> Self {
        debug_assert!(
            self.moves,
            "a row that never moves has no end of a route to stop at"
        );
        let mut next = self.clone();
        next.parks = true;
        next
    }

    /// Whether it moves along a route of its own.
    pub fn moves(&self) -> bool {
        self.moves
    }

    /// How fast it moves, in px/s, or 0 for a row that stays where it is placed.
    pub fn speed(&self) -> f64 {
        self.speed
    }

    /// How its route is built.
    pub fn kind(&self) -> Kind {
        self.kind.clone()
    }

    /// The most tiles a route runs along its street, one running up the screen or one across it.
    pub fn tiles(&self, running_up: bool) -> i64 {
        if running_up {
            self.tiles_up
        } else {
            self.tiles
        }
    }

    /// Whether it walks its route to and fro rather than once.
    pub fn paces_a_beat(&self) -> bool {
        self.paces
    }

    /// Whether it stops where its route ends and stands there for the rest of the day.
    pub fn parks_where_it_arrives(&self) -> bool {
        self.parks
    }
}
