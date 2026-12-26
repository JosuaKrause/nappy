//! The day's routes as a finished value: which streets and cells she may take from her door to the calm areas.
//!
//! Replaces `src/routes/route_tree.gd` for what is read of a tree. How it grows is the part `routes`, which hands what it
//! found to `RouteTree::grown()`. Replaces `src/routes/archway_tint_end.gd` as well.

use crate::below::*;

/// The routes to one calm area.
#[derive(Clone, Debug, PartialEq)]
pub struct RouteBranch {
    /// The block that anchors the area.
    pub area: Cell,
    /// One or two routes, each as its cells from the area to the doorstep: the first is the random walk, the second,
    /// where the map allowed one, the shortest way that shares none of its ground.
    pub routes: Vec<Vec<Cell>>,
}

/// What the part `routes` found for a day, as `RouteTree::grown()` takes it and as a file holds it.
#[derive(Clone, Debug, PartialEq)]
pub struct GrownRoutes {
    /// In the order they were grown.
    pub branches: Vec<RouteBranch>,
    /// Each node on the tree, with the node before it on the way from home; -1 for one with none.
    pub parents: OrderedMap<i64, i64>,
    /// Which branches run through a node, by their place in `branches`.
    pub branches_of_node: OrderedMap<i64, Vec<i64>>,
    /// The nodes of the home street, where every branch ends.
    pub home_nodes: Vec<i64>,
    pub home_street: Option<StreetId>,
    /// The streets the tree touches, in the order of `StreetNetwork::segments()`.
    pub streets: Vec<StreetId>,
    /// The ways taken into the tree beside its own branches, in the order taken,
    /// each as its cells from its far end toward the doorstep.
    pub adopted: Vec<Vec<Cell>>,
    /// The tiles of the cells where a route to a park ends and that no route runs through. `RouteTree` tells the
    /// streets of the tree by it, so a cell one area's route ends at and another's walks on over is not among
    /// them. A way of `adopted` that only passes a cell is no such route and leaves it as it was.
    pub end_tiles: CellSet,
}

/// The day's routes.
///
/// Everything asked of them while she walks, `cells_ahead()` and `is_ahead()` above all, is answered from the value
/// alone, so it is a value and no seam.
#[derive(Clone, Debug)]
pub struct RouteTree {
    grown: GrownRoutes,
    grid: Rc<ReachabilityGrid>,
    /// Where the tiles of the map lie.
    tiles: TileGrid,
    /// Her doorstep.
    start: Vec2,
    corridor: Corridor,
    /// The streets the tree runs along, in the order it came onto them.
    touched: StreetSet,
    /// `rim()`, which asks the map.
    rim: Vec<StreetId>,
    plain: ArchwayTintEnd,
}

impl RouteTree {
    /// The routes as the part `routes` found them, over the grid they grew on, with the corridor made for them.
    pub fn grown(
        grown: GrownRoutes,
        grid: Rc<ReachabilityGrid>,
        corridor: Corridor,
        map: &CityMap,
    ) -> Self {
        debug_assert!(
            grown
                .branches
                .iter()
                .flat_map(|branch| &branch.routes)
                .flat_map(|route| route.iter().skip(1))
                .filter(|cell| street_under(map, **cell).is_some())
                .all(|cell| !grown
                    .end_tiles
                    .has(&map.route_cells().rect_of(*cell).position)),
            "a cell of a street that a route runs through is among the end tiles"
        );
        // A node only ended at is told by its cell among the end tiles. On a street that is exact: the whole of a cell
        // there can be walked, so it is one node.
        let runs_through = |node: i64| !grown.end_tiles.has(&grid.any_tile_of(node));
        let mut touched = StreetSet::new();
        let mut run_through = CellSet::new();
        for node in grown.branches_of_node.keys().copied() {
            if runs_through(node) {
                run_through.insert(grid.cell_of(node));
                if let Some(street) = corridor.street_at(grid.any_tile_of(node)) {
                    touched.insert(street);
                }
            }
        }
        Self {
            rim: rim_of(&touched, map),
            plain: ArchwayTintEnd::of(map, &grown.adopted, &run_through),
            touched,
            start: map.doorstep_world_position(),
            tiles: map.grid().clone(),
            grown,
            grid,
            corridor,
        }
    }

    /// What was found, for a file.
    pub fn found(&self) -> &GrownRoutes {
        &self.grown
    }

