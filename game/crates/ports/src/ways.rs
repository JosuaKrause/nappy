//! **The seam "the way-finder"**: where a body may stand and go, the ways between two places, and where a thing may
//! start. Implemented by `finding-the-way`.
//!
//! **Every question names the world it is asked of**, the city as it is now or the building, since what stands on the
//! ground changes inside a step and the next question has to see it. The answerer keeps sweeps, never the world.

use crate::InView;
use base::{Cell, CellRect, Rect, Vec2};
use facts::{Mover, WorldMap};

/// Where a body of a kind may stand and go. Replaces what others ask of `src/world/navigator.gd`; what kind it is is
/// said by [`Mover`] (on foot, on a sidewalk, a vehicle of this size).
pub trait WayFinder {
    /// Whether `mover` may stand at `at`.
    fn passable_at(&self, world: &dyn WorldMap, at: Vec2, mover: Mover) -> bool;
    /// Where `mover` comes to that wants to go `by` in one step: all of it, or along what stops it, or nowhere.
    fn step(&self, world: &dyn WorldMap, from: Vec2, by: Vec2, mover: Mover) -> Vec2;
    /// As far toward `to` as `mover` gets, where a jump over shut ground is none.
    fn move_to(&self, world: &dyn WorldMap, from: Vec2, to: Vec2, mover: Mover) -> Vec2;
    /// `distance` along `points`, stopped where the ground stops it.
    fn walk(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        mover: Mover,
    ) -> Walked;
    /// Whether nothing shut lies on the straight line. `own` is ground the asker itself shuts, which counts as open.
    fn clear_line(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        own: &[Cell],
    ) -> bool;
    /// Whether the straight way is open over its whole width for `mover`'s body.
    fn is_open_way(&self, world: &dyn WorldMap, from: Vec2, to: Vec2, mover: Mover) -> bool;
    /// The shortest way, as the places to walk to one after another: the middle of each tile from the one after
    /// `asked.from`'s on, then `asked.to` itself. **The asker's own place is not in it**, so who lengthens a route with
    /// it ([`crate::EventCore::walk_on`]) puts that place first. Empty for none, and also where the two places are on
    /// one tile. With `asked.near` above 0 it ends beside `asked.to` and not on it: at the middle of the first tile
    /// that near, and empty where the asker's own tile is one. Over a map with no ground it is `asked.to` alone.
    fn path(&self, world: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2>;
    /// Whether a way no longer than `limit` leads there; cheaper than [`WayFinder::path`]. `avoid` is ground it may not
    /// use.
    fn reaches(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        limit: f64,
        avoid: &[Cell],
    ) -> bool;
    /// A way that leads out of her sight: the middle of each tile from the one after `from`'s on, `from` not in it
    /// (as with [`WayFinder::path`]), to the nearest tile farther from `her` than `beyond` and a tile. Empty for none,
    /// and also where `from`'s own tile is that far.
    fn way_out(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        her: Vec2,
        beyond: f64,
        mover: Mover,
        avoid: CellRect,
    ) -> Vec<Vec2>;
    /// `route`, whose first place is where it starts, up to where the ground shuts.
    fn trim(&self, world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> Vec<Vec2>;
    /// Whether [`WayFinder::trim`] would take nothing off.
    fn keeps_whole(&self, world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> bool {
        self.trim(world, route, mover).len() == route.len()
    }
}

/// How a thing of this row moves over the ground: a vehicle of its size, or on foot where its row lets it.
/// Replaces `EventInstance.mover_for()`.
pub fn mover_for(row: &rows::EventDef) -> Mover {
    let is_measured = !row.has_a_body() || row.drives();
    let shape = row.ground_shape().filter(|_| is_measured);
    let radius = shape.map_or(FIGURE_RADIUS, |shape| shape.reach());
    if row.drives() {
        Mover::vehicle(radius)
    } else {
        Mover::on_foot(radius)
    }
}

/// What `row` sees along: what stops its body, but for the ground off the streets, which a car does not drive on and sees
/// over all the same.
pub fn sees_along(row: &rows::EventDef) -> Mover {
    Mover::of(mover_for(row).layers_blocked() & !Mover::STREETS)
}

/// How far a figure on foot reaches from its middle, in px: every walker of the events and of the resistance.
pub const FIGURE_RADIUS: f64 = 9.0;

/// How far a walk came.
#[derive(Clone, Debug, PartialEq)]
pub struct Walked {
    pub at: Vec2,
    /// What is left of the way, from the next corner on.
    pub left: Vec<Vec2>,
    pub heading: Vec2,
    pub travelled: f64,
    /// A solid stopped it short of a point with nothing at all taken.
    pub stopped: bool,
    /// The way it was last walking toward any point, reached or not; zero where it walked toward none.
    pub toward: Vec2,
    /// How much of the distance it was given is left: the points ran out first, or it was stopped. Nothing where a
    /// solid let it slide.
    pub unwalked: f64,
}

/// What a way is asked for.
#[derive(Clone, Debug, PartialEq)]
pub struct PathAsk {
    pub from: Vec2,
    pub to: Vec2,
    pub mover: Mover,
    /// Ground it goes round; with no size, none.
    pub avoid: CellRect,
    /// Ground inside `avoid` it may start on and leave; with no size, none.
    pub inner: CellRect,
    /// Near enough to `to`, in px.
    pub near: f64,
}

impl PathAsk {
    /// Where `inner` has a size the way may run along it, `avoid` less its outer ring, rather than outside `avoid`,
    /// if going outside is more than this much longer, in px, or there is no way outside. The old
    /// `ParkCordon.EDGE_ROW_SLACK`, the only slack the old way round is asked with.
    pub const EDGE_ROW_SLACK: f64 = 4.0 * 32.0;
}

/// How long something makes no ground before it looks for another way, in seconds: a chase for a way round, a
/// departure for a way out. The old `Navigator.LOOKS_ROUND_AFTER`.
pub const LOOKS_ROUND_AFTER: f64 = 0.5;

/// How far up its lane the front of a column is created from her, just out of sight: the view's half height and the
/// height of what it draws. What a caller asks to know whether the map holds a column's start before it asks where
/// the start is. The old `SpawnSiting.lead_up_a_lane()`.
pub fn lead_up_a_lane(drawing: Rect) -> f64 {
    base::offscreen::min_boundary() + drawing.size.y()
}

/// A goal of a sweep, as [`SweptWalks::sweep`] takes it: the number it is told apart by and its tiles. **The first
/// tile is where it stands** (the start of its beat where it paces one, which does not move as it walks it), by which
/// a sweep tells whether its goals are still the ones it was swept from; **the rest are where a touch counts**, every
/// tile whose middle lies within `reach` and one tile of `at` or of any place of `beat`, in the order the sweep is
/// seeded in. The old `WalkField._anchor_of()` and `_begin()`.
pub fn goal_of(
    world: &dyn WorldMap,
    number: u32,
    at: Vec2,
    reach: f64,
    beat: &[Vec2],
) -> (u32, Vec<Cell>) {
    let tile_size = base::tuning::TILE_SIZE as f64;
    let within = reach + tile_size;
    let mut tiles = vec![world.world_to_tile(beat.first().copied().unwrap_or(at))];
    tiles_round(world, at, within, &mut tiles);
    for pair in beat.windows(2) {
        let (from, to) = (pair[0], pair[1]);
        let steps = base::floats::ceili(from.distance_to(to) / tile_size).max(1);
        for step in 0..=steps {
            let place = from.lerp(to, f64::from(step as f32) / steps as f64);
            tiles_round(world, place, within, &mut tiles);
        }
    }
    (number, tiles)
}

/// Every tile on the map whose middle is within `within` of `at`, row by row.
fn tiles_round(world: &dyn WorldMap, at: Vec2, within: f64, tiles: &mut Vec<Cell>) {
    let center = world.world_to_tile(at);
    let reach = world.grid().most_tiles_in(within) as i32;
    for down in -reach..=reach {
        for across in -reach..=reach {
            let tile = center + Cell::new(across, down);
            if world.in_bounds(tile) && world.tile_to_world(tile).distance_to(at) <= within {
                tiles.push(tile);
            }
        }
    }
}

/// **One chaser's way round to her**: a sweep out from where she stood, over the ground that chaser can walk. It
/// changes as it is asked, since a sweep is laid only when somebody asks and is kept for the next. **Each chaser that has
/// one has its own**, since when a sweep is begun hangs on how far that chaser is and when it is taken up on whether it
/// has come to it: the root keeps one for each, lends an event its own, and drops it with him. A new one is what the old
/// `Navigator.way_to()` made; whether a chaser has one at all is the chaser's to remember. Replaces
/// `src/world/chase_way.gd`.
pub trait ChaseWays {
    /// Whether the sweep is new enough for her at `her` and the chaser at `from`; lays it again where not, and runs a
    /// slice of the one under way.
    fn keep_fresh(&mut self, world: &dyn WorldMap, mover: Mover, her: Vec2, from: Vec2);
    /// How many tiles the way is, `None` where no way is known.
    fn tiles_from(&self, world: &dyn WorldMap, mover: Mover, from: Vec2) -> Option<u32>;
    /// How many it would be with nothing in between, and 0 before the first sweep.
    fn tiles_straight_from(&self, from: Vec2) -> u32;
    /// Whether anything is known of the way from `from`: a sweep has come as far as it, or has run out without.
    /// Where this is true and [`ChaseWays::tiles_from`] is `None`, there is no way; where it is false, none is known
    /// yet. The old `tiles_from() != ChaseWay.NOT_KNOWN`.
    fn knows_the_way(&self, world: &dyn WorldMap, from: Vec2) -> bool;
    /// The way itself: the middle of each tile from the one after `from`'s on to the one the sweep began on, `from` not
    /// in it (as with [`WayFinder::path`]). Empty where no way is known.
    fn way_from(&self, world: &dyn WorldMap, mover: Mover, from: Vec2) -> Vec<Vec2>;
    /// The way to go now, of length 1: `straight` where the line to her is open, else along the way.
    fn toward(
        &self,
        world: &dyn WorldMap,
        mover: Mover,
        from: Vec2,
        her: Vec2,
        straight: Vec2,
    ) -> Vec2;
}

/// Where a thing may start. Every place a thing appears at while she walks is asked here, so that nothing appears in
/// her picture. Replaces `src/world/spawn_siting.gd`.
pub trait WhereToStart {
    /// Whether every one of `rules` holds at `at`.
    fn allows(&self, sight: Sight<'_>, rules: &[StartRule], asked: &StartAsk, at: Vec2) -> bool;
    /// Whether the tile is open to the asker where the ground is legal for it.
    fn is_open_where_legal(&self, sight: Sight<'_>, asked: &StartAsk, tile: Cell) -> bool;
    /// Whether from `at`, gone `way`, it comes to her with nothing in between.
    fn comes_to_her(&self, sight: Sight<'_>, asked: &StartAsk, at: Vec2, way: Vec2) -> bool;
    /// The best place just out of her sight along one of `bearings`, or `None`.
    fn start_out_of_sight(
        &self,
        sight: Sight<'_>,
        asked: &StartAsk,
        bearings: &[Vec2],
        may_walk_round: bool,
    ) -> Option<Start>;
    /// The place across the street from her, as the last way out of a narrow street; **`Vec2::INF` where there is
    /// none**, which its caller asks before it puts anything there.
    fn across_the_street(&self, sight: Sight<'_>, asked: &StartAsk) -> Vec2;
    /// The first place along `way` from her where the drawing `box_` is wholly out of the picture.
    fn just_out_of_sight(&self, sight: Sight<'_>, box_: Rect, her: Vec2, way: Vec2) -> Vec2;
}

/// What a place to start at is judged by: the ground and the picture of now.
#[derive(Clone, Copy)]
pub struct Sight<'a> {
    pub world: &'a dyn WorldMap,
    pub view: &'a dyn InView,
}

/// What is asked of a place to start at. A condition is named here once and nowhere worked out again.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum StartRule {
    LegalGround,
    GroundEvenIfHeld,
    OpenToIt,
    OutOfSight,
    OffTheView,
    DrawingOffTheView,
    ClearOfTheBoundary,
    ClearRun,
    ReachesHer,
}

impl StartRule {
    /// What a contact, a guard, a mast's foot or a neighbor's start passes to stand where it does: legal ground she
    /// can walk onto today.
    pub const CONTACT_GROUND: [Self; 2] = [Self::LegalGround, Self::OpenToIt];
    /// The same with held ground allowed, for the contact on a held street.
    pub const HELD_CONTACT_GROUND: [Self; 2] = [Self::GroundEvenIfHeld, Self::OpenToIt];
}

/// Who wants to start.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct StartAsk {
    pub her: Vec2,
    /// What it draws, round its place; with no size for ground alone.
    pub drawing: Rect,
    pub mover: Option<Mover>,
    /// It may start in her sight, since it was warned of first or stands behind something.
    pub in_sight: bool,
}

/// A place to start at.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Start {
    pub at: Vec2,
    /// The straight way to her is open.
    pub clear: bool,
    /// It stands beside her line and not on it.
    pub beside: bool,
    /// It stands across the street.
    pub across: bool,
}

/// A sweep over the city from several goals at once, worked a little each step. Asked by the resistance.
/// Replaces `src/world/walk_field.gd`.
pub trait SweptWalks {
    /// Begins a sweep from `goals`, each the number it is told apart by and its tiles, unless the last one is of the same
    /// goals over the same shut ground.
    fn sweep(&mut self, world: &dyn WorldMap, goals: &[(u32, Vec<Cell>)]);
    /// Works on for `cells` tiles at most and says how many it took.
    fn advance(&mut self, world: &dyn WorldMap, cells: u32) -> u32;
    fn is_done(&self) -> bool;
    /// The walk's length in tiles to the nearest goal, `None` where none is reached.
    fn length_at(&self, tile: Cell) -> Option<u32>;
    /// The nearest goal's number.
    fn nearest_at(&self, tile: Cell) -> Option<u32>;
}

/// Open ground: everybody goes where they want in a straight line, but for the cells named shut.
#[derive(Clone, Debug)]
pub struct FakeWays {
    pub shut: Vec<Cell>,
    /// A tile's side in px, as the city's.
    pub tile: f64,
    /// Places no straight line comes to, for a test whose map has walls this ground has not.
    pub hidden: Vec<Vec2>,
    /// What [`WhereToStart::start_out_of_sight`] answers.
    pub start: Option<Start>,
    /// Places where [`WhereToStart::allows`] says no.
    pub refused: Vec<Vec2>,
    /// The way a chaser goes to her, her place last and his own not in it; empty where he goes straight at her.
    pub round: Vec<Vec2>,
    /// Rules that no place passes.
    pub broken: Vec<StartRule>,
    /// The bearings of each look for a start out of sight, in the order they came.
    pub looked_along: std::cell::RefCell<Vec<Vec<Vec2>>>,
    /// What [`WayFinder::way_out`] answers; straight away from her where a test says none.
    pub out: Option<Vec<Vec2>>,
    /// Where [`WayFinder::move_to`] ends, wherever it was to go; for a test whose map has walls this ground has not.
    pub ends_at: Option<Vec2>,
    /// Where the next [`WayFinder::move_to`] ends, and no later one; for a step of which one move alone is refused.
    pub stops_once: std::cell::Cell<Option<Vec2>>,
    /// Every way out asked for: from where, from her, how far off it was to end and the ground it was not to enter.
    pub asked_out: std::cell::RefCell<Vec<(Vec2, Vec2, f64, CellRect)>>,
    /// Where [`WayFinder::trim`] ends a route, wherever it would have; for ground that shuts partway along.
    pub trims_to: Option<Vec2>,
}

impl Default for FakeWays {
    fn default() -> Self {
        Self {
            shut: Vec::new(),
            tile: 32.0,
            hidden: Vec::new(),
            start: None,
            refused: Vec::new(),
            round: Vec::new(),
            broken: Vec::new(),
            looked_along: std::cell::RefCell::default(),
            out: None,
            ends_at: None,
            stops_once: std::cell::Cell::new(None),
            asked_out: std::cell::RefCell::default(),
            trims_to: None,
        }
    }
}

impl FakeWays {
    fn cell_of(&self, at: Vec2) -> Cell {
        Vec2::new(at.x() / self.tile, at.y() / self.tile)
            .floor()
            .to_cell()
    }
    fn is_open(&self, at: Vec2, own: &[Cell]) -> bool {
        let cell = self.cell_of(at);
        own.contains(&cell) || !self.shut.contains(&cell)
    }
    /// The last open place on the line, looked at every quarter of a tile.
    fn as_far_as(&self, from: Vec2, to: Vec2, own: &[Cell]) -> Vec2 {
        let far = from.distance_to(to);
        let looks = (far / (self.tile / 4.0)).ceil().max(1.0);
        let mut last = from;
        let mut look = 1.0;
        while look <= looks {
            let next = if look == looks {
                to
            } else {
                from.lerp(to, look / looks)
            };
            if !self.is_open(next, own) {
                return last;
            }
            last = next;
            look += 1.0;
        }
        last
    }
}

impl WayFinder for FakeWays {
    fn passable_at(&self, _world: &dyn WorldMap, at: Vec2, _mover: Mover) -> bool {
        self.is_open(at, &[])
    }
    fn step(&self, world: &dyn WorldMap, from: Vec2, by: Vec2, mover: Mover) -> Vec2 {
        self.move_to(world, from, from + by, mover)
    }
    fn move_to(&self, _world: &dyn WorldMap, from: Vec2, to: Vec2, _mover: Mover) -> Vec2 {
        (self.stops_once.take().or(self.ends_at)).unwrap_or_else(|| self.as_far_as(from, to, &[]))
    }
    fn walk(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        points: &[Vec2],
        distance: f64,
        mover: Mover,
    ) -> Walked {
        let mut walked = Walked {
            at: from,
            left: points.to_vec(),
            heading: Vec2::default(),
            travelled: 0.0,
            stopped: false,
            toward: Vec2::default(),
            unwalked: 0.0,
        };
        // To the digit as the real one covers it, so that a step walked whole leaves nothing over.
        let mut left = distance;
        while left > 0.0
            && let Some(&next) = walked.left.first()
        {
            let toward = next - walked.at;
            let far = toward.length();
            if far > 0.001 {
                walked.toward = toward / far;
            }
            let goes_all_the_way = far <= left;
            let wanted = if goes_all_the_way {
                toward
            } else {
                toward.normalized() * left
            };
            let got = self.move_to(world, walked.at, walked.at + wanted, mover);
            if !goes_all_the_way || got != walked.at + wanted {
                walked.heading = toward.normalized();
            }
            if got != walked.at + wanted {
                walked.stopped = got == walked.at;
                walked.travelled += walked.at.distance_to(got);
                left = if walked.stopped { left } else { 0.0 };
                walked.at = got;
                break;
            }
            if !goes_all_the_way {
                walked.at = got;
                walked.travelled += left;
                left = 0.0;
                break;
            }
            walked.at = next;
            walked.travelled += far;
            left -= far;
            walked.left.remove(0);
        }
        walked.unwalked = left;
        walked
    }
    fn clear_line(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        _mover: Mover,
        own: &[Cell],
    ) -> bool {
        !self.hidden.contains(&to) && self.as_far_as(from, to, own) == to
    }
    fn is_open_way(&self, world: &dyn WorldMap, from: Vec2, to: Vec2, mover: Mover) -> bool {
        self.clear_line(world, from, to, mover, &[])
    }
    fn path(&self, world: &dyn WorldMap, asked: &PathAsk) -> Vec<Vec2> {
        let leads = self.cell_of(asked.from) != self.cell_of(asked.to)
            && self.clear_line(world, asked.from, asked.to, asked.mover, &[]);
        if leads { vec![asked.to] } else { Vec::new() }
    }
    fn reaches(
        &self,
        world: &dyn WorldMap,
        from: Vec2,
        to: Vec2,
        mover: Mover,
        limit: f64,
        _avoid: &[Cell],
    ) -> bool {
        from.distance_to(to) <= limit && self.clear_line(world, from, to, mover, &[])
    }
    fn way_out(
        &self,
        _world: &dyn WorldMap,
        from: Vec2,
        her: Vec2,
        beyond: f64,
        _mover: Mover,
        avoid: CellRect,
    ) -> Vec<Vec2> {
        (self.asked_out.borrow_mut()).push((from, her, beyond, avoid));
        if let Some(out) = &self.out {
            return out.clone();
        }
        if from.distance_to(her) > beyond + self.tile {
            return Vec::new();
        }
        let away = her.direction_to(from);
        vec![her + away * (beyond + 2.0 * self.tile)]
    }
    fn trim(&self, world: &dyn WorldMap, route: &[Vec2], mover: Mover) -> Vec<Vec2> {
        if let (Some(end), Some(&first)) = (self.trims_to, route.first()) {
            return vec![first, end];
        }
        let mut kept: Vec<Vec2> = route.first().copied().into_iter().collect();
        for pair in route.windows(2) {
            let end = self.move_to(world, pair[0], pair[1], mover);
            if end != pair[1] {
                break;
            }
            kept.push(end);
        }
        kept
    }
}

fn whole_tiles(tiles: f64) -> u32 {
    u32::try_from(base::floats::floori(tiles)).unwrap_or(0)
}

impl ChaseWays for FakeWays {
    fn keep_fresh(&mut self, _world: &dyn WorldMap, _mover: Mover, _her: Vec2, _from: Vec2) {}
    fn tiles_from(&self, _world: &dyn WorldMap, _mover: Mover, from: Vec2) -> Option<u32> {
        let legs = std::iter::once(&from).chain(&self.round).zip(&self.round);
        let far: f64 = legs.map(|(one, next)| one.distance_to(*next)).sum();
        (!self.round.is_empty()).then(|| whole_tiles(far / self.tile))
    }
    fn knows_the_way(&self, _world: &dyn WorldMap, _from: Vec2) -> bool {
        !self.round.is_empty()
    }
    fn tiles_straight_from(&self, from: Vec2) -> u32 {
        let far = self.round.last().map_or(0.0, |her| from.distance_to(*her));
        whole_tiles(far / self.tile)
    }
    fn way_from(&self, _world: &dyn WorldMap, _mover: Mover, _from: Vec2) -> Vec<Vec2> {
        self.round.clone()
    }
    fn toward(
        &self,
        _world: &dyn WorldMap,
        _mover: Mover,
        from: Vec2,
        _her: Vec2,
        straight: Vec2,
    ) -> Vec2 {
        let next = self
            .round
            .iter()
            .find(|point| from.distance_to(**point) > 1.0);
        next.map_or(straight, |point| (*point - from).normalized())
    }
}

impl WhereToStart for FakeWays {
    fn allows(&self, _sight: Sight<'_>, rules: &[StartRule], _asked: &StartAsk, at: Vec2) -> bool {
        let is_broken = rules.iter().any(|rule| self.broken.contains(rule));
        !is_broken && !self.refused.contains(&at) && self.is_open(at, &[])
    }
    fn is_open_where_legal(&self, _sight: Sight<'_>, _asked: &StartAsk, tile: Cell) -> bool {
        !self.shut.contains(&tile)
    }
    fn comes_to_her(&self, _sight: Sight<'_>, asked: &StartAsk, at: Vec2, _way: Vec2) -> bool {
        self.as_far_as(at, asked.her, &[]) == asked.her
    }
    fn start_out_of_sight(
        &self,
        _sight: Sight<'_>,
        _asked: &StartAsk,
        bearings: &[Vec2],
        _may_walk_round: bool,
    ) -> Option<Start> {
        self.looked_along.borrow_mut().push(bearings.to_vec());
        self.start
    }
    fn across_the_street(&self, _sight: Sight<'_>, asked: &StartAsk) -> Vec2 {
        asked.her
    }
    fn just_out_of_sight(&self, _sight: Sight<'_>, box_: Rect, her: Vec2, way: Vec2) -> Vec2 {
        her + way * box_.size.length()
    }
}

/// A sweep whose lengths are given.
#[derive(Clone, Debug, Default)]
pub struct FakeSweep(pub Vec<(Cell, u32, u32)>);

impl SweptWalks for FakeSweep {
    fn sweep(&mut self, _world: &dyn WorldMap, _goals: &[(u32, Vec<Cell>)]) {}
    fn advance(&mut self, _world: &dyn WorldMap, _cells: u32) -> u32 {
        0
    }
    fn is_done(&self) -> bool {
        true
    }
    fn length_at(&self, tile: Cell) -> Option<u32> {
        self.0
            .iter()
            .find(|(at, _, _)| *at == tile)
            .map(|line| line.1)
    }
    fn nearest_at(&self, tile: Cell) -> Option<u32> {
        self.0
            .iter()
            .find(|(at, _, _)| *at == tile)
            .map(|line| line.2)
    }
}

#[cfg(test)]
mod tests;
