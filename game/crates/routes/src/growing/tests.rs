//! What every tree keeps to, on streets drawn by hand with a few parks: where its routes may run and end, and in which order
//! the last night's spur takes ground no route should.

use super::*;
use crate::drawn::{
    key, lay_a_park, on, painted, stand_the_station, streets, streets_of, wall_off,
};
use base::{CellRect, CitySizes, OrderedMap, StreetKind, TileType};
use facts::{CityDraft, CityMap, Tile, Today};

const HOME: Cell = Cell::new(5, 5);
const PARKS: [Cell; 5] = [
    Cell::new(1, 1),
    Cell::new(8, 1),
    Cell::new(1, 8),
    Cell::new(8, 8),
    Cell::new(5, 2),
];

fn one(block: Cell) -> CellRect {
    CellRect::at(block, Cell::new(1, 1))
}

/// Five parks round her door, with an alley through every fourth block between them, and the main road beside her.
fn five_parks(seed: i64) -> CityMap {
    five_parks_on(&CitySizes::of_the_game(), seed)
}

fn five_parks_on(sizes: &CitySizes, seed: i64) -> CityMap {
    let mut draft = streets_of(sizes, 4, HOME);
    draft.generated_from(seed);
    for park in PARKS {
        lay_a_park(&mut draft, one(park));
    }
    for block in [
        Cell::new(3, 5),
        Cell::new(6, 3),
        Cell::new(7, 6),
        Cell::new(2, 3),
    ] {
        lay_an_alley(&mut draft, block);
    }
    draft.finish()
}

/// An alley across `block`, from the street on its left to the one on its right.
fn lay_an_alley(draft: &mut CityDraft, block: Cell) {
    let lot = draft.laid().lattice().block_rect(block);
    let alley = CellRect::new(lot.position.x, lot.position.y + 4, lot.size.x, 2);
    draft.fill_rect(alley, TileType::Alley);
    draft.add_alley(alley);
}

fn tile_of(map: &CityMap, cell: Cell) -> Cell {
    map.route_cells().rect_of(cell).position
}

fn street_at(map: &CityMap, cell: Cell) -> Option<StreetId> {
    let street = map.street_network().segment_containing(tile_of(map, cell));
    street.map(Segment::key)
}

fn is_in_a_box(map: &CityMap, cell: Cell) -> bool {
    map.lattice().junction_at(tile_of(map, cell)) != Cell::new(-1, -1)
}

/// The game's sizes, whose roads are seven tiles wide up the screen and six across, and the same streets round blocks of
/// another depth: every rule of a tree holds on both.
fn both_sizes() -> [CitySizes; 2] {
    let square: OrderedMap<String, String> = [("block".to_string(), "10x10".to_string())]
        .into_iter()
        .collect();
    [CitySizes::of_the_game(), CitySizes::read(&square)]
}

fn trees_of_many_cities(each: impl Fn(&CityMap, &Today, &RouteTree)) {
    for sizes in both_sizes() {
        for seed in 0..12 {
            let map = five_parks_on(&sizes, seed);
            let today = painted(&map, 3, &[]);
            let tree = routes_for_day(on(&map, &today), 3, None);
            assert_eq!(tree.branches().len(), PARKS.len(), "seed {seed}");
            each(&map, &today, &tree);
        }
    }
}

/// She steps off a route onto the grass at one cell (inbox #1950 in lilac-koala), and no route goes over a park or along one
/// (inbox #2390 in jolly-otter).
#[test]
fn a_route_touches_its_park_once_where_it_ends_and_no_other_park_at_all() {
    trees_of_many_cities(|map, _, tree| {
        for branch in tree.branches() {
            for route in &branch.routes {
                for park in PARKS {
                    let edge = map.calm_edge(park).expect("a park has an edge");
                    let is_own = park == branch.area;
                    for (index, cell) in route.iter().enumerate() {
                        let is_its_end = is_own && index == 0;
                        assert_eq!(
                            edge.touches(tile_of(map, *cell)),
                            is_its_end,
                            "{park:?} {index}"
                        );
                        let runs_beside = street_at(map, *cell)
                            .is_some_and(|street| edge.streets().contains(&street));
                        assert!(is_its_end || !runs_beside);
                    }
                }
            }
        }
    });
}

#[test]
fn a_route_is_a_chain_of_neighbors_that_ends_beside_her_street() {
    trees_of_many_cities(|map, _, tree| {
        let home = map.home_street();
        for route in tree.branches().iter().flat_map(|branch| &branch.routes) {
            for step in route.windows(2) {
                let away = step[1] - step[0];
                assert_eq!(away.x.abs() + away.y.abs(), 1);
            }
            let last = *route.last().expect("a route has cells");
            assert!([home.a(), home.b()].contains(&map.lattice().junction_at(tile_of(map, last))));
            assert!(
                route
                    .iter()
                    .all(|cell| street_at(map, *cell) != Some(home.key()))
            );
        }
    });
}

