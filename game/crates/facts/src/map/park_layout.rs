//! Where the paths, the open place and the playground of a park lie.
//!
//! Replaces `src/city/park_paths.gd`, `src/city/park_layout.gd`.

use crate::below::*;

use base::floats::{clampf, floori, is_equal_approx, maxf, minf, signf};
use base::sort::sort_custom;
use base::{TileAxis, angles};
use rows::{park_seat, park_things};

/// Half the width of the gravel of a way.
const HALF: f64 = 21.0;
/// Half the width of the round place where it widens into a way.
const WIDE: f64 = 33.0;
/// The step of everything that is looked at along a way, in px.
const STEP: f64 = 8.0;

/// The playground of a lawn that has room for it, in tiles.
const LARGE: Cell = Cell::new(8, 6);
/// A lawn longer and wider than this has room for more.
const ROOMY: f64 = 500.0;
/// The share of the lawn near its middle that the open place is tried in first.
const ASIDE: f64 = 0.15;
/// The farthest the open place lies from the middle of the lawn.
const FARTHEST: f64 = 96.0;
const FROM_THE_EDGE: f64 = 20.0;
const FROM_THE_PLAYGROUND: f64 = 8.0;
const BESIDE_THE_PATH: f64 = 18.0;
const BETWEEN_PATHS: f64 = 24.0;
/// The straight length a way has between two curves and at each end.
const RUN: f64 = 24.0;
/// The share of the lawn a way may swing aside.
const SWING: f64 = 0.2;
const MOST_CURVES: i32 = 3;
const IN_A_GAP: f64 = 12.0;
const WORN: f64 = 10.0;
const HALF_UP: f64 = 20.0;
const HALF_ACROSS: f64 = 21.0;
const BEFORE_A_BENCH: f64 = 4.0;
/// How far across a path the playground is looked for.
const ACROSS_A_PATH: f64 = 84.0;
const SIDES: [Cell; 4] = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT];

/// The paths of one park as they are drawn: a round place, and ways out of it to the sides of the lawn. Where they
/// lie is worked out by `ParkLayout`, which lays the rest of the park beside them; this holds what was found and
/// answers what the ground's drawing and the park's things ask of it. She walks on the grass as on the gravel, so
/// paths move nothing.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkPaths {
    place: String,
    meets: Vec2,
    ways: Vec<ParkWay>,
    /// What `ground()` answers.
    ground: Vec<Rect>,
}

impl ParkPaths {
    /// How far apart the bends of a path are and how far each goes to the side, in px: `(aside, along)`.
    pub const CURVES: [(i64, i64); 3] = [(24, 72), (56, 112), (104, 152)];

    /// How far the open place reaches from its middle, by its name.
    pub const PLACES: [(&str, Vec2); 3] = [
        ("large", Vec2::new(84.0, 60.0)),
        ("middle", Vec2::new(64.0, 46.0)),
        ("small", Vec2::new(46.0, 32.0)),
    ];

    /// How far past its rim the round place widens softly into a way, and how wide it is there to each side of the
    /// way's middle.
    pub const WIDENS: f64 = 16.0;

    /// The paths whose round place is `place` (of `PLACES`, empty for a park with none) around `meets`, with the
    /// ways `ways`.
    /// The old default of `place`: `&""`.
    /// The old default of `meets`: `Vector2.INF`.
    /// The old default of `ways`: `[]`.
    pub fn new(place: &str, meets: Vec2, ways: &[ParkWay]) -> Self {
        let mut paths = Self {
            place: place.to_string(),
            meets,
            ways: ways.to_vec(),
            ground: Vec::new(),
        };
        if !place.is_empty() {
            paths.ground = paths.covered();
        }
        paths
    }

    /// The name of the round place in `PLACES`, empty where the park has no paths.
    pub fn place(&self) -> &str {
        &self.place
    }

    /// The middle of the round place.
    pub fn meets(&self) -> Vec2 {
        self.meets
    }

    /// Every way out of the round place.
    pub fn runs(&self) -> &[ParkWay] {
        &self.ways
    }

    /// The sides of the round place a way leaves by.
    pub fn openings(&self) -> Vec<Cell> {
        self.ways.iter().map(ParkWay::toward).collect()
    }

    /// The ground all of the gravel lies on: the round place in bands, where it widens into each way, and the ways.
    pub fn ground(&self) -> &[Rect] {
        &self.ground
    }
}

/// One way: the points it runs through, from the middle of the round place to the lawn's edge. Between two points
/// that lie straight before each other it is straight, and between any other two it is a curve of `CURVES`. Its
/// first and its last length are straight.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkWay {
    points: Vec<Vec2>,
}

