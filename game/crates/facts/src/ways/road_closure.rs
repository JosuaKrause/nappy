//! A street or a park closed for a day, and where its barriers stand.
//!
//! Replaces `src/routes/road_closure.gd` and `src/routes/park_closure.gd`. A park's closure was a subclass of a street's;
//! here a closure is one type that says what it shuts.

use crate::below::*;
use base::floats;
use rows::street_filling::crane as crane_picture;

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
    /// The park's whole ground, in tiles: the old `_area`.
    pub area: CellRect,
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
    /// How often a street that takes a crane is said to be closed by one, once the planner has accepted it and its kind is not
    /// a fallen tree.
    pub const CRANE_OFFER: f64 = 0.8;

    /// `kind` closing the whole of `street`. Which streets offer a crane is `takes_a_crane()`.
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
        match &self.closed {
            Closed::Street(street) => Some(street),
            Closed::Park(_) => None,
        }
    }

    /// What closed the street: what lies in the road (`ClosureMarker`, and for the crane `StreetFilling.crane()`),
    /// and the name the run log gives it (`display_name()`).
    pub fn kind(&self) -> ClosureKind {
        self.kind
    }

    pub fn display_name(kind: ClosureKind) -> &'static str {
        Self::row(kind).name
    }

    /// Whether a crane may close a street in place of `closure_kind`, the kind the day's hand named it: only a kind
    /// act I's bag can name (one of the bag's, first met before act II starts). The cordons of act II and the
    /// collapses of act IV are the escalation this table is for, and a crane never stands in for one.
    pub fn a_crane_may_take(kind: ClosureKind) -> bool {
        !Self::offered_by_street(kind)
            && kind != ClosureKind::Park
            && Self::row(kind).first_day < tuning::ACT_START_DAYS[1]
    }

    /// Whether `closure_kind` is offered by the street it closes rather than drawn from the act's bag (`KINDS`,
    /// "offered_by_street").
    pub fn offered_by_street(kind: ClosureKind) -> bool {
        Self::row(kind).offered_by_street
    }

    /// Whether `street` can take a crane, asked before one is offered it, since nothing of it moves or gives way
    /// afterwards.
    pub fn takes_a_crane(map: &CityMap, street: &Segment) -> bool {
        if !street.is_horizontal() || !has_room_for_a_crane(map, street) {
            return false;
        }
        let ground = crane_ground(street, map.lattice());
        if !CellRect::at(Cell::ZERO, map.size_in_tiles()).encloses(ground) {
            return false;
        }
        map.rect_tiles(ground)
            .into_iter()
            .all(|tile| map.laid_tile(tile) == TileType::Building && map.lot_at(tile).has_area())
    }

    /// The kinds that can close a street on a given day. `Array[int]` rather than `Array`Kind`` because an enum is
    /// not a legal array element type — the values are `Kind` all the same. `PARK` is never one: it is what a shut
    /// calm area's fence is, and nothing rolls it.
    pub fn kinds_on(day: i64) -> Vec<ClosureKind> {
        CLOSURE_KINDS
            .iter()
            .filter(|row| row.kind != ClosureKind::Park && day >= row.first_day)
            .map(|row| row.kind)
            .collect()
    }

    /// What this closure is and where, in the run log's words: its kind, which way the street runs and the tile it
    /// starts at, such as `roadworks v(8,6)`.
    pub fn summary_words(&self) -> String {
        format!(
            "{} {}",
            Self::display_name(self.kind).to_ascii_lowercase(),
            self.street_words()
        )
    }

    /// Where this closure is, in the run log's words: which way its street runs and the tile it starts at, such as
    /// `v(8,6)`.
    pub fn street_words(&self) -> String {
        let (runs_across, from) = match &self.closed {
            Closed::Street(street) => (street.is_horizontal(), street.a()),
            Closed::Park(fence) => (fence.outward.y != 0, fence.anchor),
        };
        format!(
            "{}{}",
            if runs_across { "h" } else { "v" },
            base::run_trace::tile(from)
        )
    }

    /// The street it closes, for whoever holds or counts closed streets; none for a park's fence, which closes no street. The
    /// old game gives a fence a key no street has, so that nothing it is held under is ever found; here nothing is held.
    pub fn street_key(&self) -> Option<StreetId> {
        self.street().map(Segment::key)
    }

    /// Every tile of the street this closure's segment covers — the geometry, not the verdict. This is not the same
    /// set as what ends up in `CityMap.closed_tile_set()`. The barriers stand at the two mouths, and ground between
    /// them that opens onto an alley or a courtyard archway mid- segment is still somewhere a pedestrian can get to
    /// from that side, whatever the two ends of the street say.
    pub fn tiles(&self, map: &CityMap) -> Vec<Cell> {
        map.rect_tiles(self.ground())
    }

    /// Whether `tile` lies on the ground this closure's segment covers: a street's tiles, or a park fence's strip
    /// of edge (`ParkClosure.Edge`). The geometry, not the verdict, as `tiles()`.
    pub fn covers_tile(&self, tile: Cell) -> bool {
        self.ground().has_cell(tile)
    }

    /// Whether the whole street this closure's segment covers lies inside `window` (a tile rectangle).
    pub fn fits_within(&self, window: CellRect) -> bool {
        window.encloses(self.ground())
    }

    /// Whether an alley, an archway or open ground beside the street opens on `tile`, one of its own.
    pub fn opens_beside(&self, tile: Cell, map: &CityMap) -> bool {
        opens_beside_of(self.ground(), self.runs_across(), tile, map)
    }

    /// The two mouths the barriers stand across, the `a` end first, each a tile rectangle one tile thick across the
    /// street (`StreetNetwork.Segment.mouth_rect()`). A `ParkClosure`'s are its run's strip, twice.
    pub fn mouth_rects(&self) -> Vec<CellRect> {
        match &self.closed {
            Closed::Street(street) => vec![street.mouth_rect(true), street.mouth_rect(false)],
            Closed::Park(fence) => vec![fence.strip, fence.strip],
        }
    }

    /// Where the two barriers stand: the middle of each mouth, on the ground plane.
    /// Old name: `mouth_centres`.
    pub fn mouth_centers(&self, map: &CityMap) -> Vec<Vec2> {
        match &self.closed {
            Closed::Street(_) => self
                .mouth_rects()
                .into_iter()
                .map(|mouth| map.grid().rect_of(mouth).center())
                .collect(),
            Closed::Park(fence) => {
                vec![fence.point(map, (fence.from_along + fence.to_along) * 0.5)]
            }
        }
    }

    /// The middle of the closed street, where whatever caused it is lying.
    /// Old name: `cause_centre`.
    pub fn cause_center(&self, map: &CityMap) -> Vec2 {
        let ground = match &self.closed {
            Closed::Street(street) => street.tile_rect(),
            Closed::Park(fence) => fence.area,
        };
        map.grid().rect_of(ground).center()
    }

    /// True when the barrier line runs left-to-right across the screen, which it does for a north-south street. It
    /// decides which of the two fence sprites is used.
    pub fn barrier_runs_across(&self) -> bool {
        match &self.closed {
            Closed::Street(street) => !street.is_horizontal(),
            Closed::Park(fence) => fence.outward.y != 0,
        }
    }

    /// How wide a line of barrier is, in pixels — a street's own width, since its mouth is exactly that wide by
    /// construction. `City._spawn_barrier()` reads this rather than the street's width directly, so a closure whose
    /// line is not a street's width (`ParkClosure`, one line the length of a whole edge) can say so without this
    /// class knowing anything drew it that way.
    pub fn barrier_width(&self, map: &CityMap) -> f64 {
        match &self.closed {
            Closed::Street(street) => street.section(map.lattice()).width_px(),
            Closed::Park(fence) => fence.to_along - fence.from_along,
        }
    }

    /// Where a post stands on its own, at the end of a line of barrier or at the corner two lines turn on
    /// (`ClosureMarker.Piece.POST`). None for a street: its line runs wall to wall across the mouth, so it has no
    /// end in the open to finish. `ParkClosure` answers the corners and ends of its runs.
    pub fn posts(&self, map: &CityMap) -> Vec<Vec2> {
        let Closed::Park(fence) = &self.closed else {
            return Vec::new();
        };
        // A corner two runs turn on has one post, and the north or south run owns it.
        let runs_across = fence.outward.y != 0;
        let ends = fence.rail_ends(map);
        let mut found = Vec::new();
        if runs_across || !fence.joined_start {
            found.push(ends[0]);
        }
        if runs_across || !fence.joined_end {
            found.push(ends[1]);
        }
        found
    }
}

