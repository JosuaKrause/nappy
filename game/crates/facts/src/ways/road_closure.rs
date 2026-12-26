//! A street or a park closed for a day, and where its barriers stand.
//!
//! Replaces `src/routes/road_closure.gd` and `src/routes/park_closure.gd`. A park's closure was a subclass of a street's;
//! here a closure is one type that says what it shuts.

use crate::below::*;

/// What closes a street, or a park.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum ClosureKind {
    Roadworks,
    FallenTree,
    Crash,
    /// Cordoned off, from act II on.
    Cordon,
    /// A collapsed front, on the last days.
    Rubble,
    /// The fence round a park; drawn by no street's lot.
    Park,
    /// A crane working on a large building; offered by the street it stands in and by no lot.
    Crane,
}

/// What the table of the kinds says of one of them: the old `RoadClosure.KINDS`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ClosureKindRow {
    pub kind: ClosureKind,
    /// As the day's summary names it.
    pub name: &'static str,
    /// The first day it is drawn on.
    pub first_day: i64,
    /// Its share in the draw; 0 for a kind no draw gives.
    pub weight: f64,
    /// Whether only some streets offer it, a tree's and a crane's, and the others leave it out of their draw.
    pub offered_by_street: bool,
}

/// The kinds in the order of the draw, which is part of the result.
pub const CLOSURE_KINDS: [ClosureKindRow; 7] = [
    ClosureKindRow {
        kind: ClosureKind::Roadworks,
        name: "Roadworks",
        first_day: 1,
        weight: 1.0,
        offered_by_street: false,
    },
    ClosureKindRow {
        kind: ClosureKind::FallenTree,
        name: "Fallen tree",
        first_day: 1,
        weight: 0.6,
        offered_by_street: true,
    },
    ClosureKindRow {
        kind: ClosureKind::Crash,
        name: "Accident",
        first_day: 1,
        weight: 0.8,
        offered_by_street: false,
    },
    ClosureKindRow {
        kind: ClosureKind::Cordon,
        name: "Cordoned off",
        first_day: 4,
        weight: 1.4,
        offered_by_street: false,
    },
    ClosureKindRow {
        kind: ClosureKind::Rubble,
        name: "Collapsed",
        first_day: 12,
        weight: 1.6,
        offered_by_street: false,
    },
    ClosureKindRow {
        kind: ClosureKind::Park,
        name: "Park closed",
        first_day: 1,
        weight: 0.0,
        offered_by_street: false,
    },
    ClosureKindRow {
        kind: ClosureKind::Crane,
        name: "Crane",
        first_day: 1,
        weight: 0.0,
        offered_by_street: true,
    },
];

/// One run of fence along one side of a park: the old `ParkClosure` with its `Edge`.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkFence {
    /// The block that anchors the park.
    pub anchor: Cell,
    /// The strip of tiles inside the park the fence runs along.
    pub strip: CellRect,
    /// Which way is out of the park from here.
    pub outward: Cell,
    /// Where the rail begins and ends along the strip, in px.
    pub from_along: f64,
    pub to_along: f64,
    /// Whether the rail goes on round the corner at its beginning and at its end.
    pub joined_start: bool,
    pub joined_end: bool,
}

/// What a closure shuts.
#[derive(Clone, Debug)]
pub enum Closed {
    /// A street from one junction to the next, sealed at both mouths.
    Street(Segment),
    /// One side of a park.
    Park(ParkFence),
}

/// One closure of a day. It says nothing to the baby's meter: a closure is silent.
#[derive(Clone, Debug)]
pub struct RoadClosure {
    kind: ClosureKind,
    closed: Closed,
}

impl RoadClosure {
    /// The furthest a crane stands from the building it works on, in tiles, is `Tuning`'s; which streets offer it is
    /// `takes_a_crane()`.
    pub fn of_a_street(kind: ClosureKind, street: Segment) -> Self {
        Self {
            kind,
            closed: Closed::Street(street),
        }
    }

    /// One side of the fence round a park.
    pub fn of_a_park(fence: ParkFence) -> Self {
        Self {
            kind: ClosureKind::Park,
            closed: Closed::Park(fence),
        }
    }

    /// The street or the fence.
    pub fn closed(&self) -> &Closed {
        &self.closed
    }

    /// The street this closes; none for a park's fence.
    pub fn street(&self) -> Option<&Segment> {
        todo!()
    }

    /// What closed the street: what lies in the road (`ClosureMarker`, and for the crane `StreetFilling.crane()`),
    /// and the name the run log gives it (`display_name()`).
    pub fn kind(&self) -> ClosureKind {
        todo!()
    }