/// "The routing should only cross the street at intersections" (PLAYTEST-69), a route never goes along the main road
/// (PLAYTEST-22), and none takes an alley (inbox #2668 in fluffy-panda).
#[test]
fn between_two_junctions_a_route_keeps_to_the_sidewalk_of_a_street_that_is_not_the_main_road() {
    trees_of_many_cities(|map, today, tree| {
        for cell in tree.cells() {
            if is_in_a_box(map, cell) {
                continue;
            }
            let tile = tile_of(map, cell);
            assert_eq!(on(map, today).tile_at(tile), TileType::Sidewalk);
            assert_ne!(map.street_kind_at(true, tile), StreetKind::Main);
        }
    });
}

#[test]
fn the_two_routes_of_a_park_share_no_cell_until_neither_is_its_own() {
    trees_of_many_cities(|_, _, tree| {
        let mut two = 0;
        for branch in tree.branches() {
            if let [first, second] = &branch.routes[..] {
                assert!(first.iter().all(|cell| !second.contains(cell)));
                two += 1;
            }
        }
        assert!(two > 0, "no park has two routes");
    });
}

/// What `RouteTree` takes for granted of what it is given: a cell on the tree is one node, and no route runs through an end.
#[test]
fn no_two_nodes_share_a_cell_and_no_route_runs_through_an_end() {
    trees_of_many_cities(|map, _, tree| {
        let cells: OrderedSet<Cell> = tree.cells().into_iter().collect();
        assert_eq!(cells.len(), tree.cells().len());
        for route in tree.branches().iter().flat_map(|branch| &branch.routes) {
            assert!(tree.end_tiles().has(&tile_of(map, route[0])));
            assert!(
                route[1..]
                    .iter()
                    .all(|cell| !tree.end_tiles().has(&tile_of(map, *cell)))
            );
        }
    });
}

#[test]
fn the_same_day_grows_the_same_tree_and_another_day_or_city_another() {
    let map = five_parks(7);
    let today = painted(&map, 3, &[]);
    let of = |day| routes_for_day(on(&map, &today), day, None).found().clone();
    assert_eq!(of(3), of(3));
    assert_ne!(of(3), of(4));
    let twin = five_parks(8);
    assert_ne!(of(3), *routes_for_day(on(&twin, &today), 3, None).found());
}

/// A park she used this act is left alone: no route goes to it or over it, and the others keep theirs.
#[test]
fn a_park_that_is_used_up_has_no_branch_and_none_goes_through_it() {
    let map = five_parks(3);
    let today = painted(&map, 3, &[PARKS[4]]);
    assert_eq!(today.shut_calm(), [PARKS[4]]);
    let tree = routes_for_day(on(&map, &today), 3, None);
    let areas: Vec<Cell> = tree.branches().iter().map(|branch| branch.area).collect();
    assert_eq!(areas.len(), 4);
    assert!(!areas.contains(&PARKS[4]));
    let ground = map.lattice().block_rect(PARKS[4]);
    assert!(
        tree.cells()
            .iter()
            .all(|cell| !ground.has_cell(tile_of(&map, *cell)))
    );
}

#[test]
fn a_city_with_no_calm_ground_has_her_street_and_no_routes() {
    let map = streets(4, HOME).finish();
    let today = painted(&map, 3, &[]);
    let tree = routes_for_day(on(&map, &today), 3, None);
    assert!(tree.branches().is_empty() && tree.cells().is_empty());
    assert_eq!(tree.found().home_street, Some(map.home_street().key()));
    assert_eq!(tree.corridor().found(), &FoundCorridor::default());
}

/// The witness takes any ground that is open, so a park only an alley leads to is on it and not on a day's tree.
#[test]
fn only_the_witness_takes_an_alley() {
    let park = Cell::new(8, 5);
    let mut draft = streets(4, HOME);
    lay_a_park(&mut draft, one(park));
    // Every way to the park's four corners but the alley through the block on its left is a dead end.
    let round = draft.laid().street_network().around_blocks(one(park));
    let corners = [(8, 5), (9, 5), (8, 6), (9, 6)].map(|(x, y)| Cell::new(x, y));
    for corner in corners {
        for arm in draft.laid().street_network().at_junction(corner) {
            if !round.contains(&arm) {
                wall_off(&mut draft, arm.key(), arm.a() == corner);
            }
        }
    }
    lay_an_alley(&mut draft, Cell::new(7, 5));
    let map = draft.finish();
    let today = painted(&map, 3, &[]);
    assert!(
        routes_for_day(on(&map, &today), 3, None)
            .branches()
            .is_empty()
    );
    let witness = routes_for_the_run(on(&map, &today));
    assert_eq!(witness.branches().len(), 1);
    assert!(
        witness
            .cells()
            .iter()
            .any(|cell| map.is_in_a_through_alley(tile_of(&map, *cell)))
    );
    assert!(witness.end_tiles().is_empty());
}