impl ParkWay {
    pub fn new(through: &[Vec2]) -> Self {
        Self {
            points: through.to_vec(),
        }
    }

    pub fn points(&self) -> &[Vec2] {
        &self.points
    }

    /// The side of the lawn it runs toward.
    pub fn toward(&self) -> Cell {
        let count = self.points.len();
        (self.points[count - 1] - self.points[count - 2])
            .sign()
            .to_cell()
    }

    /// Its straight lengths, each the whole of the gravel there.
    pub fn straights(&self) -> Vec<Rect> {
        let mut found = Vec::new();
        let side = self.toward().abs().to_vec2();
        let beside = (Vec2::ONE - side) * HALF;
        for pair in self.points.windows(2) {
            if ((pair[1] - pair[0]) * (Vec2::ONE - side)).is_zero_approx() {
                found.push(
                    Rect::at(pair[0], Vec2::ZERO)
                        .expand(pair[1])
                        .grow_individual(beside.x(), beside.y(), beside.x(), beside.y()),
                );
            }
        }
        found
    }

    /// The ground its gravel lies on: a rectangle to each straight length, and one to every few px of a curve.
    pub fn ground(&self) -> Vec<Rect> {
        let mut found = Vec::new();
        let side = self.toward().to_vec2().abs();
        let half = Vec2::ONE * (HALF - 1.0);
        let across = Vec2::ONE - side;
        for pair in self.points.windows(2) {
            let (from, to) = (pair[0], pair[1]);
            if from.x == to.x || from.y == to.y {
                let run = Rect::at(from, Vec2::ZERO).expand(to);
                found.push(Rect::at(
                    run.position - half * across,
                    run.size + 2.0 * half * across,
                ));
                continue;
            }
            let steps = ((to - from).dot(side).abs() / STEP) as i64;
            for step in 0..=steps {
                let along = step as f64 / steps as f64;
                let at = from.lerp(to, along) * side
                    + from.lerp(to, base::floats::smoothstep(0.0, 1.0, along)) * across;
                found.push(Rect::at(at - half, half * 2.0));
            }
        }
        found
    }
}

/// How the paths run: swinging aside in soft curves where there is room, for gardens and woods, or straight, for
/// squares.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum PathStyle {
    Swinging,
    Straight,
}

/// How one park is laid out: its ways in, the open place near its middle, the paths between them and the playground
/// beside a path, and what a thing that comes to stand there has to know of them. Worked out once, when it is made,
/// from the park's ground, its ways in and a number drawn from the city's seed; `CityMap.park_layout()` holds one
/// for each park and hands it around, so nobody works a park out a second time.
#[derive(Clone, Debug)]
pub struct ParkLayout {
    grid: TileGrid,
    tiles: CellRect,
    lawn: Rect,
    style: PathStyle,
    ways_in: Vec<WayIn>,
    /// The size of the playground that is tried, and its ground once it lies, in tiles; then what stands on it, and
    /// the gravel that leads there.
    tried: Cell,
    play_tiles: CellRect,
    pieces: Option<Playground>,
    way_in: Rect,
    /// The side of the playground its path runs along.
    path_side: Cell,
    paths: ParkPaths,
    /// What stands in the middle (`middle()`).
    middle: String,
    /// The ground of the gravel and the playground.
    taken: Vec<Rect>,
}

impl ParkLayout {
    /// The least playground, in tiles.
    pub const SMALL: Cell = Cell::new(3, 3);

    /// How wide a way has to stay for her past what stands in a park, in px: her body and four px of air.
    pub const HER_WAY: f64 = tuning::PLAYER_BODY_RADIUS * 2.0 + 4.0;

