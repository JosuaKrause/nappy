//! The streets a day closes, on the drawn city: the old `tests/test_closure_planner.gd`, the planner's half of
//! `tests/test_routes_closures_a.gd`, `_b`, `_c` and `tests/test_routes_fallen_trees.gd`.

use super::*;
use crate::drawn::{City, MAIN_ROAD, PARKS, SPLIT, city, city_with, key, tree_along, tree_with};
use base::tuning::{DAY_LENGTH_SECONDS, RUN_LENGTH_DAYS};
use base::{CellRect, TileType};
use facts::{BlockLayout, CityFixtures, DawnWishes, FoundCorridor, Monument, RouteTree};
use rows::DaySpec;
use rows::fixture::Fixture;
use rows::resistance_steps::{TargetKind, narrow_target_on};

struct Dawn {
    spec: DaySpec,
    tree: RouteTree,
    region: RegionPlan,
    fires: FireStreets,
}

fn walked() -> [StreetId; 3] {
    [key(2, 5, false), key(3, 5, false), key(4, 2, true)]
}

fn dawn(city: &City, day: i64) -> Dawn {
    Dawn {
        spec: DaySpec::for_day(day, DAY_LENGTH_SECONDS),
        tree: tree_along(city, &walked()),
        region: RegionPlan::new(),
        fires: FireStreets::default(),
    }
}

impl Dawn {
    fn closes(&self, city: &City, seed: i64) -> (Vec<RoadClosure>, Today) {
        self.closes_telling(city, seed, &mut RunTrace::new())
    }

    /// `closes()`, with what the run's log is told put on `trace`.
    fn closes_telling(
        &self,
        city: &City,
        seed: i64,
        trace: &mut RunTrace,
    ) -> (Vec<RoadClosure>, Today) {
        let mut today = city.today.clone();
        let day = DayToPlan {
            spec: &self.spec,
            tree: &self.tree,
        };
        let mut draws = Random::new(seed);
        let closed = crate::plan_closures(
            day,
            &city.map,
            &mut today,
            &self.region,
            &self.fires,
            &mut draws,
            trace,
        );
        (closed, today)
    }
}

fn streets_of(closed: &[RoadClosure]) -> Vec<StreetId> {
    closed
        .iter()
        .filter_map(RoadClosure::street)
        .map(Segment::key)
        .collect()
}

/// The first day that closes this many streets or more.
fn day_closing(city: &City, at_least: i64) -> i64 {
    (1..=RUN_LENGTH_DAYS)
        .find(|&day| counts::count_on(day, city.map.city_seed()) >= at_least)
        .expect("a day closes that many")
}

fn pool(city: &City, dawn: &Dawn, seed: i64) -> Vec<Segment> {
    let day = DayToPlan {
        spec: &dawn.spec,
        tree: &dawn.tree,
    };
    let areas = city.now().calm_areas();
    let home = city.map.home_street();
    let mut draws = Random::new(seed);
    shuffled_candidates(city.now(), home, &areas, day, &dawn.region, &mut draws)
}

#[test]
fn every_street_may_close_but_her_routes_her_own_the_ways_into_calm_a_border_and_the_main_road() {
    // One street a calm zone absorbed, and a walk that does not run her own street.
    let city = city_with(&PARKS, |draft| draft.mark_street_absent(key(9, 9, false)));
    let mut dawn = dawn(&city, 2);
    dawn.tree = tree_along(&city, &walked()[1..]);
    dawn.region.add_wall(city.street(9, SPLIT - 1, true));
    dawn.region.add_door(city.street(10, SPLIT - 1, true));
    let mut kept: Vec<StreetId> = walked()[1..].to_vec();
    kept.push(city.map.home_street().key());
    kept.push(key(9, SPLIT - 1, true));
    kept.push(key(10, SPLIT - 1, true));
    for area in city.now().calm_areas() {
        kept.extend(area.access.iter().map(Segment::key));
    }
    for segment in city.map.street_network().segments() {
        if city.map.is_main_road_segment(segment) {
            kept.push(segment.key());
        }
    }
    assert_eq!(city.now().calm_areas().len(), PARKS.len());
    assert!(
        kept.iter()
            .any(|street| street.runs_up && i64::from(street.junction.x) == MAIN_ROAD)
    );
    let offered: Vec<StreetId> = pool(&city, &dawn, 1).iter().map(Segment::key).collect();
    for segment in city.map.street_network().segments() {
        let street = segment.key();
        let may = city.map.has_street(street) && !kept.contains(&street);
        assert_eq!(offered.contains(&street), may, "{street:?}");
    }
    assert_eq!(offered.len(), pool(&city, &dawn, 2).len());
}

