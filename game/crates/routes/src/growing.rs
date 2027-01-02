//! Grows a day's routes: a branch from every calm area worth reaching to the street of her door, the join between
//! that street and the tree, and on the last night a spur to the power station's door.
//!
//! **It is a tree on purpose and no bundle of shortest ways**: ways that share their last stretch give the day places
//! where all have to pass, which every wall and every set piece is placed by. It grows backwards, from each area home. The
//! first way of an area is a walk at random with its loops cut out, so that the route to one park differs from day to day;
//! the second is the shortest one left that shares none of the first one's ground. A second way is an offer: an area with
//! one is an area all the same.
//!
//! **A tree follows from the city's seed, the day, the ground as it is painted and the lesson walk, and from nothing
//! else**: the day's closures are chosen afterwards and off it, and whoever draws the day's map gets the same tree.
//!
//! Replaces the growing half of `src/routes/route_tree.gd`.

use crate::area_bars::AreaBars;
use crate::found_corridor::{self, streets_run_along};
use crate::growth_graph::{GrowthGraph, LetIn, Node, Ways};
use crate::tree_so_far::TreeSoFar;
use base::hash::hash_text;
use base::{Cell, OrderedSet, Random, StreetId, tuning};
use facts::{
    CalmArea, CityNow, Corridor, FoundCorridor, GrownRoutes, ReachabilityGrid, RouteBranch,
    RouteTree, Segment, TutorialRoute,
};
use std::rc::Rc;

/// The day the run's reference tree is grown under. No day is played under it.
const REFERENCE_DAY: i64 = 0;

/// A walk at random that has taken so many steps gives way to the shortest way from where it began. **It is a number of
/// the game and no guard against a rare case**: walks of ordinary days give way here, and with another number most
/// cities would have other routes.
const LONGEST_WALK: i64 = 20_000;

/// One example of a way to everywhere calm, with nothing shut: what the generator places its lasting barriers off,
/// so that none of them cuts an area off. No day is planned on it.
///
/// **Its routes run up to and along the parks and may take an alley**, unlike a day's: it is a witness of what can be
/// reached, and one grown by a day's rules would move every barrier of every city.
pub fn routes_for_the_run(city: CityNow<'_>) -> RouteTree {
    grow(
        city,
        REFERENCE_DAY,
        None,
        true,
        draws_of(city, REFERENCE_DAY),
    )
}

/// The routes of `day` on the ground as `city` has it, before its closures are chosen. `tutorial` is the walk of a
/// lesson day: its park's branch is that walk, and no other branch uses the walk's ground past its first street.
pub fn routes_for_day(city: CityNow<'_>, day: i64, tutorial: Option<&TutorialRoute>) -> RouteTree {
    grow(city, day, tutorial, false, draws_of(city, day))
}

/// The stream of the routes alone, so that whoever draws a day's map later gets the tree the day was planned on.
fn draws_of(city: CityNow<'_>, day: i64) -> Random {
    let seed = city.map.city_seed();
    Random::new(hash_text(&format!("routes:{seed}:{day}")))
}

fn grow(
    city: CityNow<'_>,
    day: i64,
    tutorial: Option<&TutorialRoute>,
    is_the_witness: bool,
    mut draws: Random,
) -> RouteTree {
    let map = city.map;
    let door = map.grid().tile_at(map.doorstep_world_position());
    let home = map.street_network().segment_containing(door);
    // Without the posts of a precinct: they stand in her way and not in a route's.
    let grid = city.ground_grid();
    let areas = growable_areas(city);
    let (Some(home), false) = (home, areas.is_empty()) else {
        return nothing_grown(city, home, grid);
    };
    let mut growing = Growing::new(city, home, areas, grid, is_the_witness);
    let taught = tutorial.and_then(|walk| growing.grow_the_lesson_walk(walk));
    for area in growing.in_a_rolled_order(&mut draws) {
        if Some(area) != taught {
            growing.grow_a_branch(area, &mut draws);
        }
    }
    growing.grow_the_trunk();
    if day == tuning::POWER_STATION_DAY && map.has_power_station() {
        growing.grow_a_spur_to(&map.rect_tiles(map.power_station_door_tiles()));
    }
    growing.finish(home.key())
}