    /// The park on `tiles` of `grid`, drawn from `number`, with `ways_in` (none for an open park) and its paths of
    /// `style`. Where a playground already lies at `lies` the paths are laid along it instead. `middle` is what
    /// should stand in the open place, one of `ParkThings.FEET`, or nothing.
    /// The old default of `ways_in`: `[]`.
    /// The old default of `style`: `Style.SWINGING`.
    /// The old default of `lies`: `Rect2i()`.
    /// The old default of `middle`: `&""`.
    pub fn new(
        grid: &TileGrid,
        tiles: CellRect,
        number: i64,
        ways_in: &[WayIn],
        style: PathStyle,
        lies: CellRect,
        middle: &str,
    ) -> Self {
        let mut layout = Self {
            grid: grid.clone(),
            tiles,
            lawn: grid.rect_of(tiles),
            style,
            ways_in: ways_in.to_vec(),
            tried: Self::SMALL,
            play_tiles: CellRect::default(),
            pieces: None,
            way_in: Rect::default(),
            path_side: Cell::ZERO,
            paths: ParkPaths::new("", Vec2::INF, &[]),
            middle: String::new(),
            taken: Vec::new(),
        };
        let mut rng = Random::new(number);
        if layout.ways_in.is_empty() {
            layout.ways_in = layout.open_sides(&mut rng);
        }
        if !lies.has_area() && !layout.lay_the_largest(&mut rng) {
            let alone = CellRect::at(tiles.position + Cell::ONE, Self::SMALL);
            layout.play_tiles = if tiles.grow(-1).encloses(alone) {
                alone
            } else {
                CellRect::default()
            };
        }
        if lies.has_area() {
            layout.play_tiles = lies;
            layout.lay(lies, 1.0, &mut rng);
        }
        if !middle.is_empty() && !layout.paths.place.is_empty() {
            layout.middle = middle.to_string();
        }
        layout.taken.extend_from_slice(&layout.paths.ground);
        if layout.play_tiles.has_area() {
            let floor = layout.grid.rect_of(layout.play_tiles);
            layout.taken.push(floor);
            layout.pieces = Some(Playground::new(floor));
            if !layout.paths.place.is_empty() {
                layout.way_in = layout.gravel_to_the_floor();
                layout.taken.push(layout.way_in);
            }
        }
        layout
    }

    /// The paths, none where the ground has no room for them.
    pub fn paths(&self) -> &ParkPaths {
        &self.paths
    }

    /// What stands in the middle of the open place, at `ParkPaths.meets()`, by its name in `ParkThings.FEET`; empty
    /// for nothing.
    pub fn middle(&self) -> &str {
        &self.middle
    }

    /// The playground in tiles, empty where the ground has no room for one.
    pub fn playground(&self) -> CellRect {
        self.play_tiles
    }

    /// What stands on the playground and where, none where there is none.
    pub fn laid_out(&self) -> Option<&Playground> {
        self.pieces.as_ref()
    }

    /// The gravel that leads from the path to the playground's floor, empty where there is no path.
    pub fn way_in(&self) -> Rect {
        self.way_in
    }

    /// The side of the playground its path runs along, a unit step from it.
    pub fn path_side(&self) -> Cell {
        self.path_side
    }

    /// Whether no gravel and no playground lies under `ground`.
    pub fn is_clear(&self, ground: Rect) -> bool {
        !self.taken.iter().any(|taken| taken.intersects(ground))
    }

    /// The park's ground, in px.
    pub fn lawn(&self) -> Rect {
        self.lawn
    }

    /// The ground of the playground, in px.
    pub fn play_ground(&self) -> Rect {
        self.grid.rect_of(self.play_tiles)
    }

    /// How far from `at` the nearest gravel or playground lies.
    pub fn clear_round(&self, at: Vec2) -> f64 {
        let mut nearest = f64::INFINITY;
        for taken in &self.taken {
            nearest = minf(
                nearest,
                at.distance_to(at.clamp(taken.position, taken.end())),
            );
        }
        nearest
    }

    /// Where a bench may stand, on every side: with its front to the edge of a straight length of path, of the open
    /// place or of the playground, its back to the lawn, and on none of them.
    pub fn bench_spots(&self) -> Vec<BenchSpot> {
        let mut found = Vec::new();
        for &(way, face) in park_seat::FACES {
            let foot = park_seat::foot(way);
            let along = Vec2::new(face.y().abs(), face.x().abs());
            let half = foot.size.dot(along) * 0.5;
            // From the middle of the foot to its front, and from its front to where the gravel begins.
            let front = maxf(
                (foot.position * face).dot(Vec2::ONE),
                (foot.end() * face).dot(Vec2::ONE),
            ) + BEFORE_A_BENCH;
            let from = self.lawn.position.dot(along) + half;
            let count = floori((self.lawn.size.dot(along) - 2.0 * half) / STEP) + 1;
            for step in 0..count {
                let here = from + step as f64 * STEP;
                for before in self.before(face, along, here, half) {
                    let spot = along * here + face.abs() * before.at.x() - face * front;
                    let mut at = spot.round();
                    // Before the middle the room is exactly her way, so the whole px taken is not the one nearer
                    // it.
                    if before.kind == Before::Place
                        && !self.middle.is_empty()
                        && (at - spot).dot(face) > 0.0
                    {
                        at -= face;
                    }
                    if self.is_clear(Rect::at(at + foot.position, foot.size)) {
                        found.push(BenchSpot::new(
                            at,
                            way,
                            before.kind == Before::Place,
                            before.kind == Before::Playground
                                || before.kind == Before::Path
                                    && self.playground_lies_across(at, face, along),
                        ));
                    }
                }
            }
        }
        found
    }

