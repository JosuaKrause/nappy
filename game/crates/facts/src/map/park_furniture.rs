//! What stands in a park, the pieces of its playground, and whether her way stays free past them.
//!
//! Replaces `src/city/playground.gd`, `src/city/park_furniture.gd`.

use crate::below::*;

/// How one playground is laid out: which pieces stand on it and where, where the mat lies at the slide's end, where
/// the children are and where the floor is open. Told by its ground alone and held by the park's layout
/// (`ParkLayout.laid_out()`), so what draws the floor, what stands the pieces, where day 12's task is and who
/// stands the children all ask the same answer.
#[derive(Clone, Debug, PartialEq)]
pub struct Playground {
    pieces: Vec<PlayPiece>,
    corner: Vec2,
    open: OrderedMap<Cell, f64>,
}

impl Playground {
    /// How much ground a child at play takes, in px.
    pub const CHILDS_ROOM: Vec2 = Vec2::new(14.0, 26.0);
    /// Who swings is placed this far south of the ground under the seat, so as to be drawn over the frame; the pictures
    /// lie that much further up.
    pub const BEFORE_THE_FRAME: Vec2 = Vec2::new(0.0, 1.0);

    /// The playground on `ground`, in px of the city.
    pub fn new(ground: Rect) -> Self {
        todo!()
    }

    pub fn pieces(&self) -> &[PlayPiece] {
        todo!()
    }

    /// The middle of the foot of `thing`, INF where this playground has none.
    pub fn place_of(&self, thing: &str) -> Vec2 {
        todo!()
    }

    /// The ground round the swings that day 12's task is touched on (`ResistanceDirector._shape_the_touch()`): the
    /// half axes of an ellipse round the middle of their foot. It is so much larger than the foot that her body is
    /// on it wherever the swings stop her, at their ends and corners too, where her stroller, pushed before her,
    /// holds her 22 px off; and it ends short of the middle of a path beside the playground.
    pub fn swing_reach() -> Vec2 {
        todo!()
    }

    /// The middle of the light mat at the slide's end, where feet land; INF where there is no slide.
    pub fn mat(&self) -> Vec2 {
        todo!()
    }

    /// Where along the side `side` of the ground, a unit step outward, the floor is open between the pieces, in px
    /// of the city.
    pub fn open_at(&self, side: Cell) -> f64 {
        todo!()
    }

    /// Where children may kneel in the sandbox, those that come first to be filled first; none where there is no
    /// sandbox.
    pub fn children(&self) -> Vec<ChildSpot> {
        todo!()
    }

    /// Who swings and who pushes, both facing the viewer as the swings do. Neither is there without the other.
    pub fn at_the_swings(&self) -> [ChildSpot; 2] {
        todo!()
    }

    /// Where who swings is placed on the swings whose foot has its middle at `swings`: under the western seat.
    pub fn seat_at(swings: Vec2) -> Vec2 {
        swings + (Vec2::new(-15.0, 0.0) + Self::BEFORE_THE_FRAME)
    }
}

/// One piece: its name in `ParkThings`, and the middle of its foot.
#[derive(Clone, Debug, PartialEq)]
pub struct PlayPiece {
    thing: String,
    at: Vec2,
}

impl PlayPiece {
    pub fn new(thing: &str, at: Vec2) -> Self {
        todo!()
    }

    pub fn thing(&self) -> &str {
        todo!()
    }

    pub fn at(&self) -> Vec2 {
        todo!()
    }

    /// The ground it covers.
    pub fn foot(&self) -> Rect {
        todo!()
    }
}

/// What a child does at its place.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Play {
    InTheSand,
    Swings,
    Pushes,
}

/// A place a child is at: where, the way it faces, and what it does there.
#[derive(Clone, Debug, PartialEq)]
pub struct ChildSpot {
    at: Vec2,
    way: String,
    play: Play,
}

impl ChildSpot {
    pub fn new(at: Vec2, way: &str, does: Play) -> Self {
        todo!()
    }

    pub fn at(&self) -> Vec2 {
        todo!()
    }

    pub fn way(&self) -> &str {
        todo!()
    }

    pub fn play(&self) -> Play {
        todo!()
    }

    /// The room kept for the child here.
    pub fn room(&self) -> Rect {
        todo!()
    }
}

/// What stands in one park, and where: its playground's pieces, its middle, its benches, its trash cans, flower
/// beds, lamps and trees, each where it has a reason to stand by the paths. Worked out once, when it is made, from
/// how the park is laid out (`ParkLayout`) and a number drawn from the city's seed;
#[derive(Clone, Debug)]
pub struct ParkFurniture {
    layout: ParkLayout,
    lots: f64,
    open_lawn_at: Vec2,
    open_lawn_reach: f64,
    benches: Vec<ParkStanding>,
    trees: Vec<ParkStanding>,
    /// The playground, none where the park has none, and its pieces.
    playground: Option<Playground>,
    pieces: Vec<ParkStanding>,
    /// What stands in the middle, none for nothing.
    middle: Option<ParkStanding>,
    bins: Vec<ParkStanding>,
    beds: Vec<ParkStanding>,
    lamps: Vec<ParkStanding>,
    /// Everything that stops her.
    solids: Vec<ParkStanding>,
    /// What everything placed later keeps off: the pictures of the pieces, the middle and the benches, and the room
    /// of the children at the playground.
    drawn: Vec<Rect>,
}