    /// The ground these routes run through.
    pub fn corridor(&self) -> &Corridor {
        &self.corridor
    }

    /// The branches, in the order they were grown. A branch's index is its colour, which is what the sharing is
    /// recorded in.
    pub fn branches(&self) -> &[RouteBranch] {
        &self.grown.branches
    }

    /// Every cell on the tree, in no particular order — what the dusk map draws.
    pub fn cells(&self) -> Vec<Cell> {
        self.grown
            .branches_of_node
            .keys()
            .map(|node| self.grid.cell_of(*node))
            .collect()
    }

    /// Whether the tree touches the street `key` names — the streets `ClosurePlanner` may not close and
    /// `CityGenerator` may not take for a hard blocker. The tree crosses no open park (R2) and no through-alley,
    /// and the end cell of a route to a courtyard straddles its archway, which is ground with no street to protect.
    /// The witness (`for_the_run()`) may take an alley, and touches no street for that stretch.
    pub fn is_on_the_tree(&self, key: StreetId) -> bool {
        self.touched.has(&key)
    }

    /// Every street the tree runs along, in `StreetNetwork.segments()`' order — `RouteSource`'s question, answered
    /// from `is_on_the_tree()`.
    pub fn streets_on_the_walk(&self) -> &[StreetId] {
        &self.grown.streets
    }

    /// A tree answers for a whole street: a branch that is on it at all walks it end to end, so where along it the
    /// question is asked does not change the answer.
    pub fn walks_the_street(&self, segment: &Segment) -> bool {
        self.is_on_the_tree(segment.key())
    }

    /// An alley that opens onto the tree at either end is the way round a wall, so the walk reaches it though no
    /// branch goes down it; one that touches the tree at neither end would only join two streets off it. The two
    /// streets are the ones its two mouths open onto, across its block.
    pub fn reaches_the_alley(&self, map: &CityMap, rect: CellRect) -> bool {
        let runs_up = rect.size.x < rect.size.y;
        let block = map.block_at(map.grid().rect_of(rect).center());
        let sides = if runs_up {
            [BlockSide::North, BlockSide::South]
        } else {
            [BlockSide::West, BlockSide::East]
        };
        sides.into_iter().any(|side| {
            map.street_network()
                .beside_block(block, side)
                .is_some_and(|street| self.is_on_the_tree(street.key()))
        })
    }

    /// The tiles of the cells the tree carries without running through them: where a route to a park ends, beside
    /// the park's own street (`_through`).
    pub fn end_tiles(&self) -> &CellSet {
        &self.grown.end_tiles
    }

    /// Whether a branch runs along `tile`'s own cell: the cell's node is one the tree carries, which is
    /// `Corridor.carries_a_route()`'s depth zero read without building a corridor.
    pub fn carries_a_route(&self, tile: Cell) -> bool {
        self.grown.branches_of_node.has(&self.grid.node_at(tile))
    }

    /// The street grain, where a tile has a street: every tile of a street the tree runs along, and a tile on no
    /// street (a junction's box, a courtyard's archway) by its own cell — `Corridor.depth()` at zero, the two
    /// halves it answers at — but for the stretch past a courtyard's archway that no route walks, which is left
    /// plain (`ArchwayTintEnd`, a trial).
    /// Old name: `marks_the_kerb_at`.
    pub fn marks_the_curb_at(&self, tile: Cell) -> bool {
        match self.corridor.street_at(tile) {
            Some(street) => self.is_on_the_tree(street) && !self.plain.leaves_plain(street, tile),
            None => self.carries_a_route(tile),
        }
    }

    /// The home street, which the tree is grown from and nothing seals: the home is a notch with one exit, so
    /// sealing it seals her in.
    pub fn street_it_starts_in(&self) -> Option<StreetId> {
        self.grown.home_street
    }

    /// Her doorstep.
    pub fn start(&self) -> Vec2 {
        self.start
    }

    /// Every junction a route passes through, and the junction at each end of every street the tree runs along:
    /// every box a walk along a route might cross, and no promise that it does. A junction is the only place a line
    /// may change from one sidewalk to the other, so a junction whose box is covered is a route cut in a way no
    /// amount of ground on either side can answer, and the day's rules refuse a row the ground that would close one.
    ///
    /// Neither half holds the other: a route can leave a street by a square or a courtyard's archway short of its far
    /// box, and one that crosses a junction from ground on no street passes a box no street of the tree names.
    pub fn junctions(&self) -> Vec<Cell> {
        self.corridor.route_junctions().to_vec()
    }