#[test]
fn a_street_beside_her_routes_is_tried_sooner_than_one_far_from_them() {
    let city = city();
    let dawn = dawn(&city, 2);
    let rim: Vec<StreetId> = dawn.tree.rim();
    let all = pool(&city, &dawn, 0);
    let of_them = all
        .iter()
        .filter(|segment| rim.contains(&segment.key()))
        .count();
    assert!(of_them > 0);
    let first: usize = (0..400)
        .filter(|&seed| rim.contains(&pool(&city, &dawn, seed)[0].key()))
        .count();
    // Drawn alike they would come first as often as their share of the streets; beside the routes they weigh
    // several times as much.
    let alike = 400 * of_them / all.len();
    assert!(first > alike * 2, "{first} of 400, alike {alike}");
}

#[test]
fn a_day_closes_as_many_streets_as_it_draws_and_none_on_her_walk_or_kept_open() {
    let city = city();
    let number = day_closing(&city, 2);
    let mut dawn = dawn(&city, number);
    let wanted = counts::count_on(number, city.map.city_seed()) as usize;
    let (closed, _) = dawn.closes(&city, 3);
    assert_eq!(closed.len(), wanted);
    for seed in 0..20 {
        let (closed, _) = dawn.closes(&city, seed);
        for street in streets_of(&closed) {
            assert!(!walked().contains(&street), "{street:?}");
            assert!(city.map.home_street().key() != street);
        }
    }
    // Every street but the first one closed is kept open for an engine: only that one is left to close.
    let free = streets_of(&closed)[0];
    for segment in city.map.street_network().segments() {
        if segment.key() != free {
            dawn.fires.kept_open.insert(segment.key());
        }
    }
    assert_eq!(streets_of(&dawn.closes(&city, 3).0), [free]);
}

#[test]
fn no_street_closes_in_a_city_with_one_calm_area() {
    let city = city_with(&PARKS[..1], |_| {});
    let dawn = dawn(&city, day_closing(&city, 1));
    assert!(dawn.closes(&city, 1).0.is_empty());
    let two = city_with(&PARKS[..2], |_| {});
    let dawn = self::dawn(&two, day_closing(&two, 1));
    assert!(!dawn.closes(&two, 1).0.is_empty());
}

/// The judgement of one candidate on a city with these parks, these streets shut and this place to reach.
fn holds(city: &City, shut: &[StreetId], places: &[Vec<Cell>]) -> bool {
    let grid = ReachabilityGrid::build(city.now(), None);
    let mut closed = OrderedSet::new();
    for &street in shut {
        closed.insert(street);
    }
    invariant_holds(city.now(), &grid, &city.now().calm_areas(), &closed, places)
}

/// Every street round `block`.
fn round(block: Cell) -> [StreetId; 4] {
    [
        key(block.x, block.y, false),
        key(block.x, block.y + 1, false),
        key(block.x, block.y, true),
        key(block.x + 1, block.y, true),
    ]
}

#[test]
fn two_calm_areas_stay_within_reach_of_her_door() {
    let city = city();
    assert!(holds(&city, &[], &[]));
    assert!(holds(&city, &round(PARKS[2]), &[]), "two are left");
    let mut two = round(PARKS[2]).to_vec();
    two.extend(round(PARKS[1]));
    assert!(!holds(&city, &two, &[]), "one is left");
}

