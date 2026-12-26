//! One whole dawn over a city the old game made, through what `facts` makes public, one result after another as the root
//! makes them: the run's day, the ground, the routes, the closures, the walls, the day's plan. The other files hold each
//! result to the old game's; this one holds that they fit each other.
//!
//! The routes are the tree the old game grew that day. What the planners of other parts will choose (which street is
//! closed, where a wall stands, where an event is put down) is chosen here by the first that may be.

use crate::files;
use crate::routes::{dawn, forms};
use base::{Cell, CellRect, OrderedSet, RunTrace, StreetId, TileType};
use facts::map::marks_and_lights::ChalkMarks;
use facts::{
    CalmAreas, CityNow, ClosureKind, Corridor, DayEvents, DayStreets, DayWalk, EventPlan,
    FireStreets, HeldFor, Mover, ReachabilityGrid, RegionPlan, RoadClosure, RouteTree, RunState,
    Segment, WorldMap, blocked_by, is_legal_ground, target_ground,
};
use rows::EventCatalogue;
use std::rc::Rc;

/// The day whose tree is read: the last of the days the small set has, when streets are closed and walls stand.
const DAY: i64 = 9;

#[test]
fn a_whole_dawn_holds_together() {
    let made = files::cities("routes.list").remove(0);
    let map = &made.map;
    let mut trace = RunTrace::new();

    // The run, at the dawn of its day.
    let mut run = RunState::new();
    run.start_run(made.seed);
    run.header_mut().set_day(DAY);
    run.begin_day(&mut trace);

    // The ground the day paints and shuts, and what is worked out from the painted ground alone.
    let mut today = dawn(map, run.header().run_seed(), run.day(), &[None, None]);
    let marks = {
        let now = CityNow { map, today: &today };
        let marks = ChalkMarks::of(now);
        for &tile in marks.tiles() {
            assert_eq!(now.tile_at(tile), TileType::Alley, "a mark at {tile:?}");
        }
        marks
    };
    assert!(!marks.tiles().is_empty());

    // The routes, grown before anything is closed and read over the ground of the day.
    let line = forms::of_the_city(made.seed)
        .into_iter()
        .skip(2)
        .find(|line| forms::day_of(line).0 == DAY)
        .expect("the day's tree is written down");
    let (grown, found) = forms::routes(forms::day_of(&line).1);
    let tree = {
        let now = CityNow { map, today: &today };
        let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
        let corridor = Corridor::new(found, Rc::clone(&grid), map);
        RouteTree::grown(grown, grid, corridor, map)
    };
    assert!(tree.branches().len() > 1, "she has a choice of ways");
    for branch in tree.branches() {
        let area = branch.area;
        assert!(today.calm_blocks_now().contains(&area), "{area:?} is calm");
        assert!(!today.shut_calm().contains(&area), "{area:?} is open");
    }

    // A street off the routes is closed, another is walled off, and the day's ground knows of both.
    let network = map.street_network();
    let mut free = network
        .segments()
        .iter()
        .filter(|street| !tree.is_on_the_tree(street.key()));
    let closed: Segment = *free.next().expect("a street without a route");
    let walled: Segment = *free.next().expect("another");
    let closures = vec![RoadClosure::of_a_street(ClosureKind::Roadworks, closed)];
    today.close_streets(map, &closures, &[]);
    today.hold_segment(closed.key(), HeldFor::Closure);
    today.hold_segment(walled.key(), HeldFor::Wall);
    let mut region = RegionPlan::new();
    region.add_wall(walled);
    let now = CityNow { map, today: &today };
    let streets = DayStreets::new(
        now,
        DayWalk::Routes(Box::new(tree)),
        None,
        region,
        closures,
        FireStreets::default(),
    );
    let tree = streets.routes().expect("the day has routes");
    assert!(!streets.walk().walks_the_street(&closed, None));
    assert_eq!(streets.closures().len(), 1);
    let middle = |street: &Segment| {
        let tiles: CellRect = street.tile_rect();
        Cell::new(
            tiles.position.x + tiles.size.x / 2,
            tiles.position.y + tiles.size.y / 2,
        )
    };
    // The middle may still be open to an alley; where the barriers stand nobody walks.
    let barriers: Vec<Cell> = streets.closures()[0]
        .mouth_rects()
        .iter()
        .flat_map(|&mouth| map.rect_tiles(mouth))
        .collect();
    assert!(barriers.iter().all(|&tile| today.is_closed(tile)));
    assert!(now.is_barred_at(middle(&walled)));
    let shut: OrderedSet<StreetId> = [closed.key()].into_iter().collect();
    assert!(now.blocked_segments(&shut).has(&closed.key()));

    // The day's plan: an event on the first legal ground of each street that no route runs along.
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(made.lattice.clone()),
    );
    let row = rows.by_id("dog_walker").expect("a row of the game");
    let target = target_ground(now, DAY, Some(streets.region_plan()));
    let calm = CalmAreas::of(now, &run.settled_this_act(), DAY, &target);
    assert_eq!(calm.blocks(), today.calm_blocks_now());
    let mut events = DayEvents::over(calm.clone(), Vec::new());
    let off_the_routes = |street: &&Segment| !tree.is_on_the_tree(street.key());
    for street in network.segments().iter().filter(off_the_routes) {
        let legal = street.tile_rect().cells().find(|&tile| {
            now.tile_at(tile) == TileType::Sidewalk
                && is_legal_ground(now, tile, streets.region_plan().walled_alleys(), false)
        });
        if let Some(tile) = legal {
            events.add(EventPlan::new(&row, now.grid().middle_of(tile), &[]));
        }
    }
    assert!(
        events.size() > 20,
        "{} streets took an event",
        events.size()
    );
    for plan in events.placements() {
        let tile = now.grid().tile_at(plan.placed_at());
        assert!(!closed.tile_rect().has_cell(tile) && !walled.tile_rect().has_cell(tile));
    }
    for block in calm.blocks() {
        let near = events
            .placements()
            .iter()
            .any(|plan| plan.spoils(calm.ground_of(block)));
        assert_eq!(events.is_spoiled(block), near, "{block:?}");
    }

    // With all of it on the ground, she can still walk from her door to where each route ends. A route ends in a cell of
    // two tiles by two, part of which may be a wall.
    let her_grid = ReachabilityGrid::build(now, None);
    let mut blocked = blocked_by(now, events.placements());
    for &tile in today.closed_tile_set().iter() {
        blocked.insert(tile);
    }
    let from = now.grid().tile_at(map.doorstep_world_position());
    let reached = her_grid.flood(&[from], &blocked);
    let ends = tree.end_tiles().iter().copied();
    for end in ends.filter(|&tile| now.is_walkable(tile)) {
        assert!(her_grid.reaches(end, &reached), "the route to {end:?}");
    }
    for tile in barriers {
        assert!(
            !her_grid.reaches(tile, &reached),
            "past a barrier at {tile:?}"
        );
    }
}