/// The calm areas a branch may grow to: not those shut today. One of those stays calm ground, which whatever keeps calm in
/// reach counts, and is no place the day sends her.
fn growable_areas(city: CityNow<'_>) -> Vec<CalmArea> {
    let mut areas = city.calm_areas();
    areas.retain(|area| !city.today.shut_calm().contains(&area.block));
    areas
}

/// The tree of a city with no street at her door or no calm area to reach.
fn nothing_grown(
    city: CityNow<'_>,
    home: Option<&Segment>,
    grid: Rc<ReachabilityGrid>,
) -> RouteTree {
    let grown = GrownRoutes {
        branches: Vec::new(),
        parents: Default::default(),
        branches_of_node: Default::default(),
        home_nodes: Vec::new(),
        home_street: home.map(Segment::key),
        streets: Vec::new(),
        adopted: Vec::new(),
        end_tiles: Default::default(),
    };
    let corridor = Corridor::new(FoundCorridor::default(), Rc::clone(&grid), city.map);
    RouteTree::grown(grown, grid, corridor, city.map)
}

/// A tree while it grows.
struct Growing<'a> {
    city: CityNow<'a>,
    graph: GrowthGraph,
    tree: TreeSoFar,
    areas: Vec<CalmArea>,
    /// What a way to each area may not step on, in the order of `areas`; none for any of the witness's.
    bars: Option<Vec<AreaBars>>,
    branches: Vec<RouteBranch>,
}

impl<'a> Growing<'a> {
    fn new(
        city: CityNow<'a>,
        home: &Segment,
        areas: Vec<CalmArea>,
        grid: Rc<ReachabilityGrid>,
        is_the_witness: bool,
    ) -> Self {
        let mut home_nodes: Vec<Node> = Vec::new();
        for tile in home.tile_rect().cells() {
            if let Ok(node) = Node::try_from(grid.node_at(tile))
                && !home_nodes.contains(&node)
            {
                home_nodes.push(node);
            }
        }
        let count = grid.node_count() as usize;
        let mut is_home = vec![false; count];
        for &node in &home_nodes {
            is_home[node] = true;
        }
        let mut graph = GrowthGraph::new(city, grid, is_home, is_the_witness);
        let bars = (!is_the_witness).then(|| {
            let bars: Vec<AreaBars> = areas
                .iter()
                .map(|area| AreaBars::of(city, area, &graph))
                .collect();
            for of in &bars {
                graph.keep_off_a_park(of.ground(), &of.streets_beside(city));
            }
            bars
        });
        Self {
            tree: TreeSoFar::new(count, &home_nodes),
            city,
            graph,
            areas,
            bars,
            branches: Vec::new(),
        }
    }

    /// The areas in the order they grow in. Whose way gets home first is whose the shared stretch is, so it is drawn
    /// anew each day.
    fn in_a_rolled_order(&self, draws: &mut Random) -> Vec<usize> {
        let mut order: Vec<usize> = (0..self.areas.len()).collect();
        for last in (1..order.len()).rev() {
            order.swap(last, draws.randi_range(0, last as i64) as usize);
        }
        order
    }

    /// One area's branch: the walk at random, then the shortest way of what is left. An area without a way home is not
    /// on today's tree, and neither is one that lies on the street of her door, which she reaches without walking.
    fn grow_a_branch(&mut self, area: usize, draws: &mut Random) {
        let ways = self.graph.ways();
        if let Some(bars) = &mut self.bars {
            bars[area].find_who_gets_home(&self.graph, self.tree.home_nodes(), &ways);
        }
        let starts = self.starts_of(area, &ways);
        if starts.is_empty() {
            return;
        }
        let color = self.branches.len();
        let probe = self.probe(area, color, &ways);
        let first = probe.walk_home(&starts, draws);
        if self.is_no_route(&first) {
            return;
        }
        let mut routes = vec![self.adopt_a_route(&first, color)];
        let second = self.probe(area, color, &ways).shortest_home(&starts);
        if !self.is_no_route(&second) {
            routes.push(self.adopt_a_route(&second, color));
        }
        self.branches.push(RouteBranch {
            area: self.areas[area].block,
            routes,
        });
    }

    fn probe<'s>(&'s self, area: usize, color: usize, ways: &'s Ways) -> Probe<'s> {
        Probe {
            graph: &self.graph,
            tree: &self.tree,
            ways,
            bars: self.bars.as_ref().map(|bars| &bars[area]),
            color,
        }
    }