#[test]
fn a_calm_area_is_reached_by_its_calm_ground_and_not_by_the_rest_of_its_lot() {
    // Houses stand between the sidewalk round each of these parks and the park inside it.
    let pocketed = |parks: &[Cell]| {
        city_with(&PARKS, |draft| {
            for &block in parks {
                let lot = crate::drawn::lattice().block_rect(block);
                draft.fill_rect(lot, TileType::Sidewalk);
                draft.fill_rect(lot.grow(-1), TileType::Building);
                draft.fill_rect(lot.grow(-2), TileType::Park);
            }
        })
    };
    assert!(
        holds(&pocketed(&[Cell::new(8, 2)]), &[], &[]),
        "two are left"
    );
    let two = pocketed(&[Cell::new(8, 2), Cell::new(2, 8)]);
    assert!(!holds(&two, &[], &[]), "one is left");
}

#[test]
fn a_place_she_must_reach_keeps_one_of_its_tiles_within_reach() {
    let city = city();
    let rect = city.street(PARKS[2].x, PARKS[2].y, false).tile_rect();
    let cut = round(PARKS[2]);
    // The middle of a street with a barrier at both mouths of it.
    let behind = rect.position + Cell::new(rect.size.x / 2, 1);
    let open = city.street(9, 9, false).tile_rect().position;
    assert!(holds(&city, &[], &[vec![behind]]));
    assert!(!holds(&city, &cut, &[vec![behind]]));
    assert!(
        holds(&city, &cut, &[vec![behind, open]]),
        "one of a place's tiles is enough"
    );
    assert!(
        !holds(&city, &cut, &[vec![open], vec![behind]]),
        "every place is asked"
    );
}

/// A tree at the curb of the middle of every street of `streets`.
fn planted(streets: impl Fn(&City) -> Vec<StreetId>) -> City {
    let mut city = city();
    let trees: Vec<Fixture> = streets(&city)
        .into_iter()
        .map(|street| {
            let segment = city.map.street_network().by_key(street).expect("a street");
            let rect = segment.tile_rect();
            let mut tile = rect.position + Cell::new(rect.size.x / 2, rect.size.y / 2);
            if segment.is_horizontal() {
                tile.y = rect.position.y + 1;
            } else {
                tile.x = rect.position.x + 1;
            }
            let at = city.map.grid().middle_of(tile);
            Fixture::new(FixtureKind::StreetTree, at, tile, street, base::Vec2::ZERO)
        })
        .collect();
    let fixtures = CityFixtures::new(&trees, city.map.grid());
    city = city_with(&PARKS, |draft| draft.lay_fixtures(fixtures));
    city
}

fn every_street(city: &City) -> Vec<StreetId> {
    city.map
        .street_network()
        .segments()
        .iter()
        .map(Segment::key)
        .collect()
}

#[test]
fn a_fallen_tree_lies_only_where_a_tree_stood_and_leaves_its_own_pit_empty() {
    let bare = city();
    let lined = planted(every_street);
    let mut fallen = 0;
    let number = day_closing(&bare, 2);
    for seed in 0..20 {
        let (closed, _) = dawn(&bare, number).closes(&bare, seed);
        assert!(
            closed
                .iter()
                .all(|closure| closure.kind() != ClosureKind::FallenTree)
        );
        let (closed, today) = dawn(&lined, number).closes(&lined, seed);
        let felled: Vec<StreetId> = closed
            .iter()
            .filter(|closure| closure.kind() == ClosureKind::FallenTree)
            .map(|closure| closure.street().expect("a street's").key())
            .collect();
        fallen += felled.len();
        // The pit of the tree that fell is empty, and every other tree stands.
        for tree in lined.map.fixtures().of_kind(FixtureKind::StreetTree) {
            assert_eq!(
                today.is_tree_pit_emptied(tree.tile()),
                felled.contains(&tree.street()),
                "seed {seed}: {:?}",
                tree.street()
            );
        }
    }
    assert!(
        fallen > 20,
        "most closed streets that have trees get one: {fallen}"
    );
}

#[test]
fn a_street_without_trees_takes_its_cause_from_the_days_hand() {
    let city = city();
    let number = day_closing(&city, 2);
    let hand = counts::kinds_for(number, city.map.city_seed());
    for seed in 0..20 {
        let (closed, _) = dawn(&city, number).closes(&city, seed);
        let mut left = hand.clone();
        for closure in closed {
            let kind = closure.kind();
            if kind == ClosureKind::Crane {
                continue;
            }
            let at = left
                .iter()
                .position(|&held| held == kind)
                .expect("in the hand");
            left.remove(at);
        }
    }
}

