//! The seals held to the old game's recorded dawns (`game/recordings/dawn/`): handed what each dawn gave before them,
//! they give the old seals, fallen fronts, taken sidewalks, held streets and empty tree pits, to the bit.
//!
//! `DAWN_ANSWERS` names another folder of recorded dawns, the large set for one.

use base::hash::hash_text;
use base::{
    Cell, CellRect, CitySizes, FrontPlaces, GroundShape, Json, OrderedMap, OrderedSet, Random,
    RunTrace, StreetId, StreetLattice, Vec2,
};
use facts::record::{
    CITY_FORM, Dawn, FALLEN_FORM, FALLS_FORM, FIRES_FORM, HOUSE_DOORS_FORM, LESSON_WALK_FORM,
    REGION_PLAN_FORM, ROUTES_FORM, RUN_FORM, Reading, Recorded, UPPER_WINDOWS_FORM, bits,
    from_bits, read_file,
};
use facts::{
    AlleyMouth, CityMap, CityNow, Corridor, DawnWishes, DayWalk, EscapeWalk, EventPlan, FallPlaces,
    FireStreets, FoundCorridor, GrownRoutes, HeldFor, LaidLessonWalk, LessonMouth, Mover,
    ReachabilityGrid, RouteBranch, RouteTree, RunState, Today, TutorialRoute,
};
use rows::body_spec::Span;
use rows::event_def::Pavement;
use rows::wall_fall::Wall;
use rows::{Aftermath, DaySpec, EventCatalogue, WallFall};
use seals::{DayToSeal, has_a_fall_on, plan_day};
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
    let result = if name.starts_with("today-sealed") {
        "today-sealed"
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
            let stem = name.strip_prefix("day-plan-")?.strip_suffix(".json")?;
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

/// The first walk, where the day has one: what the seals ask of it.
fn lesson(city: &City, seed: i64, day: i64) -> Option<TutorialRoute> {
    text(&format!("lesson-walk-{seed}-{day}.json"))?;
    let walk = value(&format!("lesson-walk-{seed}-{day}"), &LESSON_WALK_FORM);
    let laid = LaidLessonWalk {
        doorstep_street: street(field(&walk, "doorstep_street")),
        junctions: Vec::new(),
        lesson_streets: Vec::new(),
        lessons: OrderedMap::new(),
        sides: Vec::new(),
        also_open: streets(field(&walk, "also_open")),
        left_open: Vec::new(),
        park_block: tile(field(&walk, "park_block")),
        park_rect: area(field(&walk, "park_rect")),
        park_street: Some(field(&walk, "park_street"))
            .filter(|key| **key != Json::Null)
            .map(street),
        remembered_park: CellRect::default(),
        units: Vec::new(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: list(field(&walk, "side_street_mouths"))
            .iter()
            .map(|mouth| LessonMouth {
                street: street(field(mouth, "street")),
                opens_at_a: yes(field(mouth, "opens_at_a")),
            })
            .collect(),
        alley_mouths: list(field(&walk, "alley_mouths"))
            .iter()
            .map(|mouth| AlleyMouth {
                alley: area(field(mouth, "alley")),
                at_start: yes(field(mouth, "at_start")),
            })
            .collect(),
        named_mouths: list(field(&walk, "named_mouths"))
            .iter()
            .map(|mouth| {
                (
                    (street(field(mouth, "street")), yes(field(mouth, "at_a"))),
                    said(field(mouth, "picture")).to_owned(),
                )
            })
            .collect(),
        kept_ground: OrderedSet::new(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    Some(TutorialRoute::laid(laid, &city.map))
}

/// A recorded plan of a wall or a door made again, as far as what stands there goes.
fn standing(city: &City, of: &Json) -> EventPlan {
    let row = field(of, "row");
    let body = field(row, "body");
    let base = city
        .rows
        .by_id(said(field(row, "id")))
        .expect("a row of the catalogue");
    let mut draft = base.redraft();
    draft.aftermath = Aftermath::none();
    draft.pavement_side = pavement(said(field(row, "lane")));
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

fn pavement(name: &str) -> Pavement {
    [Pavement::Any, Pavement::Parked, Pavement::AtTheKerb]
        .into_iter()
        .find(|lane| same_word(&format!("{lane:?}"), name))
        .unwrap_or_else(|| panic!("no lane is called {name}"))
}

/// Whether a Rust name and an old one say the same.
fn same_word(ours: &str, old: &str) -> bool {
    ours.to_lowercase() == old.replace('_', "").to_lowercase()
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
    }
}

fn old(of: &Json) -> Held {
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
    }
}

fn wall_side(name: &str) -> Wall {
    Wall::ALL
        .into_iter()
        .find(|side| same_word(&format!("{side:?}"), name))
        .expect("a side of a house")
}

fn fall(of: &Json) -> WallFall {
    WallFall::new(
        area(field(of, "lot")),
        wall_side(said(field(of, "side"))),
        place(field(of, "middle")),
        whole(field(of, "floors")),
        whole(field(of, "bricks")),
    )
}

/// The day's seals, asked as the old planner asks them, held to what the dawn recorded. Says how many seals it held.
fn a_day_of_seals(city: &City, seed: i64, day: i64) -> usize {
    let at = format!("{seed}-{day}");
    let (run, mut today) = painted(city, seed, day);
    let walk = DayWalk::Routes(Box::new(routes(city, &today, seed, day)));
    let tutorial = lesson(city, seed, day);
    let region = value(&format!("region-plan-{at}"), &REGION_PLAN_FORM);
    let fires = value(&format!("fires-{at}"), &FIRES_FORM);
    let fires = FireStreets {
        may_burn: streets(field(&fires, "may_burn")).into_iter().collect(),
        kept_open: streets(field(&fires, "kept_open")).into_iter().collect(),
    };
    let walls = streets(field(&region, "walls"));
    let doors = streets(field(&region, "doors"));
    let walled: OrderedSet<Cell> = list(field(&region, "walled_alleys"))
        .iter()
        .map(|lot| area(lot).position)
        .collect();
    let skip: OrderedSet<StreetId> = walls.iter().chain(&doors).copied().collect();
    let plans_of = |name| -> Vec<EventPlan> {
        list(field(&region, name))
            .iter()
            .map(|plan| standing(city, plan))
            .collect()
    };
    let door_plans = plans_of("door_plans");
    let wall_plans = plans_of("wall_plans");

    // The streets the planner holds before the seals.
    let spec = DaySpec::for_day(day, base::tuning::day_length(day));
    let closures = text(&format!("closures-{at}.json")).expect("the day's closures");
    let closures = Json::parse(&closures).expect("the closures are read");
    today.clear_day_holds();
    for closure in list(field(field(&closures, "value"), "closures")) {
        let key = field(closure, "street");
        if *key != Json::Null {
            today.hold_segment(street(key), HeldFor::Closure);
        }
    }
    for &key in &walls {
        today.hold_segment(key, HeldFor::Wall);
    }
    for &key in &doors {
        today.hold_segment(key, HeldFor::Door);
    }
    if spec.keeps_the_home_streets_clear() {
        let home = CellRect::at(city.map.home_block_coordinate(), Cell::ONE);
        for segment in city.map.street_network().around_blocks(home) {
            today.hold_segment(segment.key(), HeldFor::Home);
        }
    }

    let feet = |name: &str, field_name: &str, form| -> FrontPlaces {
        let found = value(&format!("{name}-{at}"), form);
        let mut places = FrontPlaces::default();
        for foot in list(field(&found, field_name)) {
            places.add(place(foot));
        }
        places
    };
    let house_doors = feet("house-doors", "doors", &HOUSE_DOORS_FORM);
    let windows = feet("upper-windows", "windows", &UPPER_WINDOWS_FORM);
    let mut falls = FallPlaces::default();
    for (key, here) in pairs(field(
        &value(&format!("falls-{at}"), &FALLS_FORM),
        "streets",
    )) {
        for one in list(here) {
            falls.add(street(key), fall(one));
        }
    }
    let mut draws = Random::new(hash_text(&format!(
        "{}:{day}:seals",
        run.header().run_seed()
    )));
    let asked = DayToSeal {
        spec: &spec,
        walk: &walk,
        skip_streets: &skip,
        skip_alleys: &walled,
        tutorial: tutorial.as_ref(),
        doors: &door_plans,
        wall: &wall_plans,
        windows: Some(&windows),
        house_doors: Some(&house_doors),
        fires: Some(&fires),
        holds_streets: true,
    };
    let falls_asked = has_a_fall_on(&city.rows, day).then_some(&mut falls);
    let seals = plan_day(
        asked,
        &city.rows,
        &city.map,
        &mut today,
        &mut draws,
        falls_asked,
    );

    let plan = value(&format!("day-plan-{at}"), &facts::record::DAY_PLAN_FORM);
    let recorded: Vec<Held> = list(field(&plan, "plans"))
        .iter()
        .filter(|plan| yes(field(plan, "is_a_seal")))
        .map(old)
        .collect();
    let made: Vec<Held> = seals.iter().map(|plan| ours(city, plan)).collect();
    for (number, (ours, theirs)) in made.iter().zip(&recorded).enumerate() {
        assert_eq!(ours, theirs, "{at}: seal {number} of {}", recorded.len());
    }
    assert_eq!(made.len(), recorded.len(), "{at}: the count of seals");

    let fallen = value(&format!("fallen-{at}"), &FALLEN_FORM);
    let fell: Vec<WallFall> = list(field(&fallen, "walls")).iter().map(fall).collect();
    assert!(falls.fallen() == fell, "{at}: the fallen fronts");

    let sealed = value(&format!("today-sealed-{at}"), &facts::record::TODAY_FORM);
    let in_order = |of: &mut dyn Iterator<Item = Cell>| {
        let mut all: Vec<(i32, i32)> = of.map(|tile| (tile.x, tile.y)).collect();
        all.sort_unstable();
        all
    };
    assert_eq!(
        in_order(&mut today.soft_sealed_tiles().iter().copied()),
        in_order(&mut tiles(field(&sealed, "soft_sealed_tiles")).into_iter()),
        "{at}: the sidewalks taken"
    );
    let whys = [
        HeldFor::Closure,
        HeldFor::Wall,
        HeldFor::Door,
        HeldFor::Home,
        HeldFor::Seal,
        HeldFor::Noise,
    ];
    let held: Vec<(StreetId, i64)> = pairs(field(&sealed, "held"))
        .map(|(key, mask)| (street(key), whole(mask)))
        .collect();
    assert_eq!(
        today.held_streets().size(),
        held.len() as i64,
        "{at}: the streets held"
    );
    for (key, mask) in held {
        for (bit, why) in whys.into_iter().enumerate() {
            assert_eq!(
                today.held_streets().is_for(key, why),
                mask & (1 << bit) != 0,
                "{at}: {key:?} held for {why:?}"
            );
        }
    }
    // Asked of every tree's tile: the old game empties these pits and no more.
    let emptied = tiles(field(&sealed, "seal_tree_pits"));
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
    made.len()
}

#[test]
fn every_recorded_dawn_is_sealed_as_the_old_game_sealed_it() {
    let days = days();
    assert!(!days.is_empty(), "no dawn to ask");
    let mut held = 0;
    let mut cities: Option<(i64, City)> = None;
    for (seed, day) in days {
        if cities.as_ref().is_none_or(|(of, _)| *of != seed) {
            cities = Some((seed, city(seed)));
        }
        let (_, made) = cities.as_ref().expect("made above");
        held += a_day_of_seals(made, seed, day);
    }
    println!("held {held} seals");
}

/// The old game's seals of the last night of the city of seed 1000 (`game/recordings/seals/`): the walk and the walls
/// that can fall as it handed them in, then what it answered, a line a thing, every number by its bits.
const ESCAPE: &str = include_str!("escape/escape-1000.txt");

/// A number of the escape's file.
fn number(word: &str) -> i64 {
    word.parse().expect("a whole number")
}

fn of_hex(word: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(word, 16).expect("a number by its bits"))
}

fn hex(value: f64) -> String {
    format!("{:016x}", value.to_bits())
}

fn pair(at: Vec2) -> String {
    format!("{} {}", hex(at.x()), hex(at.y()))
}

fn a_cell(words: &[&str]) -> Cell {
    Cell::new(number(words[0]) as i32, number(words[1]) as i32)
}

fn a_street(words: &[&str]) -> StreetId {
    StreetId {
        junction: a_cell(words),
        runs_up: number(words[2]) == 1,
    }
}

fn a_wall(words: &[&str]) -> WallFall {
    let lot = CellRect::new(
        number(words[0]) as i32,
        number(words[1]) as i32,
        number(words[2]) as i32,
        number(words[3]) as i32,
    );
    WallFall::new(
        lot,
        wall_side(words[4]),
        Vec2::new(of_hex(words[5]), of_hex(words[6])),
        number(words[7]),
        number(words[8]),
    )
}

fn wall_words(fall: &WallFall) -> String {
    let lot = fall.lot_of_the_house();
    let side = format!("{:?}", fall.side()).to_uppercase();
    format!(
        "fallen {} {} {} {} {side} {} {} {}",
        lot.position.x,
        lot.position.y,
        lot.size.x,
        lot.size.y,
        pair(fall.middle()),
        fall.floors(),
        fall.bricks()
    )
}

fn seal_words(city: &City, plan: &EventPlan) -> String {
    let held = ours(city, plan);
    let sides: Vec<String> = held.guard_sides.iter().map(ToString::to_string).collect();
    format!(
        "seal {} {} [{}] {} {} {} {} {}",
        held.id,
        held.lane,
        sides.join(","),
        held.heap.as_deref().unwrap_or("-"),
        pair(plan.placed_at()),
        pair(plan.body_at()),
        pair(plan.faces()),
        held.path
    )
}

/// No recorded dawn goes past the last day, so the last night's seals are asked for on their own.
#[test]
fn the_last_night_is_sealed_as_the_old_game_sealed_it() {
    let city = city(1000);
    let mut walk = EscapeWalk {
        streets: Vec::new(),
        tiles: OrderedSet::new(),
        street_tiles: OrderedSet::new(),
        end_tiles: OrderedSet::new(),
        starts_in: None,
        start: Vec2::ZERO,
        ends: Vec::new(),
        corridor: None,
    };
    let mut falls = FallPlaces::default();
    let (mut day, mut draws) = (0, String::new());
    let mut theirs = Vec::new();
    for line in ESCAPE.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let rest = &words[1..];
        match words[0] {
            "day" => day = number(rest[0]),
            "draws" => draws = rest[0].to_owned(),
            "street" => walk.streets.push(a_street(rest)),
            "cell" => {
                for tile in city.map.route_cells().rect_of(a_cell(rest)).cells() {
                    walk.tiles.insert(tile);
                }
            }
            "end" => {
                walk.end_tiles.insert(a_cell(rest));
            }
            "starts" => walk.starts_in = Some(a_street(rest)),
            "fall" => falls.add(a_street(rest), a_wall(&rest[3..])),
            "seal" | "fallen" | "next" => theirs.push(line.to_owned()),
            other => panic!("no line is called {other}"),
        }
    }
    let spec = DaySpec::for_section(2, 60.0, "", "E");
    assert_eq!(spec.day_number(), day);
    let walk = DayWalk::Escape(Box::new(walk));
    let skip = OrderedSet::new();
    let alleys = OrderedSet::new();
    let asked = DayToSeal {
        spec: &spec,
        walk: &walk,
        skip_streets: &skip,
        skip_alleys: &alleys,
        tutorial: None,
        doors: &[],
        wall: &[],
        windows: None,
        house_doors: None,
        fires: None,
        holds_streets: false,
    };
    let mut today = Today::new(&city.map);
    let mut stream = Random::new(hash_text(&draws));
    let seals = plan_day(
        asked,
        &city.rows,
        &city.map,
        &mut today,
        &mut stream,
        Some(&mut falls),
    );
    let mut made: Vec<String> = seals.iter().map(|plan| seal_words(&city, plan)).collect();
    made.extend(falls.fallen().iter().map(wall_words));
    made.push(format!("next {}", stream.randi()));
    for (number, (one, other)) in made.iter().zip(&theirs).enumerate() {
        assert_eq!(one, other, "line {number} of {}", theirs.len());
    }
    assert_eq!(made.len(), theirs.len(), "the count of seals and fronts");
    assert!(today.soft_sealed_tiles().is_empty());
    assert_eq!(today.held_streets().size(), 0);
}
