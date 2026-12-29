//! The ground a day's routes run through, and which view of her a place is in.
//!
//! Replaces `src/routes/corridor.gd`.

use crate::below::*;

/// The ground today's routes run through, as a question that can be asked about a tile. The words are
/// `docs/CITY.md`, "The words for it"; the tree they are stated against is `RouteTree`.
#[derive(Clone, Debug)]
pub struct Corridor {
    found: FoundCorridor,
    /// The grid the depths of the nodes are of.
    grid: Rc<ReachabilityGrid>,
    /// The sidewalks the routes are walked along (`walked_sidewalks()`), worked out once.
    walked: Vec<WalkedSidewalk>,
    /// The streets of the map, which say what street a tile is on.
    streets: StreetNetwork,
    /// `FoundCorridor::junctions` as a set.
    route_boxes: CellSet,
}

/// What the part `routes` finds of the ground round its routes, as `Corridor::new()` takes it and as a file holds it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct FoundCorridor {
    /// How far each node of the grid is from a route, in steps: 0 on one, `Corridor::DEEP` at the most.
    pub node_depth: Vec<u8>,
    /// How far each street is from a route.
    pub segment_depth: OrderedMap<StreetId, i64>,
    /// Streets between two routes, where a seal is worth most.
    pub gaps: StreetSet,
    /// The junctions of the routes, in the order the tree gives them.
    pub junctions: Vec<Cell>,
    pub home_street: Option<StreetId>,
}

impl Corridor {
    /// How deep a place off the routes is at the most: deeper ones count as this.
    pub const DEEP: i64 = 3;

    /// The corridor of what the part `routes` found, over the grid the routes grew on. An empty `found` gives a corridor
    /// in which every place is away from the routes.
    pub fn new(found: FoundCorridor, grid: Rc<ReachabilityGrid>, map: &CityMap) -> Self {
        let mut corridor = Self {
            route_boxes: found.junctions.iter().copied().collect(),
            streets: map.street_network().clone(),
            walked: Vec::new(),
            found,
            grid,
        };
        corridor.walked = corridor.find_the_walked_sidewalks(map);
        corridor
    }

    /// What was found, for a file.
    pub fn found(&self) -> &FoundCorridor {
        &self.found
    }

    /// The junctions today's routes cross or may cross — `RouteTree.junctions()`, carried here because every
    /// placement decision is stated against a `Corridor` rather than against the tree itself. It names the far end
    /// of every street on the tree, which a route may leave short of; the line rules keep only the boxes a route
    /// cell stands in (`RouteLineGround`), and `_is_beside_the_routes()` asks the whole list.
    pub fn route_junctions(&self) -> &[Cell] {
        &self.found.junctions
    }

    /// The street the routes start in: the one the front door opens onto (`RouteTree.street_it_starts_in()`), none
    /// for an empty tree. The tree does not carry it, since a door is not a route and every branch ends on it; it
    /// is still the first stretch of every route she walks, so the line rule takes it as an arm of her line at its
    /// two junction boxes (`RouteLineRule`). Nothing that counts the day's distinct routes asks it.
    pub fn street_it_starts_in(&self) -> Option<StreetId> {
        self.found.home_street
    }

    /// How many grid steps off the corridor a tile is. Zero is on it, one is the rim, and it counts outwards;
    /// `DEEP` is the answer for ground the day's routes cannot reach at all or for a tile off the lattice entirely.
    /// The cap is what makes this small and it is also the design.
    pub fn depth(&self, tile: Cell) -> i64 {
        match self.street_at(tile) {
            Some(street) => self.depth_of_the_street(street),
            None => self.depth_of_the_cell(tile),
        }
    }

    /// Whether the tree itself runs along this tile's own cell — the question `depth()` deliberately does not
    /// answer for a street tile. `depth()` answers a street tile at the grain of its whole street, because a price
    /// is a fact about ground a player may be anywhere across.
    pub fn carries_a_route(&self, tile: Cell) -> bool {
        self.depth_of_the_cell(tile) == 0
    }