    /// The streets just outside the corridor: not on the tree, and meeting one that is at a junction. Told by
    /// junctions and not by grid depth, as `gaps()` is, so that every gap is on the rim: a street the tree crosses
    /// at both ends can still lie several steps of the grid from it, where the shorter way there runs through a
    /// park. A wall is placed against streets that meet at a junction.
    pub fn rim(&self) -> Vec<StreetId> {
        self.rim.clone()
    }

    /// How far off the corridor every reachable node is, counted in grid steps. Zero is on the tree; `Corridor` is
    /// what turns this into the byte-a-tile answer placement actually asks.
    pub fn node_depths(&self) -> OrderedMap<i64, i64> {
        let mut found = OrderedMap::new();
        let mut frontier: Vec<i64> = self.grown.branches_of_node.keys().copied().collect();
        for node in &frontier {
            found.insert(*node, 0);
        }
        let mut hop = 0;
        while !frontier.is_empty() {
            hop += 1;
            let mut next = Vec::new();
            for node in frontier {
                for pair in self.grid.neighbors(node) {
                    if !found.has(&pair.neighbor) {
                        found.insert(pair.neighbor, hop);
                        next.push(pair.neighbor);
                    }
                }
            }
            frontier = next;
        }
        found
    }

    /// How far off the corridor every reachable street is, counted in turnings on the graph of junctions. Streets
    /// have this beside `node_depths()` because she can be anywhere across one, on the side a route took or the
    /// other, so a street tile answers at the grain of its whole street and not of its own cell.
    pub fn segment_depths(&self) -> OrderedMap<StreetId, i64> {
        self.corridor.found().segment_depth.clone()
    }

    /// The streets that sit between two adjacent strands of the corridor: one street of the tree crossing each end,
    /// and nothing of the tree on the street itself. What it is for: two strands of corridor running parallel with
    /// one free street between them are one wide route rather than two, so something goes in that street. Directly
    /// adjacent means one street, and that is the whole definition.
    pub fn gaps(&self) -> Vec<StreetId> {
        self.corridor.found().gaps.iter().copied().collect()
    }

    /// Which branches carry `tile`, sorted. Empty for a tile off the tree, which is what makes it meaningful to the
    /// telemetry — *she left one path and entered another* is only sayable because a count could not tell it apart
    /// from *she left the corridor*.
    pub fn branches_on(&self, tile: Cell) -> Vec<i64> {
        let mut found = self
            .grown
            .branches_of_node
            .get(&self.grid.node_at(tile))
            .cloned()
            .unwrap_or_default();
        found.sort_unstable();
        found
    }

    /// Every cell of the tree ahead of `at` along the branch through it, as `cell -> how far she walks down the
    /// route to reach it`, out to `limit` pixels: every route through the cell holding `at`, walked the way that
    /// agrees with `heading`. Empty where `at` is off the tree.
    pub fn cells_ahead(&self, at: Vec2, heading: Vec2, limit: f64) -> OrderedMap<Cell, f64> {
        let mut found = OrderedMap::new();
        let Some(her_cell) = self
            .cell_at(at)
            .filter(|_| self.carries_a_route(self.tiles.tile_at(at)))
        else {
            return found;
        };
        for route in self.grown.branches.iter().flat_map(|branch| &branch.routes) {
            let Some(index) = route.iter().position(|cell| *cell == her_cell) else {
                continue;
            };
            let ahead: Box<dyn Iterator<Item = &Cell>> =
                match self.onward_from(route, index, heading) {
                    Onward::ToTheArea => Box::new(route[..index].iter().rev()),
                    Onward::ToTheDoorstep => Box::new(route[index + 1..].iter()),
                    Onward::Nowhere => continue,
                };
            let mut traveled = 0.0;
            let mut from = at;
            for cell in ahead {
                let middle = self.cell_center(*cell);
                traveled += from.distance_to(middle);
                if traveled > limit {
                    break;
                }
                from = middle;
                if found.get(cell).is_none_or(|before| traveled < *before) {
                    found.insert(*cell, traveled);
                }
            }
        }
        found
    }