/// How wide, in tiles, the strip of the block north of a crane's street is that has to be building lots whole: what
/// of the crane stands over the house is no wider. Centered on the street's middle.
const CRANE_REACH_TILES: f64 = 7.0;

impl RoadClosure {
    /// The row of the table of kinds for `kind`.
    fn row(kind: ClosureKind) -> &'static ClosureKindRow {
        CLOSURE_KINDS
            .iter()
            .find(|row| row.kind == kind)
            .expect("the table has a row for every kind")
    }

    /// The tiles of what it shuts: a street's, or the fence's strip of the park's edge.
    fn ground(&self) -> CellRect {
        match &self.closed {
            Closed::Street(street) => street.tile_rect(),
            Closed::Park(fence) => fence.strip,
        }
    }

    /// Whether what it shuts runs across the screen.
    fn runs_across(&self) -> bool {
        match &self.closed {
            Closed::Street(street) => street.is_horizontal(),
            Closed::Park(fence) => fence.outward.y != 0,
        }
    }
}

/// Whether an alley, an archway or open ground beside the ground `rect` opens on `tile`, one of its own.
fn opens_beside_of(rect: CellRect, runs_across: bool, tile: Cell, map: &CityMap) -> bool {
    let aside = if runs_across { Cell::DOWN } else { Cell::RIGHT };
    [tile + aside, tile - aside]
        .into_iter()
        .any(|out| !rect.has_cell(out) && map.is_walkable(out))
}

