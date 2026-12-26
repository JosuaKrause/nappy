//! Two days of one run over a city the old game made, through what `facts` makes public, as the root makes them: the run's
//! day and its blocks, the ground, everything written on it in the order `Today` has, and the run told of the fence, the
//! run saved and read between the days. The other files hold each result to the old game's; this one holds that they fit
//! each other from one day to the next, since a root written wrongly goes wrong from the second day on.
//!
//! The routes are the tree the old game grew on day 9, read on both days. What the planners of other parts will choose
//! (which streets are closed, walled, kept by a door and sealed, where an event is put down) is chosen here by the first
//! that may be, other streets on the second day than on the first.
//!
//! Each step of a dawn is one call, and each checks what it finds: some steps write apart from each other, so that
//! nothing they leave at the end of the day tells their order.

use crate::files;
use crate::routes::{dawn, forms};
use base::{Cell, CellRect, DayResult, Json, OrderedSet, RunTrace, StreetId, TileType};
use facts::map::marks_and_lights::ChalkMarks;
use facts::{
    BodyOwner, CalmAreas, CityMap, CityNow, ClosureKind, Corridor, DawnWishes, DayEvents,
    DayStreets, DayWalk, EventPlan, FireStreets, HeldFor, Mover, ReachabilityGrid, RegionPlan,
    RoadClosure, RouteTree, RunState, Segment, Today, WorldMap, blocked_by, is_legal_ground,
    target_ground,
};
use rows::EventCatalogue;
use std::rc::Rc;

/// The day whose ground and tree are recorded: the last of the days the small set has. The run is walked on it and on
/// the day after.
const RECORDED: i64 = 9;

/// The day before the first one walked here, the first of act III, so that what she used on it may be fenced.
const BEFORE: i64 = RECORDED - 1;

/// What a dawn writes on the day's ground, each list in order, to be asked for again at the next dawn.
#[derive(Clone, Debug, Default, PartialEq)]
struct Written {
    held: Vec<StreetId>,
    sealed: Vec<Cell>,
    bodies: Vec<Cell>,
}

impl Written {
    fn found_on(today: &Today) -> Self {
        Self {
            held: in_order(today.held_streets().keys()),
            sealed: in_order(today.soft_sealed_tiles().iter().copied().collect()),
            bodies: in_order(
                today
                    .blocked()
                    .todays_body_tiles()
                    .keys()
                    .copied()
                    .collect(),
            ),
        }
    }
}

fn in_order<T: Ord>(mut all: Vec<T>) -> Vec<T> {
    all.sort_unstable();
    all
}

/// What the day's planners choose, on the ground as `repaint()` left it.
struct Planned {
    streets: DayStreets,
    /// The streets taken off the routes: closed, walled, kept by a door and sealed.
    taken: [Segment; 4],
    /// The tiles of the sealed street that the seal stands on.
    seal: Vec<Cell>,
    /// A heap of garbage, another of the city's each day, and the tile it lies on. No event's number covers it, so it
    /// stays until the day's bodies are let go.
    heap: (u32, Cell),
    /// Every street off the routes, which the day's events are put on.
    off_the_routes: Vec<Segment>,
}

impl Planned {
    /// The pit the closure empties and the pit the seal empties: nothing lists them, so they are asked for one by one.
    fn pits(&self) -> [Cell; 2] {
        let [closed, _, _, sealed] = self.taken;
        [closed.tile_rect().position, sealed.tile_rect().position]
    }
}

/// What a dawn leaves behind for the next one and for the walk.
#[derive(Default)]
struct Dawned {
    written: Written,
    pits: Vec<Cell>,
    /// A calm block she may settle in: not shut, and no route of the day ends there. The last such, which is calm on the
    /// next day too.
    settles_in: Cell,
}

/// A day up to its ground: the run begins it and its blocks are brought to it.
fn the_day_begins(run: &mut RunState, map: &CityMap) {
    let mut trace = RunTrace::new();
    run.begin_day(&mut trace);
    let day = run.day();
    run.attempt_spend_mut()
        .block_arcs_mut()
        .begin_day(map.plans_by_block(), day, &mut trace);
}