    /// Where something with the foot `foot` may stand `off` px beside `way`: along each of its straight lengths, on
    /// both sides, a place every `_STEP` px that is on no gravel and no playground.
    pub fn beside(&self, way: &ParkWay, foot: Rect, off: f64) -> Vec<Vec2> {
        let mut found = Vec::new();
        let along = way.toward().to_vec2().abs();
        let over = Vec2::ONE - along;
        for run in way.straights() {
            let room = run.size.dot(along) - foot.size.dot(along);
            let count = if room >= 0.0 {
                floori(room / STEP) + 1
            } else {
                0
            };
            for step in 0..count {
                let here = run.position.dot(along) - foot.position.dot(along) + step as f64 * STEP;
                for at_side in [
                    run.position.dot(over) - off - foot.end().dot(over),
                    run.end().dot(over) + off - foot.position.dot(over),
                ] {
                    let at = along * here + over * at_side;
                    if self.is_clear(Rect::at(at + foot.position, foot.size)) {
                        found.push(at);
                    }
                }
            }
        }
        found
    }

    /// Where something with the foot `foot` may stand at either side of the gravel that leads to the playground, in
    /// the middle of the strip of grass there.
    pub fn beside_the_way_in(&self, foot: Rect) -> Vec<Vec2> {
        let mut found = Vec::new();
        let along = Cell::new(self.path_side.y, self.path_side.x)
            .to_vec2()
            .abs();
        let strip = edge_of(self.play_ground(), self.path_side)
            + sign_of(self.path_side) * BESIDE_THE_PATH * 0.5;
        for at_side in [
            self.way_in.position.dot(along) - BEFORE_A_BENCH - foot.end().dot(along),
            self.way_in.end().dot(along) + BEFORE_A_BENCH - foot.position.dot(along),
        ] {
            found.push((along * at_side + self.path_side.to_vec2().abs() * strip).round());
        }
        found
    }
}

/// One way into a park: the side of the lawn it is on, and where along that side its middle lies, in px of the
/// city; INF where the path may come out wherever it does.
#[derive(Clone, Debug, PartialEq)]
pub struct WayIn {
    side: Cell,
    at: f64,
}

impl WayIn {
    /// The old default of `at`: `INF`.
    pub fn new(side: Cell, at: f64) -> Self {
        Self { side, at }
    }

    pub fn side(&self) -> Cell {
        self.side
    }

    pub fn at(&self) -> f64 {
        self.at
    }
}

/// A place a bench may stand: the middle of its foot, the way it faces, and what lies before it.
#[derive(Clone, Debug, PartialEq)]
pub struct BenchSpot {
    at: Vec2,
    way: String,
    by_the_place: bool,
    at_the_playground: bool,
}

impl BenchSpot {
    pub fn new(at: Vec2, way: &str, by_the_place: bool, at_the_playground: bool) -> Self {
        Self {
            at,
            way: way.to_string(),
            by_the_place,
            at_the_playground,
        }
    }

    pub fn at(&self) -> Vec2 {
        self.at
    }

    pub fn way(&self) -> &str {
        &self.way
    }

    /// Whether the open place lies before it.
    pub fn is_by_the_place(&self) -> bool {
        self.by_the_place
    }

    /// Whether who sits there looks at the playground, before them or across a path.
    pub fn looks_at_the_playground(&self) -> bool {
        self.at_the_playground
    }
}

/// What lies before a bench.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Before {
    Path,
    Place,
    Playground,
}

/// Where the gravel before a bench begins, along the way the bench faces, and what it is.
struct BeforeA {
    /// Narrowed to 32 bits in `x`, as the old pair held it.
    at: Vec2,
    kind: Before,
}

impl BeforeA {
    fn new(edge: f64, kind: Before) -> Self {
        Self {
            at: Vec2::new(edge, 0.0),
            kind,
        }
    }
}

/// A way in that the paths are laid beside, and the side of its way the playground lies on.
#[derive(Clone, Copy)]
struct Plot {
    /// Which of the layout's ways in.
    beside: usize,
    hand: Cell,
}

/// The sign of a unit step's one part.
fn sign_of(side: Cell) -> f64 {
    signf(f64::from(side.x + side.y))
}

/// The edge of `ground` on the side `side`, a unit step outward, along the axis it faces.
fn edge_of(ground: Rect, side: Cell) -> f64 {
    let edge = if sign_of(side) > 0.0 {
        ground.end()
    } else {
        ground.position
    };
    if side.x != 0 { edge.x() } else { edge.y() }
}

fn edge_toward(ground: Rect, face: Vec2) -> f64 {
    edge_of(ground, face.to_cell())
}