#[test]
fn a_crane_closes_a_street_under_a_house_large_enough_and_no_other() {
    let bare = city();
    let built = city_with(&PARKS, |draft| {
        for block in CellRect::at(base::Cell::ZERO, base::Cell::new(11, 11)).cells() {
            if !PARKS.contains(&block) {
                draft.add_building_lot(crate::drawn::lattice().block_rect(block));
            }
        }
    });
    let number = day_closing(&built, 2);
    let mut cranes = 0;
    for seed in 0..30 {
        let (closed, _) = dawn(&bare, number).closes(&bare, seed);
        assert!(
            closed
                .iter()
                .all(|closure| closure.kind() != ClosureKind::Crane),
            "no house is large enough for one"
        );
        for closure in dawn(&built, number).closes(&built, seed).0 {
            if closure.kind() != ClosureKind::Crane {
                continue;
            }
            cranes += 1;
            let street = closure.street().expect("a street's");
            assert!(
                RoadClosure::takes_a_crane(&built.map, street),
                "{:?}",
                street.key()
            );
        }
    }
    assert!(cranes > 0, "no crane in thirty days");
}

#[test]
fn a_fenced_parks_fence_is_no_street_of_the_days_quota() {
    let city = city();
    let number = day_closing(&city, 1);
    let mut fenced = city.today.clone();
    let wishes = DawnWishes {
        day: number,
        act: 1,
        fenced: Some((PARKS[1], 1)),
        spent_calm: vec![PARKS[1]],
    };
    fenced.repaint(
        &city.map,
        &facts::CityState::new(),
        &wishes,
        &mut RunTrace::new(),
    );
    let fenced = City {
        map: city.map.clone(),
        today: fenced,
    };
    assert_eq!(fenced.today.fenced_park_block(), Some(PARKS[1]));
    let (closed, _) = dawn(&fenced, number).closes(&fenced, 2);
    let park: Vec<&RoadClosure> = closed
        .iter()
        .filter(|closure| closure.kind() == ClosureKind::Park)
        .collect();
    assert_eq!(park.len(), ParkFence::fence(&fenced.map, PARKS[1]).len());
    assert!(!park.is_empty());
    let streets = closed.len() - park.len();
    assert_eq!(
        streets as i64,
        counts::count_on(number, city.map.city_seed())
    );
    assert!(
        closed[streets..]
            .iter()
            .all(|closure| closure.kind() == ClosureKind::Park)
    );
}

#[test]
fn a_street_between_two_routes_is_tried_sooner_than_another_beside_them() {
    let city = city();
    let mut dawn = dawn(&city, 2);
    let gap = dawn.tree.rim()[0];
    let mut found = FoundCorridor::default();
    found.gaps.insert(gap);
    dawn.tree = tree_with(&city, &walked(), false, found);
    let first = |street: StreetId| {
        (0..600)
            .filter(|&seed| pool(&city, &dawn, seed)[0].key() == street)
            .count()
    };
    let beside: usize = dawn.tree.rim()[1..]
        .iter()
        .map(|&street| first(street))
        .sum();
    let each = beside / (dawn.tree.rim().len() - 1);
    assert!(first(gap) > each * 2, "{} against {each}", first(gap));
}

#[test]
fn a_refused_closure_leaves_no_barrier_behind_for_the_next_one() {
    // Two streets alone lead away from hers, so one of them may close and then not the other.
    let ways = [key(1, 5, false), key(3, 5, false)];
    let city = city_with(&PARKS[..2], |draft| {
        for street in [
            key(2, 4, true),
            key(2, 5, true),
            key(3, 4, true),
            key(3, 5, true),
        ] {
            let network = draft.laid().street_network();
            let rect = network.by_key(street).expect("a street").tile_rect();
            draft.fill_rect(rect, TileType::Building);
        }
    });
    let far = key(9, 9, false);
    let number = day_closing(&city, 3);
    let mut dawn = self::dawn(&city, number);
    dawn.tree = tree_along(&city, &[]);
    for segment in city.map.street_network().segments() {
        if !ways.contains(&segment.key()) && segment.key() != far {
            dawn.fires.kept_open.insert(segment.key());
        }
    }
    for seed in 0..30 {
        let closed = streets_of(&dawn.closes(&city, seed).0);
        assert_eq!(closed.len(), 2, "seed {seed}: {closed:?}");
        assert!(closed.contains(&far));
    }
    // The log is told of the one that was refused after all.
    let told = (0..30).any(|seed| {
        let mut trace = RunTrace::new();
        dawn.closes_telling(&city, seed, &mut trace);
        trace.take().iter().any(|note| note.kind == "plan")
    });
    assert!(told);
}