fn has_room_for_a_crane(map: &CityMap, street: &Segment) -> bool {
    let grid = map.grid();
    let middle = grid.rect_of(street.tile_rect()).center();
    let ground = crane_picture().ground_at(middle);
    let left = grid.rect_of(street.mouth_rect(true)).center().x();
    let right = grid.rect_of(street.mouth_rect(false)).center().x();
    if map.is_a_precinct(street) || ground.position.x() < left || ground.end().x() > right {
        return false;
    }
    !map.fixtures().stand_on(ground)
        && !map
            .rect_tiles(street.tile_rect())
            .into_iter()
            .any(|tile| opens_beside_of(street.tile_rect(), street.is_horizontal(), tile, map))
}

/// The tiles the arm of a crane on the street across the screen stands over: the whole depth of the block to its
/// north, across every tile a strip `CRANE_REACH_TILES` wide centered on the street's middle touches.
fn crane_ground(street: &Segment, lattice: &StreetLattice) -> CellRect {
    let rect = street.tile_rect();
    let middle = f64::from(rect.position.x) + f64::from(rect.size.x) * 0.5;
    let from = floats::floori(middle - CRANE_REACH_TILES * 0.5) as i32;
    let to = floats::ceili(middle + CRANE_REACH_TILES * 0.5) as i32;
    let deep = lattice.across().block() as i32;
    CellRect::new(from, rect.position.y - deep, to - from, deep)
}

/// The fence's own answers. The ones a street's closure answers too are `RoadClosure`'s.
impl ParkFence {
    /// Clearance from an open end of a fence to its post's middle, keeping the foot and outline on the run's own
    /// ground.
    pub const POST_HALF: f64 = 4.6;