/// A street that ends against the side of a park of two blocks: its box holds cells of the park's edge, another park's way may
/// stand there, and a way of the long park that joined it farther back would touch its own park twice. The draw is one of
/// the few in a thousand on which that way is there, found by the old game's suite.
#[test]
fn a_way_does_not_join_one_that_leads_back_to_its_own_park() {
    let (long, neighbor) = (CellRect::new(8, 3, 2, 1), Cell::new(9, 5));
    let mut draft = streets(3, HOME);
    lay_a_park(&mut draft, one(neighbor));
    lay_a_park(&mut draft, long);
    for block in [Cell::new(8, 4), Cell::new(9, 4)] {
        let lot = draft.laid().lattice().block_rect(block);
        let alley = CellRect::new(lot.position.x, lot.position.y + 4, lot.size.x, 2);
        // Its ground alone and no alley of the city's, so that a route may take it.
        draft.fill_rect(alley, TileType::Alley);
    }
    wall_off(&mut draft, key(9, 4, true), false);
    wall_off(&mut draft, key(8, 5, false), true);
    wall_off(&mut draft, key(10, 5, false), false);
    let map = draft.finish();
    let today = painted(&map, 1, &[]);
    let tree = grow(on(&map, &today), 1, None, false, Random::new(1502));
    let edge = map.calm_edge(long.position).expect("an edge");
    let touching = |area: Cell| -> Vec<usize> {
        let branch = tree.branches().iter().find(|branch| branch.area == area);
        let routes = &branch.expect("both have a branch").routes;
        let of = |route: &Vec<Cell>| {
            route
                .iter()
                .filter(|cell| edge.touches(tile_of(&map, **cell)))
                .count()
        };
        routes.iter().map(of).collect()
    };
    assert!(
        touching(neighbor).iter().any(|count| *count > 0),
        "the case is not met"
    );
    assert!(touching(long.position).iter().all(|count| *count == 1));
}

/// The last night's station west of the main road, its door between the junctions (2, 9) and (3, 9).
fn with_a_station(parks: &[CellRect], dead_ends: &[(StreetId, bool)]) -> CityMap {
    let mut draft = streets(3, HOME);
    for park in parks {
        lay_a_park(&mut draft, *park);
    }
    stand_the_station(&mut draft, CellRect::new(1, 8, 2, 1), Cell::new(2, 8));
    for (street, at_a) in dead_ends {
        wall_off(&mut draft, *street, *at_a);
    }
    draft.finish()
}

/// Of the ground a branch may not walk, how many cells of the last night's tree are on each: a park's ground, a street beside
/// a park but the door's, the main road. The first cells of the routes are left out. Its door is on the tree.
fn walked_on_the_last_night(map: &CityMap) -> (usize, usize, usize) {
    let today = painted(map, tuning::POWER_STATION_DAY, &[]);
    let now = on(map, &today);
    let tree = routes_for_day(now, tuning::POWER_STATION_DAY, None);
    let mut door = map.power_station_door_tiles().cells();
    assert!(
        door.any(|tile| tree.carries_a_route(tile)),
        "the door is off the tree"
    );
    let door_street = map.power_station_door_street().map(Segment::key);
    let beside: Vec<StreetId> = now
        .calm_areas()
        .iter()
        .flat_map(|area| {
            map.calm_edge(area.block)
                .expect("an edge")
                .streets()
                .to_vec()
        })
        .filter(|street| Some(*street) != door_street)
        .collect();
    let ends: Vec<Cell> = tree
        .branches()
        .iter()
        .flat_map(|branch| &branch.routes)
        .map(|route| route[0])
        .collect();
    let cells: Vec<Cell> = tree
        .cells()
        .into_iter()
        .filter(|cell| !ends.contains(cell))
        .collect();
    let count = |is_so: &dyn Fn(Cell) -> bool| cells.iter().filter(|cell| is_so(**cell)).count();
    (
        count(&|cell| Tile::is_calm(now.tile_at(tile_of(map, cell)))),
        count(&|cell| street_at(map, cell).is_some_and(|street| beside.contains(&street))),
        count(&|cell| {
            !is_in_a_box(map, cell)
                && map.street_kind_at(true, tile_of(map, cell)) == StreetKind::Main
        }),
    )
}