fn place_of(named: &str) -> Vec2 {
    ParkPaths::PLACES
        .iter()
        .find(|(name, _)| *name == named)
        .expect("a place of the table")
        .1
}

fn along_of(aside: i64) -> f64 {
    ParkPaths::CURVES
        .iter()
        .find(|(far, _)| *far == aside.abs())
        .expect("a curve of the table")
        .1 as f64
}

/// The way as far as it is off the round place's rim.
fn past_the_rim(way: &ParkWay, rim: Vec2) -> ParkWay {
    let mut points = way.points.clone();
    points[0] += rim * way.toward().to_vec2();
    ParkWay::new(&points)
}

/// How far the round place and where it widens reach from the middle, along the way the way goes.
fn reach_of(rim: Vec2, up: bool) -> f64 {
    (if up { rim.y() } else { rim.x() }) + ParkPaths::WIDENS
}

fn half_of(up: bool) -> f64 {
    if up { HALF_UP } else { HALF_ACROSS }
}

fn part(cell: Cell, along_y: bool) -> i32 {
    if along_y { cell.y } else { cell.x }
}

impl ParkPaths {
    /// The round place in bands, where it widens into each way, and the ways.
    fn covered(&self) -> Vec<Rect> {
        let mut found = Vec::new();
        let half = place_of(&self.place);
        let deep = STEP * 0.5;
        for band in 0..base::floats::ceili(2.0 * half.y() / deep) {
            let low = -half.y() + deep * band as f64;
            let high = minf(low + deep, half.y());
            let nearest = clampf(0.0, low, high);
            let wide = half.x() * (1.0 - angles::pow(nearest / half.y(), 2.0)).sqrt();
            found.push(Rect::at(
                self.meets + Vec2::new(-wide, low),
                Vec2::new(2.0 * wide, high - low),
            ));
        }
        for way in &self.ways {
            let side = way.toward().to_vec2();
            let rim = self.meets + half * side;
            let (wide_x, wide_y) = (WIDE * side.y().abs(), WIDE * side.x().abs());
            found.push(
                Rect::at(rim, Vec2::ZERO)
                    .expand(rim + side * ParkPaths::WIDENS)
                    .grow_individual(wide_x, wide_y, wide_x, wide_y),
            );
            found.extend(way.ground());
        }
        found
    }
}

impl ParkLayout {
    /// The sides of a park with no ways in of its own: all four, or three on a small lawn, where one of left and
    /// right is left out.
    fn open_sides(&self, rng: &mut Random) -> Vec<WayIn> {
        let mut left_out = Cell::ZERO;
        if maxf(self.lawn.size.x(), self.lawn.size.y()) <= ROOMY {
            left_out = if rng.randf() < 0.5 {
                Cell::LEFT
            } else {
                Cell::RIGHT
            };
        }
        SIDES
            .iter()
            .filter(|&&side| side != left_out)
            .map(|&side| WayIn::new(side, f64::INFINITY))
            .collect()
    }

    fn lay_the_largest(&mut self, rng: &mut Random) -> bool {
        for size in [LARGE, Self::SMALL] {
            if size == LARGE && self.lawn.size.x() <= ROOMY {
                continue;
            }
            self.tried = size;
            // Near the middle, and on a small lawn wherever there is room.
            if self.lay(CellRect::default(), ASIDE, rng) || self.lay(CellRect::default(), 1.0, rng)
            {
                return true;
            }
        }
        false
    }

    fn lay(&mut self, lies: CellRect, share: f64, rng: &mut Random) -> bool {
        let corners = self.corners(lies.has_area(), rng);
        for named in self.sizes() {
            let rim = place_of(named);
            let room = self.lawn.grow(-FROM_THE_EDGE);
            for &corner in &corners {
                for at in self.places(corner, rim, lies, share, rng) {
                    if !room.encloses(Rect::at(at - rim, rim * 2.0)) {
                        continue;
                    }
                    let there = if lies.has_area() {
                        lies
                    } else {
                        self.playground_beside(at, corner, rim)
                    };
                    if !there.has_area() || !lies.has_area() && !self.tiles.grow(-1).encloses(there)
                    {
                        continue;
                    }
                    let ways = self.ways_from(at, rim, corner, self.grid.rect_of(there), rng);
                    if ways.len() == self.ways_in.len() {
                        self.play_tiles = there;
                        self.path_side = Cell::ZERO - corner.hand;
                        self.paths = ParkPaths::new(named, at, &ways);
                        return true;
                    }
                }
            }
        }
        false
    }