/// She settles the baby in the calm block `block`, wins the day, and the run is saved and read again.
fn the_day_ends(run: &mut RunState, block: Cell) {
    let mut trace = RunTrace::new();
    run.remember_where_she_settled(block, &mut trace);
    assert!(run.finish_day(DayResult::Won, None, &mut Vec::new(), &mut trace));
    let saved = run.run_data().write("", true);
    let checkpoint = run.checkpoint().cloned();
    let mut read = RunState::new();
    read.restore_run_data(&Json::parse(&saved).expect("the save is read"));
    read.restore_checkpoint(checkpoint.as_ref());
    *run = read;
}

/// Step 1: the day's ground, painted from the run.
fn paint_the_ground(map: &CityMap, run: &RunState, today: &mut Today) {
    let fence = run.facts().fenced_park();
    let wishes = DawnWishes {
        spent_calm: run.settled_this_act(),
        fenced: (fence.x >= 0).then(|| (fence, run.facts().fenced_park_act())),
        act: run.current_act(),
        day: run.day(),
    };
    let arcs = run.attempt_spend().block_arcs();
    today.repaint(map, arcs, &wishes, &mut RunTrace::new());
}

/// Step 2: the routes, the walls and doors and the closures, planned on this ground with yesterday's still on it.
fn plan_the_streets(
    made: &files::MadeCity,
    day: i64,
    today: &mut Today,
    yesterday: &Written,
) -> Planned {
    let map = &made.map;
    assert_eq!(today.day(), day, "the planners read the ground of the day");
    assert!(
        today
            .closed_tile_set()
            .iter()
            .all(|&tile| today.is_in_the_fenced_park(tile)),
        "no street is closed yet"
    );
    assert_eq!(
        Written::found_on(today),
        *yesterday,
        "what was laid yesterday stands still"
    );
    let now = CityNow { map, today };
    if day == RECORDED {
        let recorded = dawn(map, made.seed, day, &[None, None]);
        let grown_on = CityNow {
            map,
            today: &recorded,
        };
        assert_eq!(now.tile_types(), grown_on.tile_types(), "the tree's ground");
    }
    let line = forms::of_the_city(made.seed)
        .into_iter()
        .skip(2)
        .find(|line| forms::day_of(line).0 == RECORDED)
        .expect("the day's tree is written down");
    let (grown, found) = forms::routes(forms::day_of(&line).1);
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    let corridor = Corridor::new(found, Rc::clone(&grid), map);
    let tree = RouteTree::grown(grown, grid, corridor, map);
    let off_the_routes: Vec<Segment> = map
        .street_network()
        .segments()
        .iter()
        .filter(|street| map.has_street(street.key()) && !tree.is_on_the_tree(street.key()))
        .copied()
        .collect();
    // Four streets a day, so that no street is taken on both.
    let first = 4 * (day - RECORDED) as usize;
    let taken @ [closed, walled, door, sealed] =
        [0, 1, 2, 3].map(|which| off_the_routes[first + which]);
    let mut seal = in_order(map.rect_tiles(sealed.tile_rect()));
    seal.truncate(2);
    let heap = (day as u32, closed.tile_rect().center());
    let mut region = RegionPlan::new();
    region.add_wall(walled);
    region.add_door(door);
    let closures = vec![RoadClosure::of_a_street(ClosureKind::Roadworks, closed)];
    let streets = DayStreets::new(
        now,
        DayWalk::Routes(Box::new(tree)),
        None,
        region,
        closures,
        FireStreets::default(),
    );
    let planned = Planned {
        streets,
        taken,
        seal,
        heap,
        off_the_routes,
    };
    today.set_closure_tree_pits(&planned.pits()[..1]);
    planned
}

/// Step 3: the closed streets, judged with yesterday's bodies still on the ground.
fn close_the_streets(map: &CityMap, today: &mut Today, planned: &Planned, yesterday: &Written) {
    today.close_streets(map, planned.streets.closures(), &[]);
    assert_eq!(
        Written::found_on(today).bodies,
        yesterday.bodies,
        "the streets are closed with yesterday's bodies on them"
    );
}

/// Step 4: yesterday's bodies go, before the day's plan is made and while its holds still stand.
fn let_go_of_the_bodies(today: &mut Today, yesterday: &Written) {
    today.clear_day_obstructions();
    assert_eq!(
        Written::found_on(today).held,
        yesterday.held,
        "the bodies go before the holds"
    );
}