    /// `way` as a route to a calm area. The witness's is run through to its last cell.
    fn adopt_a_route(&mut self, way: &[Node], color: usize) -> Vec<Cell> {
        let ends_at_the_area = self.bars.is_some();
        self.tree
            .adopt(self.graph.grid(), way, color, ends_at_the_area)
    }

    fn is_no_route(&self, way: &[Node]) -> bool {
        match way {
            [] => true,
            [only] => self.graph.is_home(*only),
            _ => false,
        }
    }

    /// The nodes that touch the area, each once: a park's whole edge, and where the archway of a courtyard comes out.
    fn touching(&self, area: usize) -> Vec<Node> {
        let mut found: Vec<Node> = Vec::new();
        let Some(edge) = self.city.map.calm_edge(self.areas[area].block) else {
            return found;
        };
        let takes_alleys = self.bars.is_none();
        for tile in edge.frontage() {
            if let Some(node) = self.graph.node_at(*tile)
                && (takes_alleys || !self.city.map.is_in_a_through_alley(*tile))
                && !found.contains(&node)
            {
                found.push(node);
            }
        }
        found
    }

    /// Where a way to the area may start: of the nodes that touch it, those with a step that leads away from it. Of a park's,
    /// that is the first cell of a sidewalk on either side of a corner, and never one in the middle of a street.
    fn starts_of(&self, area: usize, ways: &Ways) -> Vec<Node> {
        let mut starts = self.touching(area);
        if let Some(bars) = &self.bars {
            starts.retain(|node| ways.from(*node).iter().any(|to| bars[area].leads_away(*to)));
        }
        starts
    }

    /// The branch of the lesson walk's park, which is the walk itself: the shortest way from the park along the ground of her
    /// line, which runs down the lesson streets in order because it has no other. Then the walk's ground is out for every other
    /// branch, so that none joins it past its first street or crosses the mouth of a side street that is sealed. Gives the
    /// park's area; none where it is not among today's or has no way along the line, and it then grows like any other.
    fn grow_the_lesson_walk(&mut self, walk: &TutorialRoute) -> Option<usize> {
        let area = self
            .areas
            .iter()
            .position(|area| area.block == walk.park_block())?;
        self.graph.let_in(LetIn::TheStreetsBesideParks);
        let way = self.way_along(area, walk);
        self.graph.let_in(LetIn::Nothing);
        let way = way?;
        let color = self.branches.len();
        let route = self.tree.adopt(self.graph.grid(), &way, color, true);
        self.branches.push(RouteBranch {
            area: self.areas[area].block,
            routes: vec![route],
        });
        self.graph.keep_off(walk.kept_ground().iter());
        self.graph.let_out_by(walk.roads_out().iter());
        Some(area)
    }

    fn way_along(&mut self, area: usize, walk: &TutorialRoute) -> Option<Vec<Node>> {
        let line = walk.line_ground();
        let is_on_the_line =
            |graph: &GrowthGraph, node: Node| line.has(&graph.grid().any_tile_of(node as i64));
        let ways = self.graph.ways();
        let mut search = Search::over(self.graph.node_count());
        for node in self.touching(area) {
            if is_on_the_line(&self.graph, node) {
                search.start_at(node);
            }
        }
        while let Some(node) = search.next() {
            for &to in ways.from(node) {
                if self.graph.is_home(to) {
                    let mut way = search.way_to(node);
                    way.push(to);
                    return Some(way);
                }
                if is_on_the_line(&self.graph, to) {
                    search.reach(to, node);
                }
            }
        }
        None
    }

    /// Joins the street of her door to the tree by the shortest way there is, whichever way the branches came home: on a day
    /// on which they all came along the main road, that road would else be her only way out. Nothing where nothing grew.
    fn grow_the_trunk(&mut self) {
        if self.tree.is_empty() {
            return;
        }
        let home = self.tree.home_nodes().to_vec();
        if let Some(mut way) = self.shortest_to_the_tree(&home, true) {
            way.reverse();
            self.adopt_beside_the_branches(&way, way[0]);
        }
    }

