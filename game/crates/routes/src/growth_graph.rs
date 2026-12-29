//! The ground the routes grow on: the city's grid with what no route may take left out.
//!
//! Left out are a carriageway between two junctions but where the lesson walk lets others out by it, the main road but where
//! it is crossed at a junction, the ground and the streets of every open calm area, the ground of a calm area shut today,
//! and the through-alleys. A junction's box is out for none of the first three. **It is a view of the growth's own**: she may walk all of it, and whatever
//! asks whether a place can be reached asks the grid.
//!
//! Replaces `_ways()` and what it asks of `src/routes/route_tree.gd`.

use base::{Cell, CellRect, StreetKind, TileType};
use facts::{CityNow, ReachabilityGrid};
use std::cell::OnceCell;
use std::rc::Rc;

/// A node of the grid, as an index.
pub(crate) type Node = usize;

/// A set of nodes that is asked far more often than it is filled.
pub(crate) type NodeSet = Vec<bool>;

/// What a step of the grid leads onto, as far as it never changes while a tree grows.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Onto {
    /// Ground no search takes.
    Nothing,
    /// A carriageway between two junctions, which a search takes only where the lesson walk lets others out by it.
    TheRoad,
    /// A junction's box, which nothing but shut ground takes out.
    AJunction,
    /// The main road between two junctions.
    TheMainRoad,
    Ground,
}

/// Which part of a street a cell is. A cell is one band of the lattice each way, so all of its tiles are the same.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct CellBand {
    is_a_junction: bool,
    is_the_main_road: bool,
    is_carriageway: bool,
}

/// What is let in beside what every branch may walk. Only the trunk and the spur fall back on it, in this order, and the
/// lesson walk's own branch takes the first, since it is laid ground beside its park.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub(crate) enum LetIn {
    Nothing,
    TheStreetsBesideParks,
    TheMainRoadToo,
}

/// The steps from each node, or onto each: one list a node, all in one row.
#[derive(Debug)]
struct Lists {
    starts: Vec<usize>,
    nodes: Vec<Node>,
}

impl Lists {
    fn of(&self, node: Node) -> &[Node] {
        &self.nodes[self.starts[node]..self.starts[node + 1]]
    }
}

/// The graph as one search walks it.
#[derive(Debug)]
pub(crate) struct Ways {
    from: Lists,
    onto: OnceCell<Lists>,
}

impl Ways {
    /// Where a step from `node` may go. A neighbor is there once for each pair of tiles the two meet at, so that a walk
    /// at random takes a broad way more often than a narrow one.
    pub(crate) fn from(&self, node: Node) -> &[Node] {
        self.from.of(node)
    }

    /// The nodes with a step onto `node`.
    pub(crate) fn onto(&self, node: Node) -> &[Node] {
        self.onto.get_or_init(|| self.turned_round()).of(node)
    }

    fn turned_round(&self) -> Lists {
        let count = self.from.starts.len() - 1;
        let mut starts = vec![0; count + 1];
        for &to in &self.from.nodes {
            starts[to + 1] += 1;
        }
        for node in 0..count {
            starts[node + 1] += starts[node];
        }
        let mut free = starts.clone();
        let mut nodes = vec![0; self.from.nodes.len()];
        for from in 0..count {
            for &to in self.from(from) {
                nodes[free[to]] = from;
                free[to] += 1;
            }
        }
        Lists { starts, nodes }
    }
}

/// The ground a tree grows on, with what is kept off it for now.
pub(crate) struct GrowthGraph {
    grid: Rc<ReachabilityGrid>,
    /// Every step of the grid, in the grid's order: where to, and what that is.
    steps: Vec<(Node, Onto)>,
    step_starts: Vec<usize>,
    /// The street of her door, where every way ends.
    home: NodeSet,
    /// The ground of the open calm areas, which no search is let onto.
    parks: NodeSet,
    /// The streets beside them.
    beside_parks: NodeSet,
    /// The ground of the lesson walk, which no branch after its own may use.
    kept: NodeSet,
    /// The road by which the branches after the lesson walk's own leave it.
    roads_out: NodeSet,
    /// The street a destination stands on, while the spur to it grows: the one beside a park it may always walk.
    destination: NodeSet,
    let_in: LetIn,
    /// None once something above has changed.
    ways: Option<Rc<Ways>>,
}

impl GrowthGraph {
    /// The graph over `grid`, the grid of `city`. `takes_alleys` is the generator's witness alone.
    pub(crate) fn new(
        city: CityNow<'_>,
        grid: Rc<ReachabilityGrid>,
        home: NodeSet,
        takes_alleys: bool,
    ) -> Self {
        let count = grid.node_count() as usize;
        let bands: Vec<CellBand> = (0..count)
            .map(|node| band_of(city, grid.any_tile_of(node as i64)))
            .collect();
        let mut steps = Vec::new();
        let mut step_starts = vec![0];
        for node in 0..count {
            for pair in grid.neighbors(node as i64) {
                let to = pair.neighbor as Node;
                steps.push((to, onto(city, pair.there, bands[to], takes_alleys)));
            }
            step_starts.push(steps.len());
        }
        Self {
            steps,
            step_starts,
            home,
            parks: vec![false; count],
            beside_parks: vec![false; count],
            kept: vec![false; count],
            roads_out: vec![false; count],
            destination: vec![false; count],
            let_in: LetIn::Nothing,
            ways: None,
            grid,
        }
    }

    pub(crate) fn grid(&self) -> &Rc<ReachabilityGrid> {
        &self.grid
    }

    pub(crate) fn node_count(&self) -> usize {
        self.home.len()
    }