/// Step 5: the streets held for the closures, the walls, the doors and the home.
fn hold_the_streets(map: &CityMap, today: &mut Today, planned: &Planned) {
    today.clear_day_holds();
    for closure in planned.streets.closures() {
        let street = closure.street().expect("a closed street");
        today.hold_segment(street.key(), HeldFor::Closure);
    }
    for segment in planned.streets.region_plan().wall_segments() {
        today.hold_segment(segment.key(), HeldFor::Wall);
    }
    for segment in planned.streets.region_plan().door_segments() {
        today.hold_segment(segment.key(), HeldFor::Door);
    }
    for segment in home_streets(map) {
        today.hold_segment(segment.key(), HeldFor::Home);
    }
}

fn home_streets(map: &CityMap) -> Vec<Segment> {
    let home = CellRect::at(map.home_block_coordinate(), Cell::ONE);
    map.street_network().around_blocks(home)
}

/// Step 6: the seals.
fn lay_the_seals(today: &mut Today, planned: &Planned) {
    let [_, _, _, sealed] = planned.taken;
    today.clear_day_soft_seals();
    for &tile in &planned.seal {
        today.seal_soft_tile(tile);
    }
    today.hold_segment(sealed.key(), HeldFor::Seal);
    today.set_seal_tree_pits(&planned.pits()[1..]);
}

/// Step 7: the day's events, planned on all of that into `events`, their bodies and the heap's.
fn stand_the_events(
    made: &files::MadeCity,
    today: &mut Today,
    planned: &Planned,
    events: &mut DayEvents,
) {
    let now = CityNow {
        map: &made.map,
        today,
    };
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(made.lattice.clone()),
    );
    let row = rows.by_id("dog_walker").expect("a row of the game");
    let walled = planned.streets.region_plan().walled_alleys();
    let mut stood = Vec::new();
    for street in &planned.off_the_routes {
        let legal = street.tile_rect().cells().find(|&tile| {
            now.tile_at(tile) == TileType::Sidewalk && is_legal_ground(now, tile, walled, false)
        });
        if let Some(tile) = legal {
            let id = events.add(EventPlan::new(&row, now.grid().middle_of(tile), &[]));
            stood.push((id, tile));
        }
    }
    for (id, tile) in stood {
        today.obstruct_tiles(BodyOwner::Plan(id), &[tile], false);
    }
    let (number, tile) = planned.heap;
    today.obstruct_tiles(BodyOwner::Garbage(number), &[tile], true);
}