    /// Joins the power station's door, which the last night sends her to, to the tree, from whichever of `tiles` is nearest.
    /// It draws nothing, so the rest of the night's routes are what they would be without it. Nothing where the tree is there
    /// already, or where no way is found.
    fn grow_a_spur_to(&mut self, tiles: &[Cell]) {
        if self.tree.is_empty() {
            return;
        }
        let starts: Vec<Node> = tiles
            .iter()
            .filter_map(|tile| self.graph.node_at(*tile))
            .filter(|node| !self.graph.is_home(*node))
            .collect();
        let network = self.city.map.street_network();
        let streets: Vec<_> = tiles
            .iter()
            .filter_map(|tile| network.segment_containing(*tile))
            .map(Segment::tile_rect)
            .collect();
        self.graph.set_the_destinations_streets(&streets);
        let way = self.shortest_to_the_tree(&starts, false);
        self.graph.set_the_destinations_streets(&[]);
        if let Some(way) = way
            && let [_, .., last] = way[..]
        {
            self.adopt_beside_the_branches(&way, last);
        }
    }

    /// Takes in a way that is no branch's, under the first color of the node `met` where it comes onto the tree.
    fn adopt_beside_the_branches(&mut self, way: &[Node], met: Node) {
        let color = self.tree.lowest_color_of(met);
        self.tree.adopt(self.graph.grid(), way, color, false);
    }

    /// The shortest way from one of `starts` to the tree: on the ground every branch grows on, then with the streets beside
    /// parks, and only then along the main road, which a route never follows where there is another way.
    ///
    /// **Not `through_home`, it keeps off the street of her door**: a way across that street would give one of its nodes a next
    /// node on the way home, and the way home would run in a circle.
    fn shortest_to_the_tree(&mut self, starts: &[Node], through_home: bool) -> Option<Vec<Node>> {
        let mut found = None;
        for what in [
            LetIn::Nothing,
            LetIn::TheStreetsBesideParks,
            LetIn::TheMainRoadToo,
        ] {
            self.graph.let_in(what);
            let ways = self.graph.ways();
            found = self.search_the_tree(starts, &ways, through_home);
            if found.is_some() {
                break;
            }
        }
        self.graph.let_in(LetIn::Nothing);
        found
    }

    fn search_the_tree(
        &self,
        starts: &[Node],
        ways: &Ways,
        through_home: bool,
    ) -> Option<Vec<Node>> {
        let mut search = Search::over(self.graph.node_count());
        for &node in starts {
            search.start_at(node);
        }
        while let Some(node) = search.next() {
            if self.tree.is_on_it(node) {
                return Some(search.way_to(node));
            }
            for &to in ways.from(node) {
                if through_home || !self.graph.is_home(to) {
                    search.reach(to, node);
                }
            }
        }
        None
    }

    /// The finished value, with the ground round it measured.
    fn finish(self, home_street: StreetId) -> RouteTree {
        let map = self.city.map;
        let grid = Rc::clone(self.graph.grid());
        let along = streets_run_along(map, &grid, &self.tree);
        let beside_parks: OrderedSet<StreetId> = self
            .bars
            .iter()
            .flatten()
            .flat_map(|bars| bars.street_keys().iter().copied())
            .collect();
        let found = found_corridor::measure(
            self.city,
            &grid,
            &self.tree,
            &along,
            &beside_parks,
            home_street,
        );
        let end_tiles = self
            .tree
            .nodes()
            .filter(|node| !self.tree.is_run_through(*node))
            .flat_map(|node| map.route_cells().rect_of(grid.cell_of(node as i64)).cells())
            .collect();
        let streets = map
            .street_network()
            .segments()
            .iter()
            .map(Segment::key)
            .filter(|key| along.has(key))
            .collect();
        let parts = self.tree.into_parts();
        let grown = GrownRoutes {
            branches: self.branches,
            parents: parts.parents,
            branches_of_node: parts.branches_of_node,
            home_nodes: parts.home_nodes,
            home_street: Some(home_street),
            streets,
            adopted: parts.adopted,
            end_tiles,
        };
        let corridor = Corridor::new(found, Rc::clone(&grid), map);
        RouteTree::grown(grown, grid, corridor, map)
    }
}

/// One look for a way from an area home.
struct Probe<'s> {
    graph: &'s GrowthGraph,
    tree: &'s TreeSoFar,
    ways: &'s Ways,
    bars: Option<&'s AreaBars>,
    color: usize,
}