    pub(crate) fn node_at(&self, tile: Cell) -> Option<Node> {
        usize::try_from(self.grid.node_at(tile)).ok()
    }

    /// The nodes of the tiles of `rect`, one for each tile that can be walked.
    pub(crate) fn nodes_in(&self, rect: CellRect) -> impl Iterator<Item = Node> {
        rect.cells().filter_map(|tile| self.node_at(tile))
    }

    /// Whether `node` is on the street of her door.
    pub(crate) fn is_home(&self, node: Node) -> bool {
        self.home[node]
    }

    /// Takes the ground of an open calm area out, and the streets beside it.
    pub(crate) fn keep_off_a_park(&mut self, ground: &NodeSet, streets: &[CellRect]) {
        for (node, is_ground) in ground.iter().enumerate() {
            self.parks[node] |= *is_ground;
        }
        for rect in streets {
            for tile in rect.cells() {
                if let Some(node) = self.node_at(tile) {
                    self.beside_parks[node] = true;
                }
            }
        }
        self.ways = None;
    }

    /// Takes the tiles of the lesson walk out for good.
    pub(crate) fn keep_off<'t>(&mut self, tiles: impl Iterator<Item = &'t Cell>) {
        for tile in tiles {
            if let Some(node) = self.node_at(*tile) {
                self.kept[node] = true;
            }
        }
        self.ways = None;
    }

    /// Lets every search walk the road of `tiles` for good, though it lies between two junctions.
    pub(crate) fn let_out_by<'t>(&mut self, tiles: impl Iterator<Item = &'t Cell>) {
        for tile in tiles {
            if let Some(node) = self.node_at(*tile) {
                self.roads_out[node] = true;
            }
        }
        self.ways = None;
    }

    /// Lets the search for the way to a destination walk `streets`, whoever's park they run beside; none ends that.
    pub(crate) fn set_the_destinations_streets(&mut self, streets: &[CellRect]) {
        self.destination.fill(false);
        for rect in streets {
            for tile in rect.cells() {
                if let Some(node) = self.node_at(tile) {
                    self.destination[node] = true;
                }
            }
        }
        self.ways = None;
    }

    pub(crate) fn let_in(&mut self, what: LetIn) {
        if self.let_in != what {
            self.let_in = what;
            self.ways = None;
        }
    }

    /// The graph as it is now, made once and shared until something is taken out or let in.
    pub(crate) fn ways(&mut self) -> Rc<Ways> {
        if let Some(ways) = &self.ways {
            return Rc::clone(ways);
        }
        let mut starts = Vec::with_capacity(self.step_starts.len());
        let mut nodes = Vec::with_capacity(self.steps.len());
        starts.push(0);
        for bounds in self.step_starts.windows(2) {
            let steps = &self.steps[bounds[0]..bounds[1]];
            nodes.extend(
                steps
                    .iter()
                    .filter(|(to, onto)| self.may_be_stepped_on(*to, *onto))
                    .map(|(to, _)| *to),
            );
            starts.push(nodes.len());
        }
        let ways = Rc::new(Ways {
            from: Lists { starts, nodes },
            onto: OnceCell::new(),
        });
        self.ways = Some(Rc::clone(&ways));
        ways
    }

    fn may_be_stepped_on(&self, to: Node, onto: Onto) -> bool {
        if self.kept[to] {
            return false;
        }
        match onto {
            Onto::Nothing => false,
            Onto::TheRoad => self.roads_out[to],
            Onto::AJunction => true,
            Onto::TheMainRoad => {
                self.let_in >= LetIn::TheMainRoadToo && !self.belongs_to_a_park(to)
            }
            Onto::Ground => !self.belongs_to_a_park(to),
        }
    }

    /// Whether `node` is an open calm area's ground, or on a street beside one while those are not let in. The street of
    /// her door is neither.
    fn belongs_to_a_park(&self, node: Node) -> bool {
        if self.home[node] {
            return false;
        }
        self.parks[node]
            || (self.let_in < LetIn::TheStreetsBesideParks
                && self.beside_parks[node]
                && !self.destination[node])
    }
}

/// Which part of a street the cell of `tile` is.
fn band_of(city: CityNow<'_>, tile: Cell) -> CellBand {
    let map = city.map;
    if map.lattice().junction_at(tile) != Cell::new(-1, -1) {
        return CellBand {
            is_a_junction: true,
            is_the_main_road: false,
            is_carriageway: false,
        };
    }
    let is_carriageway = map
        .street_network()
        .segment_containing(tile)
        .is_some_and(|street| {
            let section = street.section(map.lattice());
            let across = if street.is_horizontal() {
                tile.y
            } else {
                tile.x
            };
            section.is_road(section.offset_at(i64::from(across)))
        });
    CellBand {
        is_a_junction: false,
        is_the_main_road: map.main_road_corridor() >= 0
            && map.street_kind_at(true, tile) == StreetKind::Main,
        is_carriageway,
    }
}

/// What a step onto `tile` leads onto. **The tile's own type decides a carriageway and not only its place across the
/// street**: a calm zone painted over the streets between its blocks is grass there, and a precinct is paved from front to
/// front.
fn onto(city: CityNow<'_>, tile: Cell, band: CellBand, takes_alleys: bool) -> Onto {
    if city.today.is_shut(tile) || (!takes_alleys && city.map.is_in_a_through_alley(tile)) {
        return Onto::Nothing;
    }
    if band.is_a_junction {
        return Onto::AJunction;
    }
    if band.is_carriageway && matches!(city.tile_at(tile), TileType::Road | TileType::Crossing) {
        return Onto::TheRoad;
    }
    if band.is_the_main_road {
        Onto::TheMainRoad
    } else {
        Onto::Ground
    }
}

#[cfg(test)]
mod tests;