#[test]
fn the_spur_walks_its_doors_own_street_beside_a_park_and_no_other() {
    let map = with_a_station(&[one(Cell::new(2, 9)), one(Cell::new(8, 2))], &[]);
    assert_eq!(walked_on_the_last_night(&map), (0, 0, 0));
}

#[test]
fn the_spur_takes_a_street_beside_a_park_before_the_main_road() {
    let map = with_a_station(&[one(Cell::new(1, 9)), CellRect::new(4, 8, 2, 2)], &[]);
    let (ground, beside, main_road) = walked_on_the_last_night(&map);
    assert_eq!((ground, main_road), (0, 0));
    assert!(beside > 0);
}

#[test]
fn the_spur_goes_round_a_park_and_not_over_it() {
    let dead_ends = [
        (key(1, 9, false), false),
        (key(2, 9, true), true),
        (key(3, 8, false), false),
        (key(4, 7, true), false),
        (key(3, 10, false), false),
        (key(4, 10, true), true),
    ];
    let map = with_a_station(
        &[one(Cell::new(8, 9)), CellRect::new(4, 8, 2, 2)],
        &dead_ends,
    );
    let (ground, beside, _) = walked_on_the_last_night(&map);
    assert_eq!(ground, 0);
    assert!(beside > 0);
}

#[test]
fn the_spur_takes_the_main_road_where_nothing_else_is_left() {
    let dead_ends = [
        (key(1, 9, false), false),
        (key(2, 9, true), true),
        (key(3, 9, false), true),
    ];
    let map = with_a_station(&[one(Cell::new(8, 2)), one(Cell::new(1, 3))], &dead_ends);
    let (ground, _, main_road) = walked_on_the_last_night(&map);
    assert_eq!(ground, 0);
    assert!(main_road > 0);
}

/// Whose way gets home first is drawn, and any place may be any area's, its own among them.
#[test]
fn every_area_may_grow_at_every_place() {
    let map = five_parks(0);
    let today = painted(&map, 3, &[]);
    let now = on(&map, &today);
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    let growing = Growing::new(now, map.home_street(), growable_areas(now), grid, false);
    let mut seen: OrderedSet<(usize, usize)> = OrderedSet::new();
    let mut draws = Random::new(1);
    for _ in 0..300 {
        for place in growing
            .in_a_rolled_order(&mut draws)
            .into_iter()
            .enumerate()
        {
            seen.insert(place);
        }
    }
    assert_eq!(seen.len(), PARKS.len() * PARKS.len());
}

/// The join of her street to the tree is taken in after every branch, and is no branch.
#[test]
fn the_last_way_taken_in_ends_at_her_street_and_is_no_route_of_a_park() {
    trees_of_many_cities(|map, _, tree| {
        let routes = tree
            .branches()
            .iter()
            .map(|branch| branch.routes.len())
            .sum::<usize>();
        let adopted = &tree.found().adopted;
        assert_eq!(adopted.len(), routes + 1);
        let last = *adopted[routes].last().expect("a way has cells");
        let home = map.home_street();
        assert!([home.a(), home.b()].contains(&map.lattice().junction_at(tile_of(map, last))));
    });
}

/// One cell of a park's edge is touched once, and one of its junctions: a route that steps into a box of the park does not
/// go round to another.
#[test]
fn a_route_is_in_no_more_than_one_junction_box_of_its_park_and_in_no_cell_twice() {
    let in_a_box = std::cell::Cell::new(0);
    trees_of_many_cities(|map, _, tree| {
        for branch in tree.branches() {
            let edge = map.calm_edge(branch.area).expect("a park has an edge");
            for route in &branch.routes {
                let boxes: OrderedSet<Cell> = route
                    .iter()
                    .map(|cell| map.lattice().junction_at(tile_of(map, *cell)))
                    .filter(|junction| edge.junctions().contains(junction))
                    .collect();
                assert!(boxes.len() <= 1, "{:?}", branch.area);
                in_a_box.set(in_a_box.get() + boxes.len());
                let cells: OrderedSet<Cell> = route.iter().copied().collect();
                assert_eq!(cells.len(), route.len());
            }
        }
    });
    assert!(
        in_a_box.get() > 0,
        "no route stepped into a box of its park"
    );
}