#[test]
fn a_fenced_parks_ground_is_no_way_to_anything() {
    let city = city();
    let areas = city.now().calm_areas();
    let mut today = city.today.clone();
    let wishes = DawnWishes {
        day: 8,
        act: 1,
        fenced: Some((PARKS[1], 1)),
        spent_calm: vec![PARKS[1]],
    };
    today.repaint(
        &city.map,
        &facts::CityState::new(),
        &wishes,
        &mut RunTrace::new(),
    );
    let grid = ReachabilityGrid::build(city.now(), None);
    let mut shut = OrderedSet::new();
    for street in round(PARKS[2]) {
        shut.insert(street);
    }
    assert!(invariant_holds(city.now(), &grid, &areas, &shut, &[]));
    let fenced = CityNow {
        map: &city.map,
        today: &today,
    };
    assert!(!invariant_holds(fenced, &grid, &areas, &shut, &[]));
}

/// Houses over every street beyond `(4, 5)` but the one past it: closing the street before that one, `CUT`, is all that
/// stands between her door and `BEYOND`, and the rest of the city is as near as before.
const CUT: (i32, i32, bool) = (3, 5, false);
const BEYOND: (i32, i32, bool) = (4, 5, false);

/// The drawn city with `BEYOND` a dead end, and `more` besides.
fn city_with_a_dead_end(more: impl FnOnce(&mut facts::CityDraft)) -> City {
    city_with(&PARKS, |draft| {
        for street in [
            key(4, 4, true),
            key(4, 5, true),
            key(5, 5, false),
            key(5, 4, true),
            key(5, 5, true),
        ] {
            let network = draft.laid().street_network();
            let rect = network.by_key(street).expect("a street").tile_rect();
            draft.fill_rect(rect, TileType::Building);
        }
        more(draft);
    })
}

/// Over some seeds, the streets a day closes of the two left to close: the one the dead end lies behind, and one far
/// off.
fn closed_of_two(city: &City, day: i64, region: RegionPlan) -> Vec<Vec<StreetId>> {
    let cut = key(CUT.0, CUT.1, CUT.2);
    let far = key(9, 9, false);
    let mut dawn = dawn(city, day);
    dawn.tree = tree_along(city, &[]);
    dawn.region = region;
    for segment in city.map.street_network().segments() {
        if segment.key() != cut && segment.key() != far {
            dawn.fires.kept_open.insert(segment.key());
        }
    }
    (0..30)
        .map(|seed| streets_of(&dawn.closes(city, seed).0))
        .collect()
}

/// The day whose task is at a place of `kind`.
fn day_of(kind: TargetKind) -> i64 {
    (1..=RUN_LENGTH_DAYS)
        .find(|&day| narrow_target_on(day).is_some_and(|step| step.target_kind == kind))
        .expect("a task is there on some day")
}

/// A day that closes a street and has no such place.
fn day_without_a_task(city: &City) -> i64 {
    (day_closing(city, 1)..=RUN_LENGTH_DAYS)
        .find(|&day| {
            counts::count_on(day, city.map.city_seed()) > 0 && narrow_target_on(day).is_none()
        })
        .expect("a day closes a street and has no task at one place")
}

/// On the day of the task the street before it never closes, on another day it does.
fn assert_stays_in_reach(city: &City, day: i64, region: impl Fn() -> RegionPlan) {
    let cut = key(CUT.0, CUT.1, CUT.2);
    assert!(counts::count_on(day, city.map.city_seed()) > 0);
    let closed = closed_of_two(city, day, region());
    assert!(
        closed.iter().all(|streets| !streets.contains(&cut)),
        "day {day}: the task is cut off"
    );
    assert!(closed.iter().any(|streets| !streets.is_empty()));
    let closed = closed_of_two(city, day_without_a_task(city), region());
    assert!(closed.iter().any(|streets| streets.contains(&cut)));
}

