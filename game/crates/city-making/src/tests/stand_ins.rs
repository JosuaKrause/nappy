//! What stands in for the routes and the regions, the sizes a city is made on, and the cities of a sweep.

use crate::hard_blockers::Kept;
use crate::{Pieces, Purposes};
use base::{
    BlockPurpose, Cell, CellRect, CitySizes, OrderedMap, Random, RunTrace, StreetId, StreetLattice,
    StreetSizes,
};
use facts::{
    BlockLayout, BlockPlan, BlockSide, CityDraft, CityNow, Corridor, FoundCorridor, GrownRoutes,
    LaidLessonWalk, LessonWalk, Mover, ReachabilityGrid, RouteTree, StreetNetwork, TutorialRoute,
};
use ports::CityChecks;
use std::rc::Rc;

/// What the sizes a line names ask for: `SIZES` of `making.gd`.
fn asked_of(sizes: &str) -> &'static [(&'static str, &'static str)] {
    match sizes {
        "even" => &[],
        "uneven" => &[
            ("block", "10x10"),
            ("streets-up", "80,128"),
            ("streets-across", "72,96"),
        ],
        "shallow" => &[("block", "10x13")],
        "wide" => &[
            ("block", "14x10"),
            ("tile", "28x48"),
            ("house-rows", "4"),
            ("archways", "2"),
        ],
        "narrow" => &[
            ("block", "10x14"),
            ("tile", "48x28"),
            ("house-rows", "6"),
            ("streets-up", "64,64"),
            ("streets-across", "96,208"),
        ],
        "large" => &[("block", "14x14"), ("tile", "28x28"), ("archways", "2")],
        _ => panic!("no sizes {sizes:?}"),
    }
}

/// The lattice of the sizes `sizes` names.
pub(crate) fn sizes_named(sizes: &str) -> StreetLattice {
    let asked: OrderedMap<String, String> = asked_of(sizes)
        .iter()
        .map(|(name, said)| ((*name).to_owned(), (*said).to_owned()))
        .collect();
    let read = CitySizes::read(&asked);
    assert_eq!(read.refusal(), "");
    StreetLattice::new(&read, None)
}

/// Blocks of eight tiles, sidewalks of two, and roads of `up` tiles on the streets that run up and `across` on the others.
pub(crate) fn roads_of(up: i64, across: i64) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let street = |road: i64| StreetSizes::new(64, road * 32, 2, road);
    let sizes = CitySizes::new(
        Cell::new(8, 8),
        Cell::new(32, 32),
        &street(up),
        &street(across),
        2,
        1,
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// Answers that refuse no city: a witness with no street on it, so that only the rules here keep the calm reached; walks
/// that reach other calm; and her region round her door, with another one everywhere else.
pub(crate) struct NothingRefused;

impl CityChecks for NothingRefused {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        a_tree_on(city, &[])
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        Some(a_walk(city, walk, true))
    }
    fn assign_regions(&self, city: &mut CityDraft, _: &mut Random) {
        let home = city.laid().home_street().a();
        let junctions = CellRect::at(Cell::ZERO, StreetNetwork::junction_count());
        let regions: Vec<i32> = junctions
            .cells()
            .map(|at| {
                let away = (at - home).abs();
                i32::from(away.x + away.y > 2)
            })
            .collect();
        city.record_junction_regions(&regions);
        city.record_calm_regions(&[true, true]);
    }
}

/// Regions that are all one, so that no station's door is ever out of hers.
pub(crate) struct OneRegion;

impl CityChecks for OneRegion {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        NothingRefused.runs_routes(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        NothingRefused.lesson_route(city, walk)
    }
    fn assign_regions(&self, city: &mut CityDraft, _: &mut base::Random) {
        city.record_junction_regions(&[0; 144]);
    }
}

/// A city of nothing but streets and homes, and what is kept of it.
pub(crate) fn bare(witness: &[StreetId], calm: &[Cell]) -> (CityDraft, Purposes, Pieces, Kept) {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    crate::street_layout::lay(&mut city);
    let mut purposes = Purposes::new();
    let mut pieces = Pieces::new();
    for block in CellRect::new(0, 0, 11, 11).cells() {
        purposes.insert(block, BlockPurpose::Residential);
        city.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
        city.carve_block(block, BlockLayout::new());
        pieces.insert(block, Vec::new());
    }
    let home = city
        .laid()
        .street_network()
        .beside_block(Cell::new(5, 5), BlockSide::South);
    let kept = Kept {
        home: *home.unwrap(),
        areas: Vec::new(),
        witness: a_tree_on(city.so_far(), witness),
        calm: calm.iter().copied().collect(),
    };
    (city, purposes, pieces, kept)
}

/// The sweep's cities, `(what it is called, the city)`: every one the search gives for a row of seeds on each of the sizes.
pub(crate) fn sweep() -> Vec<(String, CityDraft)> {
    let mut found = Vec::new();
    for (sizes, seeds) in [("even", 24), ("uneven", 8), ("wide", 8), ("large", 8)] {
        let lattice = sizes_named(sizes);
        for index in 0..seeds {
            let seed = 1000 + index * 7919;
            let mut trace = RunTrace::new();
            let city = crate::generate(seed, &lattice, &NothingRefused, &mut trace);
            assert_eq!(trace.take(), Vec::new(), "seed {seed} on {sizes}");
            found.push((format!("seed {seed} on {sizes}"), city));
        }
    }
    found
}

/// A tree that touches `streets` and says nothing else.
pub(crate) fn a_tree_on(city: CityNow<'_>, streets: &[StreetId]) -> RouteTree {
    let grid = Rc::new(ReachabilityGrid::build(city, Some(Mover::ground())));
    let node_on = |street: &StreetId| {
        let street = city.map.street_network().by_key(*street);
        let tiles = street.expect("a street of the lattice").tile_rect();
        // In a street that is built over in part, the ground that is left.
        let mut nodes = tiles.cells().map(|tile| grid.node_at(tile));
        nodes
            .find(|node| *node != ReachabilityGrid::NONE)
            .expect("a route runs on ground")
    };
    let grown = GrownRoutes {
        branches: Vec::new(),
        parents: OrderedMap::new(),
        branches_of_node: streets.iter().map(|at| (node_on(at), vec![0])).collect(),
        home_nodes: Vec::new(),
        home_street: None,
        streets: streets.to_vec(),
        adopted: Vec::new(),
        end_tiles: Default::default(),
    };
    let corridor = Corridor::new(FoundCorridor::default(), Rc::clone(&grid), city.map);
    RouteTree::grown(grown, grid, corridor, city.map)
}

/// A walk with every other calm area in reach, or with none.
pub(crate) fn a_walk(city: CityNow<'_>, walk: &LessonWalk, reaches: bool) -> TutorialRoute {
    let everything = CellRect::at(Cell::ZERO, city.map.size_in_tiles());
    let laid = LaidLessonWalk {
        doorstep_street: city.map.home_street().key(),
        junctions: Vec::new(),
        lesson_streets: Vec::new(),
        lessons: OrderedMap::new(),
        sides: Vec::new(),
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: walk.park_block(),
        park_rect: city.map.lot_rect(walk.park_block()),
        park_street: None,
        remembered_park: CellRect::default(),
        units: Vec::new(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: everything.cells().filter(|_| !reaches).collect(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, city.map)
}
