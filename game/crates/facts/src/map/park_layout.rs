//! Where the paths, the open place and the playground of a park lie.
//!
//! Replaces `src/city/park_paths.gd`, `src/city/park_layout.gd`.

use crate::below::*;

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
        todo!()
    }

    /// The name of the round place in `PLACES`, empty where the park has no paths.
    pub fn place(&self) -> &str {
        todo!()
    }

    /// The middle of the round place.
    pub fn meets(&self) -> Vec2 {
        todo!()
    }

    /// Every way out of the round place.
    pub fn runs(&self) -> &[ParkWay] {
        todo!()
    }

    /// The sides of the round place a way leaves by.
    pub fn openings(&self) -> Vec<Cell> {
        todo!()
    }

    /// The ground all of the gravel lies on: the round place in bands, where it widens into each way, and the ways.
    pub fn ground(&self) -> &[Rect] {
        todo!()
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
        todo!()
    }

    pub fn points(&self) -> &[Vec2] {
        todo!()
    }

    /// The side of the lawn it runs toward.
    pub fn toward(&self) -> Cell {
        todo!()
    }

    /// Its straight lengths, each the whole of the gravel there.
    pub fn straights(&self) -> Vec<Rect> {
        todo!()
    }

    /// The ground its gravel lies on: a rectangle to each straight length, and one to every few px of a curve.
    pub fn ground(&self) -> Vec<Rect> {
        todo!()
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
        todo!()
    }

    /// The paths, none where the ground has no room for them.
    pub fn paths(&self) -> &ParkPaths {
        todo!()
    }

    /// What stands in the middle of the open place, at `ParkPaths.meets()`, by its name in `ParkThings.FEET`; empty
    /// for nothing.
    pub fn middle(&self) -> &str {
        todo!()
    }

    /// The playground in tiles, empty where the ground has no room for one.
    pub fn playground(&self) -> CellRect {
        todo!()
    }

    /// What stands on the playground and where, none where there is none.
    pub fn laid_out(&self) -> Option<&Playground> {
        todo!()
    }

    /// The gravel that leads from the path to the playground's floor, empty where there is no path.
    pub fn way_in(&self) -> Rect {
        todo!()
    }

    /// The side of the playground its path runs along, a unit step from it.
    pub fn path_side(&self) -> Cell {
        todo!()
    }

    /// Whether no gravel and no playground lies under `ground`.
    pub fn is_clear(&self, ground: Rect) -> bool {
        todo!()
    }

    /// The park's ground, in px.
    pub fn lawn(&self) -> Rect {
        todo!()
    }

    /// The ground of the playground, in px.
    pub fn play_ground(&self) -> Rect {
        todo!()
    }

    /// How far from `at` the nearest gravel or playground lies.
    pub fn clear_round(&self, at: Vec2) -> f64 {
        todo!()
    }

    /// Where a bench may stand, on every side: with its front to the edge of a straight length of path, of the open
    /// place or of the playground, its back to the lawn, and on none of them.
    pub fn bench_spots(&self) -> Vec<BenchSpot> {
        todo!()
    }

    /// Where something with the foot `foot` may stand `off` px beside `way`: along each of its straight lengths, on
    /// both sides, a place every `_STEP` px that is on no gravel and no playground.
    pub fn beside(&self, way: &ParkWay, foot: Rect, off: f64) -> Vec<Vec2> {
        todo!()
    }

    /// Where something with the foot `foot` may stand at either side of the gravel that leads to the playground, in
    /// the middle of the strip of grass there.
    pub fn beside_the_way_in(&self, foot: Rect) -> Vec<Vec2> {
        todo!()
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
        todo!()
    }

    pub fn side(&self) -> Cell {
        todo!()
    }

    pub fn at(&self) -> f64 {
        todo!()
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
        todo!()
    }

    pub fn at(&self) -> Vec2 {
        todo!()
    }

    pub fn way(&self) -> &str {
        todo!()
    }

    /// Whether the open place lies before it.
    pub fn is_by_the_place(&self) -> bool {
        todo!()
    }

    /// Whether who sits there looks at the playground, before them or across a path.
    pub fn looks_at_the_playground(&self) -> bool {
        todo!()
    }
}
