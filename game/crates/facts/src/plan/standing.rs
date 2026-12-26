//! A piece of a body that stands, what an event saves of itself while it is out of the world, and a picture's box beside a vehicle's.
//!
//! Replaces `src/events/model/standing_piece.gd`, `src/events/model/event_save.gd`, `src/events/model/drawn_boxes.gd`.

use crate::below::*;

/// One solid piece of a body where it stands on the map: its middle in world space, its ground shape (a disc, a
/// capsule or a rectangle) and the axis its spine lies along. What `BodyStance.pieces()` and
/// `BodyStance.pieces_at()` answer, so the walk's ground, the map's record of standing bodies, the route rig and a
/// live body's footprint all read one layout of a body's pieces.
#[derive(Clone, Debug, PartialEq)]
pub struct StandingPiece {
    center: Vec2,
    shape: GroundShape,
    axis: Vec2,
    /// Whether it stands at the edge of a lane the cars go on driving past it in (`leaves_its_lane_open()`).
    lane_stays_open: bool,
}

impl StandingPiece {
    /// `tile_grid` is where the tiles lie on the map the piece stands on (`WorldMap.grid()`).
    pub fn new(at: Vec2, piece_shape: &GroundShape, along: Vec2, tile_grid: &TileGrid) -> Self {
        todo!()
    }

    /// The same piece at the edge of a road whose lane the cars go on driving in: it stops her, takes no tile of
    /// the road and shuts no lane. A row of cones is a few px deep where a car's side passes further out.
    pub fn leaves_its_lane_open(&self) -> Self {
        todo!()
    }

    /// Where the piece's middle stands, in world space.
    pub fn center(&self) -> Vec2 {
        todo!()
    }

    /// The piece's shape: a disc, a capsule or a rectangle.
    pub fn ground_shape(&self) -> &GroundShape {
        todo!()
    }

    /// The way the piece's spine lies on the ground (`BodyStance.spine_along()`'s answer, a unit vector).
    pub fn axis(&self) -> Vec2 {
        todo!()
    }

    /// The tiles whose middle the piece covers (`GroundShape.tiles_under()`, which says why the middle is the
    /// rule), the tile its own middle stands on first; none for one that leaves its lane open.
    pub fn tiles(&self, grid: &TileGrid) -> Vec<Cell> {
        todo!()
    }

    /// Adds the lanes of the road the piece shuts to the cars to `shut` (`ShutLanes.shut_by()`).
    pub fn shut_lanes(&self, grid: &TileGrid, shut: &mut ShutLanes) {
        todo!()
    }
}

/// What a live event was in the middle of when it left the world, carried by its plan until it comes back: how far
/// along its life it had got, how far along its route, where on its clock it noticed her, and each behaviour's own
/// state. Never changed once made; `EventInstance.save()` makes it and a stream-in hands it to
/// `EventInstance.restore()`.
#[derive(Clone, Debug, PartialEq)]
pub struct EventSave {
    /// Seconds into its life.
    age: f64,
    /// Distance covered along its route.
    travelled: f64,
    /// Where on its own clock it noticed her, or `INF` for a row that had not.
    noticed_at: f64,
    /// Each behaviour's own state, keyed by the behaviour's global class name, with no entry for a behaviour that
    /// has nothing to carry.
    behaviors: OrderedMap<String, Json>,
}

impl EventSave {
    /// The old default of `age`: `0.0`.
    /// The old default of `travelled`: `0.0`.
    /// The old default of `noticed_at`: `INF`.
    /// The old default of `behaviors`: `{}`.
    pub fn new(
        age: f64,
        travelled: f64,
        noticed_at: f64,
        behaviors: OrderedMap<String, Json>,
    ) -> Self {
        todo!()
    }

    /// The save of an event that arrives `seconds` into its life with nothing else carried: what a plan that starts
    /// over, a warned row and a row the director sends are restored from.
    pub fn aged(seconds: f64) -> Self {
        todo!()
    }

    /// A copy of this save at another age: a mast is restored at the broadcast clock, not its own age.
    pub fn at_age(&self, seconds: f64) -> Self {
        todo!()
    }

    /// Seconds into its life.
    pub fn age(&self) -> f64 {
        todo!()
    }

    /// Distance covered along its route.
    pub fn travelled(&self) -> f64 {
        todo!()
    }

    /// Where on its own clock it noticed her, or `INF` for a row that had not.
    pub fn noticed_at(&self) -> f64 {
        todo!()
    }

    /// One behaviour's own state, keyed by its class's global name; empty for one this save does not name.
    pub fn state_of(&self, behavior: &str) -> Option<&Json> {
        todo!()
    }
}

/// A box on the screen and how far down it its picture is drawn from: what stands further down the screen is drawn
/// over what stands further up (the draw order is each node's own place).
#[derive(Clone, Debug, PartialEq)]
pub struct DrawnBox {
    bounds: Rect,
    sorts_at: f64,
    may_be_covered: f64,
}

impl DrawnBox {
    /// Handed its box, the place down the screen it is drawn at, and the share of the box that may lie under a
    /// vehicle.
    /// The old default of `may_be_covered`: `0.0`.
    pub fn new(bounds: Rect, sorts_at: f64, may_be_covered: f64) -> Self {
        todo!()
    }

    pub fn bounds(&self) -> Rect {
        todo!()
    }

    pub fn sorts_at(&self) -> f64 {
        todo!()
    }

    /// Whether `vehicle`'s picture hides more of this one than it may: it is drawn after it, and lies over more of
    /// its box than `may_be_covered` of it.
    pub fn is_hidden_by(&self, vehicle: &DrawnBox) -> bool {
        todo!()
    }
}

/// An event fresh in the world: no age, nothing traveled, and she not noticed yet (`noticed_at` is infinite).
impl Default for EventSave {
    fn default() -> Self {
        Self {
            age: 0.0,
            travelled: 0.0,
            noticed_at: f64::INFINITY,
            behaviors: OrderedMap::new(),
        }
    }
}
