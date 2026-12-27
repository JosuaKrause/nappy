//! The walls, doors, fire streets and closures held to the old game's recorded dawns (`game/recordings/dawn/`): handed
//! what each dawn gave before them, they give the old ones, to the bit.
//!
//! `DAWN_ANSWERS` names another folder of recorded dawns, the large set for one.

use base::hash::hash_text;
use base::{
    Cell, CellRect, CitySizes, FrontPlaces, GroundShape, Json, OrderedMap, Random, RunTrace,
    StreetId, StreetLattice, Vec2,
};
use closures_and_regions::{DayToPlan, plan_closures, plan_fire_streets, plan_walls_and_doors};
use facts::record::{
    CITY_FORM, CLOSURES_FORM, Dawn, FIRES_FORM, HOUSE_DOORS_FORM, REGION_PLAN_FORM, ROUTES_FORM,
    RUN_FORM, Reading, Recorded, TODAY_FORM, bits, from_bits, read_file,
};
use facts::{
    CityMap, CityNow, Closed, Corridor, DawnWishes, EventPlan, FoundCorridor, GrownRoutes, Mover,
    ReachabilityGrid, RouteBranch, RouteTree, RunState, ShutGround, Today,
};
use rows::body_spec::Span;
use rows::event_def::Pavement;
use rows::{Aftermath, DaySpec, EventCatalogue};
use std::path::PathBuf;
use std::rc::Rc;

fn folder() -> PathBuf {
    std::env::var_os("DAWN_ANSWERS").map_or_else(
        || {
            PathBuf::from(concat!(
                env!("CARGO_MANIFEST_DIR"),
                "/../facts/tests/old_game/dawns"
            ))
        },
        PathBuf::from,
    )
}

fn text(name: &str) -> Option<String> {
    std::fs::read_to_string(folder().join(name)).ok()
}

/// The value of one result's file.
fn value(name: &str, form: &facts::record::Form) -> Json {
    let text = text(&format!("{name}.json")).unwrap_or_else(|| panic!("no file {name}"));
    let result = if name.starts_with("today-closed") {
        "today-closed"
    } else {
        form.name
    };
    read_file(&text, result, form)
        .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why))
        .1
}

fn field<'a>(of: &'a Json, name: &str) -> &'a Json {
    of.get(name).unwrap_or_else(|| panic!("no field {name}"))
}

fn list(of: &Json) -> &[Json] {
    of.as_list().expect("a list")
}

fn whole(of: &Json) -> i64 {
    of.as_i64().expect("a whole number")
}

fn yes(of: &Json) -> bool {
    of.as_bool().expect("a yes or no")
}

fn said(of: &Json) -> &str {
    of.as_str().expect("words")
}

fn tile(of: &Json) -> Cell {
    Cell::new(whole(&list(of)[0]) as i32, whole(&list(of)[1]) as i32)
}

fn street(of: &Json) -> StreetId {
    StreetId {
        junction: tile(of),
        runs_up: whole(&list(of)[2]) == 1,
    }
}

fn area(of: &Json) -> CellRect {
    let n = |at: usize| whole(&list(of)[at]) as i32;
    CellRect::new(n(0), n(1), n(2), n(3))
}

fn place(of: &Json) -> Vec2 {
    let part = |at: usize| from_bits(&list(of)[at]).expect("a number by its bits");
    Vec2::new(part(0), part(1))
}

fn tiles(of: &Json) -> Vec<Cell> {
    list(of).iter().map(tile).collect()
}

fn streets(of: &Json) -> Vec<StreetId> {
    list(of).iter().map(street).collect()
}

fn pairs(of: &Json) -> impl Iterator<Item = (&Json, &Json)> {
    list(of).iter().map(|pair| (&list(pair)[0], &list(pair)[1]))
}

fn sizes_of(seed: i64) -> CitySizes {
    let cities = text("cities.list").expect("the list of cities");
    let line = cities
        .lines()
        .find_map(|line| line.strip_prefix(&format!("{seed} ")))
        .expect("the seed is in the list");
    let asked: OrderedMap<String, String> = Json::parse(line)
        .expect("the sizes are a record")
        .as_record()
        .expect("the sizes are a record")
        .iter()
        .map(|(name, size)| (name.clone(), said(size).to_owned()))
        .collect();
    CitySizes::read(&asked)
}

/// The days of the set, each with its seed.
fn days() -> Vec<(i64, i64)> {
    let mut found: Vec<(i64, i64)> = std::fs::read_dir(folder())
        .expect("the folder of the dawns")
        .filter_map(|entry| {
            let name = entry.ok()?.file_name().into_string().ok()?;
            let stem = name.strip_prefix("region-plan-")?.strip_suffix(".json")?;
            let (seed, day) = stem.split_once('-')?;
            Some((seed.parse().ok()?, day.parse().ok()?))
        })
        .collect();
    found.sort_unstable();
    found
}