    /// The sidewalks the day's routes are actually walked along, with the geometry the width rule asks about:
    /// `[segment, the band's tile rect, the same rect in world space]`
    /// (`RouteSidewalkRule._leaves_the_routes_sidewalk_open()` asks it of every counted row). Worked out once per
    /// map and kept, since the corridor is the day's.
    pub fn walked_sidewalks(&self) -> &[WalkedSidewalk] {
        &self.walked
    }

    /// Whether a tile is on one of the streets that run between two adjacent strands of the corridor — the single
    /// street a player switches routes through. `RouteTree.gaps()` is what it means and why; this is that question
    /// asked about a tile, which is what a placement is stated in.
    pub fn is_in_a_gap(&self, tile: Cell) -> bool {
        self.street_at(tile)
            .is_some_and(|street| self.found.gaps.has(&street))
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
        if self.depth_of_the_street(segment.key()) == 0 {
            View::OnTheRoute
        } else if self.route_boxes.has(&segment.a()) || self.route_boxes.has(&segment.b()) {
            View::RouteAdjacent
        } else {
            View::OffTheRoute
        }
    }

    /// Which of the three views ground beyond the streets is in: an alley, an open lot's cell or a junction box
    /// (`DayLocations`), by the nearest of its tiles to the routes (`depth()`): on the route where a route runs
    /// over any of them, route-adjacent one grid step off, off the route further. The grid's own grain, which tells
    /// a square's cut the routes take apart from the rest of the same lot.
    pub fn view_of_ground(&self, tiles: CellRect) -> View {
        match tiles.cells().map(|tile| self.depth(tile)).min() {
            Some(0) => View::OnTheRoute,
            Some(1) => View::RouteAdjacent,
            _ => View::OffTheRoute,
        }
    }

    /// The street `tile` is on, none in a junction's box and inside a block.
    pub(crate) fn street_at(&self, tile: Cell) -> Option<StreetId> {
        self.streets.segment_containing(tile).map(Segment::key)
    }

    fn depth_of_the_street(&self, street: StreetId) -> i64 {
        self.found
            .segment_depth
            .get(&street)
            .map_or(Self::DEEP, |depth| (*depth).min(Self::DEEP))
    }

    /// How deep the cell of `tile` is, whatever street it is on; `DEEP` where nobody can stand.
    fn depth_of_the_cell(&self, tile: Cell) -> i64 {
        usize::try_from(self.grid.node_at(tile))
            .ok()
            .and_then(|node| self.found.node_depth.get(node))
            .map_or(Self::DEEP, |depth| i64::from(*depth))
    }

    fn find_the_walked_sidewalks(&self, map: &CityMap) -> Vec<WalkedSidewalk> {
        let mut found = Vec::new();
        for segment in map.street_network().segments() {
            let rect = segment.tile_rect();
            if self.depth(rect.position) != 0 {
                continue;
            }
            let sidewalk = |tiles: CellRect| WalkedSidewalk {
                street: segment.key(),
                tiles,
                ground: map.grid().rect_of(tiles),
            };
            let before = found.len();
            let bands = map.lattice().sidewalk_bands(rect, segment.is_horizontal());
            found.extend(
                bands
                    .into_iter()
                    .filter(|band| band.cells().any(|tile| self.carries_a_route(tile)))
                    .map(sidewalk),
            );
            // A street of the routes with a route on neither sidewalk: no such street is grown, and if one were, the
            // whole of it would have to stay free.
            if found.len() == before {
                found.push(sidewalk(rect));
            }
        }
        found
    }
}

/// A sidewalk the day's routes are walked along: the street, and which of its two sides.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WalkedSidewalk {
    pub street: StreetId,
    /// The tiles of that sidewalk along the street; the whole street where none of its sidewalks carries a route.
    pub tiles: CellRect,
    /// The same ground in the world.
    pub ground: Rect,
}

#[cfg(test)]
mod tests;