/// One dawn on `today`, which holds what the day before wrote on it, as `yesterday` says.
fn a_dawn(
    made: &files::MadeCity,
    run: &mut RunState,
    today: &mut Today,
    yesterday: &Dawned,
) -> Dawned {
    let map = &made.map;
    the_day_begins(run, map);
    let day = run.day();

    paint_the_ground(map, run, today);
    let planned = plan_the_streets(made, day, today, &yesterday.written);
    close_the_streets(map, today, &planned, &yesterday.written);
    let_go_of_the_bodies(today, &yesterday.written);
    hold_the_streets(map, today, &planned);
    lay_the_seals(today, &planned);
    let now = CityNow { map, today };
    let target = target_ground(now, day, Some(planned.streets.region_plan()));
    let calm = CalmAreas::of(now, &run.settled_this_act(), day, &target);
    assert_eq!(calm.blocks(), today.calm_blocks_now());
    let mut events = DayEvents::over(calm.clone(), Vec::new());
    stand_the_events(made, today, &planned, &mut events);

    // The run is told of the fence.
    if let Some(block) = today.fenced_park_block() {
        run.facts_mut()
            .remember_fenced_park(block, today.fenced_park_act());
    }

    // What stands is this dawn's and nothing of the one before.
    let now = CityNow { map, today };
    let taken = planned.taken;
    let mut held = in_order(
        taken
            .iter()
            .chain(&home_streets(map))
            .map(Segment::key)
            .collect(),
    );
    held.dedup();
    let events_on: Vec<Cell> = events
        .placements()
        .iter()
        .map(|plan| now.grid().tile_at(plan.placed_at()))
        .collect();
    let written = Written {
        held,
        sealed: planned.seal.clone(),
        bodies: in_order(events_on.iter().copied().chain([planned.heap.1]).collect()),
    };
    assert_eq!(Written::found_on(today), written);
    assert!(
        planned
            .pits()
            .iter()
            .all(|&pit| today.is_tree_pit_emptied(pit))
    );
    assert!(
        yesterday
            .pits
            .iter()
            .all(|&pit| !today.is_tree_pit_emptied(pit))
    );
    let whys = [
        HeldFor::Closure,
        HeldFor::Wall,
        HeldFor::Door,
        HeldFor::Seal,
    ];
    for (street, why) in taken.iter().zip(whys) {
        assert!(today.held_streets().is_for(street.key(), why), "{why:?}");
    }

    assert!(
        events.size() > 20,
        "{} streets took an event",
        events.size()
    );
    for &tile in &events_on {
        for street in taken {
            assert!(!street.tile_rect().has_cell(tile), "an event at {tile:?}");
        }
    }

    for block in calm.blocks() {
        let near = events
            .placements()
            .iter()
            .any(|plan| plan.spoils(calm.ground_of(block)));
        assert_eq!(events.is_spoiled(block), near, "{block:?}");
    }
    let marks = ChalkMarks::of(now);
    assert!(!marks.tiles().is_empty());
    for &tile in marks.tiles() {
        assert_eq!(now.tile_at(tile), TileType::Alley, "a mark at {tile:?}");
    }

    // The day's walk and the lattice know of what is shut: the closed street is not walked and no search takes it, and
    // the walled one is barred. Its middle may still be open to an alley.
    let [closed, walled, ..] = taken;
    assert!(!planned.streets.walk().walks_the_street(&closed, None));
    let shut: OrderedSet<StreetId> = [closed.key()].into_iter().collect();
    assert!(now.blocked_segments(&shut).has(&closed.key()));
    assert!(now.is_barred_at(walled.tile_rect().center()));

    // Every area she used this act is left out of the routes, and the fence stands round the first of them.
    let used = run.settled_this_act();
    assert_eq!(in_order(today.shut_calm().to_vec()), in_order(used.clone()));
    let first_used = *used.last().expect("she has used one");
    assert_eq!(today.fenced_park_block(), Some(first_used));
    assert_eq!(run.facts().fenced_park(), first_used);
    let tree = planned.streets.routes().expect("the day has routes");
    assert!(tree.branches().len() > 1, "she has a choice of ways");
    for branch in tree.branches() {
        let area = branch.area;
        assert!(today.calm_blocks_now().contains(&area), "{area:?} is calm");
        assert!(!today.shut_calm().contains(&area), "{area:?} is open");
    }

    // With all of it on the ground, she can still walk from her door to where each route ends, and not past a barrier. A
    // route ends in a cell of two tiles by two, part of which may be a wall.
    let barriers: Vec<Cell> = planned.streets.closures()[0]
        .mouth_rects()
        .iter()
        .flat_map(|&mouth| map.rect_tiles(mouth))
        .collect();
    assert!(barriers.iter().all(|&tile| today.is_closed(tile)));
    let her_grid = ReachabilityGrid::build(now, None);
    let blocked = blocked_by(now, events.placements());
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

    let settles_in = today
        .calm_blocks_now()
        .iter()
        .copied()
        .rfind(|&block| {
            !today.shut_calm().contains(&block)
                && tree.branches().iter().all(|branch| branch.area != block)
        })
        .expect("a calm block off the routes");
    Dawned {
        written,
        pits: planned.pits().to_vec(),
        settles_in,
    }
}

#[test]
fn two_days_of_a_run_hold_together() {
    let made = files::cities("routes.list").remove(0);
    let mut run = RunState::new();
    run.start_run(made.seed);
    run.header_mut().set_day(BEFORE);
    let mut today = Today::new(&made.map);

    // The day before is walked without its ground: she settles in the city's first calm block.
    the_day_begins(&mut run, &made.map);
    let calm = run
        .attempt_spend()
        .block_arcs()
        .calm_blocks(made.map.plans_by_block());
    the_day_ends(&mut run, *calm.first().expect("a calm block"));

    let mut yesterday = Dawned::default();
    for day in [RECORDED, RECORDED + 1] {
        assert_eq!(run.day(), day);
        yesterday = a_dawn(&made, &mut run, &mut today, &yesterday);
        the_day_ends(&mut run, yesterday.settles_in);
    }
    let checkpoint = run
        .checkpoint()
        .and_then(|kept| kept.get("state")?.get("day")?.as_i64());
    assert_eq!(checkpoint, Some(BEFORE), "the act's first dawn is kept");
}
