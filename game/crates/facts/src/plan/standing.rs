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
    /// A piece of `piece_shape` with its middle at `at` and its spine along `along`.
    pub fn new(at: Vec2, piece_shape: &GroundShape, along: Vec2) -> Self {
        Self {
            center: at,
            shape: *piece_shape,
            axis: along,
            lane_stays_open: false,
        }
    }

    /// The same piece at the edge of a road whose lane the cars go on driving in: it stops her, takes no tile of
    /// the road and shuts no lane. A row of cones is a few px deep where a car's side passes further out.
    pub fn leaves_its_lane_open(&self) -> Self {
        Self {
            lane_stays_open: true,
            ..self.clone()
        }
    }

    /// Where the piece's middle stands, in world space.
    pub fn center(&self) -> Vec2 {
        self.center
    }

    /// The piece's shape: a disc, a capsule or a rectangle.
    pub fn ground_shape(&self) -> &GroundShape {
        &self.shape
    }

    /// The way the piece's spine lies on the ground (`BodyStance.spine_along()`'s answer, a unit vector).
    pub fn axis(&self) -> Vec2 {
        self.axis
    }

    /// The tiles whose middle the piece covers (`GroundShape.tiles_under()`, which says why the middle is the
    /// rule), the tile its own middle stands on first; none for one that leaves its lane open.
    pub fn tiles(&self, grid: &TileGrid) -> Vec<Cell> {
        if self.lane_stays_open {
            return Vec::new();
        }
        self.shape.tiles_under(grid, self.center, self.axis)
    }

    /// Adds the lanes of the road the piece shuts to the cars to `shut` (`ShutLanes.shut_by()`).
    pub fn shut_lanes(&self, shut: &mut ShutLanes) {
        if !self.lane_stays_open {
            shut.shut_by(&self.shape, self.center, self.axis);
        }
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
        Self {
            age,
            travelled,
            noticed_at,
            behaviors,
        }
    }

    /// The save of an event that arrives `seconds` into its life with nothing else carried: what a plan that starts
    /// over, a warned row and a row the director sends are restored from.
    pub fn aged(seconds: f64) -> Self {
        Self {
            age: seconds,
            ..Self::default()
        }
    }

    /// A copy of this save at another age: a mast is restored at the broadcast clock, not its own age.
    pub fn at_age(&self, seconds: f64) -> Self {
        Self {
            age: seconds,
            ..self.clone()
        }
    }

    /// Seconds into its life.
    pub fn age(&self) -> f64 {
        self.age
    }

    /// Distance covered along its route.
    pub fn travelled(&self) -> f64 {
        self.travelled
    }

    /// Where on its own clock it noticed her, or `INF` for a row that had not.
    pub fn noticed_at(&self) -> f64 {
        self.noticed_at
    }

    /// One behaviour's own state, keyed by its class's global name; empty for one this save does not name.
    pub fn state_of(&self, behavior: &str) -> Option<&Json> {
        self.behaviors.get(&behavior.to_owned())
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
        Self {
            bounds,
            sorts_at,
            may_be_covered,
        }
    }

    pub fn bounds(&self) -> Rect {
        self.bounds
    }

    pub fn sorts_at(&self) -> f64 {
        self.sorts_at
    }

    /// The share of the box that may lie under a vehicle.
    pub fn may_be_covered(&self) -> f64 {
        self.may_be_covered
    }

    /// Whether `vehicle`'s picture hides more of this one than it may: it is drawn after it, and lies over more of
    /// its box than `may_be_covered` of it.
    pub fn is_hidden_by(&self, vehicle: &DrawnBox) -> bool {
        if vehicle.sorts_at <= self.sorts_at || !self.bounds.intersects(vehicle.bounds) {
            return false;
        }
        self.bounds.intersection(vehicle.bounds).area() > self.bounds.area() * self.may_be_covered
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

#[cfg(test)]
mod tests;