    /// Whether `position` is ahead of `at` along the branch through `at`, by any distance. True where the answer
    /// cannot be had (`at` is off the tree), so a place is left alone for a corner cut. Ahead by any distance, not
    /// inside a band. She is walking toward it, so the distance shrinks with every step; asking a band again would
    /// move a place she is about to reach. True when the answer cannot be had.
    pub fn is_ahead(&self, at: Vec2, heading: Vec2, position: Vec2) -> bool {
        let ahead = self.cells_ahead(at, heading, f64::INFINITY);
        ahead.is_empty() || self.cell_at(position).is_some_and(|cell| ahead.has(&cell))
    }

    /// The world centre of a cell `cells_ahead()` names.
    /// Old name: `cell_centre`.
    pub fn cell_center(&self, cell: Cell) -> Vec2 {
        self.grid.middle_of(cell)
    }

    /// The cell that holds `place`, none where nobody can stand.
    fn cell_at(&self, place: Vec2) -> Option<Cell> {
        let node = self.grid.node_at(self.tiles.tile_at(place));
        (node != ReachabilityGrid::NONE).then(|| self.grid.cell_of(node))
    }

    /// Which way along `route` from `index` agrees with `heading`. Asked over the next `ONWARD_LOOKAHEAD` cells each way,
    /// since a route wanders and its next step is as often sideways as onward: read off one cell, the answer would turn
    /// round at every wiggle.
    fn onward_from(&self, route: &[Cell], index: usize, heading: Vec2) -> Onward {
        let here = self.cell_center(route[index]);
        let mut onward = Onward::Nowhere;
        let mut best = f64::NEG_INFINITY;
        for (way, there) in [
            (Onward::ToTheArea, index.saturating_sub(ONWARD_LOOKAHEAD)),
            (
                Onward::ToTheDoorstep,
                (index + ONWARD_LOOKAHEAD).min(route.len() - 1),
            ),
        ] {
            let toward = self.cell_center(route[there]) - here;
            if there == index || toward.length_squared() < 1.0 {
                continue;
            }
            let score = toward.normalized().dot(heading);
            if score > best {
                best = score;
                onward = way;
            }
        }
        onward
    }
}

/// How many cells down a route each way are looked at to tell which way she is going.
const ONWARD_LOOKAHEAD: usize = 8;

/// The way along a route she is heading.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Onward {
    /// A route one cell long has no other cell to go to.
    Nowhere,
    ToTheArea,
    ToTheDoorstep,
}

/// The streets of the city that meet one of `touched` at a junction and are not among them.
fn rim_of(touched: &StreetSet, map: &CityMap) -> Vec<StreetId> {
    let streets = map.street_network();
    let mut found = StreetSet::new();
    for segment in touched.iter().filter_map(|key| streets.by_key(*key)) {
        for junction in [segment.a(), segment.b()] {
            for beside in streets.at_junction(junction) {
                let key = beside.key();
                if !touched.has(&key) && map.has_street(key) {
                    found.insert(key);
                }
            }
        }
    }
    found.iter().copied().collect()
}

/// Where the yellow curb of a street ends short of the street's end: at the archway of the courtyard a route turned in at,
/// where no route walks on. A trial of the old game, carried over; the player judges it by playing.
///
/// The yellow runs from the end of the street the route leaves toward home to the archway's far jamb, on both sidewalks. A
/// way that walks past the jamb keeps the street whole, and two that turn in from the two ends each keep what they need.
#[derive(Clone, Debug, Default)]
struct ArchwayTintEnd {
    plain: OrderedMap<StreetId, PlainStretch>,
}

/// The stretch of a street that is left plain, in tiles along it: from the first to the one behind the last.
#[derive(Clone, Copy, Debug)]
struct PlainStretch {
    runs_across: bool,
    from: i32,
    past: i32,
}

/// The street a way leaves an archway on, and how far along it the yellow has to go for that way.
struct TurnedIn {
    street: StreetId,
    /// Whether the way leaves toward the street's low end.
    goes_low: bool,
    jamb: i32,
    /// The cells it turns in by, which reach a little past the jamb. They are excused for this way alone.
    by: CellSet,
}