#[test]
fn the_power_stations_front_door_is_never_closed_off_on_the_day_she_is_sent_there() {
    let beyond = key(BEYOND.0, BEYOND.1, BEYOND.2);
    let city = city_with_a_dead_end(|draft| {
        let network = draft.laid().street_network();
        let rect = network.by_key(beyond).expect("a street").tile_rect();
        let door = CellRect::new(rect.position.x + rect.size.x / 2 - 1, rect.position.y, 2, 1);
        draft.record_power_station(CellRect::new(0, 0, 2, 1), beyond, door);
    });
    assert_stays_in_reach(&city, day_of(TargetKind::StationDoor), RegionPlan::new);
}

/// A square's statue stops a walk as a precinct's posts do: a way round that leads past one is no way to her task.
#[test]
fn a_way_round_past_a_statue_does_not_let_the_street_to_her_task_close() {
    let block = Cell::new(4, 4);
    let lot = crate::drawn::lattice().block_rect(block);
    let way_round = |has_a_statue: bool| {
        city_with_a_dead_end(|draft| {
            let column = CellRect::new(lot.center().x, lot.position.y, 2, lot.size.y);
            draft.fill_rect(column, TileType::Sidewalk);
            if has_a_statue {
                let footing = CellRect::new(column.position.x, column.center().y, 2, 1);
                let mut layout = BlockLayout::new();
                layout.carve_monument(footing, Monument::Statue);
                draft.carve_block(block, layout);
                draft.index_posts();
            }
        })
    };
    let region = |city: &City| {
        let mut region = RegionPlan::new();
        region.add_door(city.street(BEYOND.0, BEYOND.1, false));
        region
    };
    let (day, shut) = (day_of(TargetKind::Door), way_round(true));
    assert_stays_in_reach(&shut, day, || region(&shut));
    let open = way_round(false);
    let cut = key(CUT.0, CUT.1, CUT.2);
    let closed = closed_of_two(&open, day, region(&open));
    assert!(closed.iter().any(|streets| streets.contains(&cut)));
}

#[test]
fn the_door_of_a_region_she_is_sent_to_is_never_closed_off_on_that_day() {
    let city = city_with_a_dead_end(|_| {});
    let region = || {
        let mut region = RegionPlan::new();
        region.add_door(city.street(BEYOND.0, BEYOND.1, false));
        region
    };
    assert_stays_in_reach(&city, day_of(TargetKind::Door), region);
}

/// Carried from `tests/routes_closures_rig.gd`: the check of a closure is the second opinion and not the guard. A
/// barrier stands on its own street, so every street off her routes shut at once cuts neither her way, the junctions
/// on it included, nor the calm her routes lead to.
#[test]
fn the_streets_off_her_routes_shut_together_cut_neither_her_way_nor_the_calm() {
    let city = city();
    // Her own street, from its corner up beside the park above her door and down to the top of the one below it.
    let mut routes = vec![key(2, 5, false), key(2, 8, false)];
    routes.extend((1..8).map(|y| key(2, y, true)));
    let walk: Vec<Vec<Cell>> = routes
        .iter()
        .flat_map(|key| {
            let segment = city.map.street_network().by_key(*key).expect("a street");
            let rect = segment.tile_rect();
            // One tile on into the junction at either end.
            let along = if segment.is_horizontal() {
                Cell::RIGHT
            } else {
                Cell::DOWN
            };
            city.map.rect_tiles(CellRect::at(
                rect.position - along,
                rect.size + along + along,
            ))
        })
        .filter(|&tile| city.map.is_walkable(tile))
        .map(|tile| vec![tile])
        .collect();
    let off: Vec<StreetId> = city
        .map
        .street_network()
        .segments()
        .iter()
        .map(Segment::key)
        .filter(|street| !routes.contains(street))
        .collect();
    assert!(holds(&city, &off, &walk));
}