/// The streets of the walk are those a route runs through: a street that holds only the end of one, beside a park, is none,
/// and her own street, which every route ends at, is none either.
#[test]
fn the_walk_runs_through_streets_and_not_onto_an_end_or_her_own() {
    let only_ends = std::cell::Cell::new(0);
    trees_of_many_cities(|map, _, tree| {
        let mut through: OrderedSet<StreetId> = OrderedSet::new();
        let mut ends: OrderedSet<StreetId> = OrderedSet::new();
        for route in tree.branches().iter().flat_map(|branch| &branch.routes) {
            for (index, cell) in route.iter().enumerate() {
                if let Some(street) = street_at(map, *cell) {
                    if index == 0 {
                        ends.insert(street);
                    } else {
                        through.insert(street);
                    }
                }
            }
        }
        let walk = &tree.found().streets;
        assert!(through.iter().all(|street| walk.contains(street)));
        assert!(!walk.contains(&map.home_street().key()));
        for street in ends.iter().filter(|street| !through.has(street)) {
            assert!(!walk.contains(street), "{street:?}");
            only_ends.set(only_ends.get() + 1);
        }
    });
    assert!(only_ends.get() > 0, "no street holds only an end");
}

/// Ways of two parks join and share the stretch home, which is what makes it a tree: branches that share nothing would
/// give the day no place where all have to pass. Every node carries a branch there is.
#[test]
fn the_ways_of_different_parks_share_ground() {
    trees_of_many_cities(|_, _, tree| {
        let of_node = &tree.found().branches_of_node;
        let count = tree.branches().len() as i64;
        let mut shared = 0;
        for (_, colors) in of_node.iter() {
            assert!(!colors.is_empty() && colors.iter().all(|color| (0..count).contains(color)));
            shared += i64::from(colors.len() > 1);
        }
        assert!(shared > 0, "no stretch is carried by two parks");
        let on_the_routes: usize = tree
            .branches()
            .iter()
            .flat_map(|branch| &branch.routes)
            .map(Vec::len)
            .sum();
        assert!(tree.cells().len() < on_the_routes);
    });
}

/// A route to a park is not stable across days: the run's fourteen days each grow a tree of their own.
#[test]
fn every_day_of_the_run_grows_a_tree_of_its_own() {
    let map = five_parks(5);
    let today = painted(&map, 3, &[]);
    let mut trees: Vec<Vec<Cell>> = Vec::new();
    for day in 1..=tuning::RUN_LENGTH_DAYS {
        let mut cells = routes_for_day(on(&map, &today), day, None).cells();
        cells.sort_by_key(|cell| (cell.x, cell.y));
        assert!(!trees.contains(&cells), "day {day}");
        trees.push(cells);
    }
}

/// The door the last night sends her to stands on the street beside hers, west of it, and the only park is east: the
/// shortest way from the door to the tree is along her own sidewalk. **The spur goes round**, since a way across her
/// street would give one of its nodes a next node on the way home, and leave a hole in the way taken in.
#[test]
fn the_spur_keeps_off_the_street_of_her_door() {
    for seed in 0..6 {
        let mut draft = streets(1, HOME);
        draft.generated_from(seed);
        lay_a_park(&mut draft, one(Cell::new(8, 5)));
        stand_the_station(&mut draft, CellRect::new(3, 5, 2, 1), Cell::new(4, 5));
        let map = draft.finish();
        let today = painted(&map, tuning::POWER_STATION_DAY, &[]);
        let tree = routes_for_day(on(&map, &today), tuning::POWER_STATION_DAY, None);
        let mut door = map.power_station_door_tiles().cells();
        assert!(door.any(|tile| tree.carries_a_route(tile)), "seed {seed}");
        let found = tree.found();
        for node in &found.home_nodes {
            assert!(!found.parents.has(node), "seed {seed}: {node}");
        }
        for way in &found.adopted {
            for step in way.windows(2) {
                let away = step[1] - step[0];
                assert_eq!(away.x.abs() + away.y.abs(), 1, "seed {seed}");
            }
        }
    }
}

/// An area with two ways home that share no ground has both, short ones too: the second is what gives her a choice.
#[test]
fn a_park_next_to_her_street_has_two_short_routes() {
    for seed in 0..6 {
        let mut draft = streets(1, HOME);
        draft.generated_from(seed);
        lay_a_park(&mut draft, one(Cell::new(5, 3)));
        let map = draft.finish();
        let today = painted(&map, 3, &[]);
        let tree = routes_for_day(on(&map, &today), 3, None);
        let [branch] = tree.branches() else {
            panic!("one park, one branch");
        };
        assert_eq!(branch.routes.len(), 2, "seed {seed}");
    }
}