struct City {
    sizes: CitySizes,
    lattice: Rc<StreetLattice>,
    rows: EventCatalogue,
    map: CityMap,
}

fn city(seed: i64) -> City {
    let sizes = sizes_of(seed);
    let lattice = Rc::new(StreetLattice::new(&sizes, None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let map = CityMap::of_a_file(
        &value(&format!("city-{seed}"), &CITY_FORM),
        &lattice,
        &lattice.ground_rule(),
    )
    .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    City {
        sizes,
        lattice,
        rows,
        map,
    }
}

/// The run of the day, begun, and the ground painted from it.
fn painted(city: &City, seed: i64, day: i64) -> (RunState, Today) {
    let made = Dawn::default();
    let ground_rule = city.lattice.ground_rule();
    let over = Reading {
        made: &made,
        rows: &city.rows,
        sizes: &city.sizes,
        lattice: &city.lattice,
        ground_rule: &ground_rule,
        seed,
        day,
    };
    let mut run = RunState::from_json(&value(&format!("run-{seed}-{day}"), &RUN_FORM), &over)
        .unwrap_or_else(|why| panic!("{seed} {day}: {} {}", why.at, why.why));
    let mut trace = RunTrace::new();
    run.begin_day(&mut trace);
    assert_eq!(run.day(), day);
    run.attempt_spend_mut()
        .block_arcs_mut()
        .begin_day(city.map.plans_by_block(), day, &mut trace);
    let fence = run.facts().fenced_park();
    let wishes = DawnWishes {
        spent_calm: run.settled_this_act(),
        fenced: (fence.x >= 0).then(|| (fence, run.facts().fenced_park_act())),
        act: run.current_act(),
        day,
    };
    let mut today = Today::new(&city.map);
    let arcs = run.attempt_spend().block_arcs();
    today.repaint(&city.map, arcs, &wishes, &mut trace);
    (run, today)
}

fn routes(city: &City, today: &Today, seed: i64, day: i64) -> RouteTree {
    let found = value(&format!("routes-{seed}-{day}"), &ROUTES_FORM);
    let grown = GrownRoutes {
        branches: list(field(&found, "branches"))
            .iter()
            .map(|branch| RouteBranch {
                area: tile(field(branch, "area")),
                routes: list(field(branch, "routes")).iter().map(tiles).collect(),
            })
            .collect(),
        parents: pairs(field(&found, "parents"))
            .map(|(node, parent)| (whole(node), whole(parent)))
            .collect(),
        branches_of_node: pairs(field(&found, "branches_of_node"))
            .map(|(node, of)| (whole(node), list(of).iter().map(whole).collect()))
            .collect(),
        home_nodes: list(field(&found, "home_nodes"))
            .iter()
            .map(whole)
            .collect(),
        home_street: Some(field(&found, "home_street"))
            .filter(|key| **key != Json::Null)
            .map(street),
        streets: streets(field(&found, "streets")),
        adopted: list(field(&found, "adopted")).iter().map(tiles).collect(),
        end_tiles: tiles(field(&found, "end_tiles")).into_iter().collect(),
    };
    let corridor = field(&found, "corridor");
    let depths = said(field(corridor, "node_depth"));
    let found_corridor = FoundCorridor {
        node_depth: (0..depths.len() / 2)
            .map(|at| u8::from_str_radix(&depths[2 * at..2 * at + 2], 16).expect("a byte"))
            .collect(),
        segment_depth: pairs(field(corridor, "segment_depth"))
            .map(|(key, depth)| (street(key), whole(depth)))
            .collect(),
        gaps: streets(field(corridor, "gaps")).into_iter().collect(),
        junctions: tiles(field(corridor, "junctions")),
        home_street: Some(field(corridor, "home_street"))
            .filter(|key| **key != Json::Null)
            .map(street),
    };
    let now = CityNow {
        map: &city.map,
        today,
    };
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    let corridor = Corridor::new(found_corridor, Rc::clone(&grid), &city.map);
    RouteTree::grown(grown, grid, corridor, &city.map)
}

/// What a plan is held to: its row's id, lane, guards and body, its places and the way it faces.
#[derive(Debug, PartialEq)]
struct Held {
    id: String,
    lane: String,
    guard_sides: Vec<i64>,
    position: Vec<Json>,
    body_at: Vec<Json>,
    facing: Vec<Json>,
    path: usize,
    heap: Option<String>,
    is_door: bool,
    /// The place in the day's list of gates of the one whose boom this is.
    gate: Option<i64>,
    /// The ground its body covers: how big a wall in an alley's mouth is, is what shuts the alley.
    ground: ShutGround,
}

fn of_bits(at: Vec2) -> Vec<Json> {
    vec![bits(at.x()), bits(at.y())]
}

fn ours(city: &City, plan: &EventPlan) -> Held {
    let row = plan.row();
    let heap = row.body().loops_as();
    let catalogue = city.rows.by_id(row.id()).expect("a row of the catalogue");
    Held {
        id: row.id().to_owned(),
        lane: format!("{:?}", row.sidewalk_lane()).to_lowercase(),
        guard_sides: row.look().guard_sides().to_vec(),
        position: of_bits(plan.placed_at()),
        body_at: of_bits(plan.body_at()),
        facing: of_bits(plan.faces()),
        path: plan.walks().len(),
        heap: (heap != catalogue.body().loops_as()).then(|| heap.to_owned()),
        is_door: plan.is_door(),
        gate: plan.gate().map(|id| i64::from(id.0)),
        ground: plan.body_ground().clone(),
    }
}

/// A recorded plan made again as far as what stands there goes: its row with the changes the recording names.
fn standing(city: &City, of: &Json) -> EventPlan {
    let row = field(of, "row");
    let body = field(row, "body");
    let base = city
        .rows
        .by_id(said(field(row, "id")))
        .expect("a row of the catalogue");
    let mut draft = base.redraft();
    draft.aftermath = Aftermath::none();
    let lane = said(field(row, "lane")).replace('_', "").to_lowercase();
    draft.pavement_side = [Pavement::Any, Pavement::Parked, Pavement::AtTheKerb]
        .into_iter()
        .find(|one| format!("{one:?}").to_lowercase() == lane)
        .unwrap_or_else(|| panic!("no lane is called {lane}"));
    let sides: Vec<i64> = list(field(row, "guard_sides")).iter().map(whole).collect();
    draft.look = base.look().guarded_on(&sides);
    if let Some(radius) = from_bits(field(body, "point")) {
        draft.body = base.body().reshaped(GroundShape::point(radius));
    }
    if yes(field(body, "spans_the_road")) {
        draft.body = draft.body.spanning(Span::Road);
    }
    let mut plan = EventPlan::new(&draft.build(), place(field(of, "position")), &[]);
    plan.face(place(field(of, "facing")));
    plan
}

fn old(city: &City, of: &Json) -> Held {
    let row = field(of, "row");
    let heap = field(field(row, "body"), "heap");
    Held {
        id: said(field(row, "id")).to_owned(),
        lane: said(field(row, "lane")).replace('_', "").to_lowercase(),
        guard_sides: list(field(row, "guard_sides")).iter().map(whole).collect(),
        position: list(field(of, "position")).to_vec(),
        body_at: list(field(of, "body_at")).to_vec(),
        facing: list(field(of, "facing")).to_vec(),
        path: list(field(of, "path")).len(),
        heap: heap.as_str().map(str::to_owned),
        is_door: yes(field(of, "is_door")),
        gate: field(of, "gate").as_i64(),
        ground: standing(city, of).body_ground().clone(),
    }
}

fn keys(of: &[facts::map::street_network::Segment]) -> Vec<StreetId> {
    of.iter().map(|segment| segment.key()).collect()
}

/// The day's walls, doors, fire streets and closures, asked as the old city asks them. Says how many it held.
fn a_day_of_streets(city: &City, seed: i64, day: i64) -> usize {
    let at = format!("{seed}-{day}");
    let (run, mut today) = painted(city, seed, day);
    let tree = routes(city, &today, seed, day);
    let spec = DaySpec::for_day(day, base::tuning::day_length(day));
    let found = value(&format!("house-doors-{at}"), &HOUSE_DOORS_FORM);
    let mut house_doors = FrontPlaces::default();
    for foot in list(field(&found, "doors")) {
        house_doors.add(place(foot));
    }
    let now = CityNow {
        map: &city.map,
        today: &today,
    };
    let asked = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let region = plan_walls_and_doors(asked, &city.rows, now, Some(&house_doors));

    let recorded = value(&format!("region-plan-{at}"), &REGION_PLAN_FORM);
    assert_eq!(
        keys(region.wall_segments()),
        streets(field(&recorded, "walls")),
        "{at}: the walls"
    );
    assert_eq!(
        keys(region.door_segments()),
        streets(field(&recorded, "doors")),
        "{at}: the doors"
    );
    let lots: Vec<CellRect> = list(field(&recorded, "walled_alleys"))
        .iter()
        .map(area)
        .collect();
    assert!(region.walled_alleys() == lots, "{at}: the walled alleys");
    for (name, plans) in [
        ("wall_plans", region.wall_plans()),
        ("door_plans", region.door_plans()),
    ] {
        let theirs: Vec<Held> = list(field(&recorded, name))
            .iter()
            .map(|of| old(city, of))
            .collect();
        let made: Vec<Held> = plans.iter().map(|plan| ours(city, plan)).collect();
        for (number, (one, other)) in made.iter().zip(&theirs).enumerate() {
            assert_eq!(one, other, "{at}: {name} {number}");
        }
        assert_eq!(made.len(), theirs.len(), "{at}: the count of {name}");
    }
    let gates = list(field(&recorded, "gates"));
    assert_eq!(region.gates().all().len(), gates.len(), "{at}: the gates");
    for (gate, theirs) in region.gates().all().iter().zip(gates) {
        assert_eq!(
            of_bits(gate.ground_point()),
            list(field(theirs, "position")),
            "{at}: a gate's place"
        );
        assert_eq!(gate.holds_cars(), yes(field(theirs, "holds_cars")), "{at}");
    }
    let lights: Vec<Vec<Json>> = list(field(&recorded, "lights_down"))
        .iter()
        .map(|light| list(light).to_vec())
        .collect();
    let down: Vec<Vec<Json>> = region
        .lights_taken_down()
        .iter()
        .map(|light| of_bits(*light))
        .collect();
    assert_eq!(down, lights, "{at}: the lights taken down");

    let fires = plan_fire_streets(asked, &city.rows, now, &region);
    let recorded = value(&format!("fires-{at}"), &FIRES_FORM);
    let in_order = |of: Vec<StreetId>| {
        let mut all = of;
        all.sort_unstable();
        all
    };
    for (name, set) in [
        ("may_burn", &fires.may_burn),
        ("kept_open", &fires.kept_open),
    ] {
        assert_eq!(
            in_order(set.iter().copied().collect()),
            in_order(streets(field(&recorded, name))),
            "{at}: {name}"
        );
    }

    let mut draws = Random::new(hash_text(&format!(
        "{}:{day}:closures",
        run.header().run_seed()
    )));
    let mut trace = RunTrace::new();
    let closures = plan_closures(
        asked, &city.map, &mut today, &region, &fires, &mut draws, &mut trace,
    );
    let recorded = value(&format!("closures-{at}"), &CLOSURES_FORM);
    let theirs: Vec<(String, Option<StreetId>, Option<Cell>)> = list(field(&recorded, "closures"))
        .iter()
        .map(|closure| {
            let key = field(closure, "street");
            let fence = field(closure, "fence");
            (
                said(field(closure, "kind")).replace('_', "").to_lowercase(),
                (*key != Json::Null).then(|| street(key)),
                (*fence != Json::Null).then(|| tile(field(fence, "anchor"))),
            )
        })
        .collect();
    let made: Vec<(String, Option<StreetId>, Option<Cell>)> = closures
        .iter()
        .map(|closure| {
            let fence = match closure.closed() {
                Closed::Park(fence) => Some(fence.anchor),
                Closed::Street(_) => None,
            };
            (
                format!("{:?}", closure.kind()).to_lowercase(),
                closure.street_key().filter(|_| fence.is_none()),
                fence,
            )
        })
        .collect();
    assert_eq!(made, theirs, "{at}: the closures");

    let closed = value(&format!("today-closed-{at}"), &TODAY_FORM);
    // Asked of every tree's tile: the old game empties these pits and no more.
    let emptied = tiles(field(&closed, "closure_tree_pits"));
    for pit in &emptied {
        assert!(today.is_tree_pit_emptied(*pit), "{at}: the pit at {pit:?}");
    }
    for &pit in city.map.fixtures().refused_tiles().iter() {
        assert_eq!(
            today.is_tree_pit_emptied(pit),
            emptied.contains(&pit),
            "{at}: the tree at {pit:?}"
        );
    }
    closures.len() + region.wall_plans().len() + region.door_plans().len()
}

#[test]
fn every_recorded_dawn_is_walled_and_closed_as_the_old_game_did() {
    let days = days();
    assert!(!days.is_empty(), "no dawn to ask");
    let mut held = 0;
    let mut cities: Option<(i64, City)> = None;
    for (seed, day) in days {
        if cities.as_ref().is_none_or(|(of, _)| *of != seed) {
            cities = Some((seed, city(seed)));
        }
        let (_, made) = cities.as_ref().expect("made above");
        held += a_day_of_streets(made, seed, day);
    }
    println!("held {held} closures and bodies");
}
