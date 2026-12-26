//! Replaces `src/city/fixture.gd`.

use base::{Cell, GroundShape, Rect, StreetId, StreetSide, Vec2};

/// What a fixture is. `STREET_TREE` is a tree standing in a pit at the curb (`StreetTrees`); a park's own trees
/// are not fixtures, since they are laid anew with the block's dressing. `STREET_LAMP` is a street lamp at a
/// crossing and `SIDE_LAMP` the same lamp along a side; `TRAFFIC_LIGHT` is a head at the main road and
/// `WALK_LIGHT` a light for people on foot there. The rest stand in a spot (`StreetSpots`): `HYDRANT` with its
/// two posts, `RELAY_BOX` the mailbox with no slot, `NEWS_BOXES` three boxes in a row, `BIKE_STAND` an empty
/// bicycle stand and `BICYCLE` one with a bicycle. What each is, and which the game lays, is `FixtureKinds`'.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    StreetTree,
    StreetLamp,
    SideLamp,
    TrafficLight,
    WalkLight,
    Hydrant,
    Mailbox,
    RelayBox,
    NewsBoxes,
    BikeStand,
    Bicycle,
    Bin,
}

/// One of the city's fixtures, standing in one place for the whole run: what it is, where it stands, and the
/// ground round it the day is refused. A value the thing's placer fills in once and nobody writes again; the
/// one object that holds every one of them is the map's (`CityFixtures`, `WorldMap::fixtures()`), and it is
/// asked there.
#[derive(Clone, Debug)]
pub struct Fixture {
    kind: Kind,
    place: Vec2,
    tile: Cell,
    street: StreetId,
    /// Whether it stands on a street at all: false for a thing in a crossing (`in_a_crossing()`), whose
    /// `_street` nobody may read. Starts as `true`.
    is_on_a_street: bool,
    refused_extent: Vec2,
    /// Starts as `Cell::ZERO`.
    faces: Cell,
    /// The ground its foot covers, in px: an empty rect for a street tree, whose whole ground is refused by
    /// tiles. Starts as `Rect::new()`.
    foot: Rect,
    /// The ground its picture covers behind it (`hides()`). Starts as `Rect::new()`.
    hides: Rect,
    /// Its body, `None` for a thing she walks through (`body()`).
    body: Option<GroundShape>,
    /// The side it stands on, `None` for a street tree and for a thing in a crossing.
    side: Option<StreetSide>,
}

impl Fixture {
    /// A fixture on the street `on_street`. One in a crossing is `in_a_crossing()`'s.
    pub fn new(
        of_kind: Kind,
        at: Vec2,
        on_tile: Cell,
        on_street: StreetId,
        refusing: Vec2,
    ) -> Self {
        todo!()
    }

    /// **A fixture in a junction's box, which belongs to no street**, turned toward `facing` (`faces()`) and
    /// refusing the day the one tile it stands on.
    pub fn in_a_crossing(of_kind: Kind, at: Vec2, on_tile: Cell, facing: Cell) -> Self {
        todo!()
    }

    /// **A fixture on one side of a street**, its foot covering `foot`, turned toward `facing`. One with a body
    /// refuses the day every tile its foot touches, and any other the tile it stands on.
    pub fn on_a_side(of_kind: Kind, foot_ground: Rect, side: &StreetSide, facing: Cell) -> Self {
        todo!()
    }

    pub fn kind(&self) -> Kind {
        self.kind.clone()
    }

    /// The world point it stands at, where its feet are drawn.
    pub fn place(&self) -> Vec2 {
        self.place
    }

    /// The tile it stands on.
    pub fn tile(&self) -> Cell {
        self.tile
    }

    /// Whether it stands on a street. False for one in a junction's box, which is no street's ground.
    pub fn is_on_a_street(&self) -> bool {
        self.is_on_a_street
    }

    /// Whether it stands on the street `key`; false for every street where it stands in a junction's box.
    pub fn is_on(&self, key: StreetId) -> bool {
        todo!()
    }

    /// The key of the street it stands on (`StreetNetwork::Segment::key()`). Asked only of one that stands on a
    /// street (`is_on_a_street()`): a thing in a junction's box has no key to give.
    pub fn street(&self) -> StreetId {
        todo!()
    }

    /// Which way it is turned, as a step on the grid: the side of its foot a lamp's arm reaches out to. Zero
    /// for a thing that has no front, a tree.
    pub fn faces(&self) -> Cell {
        self.faces
    }

    /// How far from its place the ground goes that the day is refused, in px, to either side (`x`) and up and
    /// down (`y`): as far as the widest crown's ground shape for a street tree. Zero refuses the one tile it
    /// stands on.
    pub fn refused_extent(&self) -> Vec2 {
        self.refused_extent
    }

    /// The ground its foot covers, in px: an empty rect for a street tree, whose whole ground is refused by
    /// tiles (`refused_extent()`).
    pub fn foot(&self) -> Rect {
        self.foot.clone()
    }

    /// **Its body, or `None` for a thing she walks through**: its foot as drawn, rounded at its two ends so
    /// that she slides off it, lying along `lies_along()` with its middle at `place()`.
    pub fn body(&self) -> Option<GroundShape> {
        self.body.clone()
    }

    /// The way its foot is longer, along which its body lies.
    pub fn lies_along(&self) -> Vec2 {
        todo!()
    }

    /// The ground its picture covers behind it, up the screen from its foot, where nothing that stands still is
    /// put: an empty rect for a thing low or thin enough to hide nobody.
    pub fn hides(&self) -> Rect {
        self.hides.clone()
    }

    /// The side of the street it stands on, `None` for a street tree and for a thing in a crossing.
    pub fn side(&self) -> Option<&StreetSide> {
        self.side.as_ref()
    }
}