impl ParkFurniture {
    /// What the bin beside a bench is called among the things of a park.
    pub const BIN: &str = "bin";

    /// The grass between what is drawn of a bench and what is drawn of anything else.
    pub const ROOM: f64 = 4.0;

    /// The things of the park laid out as `layout`, drawn from `number`; `lots` is how many blocks' worth of ground
    /// it has, and `playground` its playground, none where it has none.
    pub fn new(
        layout: &ParkLayout,
        number: i64,
        lots: f64,
        playground: Option<&Playground>,
    ) -> Self {
        todo!()
    }

    pub fn benches(&self) -> &[ParkStanding] {
        todo!()
    }

    /// The playground, whose pieces are among `others()`; none for a park without one.
    pub fn playground(&self) -> Option<&Playground> {
        todo!()
    }

    /// The playground's pieces, among `others()` too.
    pub fn pieces(&self) -> &[ParkStanding] {
        todo!()
    }

    /// What stands beside the benches and the trees: the playground's pieces, the middle, the trash cans, the beds
    /// and the lamps.
    pub fn others(&self) -> Vec<ParkStanding> {
        todo!()
    }

    /// Everything that stops her: the playground's pieces, the middle, the benches, the trash cans, the beds and
    /// the trees' trunks.
    pub fn solids(&self) -> &[ParkStanding] {
        todo!()
    }

    pub fn trees(&self) -> &[ParkStanding] {
        todo!()
    }

    /// The trees that stand clear of a fence `depth` px deep round the park's edge.
    pub fn trees_within_a_fence(&self, depth: f64) -> Vec<ParkStanding> {
        todo!()
    }

    /// What is drawn of everything that stands here, with the room of the children at the playground, and of a lamp
    /// the ground of its foot: its shaft hides nobody.
    pub fn pictures(&self) -> Vec<Rect> {
        todo!()
    }

    /// Whether what is drawn over `ground` stands clear of the gravel, the playground and everything that stands
    /// here.
    pub fn is_free(&self, ground: Rect) -> bool {
        todo!()
    }

    /// Whether something solid `reach` px to each side of `at` leaves her way between itself and everything solid
    /// that stands here; what has no body, `reach` zero, narrows no way and only stands off it. A lamp narrows none
    /// either, and nothing stands on one.
    pub fn leaves_her_way(&self, at: Vec2, reach: f64) -> bool {
        todo!()
    }

    /// How much of a figure is hidden behind the trees and what stands in the middle, from 0 to 1: the share of
    /// `figure`, how wide and how high somebody is drawn, standing with their feet at `at`, that lies behind those
    /// nearer the viewer. A fountain and a statue hide all their pictures lie over. Read at a point every
    /// `_LOOKED_AT` px.
    pub fn share_hidden(&self, at: Vec2, figure: Vec2) -> f64 {
        todo!()
    }

    /// The walk from `from` to `to` led round what stands here: the points to go by, `to` the last of them. Who
    /// sits gets up to the front of their own bench first, so nobody walks through a back rest. Asked for people
    /// the navigator does not know these things of, since it reads the ground tile by tile and a bench is a third
    /// of a tile deep.
    pub fn way_round_what_stands(&self, from: Vec2, to: Vec2) -> Vec<Vec2> {
        todo!()
    }

    /// Whether `ground` reaches onto the open lawn.
    pub fn is_on_the_open_lawn(&self, ground: Rect) -> bool {
        todo!()
    }
}

/// One thing that stands: the middle of its foot, and what it is, by its name in `ParkThings.FEET`, or `BIN`.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkStanding {
    at: Vec2,
    thing: String,
    /// Which way it faces: a bench by the names of `rows::park_seat::FACES`. None for what faces nowhere.
    way: Option<String>,
}

impl ParkStanding {
    /// Which way somebody sits on it and which picture it has; none for what faces nowhere. A bench's `foot()` is by it.
    pub fn way(&self) -> Option<&str> {
        todo!()
    }

    pub fn new(at: Vec2, thing: &str, way: Option<&str>) -> Self {
        todo!()
    }

    pub fn at(&self) -> Vec2 {
        todo!()
    }

    pub fn thing(&self) -> &str {
        todo!()
    }

    /// The ground its foot stands on.
    pub fn foot(&self) -> Rect {
        todo!()
    }

    /// Whether it is too high for whoever chases her to run over: a fountain, a statue and a slide. He runs between
    /// the swings' legs.
    pub fn stops_a_chaser(&self) -> bool {
        todo!()
    }

    /// The tiles of `grid` its foot covers, as what a day stands covers its own (`GroundShape.tiles_under()`); its
    /// foot is wider than deep.
    pub fn tiles_under(&self, grid: &TileGrid) -> Vec<Cell> {
        todo!()
    }

    /// The ground somebody walks round: its foot, and with it what stands so near that nobody goes between.
    pub fn walked_round(&self) -> Rect {
        todo!()
    }

    /// What it is drawn over.
    pub fn drawn(&self) -> Rect {
        todo!()
    }
}