    /// The fence along one stretch of a way in of the park anchored at `anchor`, whose ground is `area`.
    fn along(map: &CityMap, anchor: Cell, area: CellRect, opening: &Opening) -> Self {
        let outward = opening.outward();
        let strip = opening.strip();
        let runs_across = outward.y != 0;
        let along = map.lattice().grid().axis(!runs_across);
        let (first, past) = if runs_across {
            (strip.position.x, strip.end().x)
        } else {
            (strip.position.y, strip.end().y)
        };
        let joined_start = opening.start_turns_a_corner();
        let joined_end = opening.end_turns_a_corner();
        let mut fence = Self {
            anchor,
            area,
            strip,
            outward,
            from_along: along.start_of(i64::from(first)),
            to_along: along.start_of(i64::from(past)),
            joined_start,
            joined_end,
        };
        if joined_start {
            fence.from_along = fence.line(map, if runs_across { Cell::LEFT } else { Cell::UP });
        }
        if joined_end {
            fence.to_along = fence.line(map, if runs_across { Cell::RIGHT } else { Cell::DOWN });
        }
        fence
    }

    /// The coordinate of the fence line on the area's `side`, across that side: half a barrier's depth inside the
    /// area's edge. A y for a north or south side, an x for a west or east.
    fn line(&self, map: &CityMap, side: Cell) -> f64 {
        let world = map.lattice().grid().rect_of(self.area);
        let inset = tuning::CLOSURE_BARRIER_DEPTH * 0.5;
        if side == Cell::UP {
            world.position.y() + inset
        } else if side == Cell::DOWN {
            world.end().y() - inset
        } else if side == Cell::LEFT {
            world.position.x() + inset
        } else {
            world.end().x() - inset
        }
    }

    /// The place `along` px down this run's axis, on its fence line.
    fn point(&self, map: &CityMap, along: f64) -> Vec2 {
        let across = self.line(map, self.outward);
        if self.outward.y != 0 {
            Vec2::new(along, across)
        } else {
            Vec2::new(across, along)
        }
    }

    /// Which way is out of the area from this run, a unit step toward the sidewalk: the side of the area the run is
    /// on, which day 12's cordon matches its own stretches against and the city's rails sit inside of.
    pub fn outward(&self) -> Cell {
        self.outward
    }

    /// Whether the run's start (its west or north end) turns a corner onto the next side's run, so its line stops
    /// on the shared corner post rather than on a post `POST_HALF` in from an open end.
    pub fn start_turns_a_corner(&self) -> bool {
        self.joined_start
    }

    /// Whether the run's end (its east or south end) turns a corner onto the next side's run, as
    /// `start_turns_a_corner()` asks of the start.
    pub fn end_turns_a_corner(&self) -> bool {
        self.joined_end
    }

    /// Every fence a shut calm area needs: one per stretch of its ways in (`CalmEdge.ways_in()`), each told which
    /// of its ends turns a corner onto the next side's stretch.
    pub fn fence(map: &CityMap, block: Cell) -> Vec<RoadClosure> {
        let area = map.calm_area_rect(block);
        let Some(edge) = map.calm_edge(block) else {
            return Vec::new();
        };
        let mut found = Vec::new();
        // The order of the sides is behavior: what stands later is drawn over what stands on the same row.
        for side in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
            for way in edge.ways_in() {
                for opening in way.openings_on(side) {
                    found.push(RoadClosure::of_a_park(ParkFence::along(
                        map, block, area, &opening,
                    )));
                }
            }
        }
        found
    }

    /// Where the fence's rails start and end: on the post at each end, the corner a joined end turns on or
    /// `POST_HALF` in from an open end, the start first. One pair of points for the posts (`posts()`) and the
    /// rails' slices (`City._spawn_barrier()`), so the rail's last slice and the post it ends on stand on the same
    /// point and not on two sums of one length.
    pub fn rail_ends(&self, map: &CityMap) -> Vec<Vec2> {
        let from = if self.joined_start {
            self.from_along
        } else {
            self.from_along + Self::POST_HALF
        };
        let to = if self.joined_end {
            self.to_along
        } else {
            self.to_along - Self::POST_HALF
        };
        vec![self.point(map, from), self.point(map, to)]
    }
}

#[cfg(test)]
mod tests;
