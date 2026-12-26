//! `route_tree.gd`: _for, _grow_into, a branch, the bars, the walk, adopt, the depths, the tree.
use base::{
    Cell, CellRect, OrderedMap, OrderedSet, Random, StreetId, StreetKind, TileType, hash, tuning,
};
use facts::*;
use std::rc::Rc;

#[derive(Default)]
struct Bars {
    ground: OrderedSet<i64>,
    streets: OrderedSet<i64>,
    boxes: OrderedMap<i64, i64>,
    keys: OrderedSet<StreetId>,
    reach: Vec<bool>,
    steps_from: OrderedMap<i64, Vec<BoundaryPair>>,
    is_open: bool,
}
struct Growing<'a> {
    city: CityNow<'a>,
    grid: Rc<ReachabilityGrid>,
    ends_at_areas: bool,
    tutorial: Option<&'a TutorialRoute>,
    home: OrderedSet<i64>,
    kept: OrderedSet<i64>,
    parents: OrderedMap<i64, i64>,
    colors: OrderedMap<i64, OrderedSet<i64>>,
    through: OrderedSet<i64>,
    ways: OrderedMap<i64, Vec<BoundaryPair>>,
    bars: OrderedMap<Cell, Bars>,
    branches: Vec<RouteBranch>,
    adopted: Vec<Vec<Cell>>,
    absent: OrderedSet<StreetId>,
}
pub fn for_day(
    city: CityNow<'_>,
    day: i64,
    tutorial: Option<&TutorialRoute>,
    ends_at_areas: bool,
) -> RouteTree {
    let map = city.map;
    let mut rng = Random::new(hash::hash_text(&format!(
        "routes:{}:{day}",
        map.city_seed()
    )));
    let areas: Vec<CalmArea> = city
        .calm_areas()
        .into_iter()
        .filter(|a| !city.today.shut_calm().contains(&a.block))
        .collect();
    let mut tree = Growing {
        city,
        tutorial,
        ends_at_areas,
        grid: Rc::new(ReachabilityGrid::build(city, Some(Mover::ground()))),
        home: OrderedSet::new(),
        kept: OrderedSet::new(),
        parents: OrderedMap::new(),
        colors: OrderedMap::new(),
        through: OrderedSet::new(),
        ways: OrderedMap::new(),
        bars: OrderedMap::new(),
        branches: Vec::new(),
        adopted: Vec::new(),
        absent: city.blocked_segments(&OrderedSet::new()),
    };
    for area in &areas {
        let bars = tree.bars_for(area);
        tree.bars.insert(area.block, bars);
    }
    for tile in map.home_street().tile_rect().cells() {
        let node = tree.grid.node_at(tile);
        if node >= 0 {
            tree.home.insert(node);
        }
    }
    let taught = tree.tutorial_on_its_line(&areas);
    let mut order: Vec<&CalmArea> = areas.iter().collect();
    for i in (1..order.len()).rev() {
        order.swap(i, rng.randi_range(0, i as i64) as usize);
    }
    for area in order {
        if Some(area.block) != taught {
            tree.branch(area, &mut rng);
        }
    }
    if day == tuning::POWER_STATION_DAY && map.has_power_station() {
        let _to = map.rect_tiles(map.power_station_door_tiles());
    }
    tree.done()
}
impl Growing<'_> {
    fn bars_for(&self, area: &CalmArea) -> Bars {
        let map = self.city.map;
        let mut bars = Bars {
            is_open: !self.ends_at_areas,
            ..Bars::default()
        };
        let put = |tile: Cell, into: &mut OrderedSet<i64>| {
            let node = self.grid.node_at(tile);
            if node >= 0 {
                into.insert(node);
            }
        };
        for tile in area.rect.cells() {
            if Tile::is_calm(self.city.tile_at(tile)) {
                put(tile, &mut bars.ground);
            }
        }
        let Some(edge) = map.calm_edge(area.block) else {
            return bars;
        };
        for cell in edge.cells() {
            for tile in map.route_cells().rect_of(*cell).cells() {
                put(tile, &mut bars.streets);
            }
        }
        for key in edge.streets() {
            bars.keys.insert(*key);
            if let Some(segment) = map.street_network().by_key(*key) {
                for tile in segment.tile_rect().cells() {
                    put(tile, &mut bars.streets);
                }
            }
        }
        for (index, junction) in edge.junctions().iter().enumerate() {
            for tile in map.lattice().box_rect(*junction).cells() {
                bars.boxes.insert(self.grid.node_at(tile), index as i64);
            }
        }
        bars.reach = vec![false; self.grid.node_count() as usize];
        bars
    }
    fn is_off(&self, tile: Cell) -> bool {
        let map = self.city.map;
        if self.city.today.is_shut(tile) || (self.ends_at_areas && map.is_in_a_through_alley(tile))
        {
            return true;
        }
        if map.lattice().junction_at(tile) != Cell::new(-1, -1) {
            return false;
        }
        if map.main_road_corridor() >= 0 && map.street_kind_at(true, tile) == StreetKind::Main {
            return true;
        }
        let on_the_road = map
            .street_network()
            .segment_containing(tile)
            .is_some_and(|segment| {
                let street = segment.section(map.lattice());
                street.is_road(street.offset_at(i64::from(if segment.is_horizontal() {
                    tile.y
                } else {
                    tile.x
                })))
            });
        on_the_road && matches!(self.city.tile_at(tile), TileType::Road | TileType::Crossing)
    }
    fn ways(&mut self, node: i64) -> &[BoundaryPair] {
        if !self.ways.has(&node) {
            let found: Vec<BoundaryPair> = self
                .grid
                .neighbors(node)
                .iter()
                .filter(|e| !self.kept.has(&e.neighbor) && !self.is_off(e.there))
                .copied()
                .collect();
            self.ways.insert(node, found);
        }
        &self.ways[&node]
    }
    fn open_ways(&mut self, node: i64, area: Cell, from_start: bool) -> Vec<BoundaryPair> {
        let ways = self.ways(node).to_vec();
        let bars = &self.bars[&area];
        if bars.is_open {
            return ways;
        }
        if !from_start && let Some(made) = bars.steps_from.get(&node) {
            return made.clone();
        }
        let found: Vec<BoundaryPair> = ways
            .into_iter()
            .filter(|e| {
                bars.reach[e.neighbor as usize]
                    && !self.is_barred(bars, node, e.neighbor, from_start)
            })
            .collect();
        if !from_start && let Some(bars) = self.bars.get_mut(&area) {
            bars.steps_from.insert(node, found.clone());
        }
        found
    }
    fn is_barred(&self, bars: &Bars, from: i64, to: i64, from_start: bool) -> bool {
        if self.home.has(&to) {
            return false;
        }
        if bars.ground.has(&to) || bars.streets.has(&to) {
            return true;
        }
        bars.boxes.has(&to) && !from_start && bars.boxes.get(&from) != bars.boxes.get(&to)
    }
    fn tutorial_on_its_line(&mut self, areas: &[CalmArea]) -> Option<Cell> {
        let route = self.tutorial?;
        let park = areas.iter().find(|a| a.block == route.park_block())?;
        let start = self
            .city
            .map
            .calm_edge(park.block)?
            .frontage()
            .iter()
            .map(|t| self.grid.node_at(*t))
            .find(|n| *n >= 0 && route.line_ground().has(&self.grid.any_tile_of(*n)))?;
        let routes = vec![self.adopt(&[start], 0, true)];
        self.branches.push(RouteBranch {
            area: park.block,
            routes,
        });
        for tile in route.kept_ground().iter() {
            let node = self.grid.node_at(*tile);
            if node >= 0 {
                self.kept.insert(node);
            }
        }
        Some(park.block)
    }
    fn branch(&mut self, area: &CalmArea, rng: &mut Random) {
        let Some(edge) = self.city.map.calm_edge(area.block) else {
            return;
        };
        let sources: Vec<i64> = edge
            .frontage()
            .iter()
            .map(|t| self.grid.node_at(*t))
            .filter(|n| *n >= 0)
            .collect();
        if sources.is_empty() {
            return;
        }
        let color = self.branches.len() as i64;
        let mut at = sources[rng.randi_range(0, sources.len() as i64 - 1) as usize];
        let mut path = vec![at];
        while !self.home.has(&at) && !self.parents.has(&at) {
            let ways = self.open_ways(at, area.block, path.len() == 1);
            if ways.is_empty() {
                return;
            }
            at = ways[rng.randi_range(0, ways.len() as i64 - 1) as usize].neighbor;
            path.push(at);
        }
        let first = self.adopt(&path, color, self.ends_at_areas);
        self.branches.push(RouteBranch {
            area: area.block,
            routes: vec![first],
        });
    }
    fn adopt(&mut self, path: &[i64], color: i64, ends_at_an_area: bool) -> Vec<Cell> {
        for pair in path.windows(2) {
            if !self.parents.has(&pair[0]) {
                self.parents.insert(pair[0], pair[1]);
            }
        }
        let mut route = Vec::new();
        for (i, node) in path.iter().enumerate() {
            if self.home.has(node) {
                continue;
            }
            if (ends_at_an_area && i > 0) || (!ends_at_an_area && !self.colors.has(node)) {
                self.through.insert(*node);
            }
            self.colors
                .get_or_insert_with(*node, OrderedSet::new)
                .insert(color);
            route.push(self.grid.cell_of(*node));
        }
        self.adopted.push(route.clone());
        route
    }
    fn done(self) -> RouteTree {
        let map = self.city.map;
        let network = map.street_network();
        let mut keys: OrderedSet<StreetId> = OrderedSet::new();
        for node in self.colors.keys().filter(|n| self.through.has(n)) {
            if let Some(s) = network.segment_containing(self.grid.any_tile_of(*node)) {
                keys.insert(s.key());
            }
        }
        let mut node_depth = vec![Corridor::DEEP as u8; self.grid.node_count() as usize];
        for node in self.colors.keys() {
            node_depth[*node as usize] = 0;
        }
        let mut segment_depth: OrderedMap<StreetId, i64> = keys.iter().map(|k| (*k, 0)).collect();
        for key in keys.iter() {
            let Some(s) = network.by_key(*key) else {
                continue;
            };
            for junction in [s.a(), s.b()] {
                for beside in network.at_junction(junction) {
                    if !segment_depth.has(&beside.key()) {
                        segment_depth.insert(beside.key(), 1);
                    }
                }
            }
        }
        let gaps = network
            .segments()
            .iter()
            .map(Segment::key)
            .filter(|k| !keys.has(k) && !self.absent.has(k))
            .collect();
        let home_street = Some(map.home_street().key());
        let corridor = Corridor::new(
            FoundCorridor {
                node_depth,
                segment_depth,
                gaps,
                junctions: Vec::new(),
                home_street,
            },
            Rc::clone(&self.grid),
            map,
        );
        let end_tiles = self
            .colors
            .keys()
            .filter(|n| !self.through.has(n))
            .flat_map(|n| map.route_cells().rect_of(self.grid.cell_of(*n)).cells())
            .collect();
        let grown = GrownRoutes {
            branches: self.branches,
            parents: self.parents,
            branches_of_node: self
                .colors
                .iter()
                .map(|(n, c)| (*n, c.iter().copied().collect()))
                .collect(),
            home_nodes: self.home.iter().copied().collect(),
            home_street,
            streets: network
                .segments()
                .iter()
                .map(Segment::key)
                .filter(|k| keys.has(k))
                .collect(),
            adopted: self.adopted,
            end_tiles,
        };
        RouteTree::grown(grown, self.grid, corridor, map)
    }
}
/// The one that answers the maker: the root's, out of `routes` and `closures-and-regions`.
pub struct Checks;
impl ports::CityChecks for Checks {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        for_day(city, 0, None, false)
    }
    fn lesson_route(&self, _city: CityNow<'_>, _walk: &LessonWalk) -> Option<TutorialRoute> {
        None
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut Random) {
        let nodes = StreetNetwork::node_total();
        let mut regions = vec![-1; usize::try_from(nodes).unwrap_or(0)];
        regions[draws.randi_range(0, nodes - 1) as usize] = 0;
        city.record_junction_regions(&regions);
        city.record_calm_regions(&[true]);
        city.record_wall_ends(&OrderedMap::new());
    }
}
fn _rect(_: CellRect) {}