impl ArchwayTintEnd {
    /// What the streets of `map` leave plain for `ways`, each from its far end toward the doorstep, and `run_through`, the
    /// cells some way runs through and does not only end at.
    fn of(map: &CityMap, ways: &[Vec<Cell>], run_through: &CellSet) -> Self {
        let archways: Vec<CellRect> = map
            .blocks_with_layouts()
            .into_iter()
            .filter_map(|block| map.layout_of(block))
            .flat_map(|layout| layout.passage_rects())
            .collect();
        let mut needed_from_low: OrderedMap<StreetId, i32> = OrderedMap::new();
        let mut needed_from_high: OrderedMap<StreetId, i32> = OrderedMap::new();
        let mut walked = CellSet::new();
        for way in ways {
            let turned_in = turned_in(map, way, &archways);
            for cell in way {
                if turned_in.as_ref().is_none_or(|turn| !turn.by.has(cell)) {
                    walked.insert(*cell);
                }
            }
            if let Some(turn) = turned_in {
                if turn.goes_low {
                    let jamb = needed_from_low.get_or_insert_with(turn.street, || turn.jamb);
                    *jamb = turn.jamb.max(*jamb);
                } else {
                    let jamb = needed_from_high.get_or_insert_with(turn.street, || turn.jamb);
                    *jamb = turn.jamb.min(*jamb);
                }
            }
        }
        let mut found = Self::default();
        for key in needed_from_low.keys().chain(needed_from_high.keys()) {
            let street = map
                .street_network()
                .by_key(*key)
                .expect("a way is on a street of the network");
            let runs_across = street.is_horizontal();
            let rect = street.tile_rect();
            let from = needed_from_low.get(key).copied();
            let past = needed_from_high.get(key).copied();
            let stretch = PlainStretch {
                runs_across,
                from: from.unwrap_or_else(|| along(runs_across, rect.position)),
                past: past.unwrap_or_else(|| along(runs_across, rect.end())),
            };
            if stretch.from < stretch.past {
                found.plain.insert(*key, stretch);
            }
        }
        for cell in walked.iter().filter(|cell| run_through.has(cell)) {
            let rect = map.route_cells().rect_of(*cell);
            let Some(street) = street_under(map, *cell).map(Segment::key) else {
                continue;
            };
            if found.plain.get(&street).is_some_and(|gap| {
                along(gap.runs_across, rect.end()) > gap.from
                    && along(gap.runs_across, rect.position) < gap.past
            }) {
                found.plain.erase(&street);
            }
        }
        found
    }

    /// Whether `tile`, of the street `key`, lies past where the yellow ends.
    fn leaves_plain(&self, key: StreetId, tile: Cell) -> bool {
        self.plain.get(&key).is_some_and(|gap| {
            let at = along(gap.runs_across, tile);
            gap.from <= at && at < gap.past
        })
    }
}

/// The turn of `way` where it starts in one of `archways` and goes on along the street that archway opens onto. None for a
/// way that ends on that street, which does not say which way it leaves.
fn turned_in(map: &CityMap, way: &[Cell], archways: &[CellRect]) -> Option<TurnedIn> {
    let rect_of = |cell: Cell| map.route_cells().rect_of(cell);
    let start = rect_of(*way.first()?);
    let archway = archways.iter().find(|one| one.intersects(start))?;
    let first = way
        .iter()
        .position(|cell| street_under(map, *cell).is_some())?;
    let segment = street_under(map, way[first])?;
    let is_on_it =
        |cell: &Cell| street_under(map, *cell).is_some_and(|street| street.key() == segment.key());
    let past = first + way[first..].iter().position(|cell| !is_on_it(cell))?;
    let runs_across = segment.is_horizontal();
    let (opens, closes) = (
        along(runs_across, archway.position),
        along(runs_across, archway.end()),
    );
    let by = way[first..past]
        .iter()
        .copied()
        .filter(|cell| {
            let rect = rect_of(*cell);
            along(runs_across, rect.position) < closes && along(runs_across, rect.end()) > opens
        })
        .collect();
    let next = rect_of(way[past]);
    // Twice the middles, so that both stay whole numbers.
    let goes_low = along(runs_across, next.position) * 2 + along(runs_across, next.size)
        < opens * 2 + along(runs_across, archway.size);
    Some(TurnedIn {
        street: segment.key(),
        goes_low,
        jamb: if goes_low { closes } else { opens },
        by,
    })
}

/// The street `cell` is on, none for a junction's box and ground off the streets.
fn street_under(map: &CityMap, cell: Cell) -> Option<&Segment> {
    map.street_network()
        .segment_containing(map.route_cells().rect_of(cell).position)
}

/// The number of `of` along x where `runs_across`, else along y.
fn along(runs_across: bool, of: Cell) -> i32 {
    if runs_across { of.x } else { of.y }
}

#[cfg(test)]
mod tests;