    pub fn display_name(kind: ClosureKind) -> &'static str {
        todo!()
    }

    /// Whether a crane may close a street in place of `closure_kind`, the kind the day's hand named it: only a kind
    /// act I's bag can name (one of the bag's, first met before act II starts). The cordons of act II and the
    /// collapses of act IV are the escalation this table is for, and a crane never stands in for one.
    pub fn a_crane_may_take(kind: ClosureKind) -> bool {
        todo!()
    }

    /// Whether `closure_kind` is offered by the street it closes rather than drawn from the act's bag (`KINDS`,
    /// "offered_by_street").
    pub fn offered_by_street(kind: ClosureKind) -> bool {
        todo!()
    }

    /// Whether `street` can take a crane, asked before one is offered it, since nothing of it moves or gives way
    /// afterwards.
    pub fn takes_a_crane(map: &CityMap, street: &Segment) -> bool {
        todo!()
    }

    /// The kinds that can close a street on a given day. `Array[int]` rather than `Array`Kind`` because an enum is
    /// not a legal array element type — the values are `Kind` all the same. `PARK` is never one: it is what a shut
    /// calm area's fence is, and nothing rolls it.
    pub fn kinds_on(day: i64) -> Vec<ClosureKind> {
        todo!()
    }

    /// What this closure is and where, in the run log's words: its kind, which way the street runs and the tile it
    /// starts at, such as `roadworks v(8,6)`.
    pub fn summary_words(&self) -> String {
        todo!()
    }

    /// Where this closure is, in the run log's words: which way its street runs and the tile it starts at, such as
    /// `v(8,6)`.
    pub fn street_words(&self) -> String {
        todo!()
    }

    /// The lattice key of the street this closure closes (`StreetNetwork.Segment.key()`), which tells it apart from
    /// the day's other closures. A park's fence answers a key no street has (`ParkClosure.Edge.key()`).
    pub fn street_key(&self) -> StreetId {
        todo!()
    }

    /// Every tile of the street this closure's segment covers — the geometry, not the verdict. This is not the same
    /// set as what ends up in `CityMap.closed_tile_set()`. The barriers stand at the two mouths, and ground between
    /// them that opens onto an alley or a courtyard archway mid- segment is still somewhere a pedestrian can get to
    /// from that side, whatever the two ends of the street say.
    pub fn tiles(&self, map: &CityMap) -> Vec<Cell> {
        todo!()
    }

    /// Whether `tile` lies on the ground this closure's segment covers: a street's tiles, or a park fence's strip
    /// of edge (`ParkClosure.Edge`). The geometry, not the verdict, as `tiles()`.
    pub fn covers_tile(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether the whole street this closure's segment covers lies inside `window` (a tile rectangle).
    pub fn fits_within(&self, window: CellRect) -> bool {
        todo!()
    }

    /// Whether an alley, an archway or open ground beside the street opens on `tile`, one of its own.
    pub fn opens_beside(&self, tile: Cell, map: &CityMap) -> bool {
        todo!()
    }

    /// The two mouths the barriers stand across, the `a` end first, each a tile rectangle one tile thick across the
    /// street (`StreetNetwork.Segment.mouth_rect()`). A `ParkClosure`'s are its run's strip, twice.
    pub fn mouth_rects(&self) -> Vec<CellRect> {
        todo!()
    }

    /// Where the two barriers stand: the middle of each mouth, on the ground plane.
    /// Old name: `mouth_centres`.
    pub fn mouth_centers(&self, map: &CityMap) -> Vec<Vec2> {
        todo!()
    }

    /// The middle of the closed street, where whatever caused it is lying.
    /// Old name: `cause_centre`.
    pub fn cause_center(&self, map: &CityMap) -> Vec2 {
        todo!()
    }

    /// True when the barrier line runs left-to-right across the screen, which it does for a north-south street. It
    /// decides which of the two fence sprites is used.
    pub fn barrier_runs_across(&self) -> bool {
        todo!()
    }

    /// How wide a line of barrier is, in pixels — a street's own width, since its mouth is exactly that wide by
    /// construction. `City._spawn_barrier()` reads this rather than the street's width directly, so a closure whose
    /// line is not a street's width (`ParkClosure`, one line the length of a whole edge) can say so without this
    /// class knowing anything drew it that way.
    pub fn barrier_width(&self) -> f64 {
        todo!()
    }

    /// Where a post stands on its own, at the end of a line of barrier or at the corner two lines turn on
    /// (`ClosureMarker.Piece.POST`). None for a street: its line runs wall to wall across the mouth, so it has no
    /// end in the open to finish. `ParkClosure` answers the corners and ends of its runs.
    pub fn posts(&self, map: &CityMap) -> Vec<Vec2> {
        todo!()
    }
}

/// The fence's own answers. The ones a street's closure answers too are `RoadClosure`'s.
impl ParkFence {
    /// Which way is out of the area from this run, a unit step toward the sidewalk: the side of the area the run is
    /// on, which day 12's cordon matches its own stretches against and the city's rails sit inside of.
    pub fn outward(&self) -> Cell {
        todo!()
    }

    /// Whether the run's start (its west or north end) turns a corner onto the next side's run, so its line stops
    /// on the shared corner post rather than on a post `POST_HALF` in from an open end.
    pub fn start_turns_a_corner(&self) -> bool {
        todo!()
    }

    /// Whether the run's end (its east or south end) turns a corner onto the next side's run, as
    /// `start_turns_a_corner()` asks of the start.
    pub fn end_turns_a_corner(&self) -> bool {
        todo!()
    }

    /// Every fence a shut calm area needs: one per stretch of its ways in (`CalmEdge.ways_in()`), each told which
    /// of its ends turns a corner onto the next side's stretch.
    pub fn fence(map: &CityMap, block: Cell) -> Vec<RoadClosure> {
        todo!()
    }

    /// Where the fence's rails start and end: on the post at each end, the corner a joined end turns on or
    /// `POST_HALF` in from an open end, the start first. One pair of points for the posts (`posts()`) and the
    /// rails' slices (`City._spawn_barrier()`), so the rail's last slice and the post it ends on stand on the same
    /// point and not on two sums of one length.
    pub fn rail_ends(&self) -> Vec<Vec2> {
        todo!()
    }
}

/// The strip of edge a fence stands on, dressed as the street a `RoadClosure` closes — so everything that asks a
/// closure about its street (the day's holds, the run log's `street_key()` and `street_words()`, the telemetry
/// map's `mouth_rects()`) asks this one without learning a second kind of closure. Its key is never a real
/// street's.
#[derive(Clone, Debug, PartialEq)]
pub struct Edge {
    /// The one-tile strip of the area's edge this fence stands on.
    run: CellRect,
}