impl Probe<'_> {
    /// A walk at random from one of `starts` until it is home or meets a way of another color, each loop cut out as it closes
    /// (Wilson's way to grow a tree). Empty where it comes to a node with no step.
    ///
    /// **It does not drift toward home**: that is a shortest way with some noise on it, and such ways share nothing.
    fn walk_home(&self, starts: &[Node], draws: &mut Random) -> Vec<Node> {
        let start = starts[draws.randi_range(0, starts.len() as i64 - 1) as usize];
        let mut way = vec![start];
        let mut place_of: Vec<Option<usize>> = vec![None; self.graph.node_count()];
        place_of[start] = Some(0);
        let mut at = start;
        let mut steps = 0;
        while !self.may_end(at, &way) {
            let is_first = way.len() == 1;
            let count = self.steps_from(at, is_first).count();
            if count == 0 {
                return Vec::new();
            }
            steps += 1;
            if steps > LONGEST_WALK {
                return self.shortest_home(&[start]);
            }
            let drawn = draws.randi_range(0, count as i64 - 1) as usize;
            at = self
                .steps_from(at, is_first)
                .nth(drawn)
                .expect("the draw is among the steps just counted");
            if let Some(place) = place_of[at] {
                for cut in way.drain(place + 1..) {
                    place_of[cut] = None;
                }
            } else {
                place_of[at] = Some(way.len());
                way.push(at);
            }
        }
        way
    }

    /// The shortest way from one of `starts` home, or to a way of another color, over no ground of this color. Empty where there
    /// is none. A start the first way stands on is no start of the second.
    fn shortest_home(&self, starts: &[Node]) -> Vec<Node> {
        let mut search = Search::over(self.graph.node_count());
        for &node in starts {
            if !self.tree.carries(node, self.color) {
                search.start_at(node);
            }
        }
        while let Some(node) = search.next() {
            if self.tree.may_end_at(node, self.color) {
                let way = search.way_to(node);
                if self.may_end(node, &way) {
                    return way;
                }
            }
            for to in self.steps_from(node, search.is_a_start(node)) {
                if !self.tree.carries(to, self.color) {
                    search.reach(to, node);
                }
            }
        }
        Vec::new()
    }

    fn steps_from(&self, node: Node, is_first: bool) -> impl Iterator<Item = Node> {
        self.ways
            .from(node)
            .iter()
            .copied()
            .filter(move |to| match self.bars {
                Some(bars) => bars.allows(self.graph, node, *to, is_first),
                None => true,
            })
    }

    /// Whether `way` may end at `node`, its last: home, or at a way of another color that does not lead it back to its own area.
    fn may_end(&self, node: Node, way: &[Node]) -> bool {
        self.tree.may_end_at(node, self.color)
            && (self.graph.is_home(node)
                || self.bars.is_none_or(|bars| {
                    bars.is_clear(way.iter().copied(), self.tree.way_home_from(node))
                }))
    }
}

/// A search in widening rings, which finds the shortest way.
struct Search {
    /// Which node each was reached from; a start from itself.
    from: Vec<Option<Node>>,
    queue: Vec<Node>,
    head: usize,
}

impl Search {
    fn over(count: usize) -> Self {
        Self {
            from: vec![None; count],
            queue: Vec::new(),
            head: 0,
        }
    }

    fn start_at(&mut self, node: Node) {
        self.reach(node, node);
    }

    /// Reaches `node` from `from`, unless it was reached before.
    fn reach(&mut self, node: Node, from: Node) {
        if self.from[node].is_none() {
            self.from[node] = Some(from);
            self.queue.push(node);
        }
    }

    fn is_a_start(&self, node: Node) -> bool {
        self.from[node] == Some(node)
    }

    fn next(&mut self) -> Option<Node> {
        let node = self.queue.get(self.head).copied();
        self.head += 1;
        node
    }

    /// The way to `node` from the start it was reached from.
    fn way_to(&self, node: Node) -> Vec<Node> {
        let mut way: Vec<Node> =
            std::iter::successors(Some(node), |at| self.from[*at].filter(|from| from != at))
                .collect();
        way.reverse();
        way
    }
}

#[cfg(test)]
mod tests;
