//! The ground a day's routes run through, and which view of her a place is in.
//!
//! Replaces `src/routes/corridor.gd`.

use crate::below::*;

/// The ground today's routes run through, as a question that can be asked about a tile. The words are
/// `docs/CITY.md`, "The words for it"; the tree they are stated against is `RouteTree`.
#[derive(Clone, Debug, PartialEq)]
pub struct Corridor {
    /// Node id -> how many grid steps off the tree it is, `DEEP` where the grid never reached it from the tree at
    /// all.
    node_depth: Vec<u8>,
    /// Segment key -> how many turnings off the corridor that whole street is.
    segment_depth: OrderedMap<StreetId, i64>,
    /// The streets between two adjacent strands of corridor, as a set.
    gaps: StreetSet,
    /// The junctions today's routes cross.
    junctions: Vec<Cell>,
    /// The street the routes start in, the one the front door opens onto.
    home_street: Option<StreetId>,
}

impl Corridor {
    /// The junctions today's routes cross or may cross — `RouteTree.junctions()`, carried here because every
    /// placement decision is stated against a `Corridor` rather than against the tree itself. It names the far end
    /// of every street on the tree, which a route may leave short of; the line rules keep only the boxes a route
    /// cell stands in (`RouteLineGround`), and `_is_beside_the_routes()` asks the whole list.
    pub fn route_junctions(&self) -> &[Cell] {
        todo!()
    }

    /// The street the routes start in: the one the front door opens onto (`RouteTree.street_it_starts_in()`), none
    /// for an empty tree. The tree does not carry it, since a door is not a route and every branch ends on it; it
    /// is still the first stretch of every route she walks, so the line rule takes it as an arm of her line at its
    /// two junction boxes (`RouteLineRule`). Nothing that counts the day's distinct routes asks it.
    pub fn street_it_starts_in(&self) -> Option<StreetId> {
        todo!()
    }

    /// How many grid steps off the corridor a tile is. Zero is on it, one is the rim, and it counts outwards;
    /// `DEEP` is the answer for ground the day's routes cannot reach at all or for a tile off the lattice entirely.
    /// The cap is what makes this small and it is also the design.
    pub fn depth(&self, tile: Cell) -> i64 {
        todo!()
    }

    /// Whether the tree itself runs along this tile's own cell — the question `depth()` deliberately does not
    /// answer for a street tile. `depth()` answers a street tile at the grain of its whole street, because a price
    /// is a fact about ground a player may be anywhere across.
    pub fn carries_a_route(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The sidewalks the day's routes are actually walked along, with the geometry the width rule asks about:
    /// `[segment, the band's tile rect, the same rect in world space]`
    /// (`RouteSidewalkRule._leaves_the_routes_sidewalk_open()` asks it of every counted row). Worked out once per
    /// map and kept, since the corridor is the day's.
    pub fn walked_sidewalks(&self) -> &[WalkedSidewalk] {
        todo!()
    }

    /// Whether a tile is on one of the streets that run between two adjacent strands of the corridor — the single
    /// street a player switches routes through. `RouteTree.gaps()` is what it means and why; this is that question
    /// asked about a tile, which is what a placement is stated in.
    pub fn is_in_a_gap(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Which of the three views `segment` is in, the one definition every location of the street is told at dawn
    /// (`DayLocations.lay_out()`):  - on the route where a route runs along the street, both its sidewalks — the
    /// street's grain, which the player's example asks for: a restaurant drawn on one side leaves the side across
    /// it a subset to draw from, so the street as a whole is the route's; - route-adjacent where it is beside the
    /// routes (`_is_beside_the_routes()`): off them, one of its two junctions on the list of `route_junctions()`: a
    /// box a route crosses (a junction a cut across a square crosses included) or the far end of a street a route
    /// runs along, which it may leave short of; - off the route everywhere else, and everywhere for a corridor with
    /// no tree.  *Read as, the orchestrator's and open to correction:* the street grain and the junctions such a
    /// cut crosses (forks 1(a) and 1(b) of the placement proposal).
    pub fn view_of(&self, segment: &Segment) -> View {
        todo!()
    }

    /// Which of the three views ground beyond the streets is in: an alley, an open lot's cell or a junction box
    /// (`DayLocations`), by the nearest of its tiles to the routes (`depth()`): on the route where a route runs
    /// over any of them, route-adjacent one grid step off, off the route further. The grid's own grain, which tells
    /// a square's cut the routes take apart from the rest of the same lot.
    pub fn view_of_ground(&self, tiles: CellRect) -> View {
        todo!()
    }
}

/// A sidewalk the day's routes are walked along: the street, and which of its two sides.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WalkedSidewalk {
    pub street: StreetId,
    /// The tiles of that sidewalk along the street.
    pub tiles: CellRect,
    /// Which way is off the street from it.
    pub inward: Cell,
}