    fn sizes(&self) -> Vec<&'static str> {
        if minf(self.lawn.size.x(), self.lawn.size.y()) > ROOMY {
            return vec!["large", "middle", "small"];
        }
        if self.style == PathStyle::Straight {
            return vec!["middle", "small"];
        }
        vec!["small"]
    }

    fn corners(&self, on_any_side: bool, rng: &mut Random) -> Vec<Plot> {
        let mut up = Vec::new();
        let mut across = Vec::new();
        for (index, beside) in self.ways_in.iter().enumerate() {
            let runs_up = beside.side.x == 0;
            let mut hands: Vec<Cell> = SIDES
                .iter()
                .copied()
                .filter(|&hand| {
                    (hand.x == 0) != runs_up && self.ways_in.iter().any(|other| other.side == hand)
                })
                .collect();
            if hands.is_empty() || on_any_side {
                hands = if runs_up {
                    vec![Cell::LEFT, Cell::RIGHT]
                } else {
                    vec![Cell::UP, Cell::DOWN]
                };
            }
            for hand in hands {
                let plot = Plot {
                    beside: index,
                    hand,
                };
                if runs_up {
                    up.push(plot);
                } else {
                    across.push(plot);
                }
            }
        }
        shuffle(&mut up, rng);
        shuffle(&mut across, rng);
        up.extend(across);
        up
    }

    fn places(
        &self,
        corner: Plot,
        rim: Vec2,
        lies: CellRect,
        share: f64,
        rng: &mut Random,
    ) -> Vec<Vec2> {
        let beside = self.ways_in[corner.beside].side;
        let up = beside.x == 0;
        let far = (self.lawn.size * share).min(Vec2::ONE * FARTHEST);
        let middle = self.lawn.center();
        let mut over = Vec::new();
        let mut along = Vec::new();
        let there = self.grid.rect_of(lies);
        if lies.has_area() {
            over.push(self.beside_the_line(edge_of(there, Cell::ZERO - corner.hand), corner));
        } else {
            let lines = self.axis(up);
            for index in self.indices(up) {
                let at = self.beside_the_line(lines.start_of(index), corner);
                let (mid, reach) = if up {
                    (middle.x(), far.x())
                } else {
                    (middle.y(), far.y())
                };
                if (at - mid).abs() <= reach {
                    over.push(at);
                }
            }
        }
        let rows = self.axis(!up);
        for index in self.indices(!up) {
            let at = rows.middle_of(index).floor();
            if lies.has_area() {
                if (edge_of(there, Cell::ZERO - beside) - at) * sign_of(beside) >= reach_of(rim, up)
                {
                    along.push(at);
                }
            } else {
                let (mid, reach) = if up {
                    (middle.y(), far.y())
                } else {
                    (middle.x(), far.x())
                };
                if (at - mid).abs() <= reach {
                    along.push(at);
                }
            }
        }
        let mut found = Vec::new();
        for &x in &over {
            for &y in &along {
                found.push(if up { Vec2::new(x, y) } else { Vec2::new(y, x) });
            }
        }
        if lies.has_area() {
            sort_custom(&mut found, |a, b| {
                a.distance_squared_to(middle) < b.distance_squared_to(middle)
            });
        } else {
            shuffle(&mut found, rng);
        }
        found
    }

    fn playground_beside(&self, at: Vec2, corner: Plot, rim: Vec2) -> CellRect {
        let beside = self.ways_in[corner.beside].side;
        let up = beside.x == 0;
        let mut position = Cell::ZERO;
        let across_at = (if up { at.x() } else { at.y() })
            + sign_of(corner.hand) * (half_of(up) + BESIDE_THE_PATH);
        let along_at = (if up { at.y() } else { at.x() }) + sign_of(beside) * reach_of(rim, up);
        for index in self.indices(up) {
            if is_equal_approx(self.axis(up).start_of(index), across_at) {
                let back = if sign_of(corner.hand) > 0.0 {
                    0
                } else {
                    part(self.tried, !up)
                };
                let start = index as i32 - back;
                if up {
                    position.x = start;
                } else {
                    position.y = start;
                }
            }
        }
        let forward = sign_of(beside) > 0.0;
        let mut best = -1;
        for index in self.indices(!up) {
            let line = self.axis(!up).start_of(index);
            if forward && line >= along_at && best < 0 || !forward && line <= along_at {
                best = index;
            }
        }
        if best < 0 {
            return CellRect::default();
        }
        let start = if forward {
            best as i32
        } else {
            best as i32 - part(self.tried, up)
        };
        if up {
            position.y = start;
        } else {
            position.x = start;
        }
        CellRect::at(position, self.tried)
    }

    fn ways_from(
        &self,
        at: Vec2,
        rim: Vec2,
        corner: Plot,
        there: Rect,
        rng: &mut Random,
    ) -> Vec<ParkWay> {
        let mut found = Vec::new();
        let mut taken: Vec<Rect> = Vec::new();
        let mut order = vec![corner.beside];
        order.extend((0..self.ways_in.len()).filter(|&index| index != corner.beside));
        for index in order {
            let way_in = &self.ways_in[index];
            let side = way_in.side;
            let mut straight = rim.dot(side.to_vec2()).abs();
            let mut off = there.grow(FROM_THE_PLAYGROUND);
            let is_beside = index == corner.beside;
            if is_beside {
                straight = (edge_of(there, side) - at.dot(side.to_vec2().abs())).abs();
                off = there.grow(BESIDE_THE_PATH - 1.0);
            }
            taken.push(off);
            let not_to = if is_beside { corner.hand } else { Cell::ZERO };
            let way = self.way(at, way_in, rim, straight, not_to, &taken, rng);
            taken.pop();
            let Some(way) = way else {
                break;
            };
            for ground in past_the_rim(&way, rim).ground() {
                taken.push(ground.grow(BETWEEN_PATHS));
            }
            found.push(way);
        }
        found
    }

    fn way(
        &self,
        at: Vec2,
        way_in: &WayIn,
        rim: Vec2,
        straight: f64,
        not_to: Cell,
        taken: &[Rect],
        rng: &mut Random,
    ) -> Option<ParkWay> {
        let side = way_in.side;
        let left = Cell::new(side.y, side.x).to_vec2().abs();
        let length = (edge_of(self.lawn, side) - at.dot(side.to_vec2().abs())).abs();
        for curves in self.swings(way_in.aside_of(at), side, not_to, rng) {
            let mut needed = straight + RUN;
            for &aside in &curves {
                needed += along_of(aside) + RUN;
            }
            if needed > length {
                continue;
            }
            let from =
                straight + RUN + rng.randi_range(0, floori((length - needed) / STEP)) as f64 * STEP;
            let mut points = vec![at];
            let mut here = at + side.to_vec2() * from;
            for &aside in &curves {
                points.push(here);
                here += side.to_vec2() * along_of(aside) + left * aside as f64;
                points.push(here);
                here += side.to_vec2() * RUN;
            }
            let last = points[points.len() - 1];
            points.push(if side.x == 0 {
                Vec2::new(last.x(), edge_of(self.lawn, side))
            } else {
                Vec2::new(edge_of(self.lawn, side), last.y())
            });
            let way = ParkWay::new(&points);
            if self.has_room(&past_the_rim(&way, rim), taken) {
                return Some(way);
            }
        }
        None
    }

    fn has_room(&self, way: &ParkWay, taken: &[Rect]) -> bool {
        let toward = way.toward();
        let beside = Cell::new(toward.y, toward.x).to_vec2().abs() * FROM_THE_EDGE;
        let inside = self
            .lawn
            .grow_individual(-beside.x(), -beside.y(), -beside.x(), -beside.y());
        for ground in way.ground() {
            if !inside.encloses(ground.intersection(self.lawn)) {
                return false;
            }
            if taken.iter().any(|other| other.intersects(ground)) {
                return false;
            }
        }
        true
    }

    /// The curves a way may make, the first that fits being taken: each a list of how far aside each curve goes.
    fn swings(&self, aside: f64, side: Cell, not_to: Cell, rng: &mut Random) -> Vec<Vec<i64>> {
        let mut found: Vec<Vec<i64>> = Vec::new();
        if aside.is_finite() {
            if aside.abs() <= IN_A_GAP {
                return vec![Vec::new()];
            }
            if self.style == PathStyle::Straight {
                return Vec::new();
            }
            let mut open: Vec<Vec<i64>> = vec![Vec::new()];
            for _curve in 0..MOST_CURVES {
                let mut next = Vec::new();
                for before in &open {
                    for (far, _) in ParkPaths::CURVES {
                        for hand in [-1, 1] {
                            let mut after = before.clone();
                            after.push(far * hand);
                            let sum: i64 = after.iter().sum();
                            if (sum as f64 - aside).abs() <= IN_A_GAP {
                                found.push(after.clone());
                            }
                            next.push(after);
                        }
                    }
                }
                open = next;
            }
            return found;
        }
        if self.style == PathStyle::Swinging {
            let most = SWING
                * if side.x == 0 {
                    self.lawn.size.x()
                } else {
                    self.lawn.size.y()
                };
            let first: i64 = if rng.randf() < 0.5 { 1 } else { -1 };
            for (far, _) in ParkPaths::CURVES.iter().rev() {
                for hand in [first, -first] {
                    if *far as f64 <= most && hand != base::floats::roundi(sign_of(not_to)) {
                        found.push(vec![far * hand]);
                    }
                }
            }
        }
        found.push(Vec::new());
        found
    }

    fn gravel_to_the_floor(&self) -> Rect {
        let floor = self.grid.rect_of(self.play_tiles);
        let up = self.path_side.y != 0;
        let over = (if up { HALF_UP } else { HALF_ACROSS }) * 2.0;
        let edge = edge_of(floor, self.path_side);
        let out = BESIDE_THE_PATH + WORN;
        let from = if sign_of(self.path_side) > 0.0 {
            edge
        } else {
            edge - out
        };
        let along = self
            .pieces
            .as_ref()
            .expect("a playground that was just laid")
            .open_at(self.path_side)
            - over * 0.5;
        if up {
            Rect::new(along, from, over, out)
        } else {
            Rect::new(from, along, out, over)
        }
    }

    /// Where the gravel lies before a bench facing `face` that stands `here` along its own side, in the order: the
    /// paths, the open place, the playground.
    fn before(&self, face: Vec2, along: Vec2, here: f64, half: f64) -> Vec<BeforeA> {
        let mut found = Vec::new();
        for way in &self.paths.ways {
            if way.toward().to_vec2().dot(face) == 0.0 {
                for run in way.straights() {
                    if here - half >= run.position.dot(along) && here + half <= run.end().dot(along)
                    {
                        found.push(BeforeA::new(edge_toward(run, -face), Before::Path));
                    }
                }
            }
        }
        if !self.paths.place.is_empty() {
            let rim = place_of(&self.paths.place);
            let off = (here - self.paths.meets.dot(along)).abs();
            // With most of it before the place, at its shoulder where a path leaves on that side.
            if off - half < rim.dot(along) * 0.85 {
                let mut out = face.dot(rim).abs()
                    * (1.0 - angles::pow(maxf(off - half, 0.0) / rim.dot(along), 2.0)).sqrt();
                if !self.middle.is_empty() {
                    let foot = park_things::FEET
                        .iter()
                        .find(|(thing, _)| *thing == self.middle)
                        .expect("a thing of a park with a foot")
                        .1;
                    out = maxf(
                        out,
                        face.dot(foot.size).abs() * 0.5 + Self::HER_WAY - BEFORE_A_BENCH,
                    );
                }
                found.push(BeforeA::new(
                    self.paths.meets.dot(face.abs()) - (face.x() + face.y()) * out,
                    Before::Place,
                ));
            }
        }
        if self.play_tiles.has_area() {
            let floor = self.grid.rect_of(self.play_tiles);
            if here - half >= floor.position.dot(along) && here + half <= floor.end().dot(along) {
                found.push(BeforeA::new(
                    edge_toward(floor, -face) - (face.x() + face.y()) * BEFORE_A_BENCH,
                    Before::Playground,
                ));
            }
        }
        found
    }

    fn playground_lies_across(&self, at: Vec2, face: Vec2, along: Vec2) -> bool {
        if !self.play_tiles.has_area() {
            return false;
        }
        let floor = self.grid.rect_of(self.play_tiles);
        let here = at.dot(along);
        here >= floor.position.dot(along)
            && here <= floor.end().dot(along)
            && floor.intersects(Rect::at(at, Vec2::ZERO).expand(at + face * ACROSS_A_PATH))
    }

    fn beside_the_line(&self, line: f64, corner: Plot) -> f64 {
        line - sign_of(corner.hand)
            * (half_of(self.ways_in[corner.beside].side.x == 0) + BESIDE_THE_PATH)
    }

    /// The columns of tiles where the way runs up the screen, else the rows.
    fn axis(&self, up: bool) -> &TileAxis {
        if up {
            self.grid.columns()
        } else {
            self.grid.rows()
        }
    }

    fn indices(&self, up: bool) -> std::ops::Range<i64> {
        if up {
            i64::from(self.tiles.position.x)..i64::from(self.tiles.end().x)
        } else {
            i64::from(self.tiles.position.y)..i64::from(self.tiles.end().y)
        }
    }
}

impl WayIn {
    /// How far the way in lies to the side of `from`, INF where the path may come out wherever it does.
    fn aside_of(&self, from: Vec2) -> f64 {
        if self.at.is_finite() {
            self.at - if self.side.x == 0 { from.x() } else { from.y() }
        } else {
            f64::INFINITY
        }
    }
}

/// The engine's own shuffle, drawn from this row: the last to the first, each with one up to it.
fn shuffle<T>(things: &mut [T], rng: &mut Random) {
    for index in (1..things.len()).rev() {
        let other = rng.randi_range(0, index as i64) as usize;
        things.swap(index, other);
    }
}

#[cfg(test)]
mod tests;
