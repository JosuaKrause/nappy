//! Reads the dawn recorder's files as far as a dawn is given them: the city and the run, the ground as the seals left it,
//! the day's routes and lessons, what stands beside the plans, and what the dawn came to.

use base::{
    BlockerRole, Cell, CellRect, CitySizes, GroundShape, Json, OrderedMap, OrderedSet, RunTrace,
    StreetId, StreetLattice, Vec2,
};
use facts::record::{
    CITY_FORM, CLOSURES_FORM, DAY_PLAN_FORM, Dawn, FIRES_FORM, Form, LESSON_WALK_FORM,
    LOCATIONS_FORM, ROUTES_FORM, RUN_FORM, Reading, Recorded, TODAY_FORM, from_bits, read_file,
};
use facts::{
    CityMap, CityNow, ClosureKind, Corridor, DawnWishes, DayWalk, EventPlan, FireStreets,
    FoundCorridor, GrownRoutes, HeldFor, LaidLessonWalk, Location, LocationKind, Mover,
    ReachabilityGrid, RoadClosure, RoadDugUp, RouteBranch, RouteTree, RunState, Today,
    TutorialRoute, WalkUnit,
};
use rows::body_spec::Span;
use rows::event_def::Pavement;
use rows::tutorial_lessons::{From, Lesson, Sidewalk, Slot as LessonSlot};
use rows::{Aftermath, BodySpec, DaySpec, EventCatalogue, EventDef, PlacementView};
use std::path::PathBuf;
use std::rc::Rc;

fn folder(named: &str, beside: &str) -> PathBuf {
    std::env::var_os(named).map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join(beside),
        PathBuf::from,
    )
}

fn dawns() -> PathBuf {
    folder("DAWN_ANSWERS", "../facts/tests/old_game/dawns")
}

/// The days of the recorded dawns, each with its seed.
pub fn days() -> Vec<(i64, i64)> {
    named(&dawns(), "day-plan", ".json")
}

/// What the phases of a day asked and left, one line each; `None` for a day that was not asked about.
pub fn answers(seed: i64, day: i64) -> Option<String> {
    let folder = folder("OLD_GAME_ANSWERS", "src/order/tests/answers");
    std::fs::read_to_string(folder.join(format!("phases-{seed}-{day}.jsonl"))).ok()
}

fn named(folder: &std::path::Path, word: &str, end: &str) -> Vec<(i64, i64)> {
    let mut found: Vec<(i64, i64)> = std::fs::read_dir(folder)
        .unwrap_or_else(|why| panic!("{}: {why}", folder.display()))
        .filter_map(|entry| {
            let name = entry.ok()?.file_name().into_string().ok()?;
            let stem = name.strip_prefix(word)?.strip_prefix('-')?;
            let (seed, day) = stem.strip_suffix(end)?.split_once('-')?;
            Some((seed.parse().ok()?, day.parse().ok()?))
        })
        .collect();
    found.sort_unstable();
    found
}

fn value(name: &str, result: &str, form: &Form) -> Json {
    let path = dawns().join(format!("{name}.json"));
    let text =
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
    let read = read_file(&text, result, form);
    read.unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why))
        .1
}

pub fn field<'a>(of: &'a Json, name: &str) -> &'a Json {
    of.get(name).unwrap_or_else(|| panic!("no field {name}"))
}

pub fn list(of: &Json) -> &[Json] {
    of.as_list().expect("a list")
}

pub fn whole(of: &Json) -> i64 {
    of.as_i64().expect("a whole number")
}

pub fn wholes(of: &Json) -> Vec<i64> {
    list(of).iter().map(whole).collect()
}

pub fn yes(of: &Json) -> bool {
    of.as_bool().expect("a yes or no")
}

pub fn said(of: &Json) -> &str {
    of.as_str().expect("words")
}

pub fn tile(of: &Json) -> Cell {
    Cell::new(whole(&list(of)[0]) as i32, whole(&list(of)[1]) as i32)
}

pub fn street(of: &Json) -> StreetId {
    StreetId {
        junction: tile(of),
        runs_up: whole(&list(of)[2]) == 1,
    }
}

pub fn area(of: &Json) -> CellRect {
    let n = |at: usize| whole(&list(of)[at]) as i32;
    CellRect::new(n(0), n(1), n(2), n(3))
}

pub fn place(of: &Json) -> Vec2 {
    let part = |at: usize| from_bits(&list(of)[at]).expect("a number by its bits");
    Vec2::new(part(0), part(1))
}

pub fn tiles(of: &Json) -> Vec<Cell> {
    list(of).iter().map(tile).collect()
}

fn streets(of: &Json) -> Vec<StreetId> {
    list(of).iter().map(street).collect()
}

fn pairs(of: &Json) -> impl Iterator<Item = (&Json, &Json)> {
    list(of).iter().map(|pair| (&list(pair)[0], &list(pair)[1]))
}

/// What there is of `of`, `null` for nothing.
pub fn maybe(of: &Json) -> Option<&Json> {
    (*of != Json::Null).then_some(of)
}

/// Whether a Rust name and an old one say the same.
pub fn same_word(ours: &str, old: &str) -> bool {
    ours.to_lowercase() == old.replace('_', "").to_lowercase()
}

/// The city of a run and its rows.
#[derive(Clone)]
pub struct City {
    pub seed: i64,
    pub sizes: CitySizes,
    pub lattice: Rc<StreetLattice>,
    pub rows: EventCatalogue,
    pub map: CityMap,
}

pub fn city(seed: i64) -> City {
    let cities = std::fs::read_to_string(dawns().join("cities.list")).expect("the list of cities");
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
    let sizes = CitySizes::read(&asked);
    let lattice = Rc::new(StreetLattice::new(&sizes, None));
    let file = value(&format!("city-{seed}"), CITY_FORM.name, &CITY_FORM);
    let map = CityMap::of_a_file(&file, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    City {
        seed,
        sizes,
        lattice,
        rows,
        map,
    }
}

/// Whether a plan is a seal, a body of the region wall or a door: what is planned before the dawn and stands beside the
/// day's plans, unlike the masts and the playgrounds, which the phases place.
pub fn stands_beside(plan: &EventPlan) -> bool {
    plan.is_a_fixed_part() && plan.mast_id().is_empty() && !plan.is_ambient()
}

/// What a recorded day's dawn is given, and the plans and places it came to.
#[derive(Clone)]
pub struct Day {
    pub at: String,
    pub day: i64,
    pub run: RunState,
    pub spec: DaySpec,
    pub today: Today,
    pub walk: DayWalk,
    pub tutorial: Option<TutorialRoute>,
    pub fires: FireStreets,
    pub doors: Vec<Vec2>,
    /// The day's plans, in their order: what the phases placed, the seals, the wall's bodies and the doors.
    pub plans: Vec<EventPlan>,
    /// The calm area the day sets aside.
    pub besides: Cell,
    pub locations: Json,
}

impl Day {
    pub fn seed(&self) -> i64 {
        whole(field(&self.locations, "day_seed"))
    }

    /// How many plans the phases placed; the seals come after them.
    pub fn placed(&self) -> usize {
        let first = self.plans.iter().position(stands_beside);
        first.unwrap_or(self.plans.len())
    }

    /// What stands beside the day's plans while they are made: the seals and the wall's bodies.
    pub fn standing(&self) -> Vec<EventPlan> {
        let beside = &self.plans[self.placed()..];
        beside
            .iter()
            .filter(|plan| !plan.is_door())
            .cloned()
            .collect()
    }
}

pub fn day(city: &City, day: i64) -> Day {
    let at = format!("{}-{day}", city.seed);
    let (run, mut today) = painted(city, day, &at);
    let routes = routes(city, &today, &at);
    seal(city, &mut today, &at);
    let named = |form: &Form| value(&format!("{}-{at}", form.name), form.name, form);
    let made = named(&DAY_PLAN_FORM);
    let fires = named(&FIRES_FORM);
    let lesson = dawns().join(format!("lesson-walk-{at}.json"));
    let set_of = |name: &str| streets(field(&fires, name)).into_iter().collect();
    Day {
        day,
        run,
        spec: DaySpec::for_day(day, base::tuning::day_length(day)),
        today,
        walk: DayWalk::Routes(Box::new(routes)),
        tutorial: lesson
            .exists()
            .then(|| tutorial(city, &named(&LESSON_WALK_FORM))),
        fires: FireStreets {
            may_burn: set_of("may_burn"),
            kept_open: set_of("kept_open"),
        },
        doors: list(field(&made, "doors")).iter().map(place).collect(),
        plans: list(field(&made, "plans"))
            .iter()
            .map(|told| plan(city, day, told))
            .collect(),
        besides: tile(field(&made, "besides")),
        locations: named(&LOCATIONS_FORM),
        at,
    }
}

/// The places of the day as they lay before the first phase, none held.
pub fn places(city: &City, day: &Day) -> Vec<Location> {
    let recorded = list(field(&day.locations, "locations"));
    let segments = city.map.street_network().segments();
    let kinds = [
        LocationKind::Sidewalk,
        LocationKind::Section,
        LocationKind::Alley,
        LocationKind::Open,
        LocationKind::Junction,
    ];
    let views = [
        PlacementView::OnTheRoute,
        PlacementView::RouteAdjacent,
        PlacementView::OffTheRoute,
    ];
    let made = recorded.iter().map(|of| {
        let key = maybe(field(of, "street")).map(street);
        let kind = said(field(of, "kind"));
        let view = said(field(of, "view"));
        let kind = kinds
            .iter()
            .find(|one| same_word(&format!("{one:?}"), kind));
        let view = views
            .iter()
            .find(|one| same_word(&format!("{one:?}"), view));
        Location::new(
            key.map(|key| {
                *segments
                    .iter()
                    .find(|one| one.key() == key)
                    .expect("a street")
            }),
            whole(field(of, "section")),
            area(field(of, "tiles")),
            place(field(of, "center")),
            *view.expect("a view"),
            yes(field(of, "available")),
            *kind.expect("a kind of place"),
            area(field(of, "whole")),
        )
    });
    made.collect()
}

/// The lesson walk made again. Its bend, its mouths and the ground kept for it are read by the seals and the routes alone.
fn tutorial(city: &City, walk: &Json) -> TutorialRoute {
    let areas = |name: &str| list(field(walk, name)).iter().map(area).collect::<Vec<_>>();
    let laid = LaidLessonWalk {
        doorstep_street: street(field(walk, "doorstep_street")),
        junctions: tiles(field(walk, "junctions")),
        lesson_streets: streets(field(walk, "lesson_streets")),
        lessons: pairs(field(walk, "lessons"))
            .map(|(name, street)| (lesson(said(name)), whole(street)))
            .collect(),
        sides: wholes(field(walk, "sides")),
        also_open: streets(field(walk, "also_open")),
        left_open: areas("left_open"),
        park_block: tile(field(walk, "park_block")),
        park_rect: area(field(walk, "park_rect")),
        park_street: maybe(field(walk, "park_street")).map(street),
        remembered_park: area(field(walk, "remembered_park")),
        units: list(field(walk, "units"))
            .iter()
            .map(|unit| WalkUnit {
                rect: area(field(unit, "rect")),
                step: tile(field(unit, "step")),
                starts_after: whole(field(unit, "starts_after")),
                is_street: yes(field(unit, "is_street")),
            })
            .collect(),
        slots: list(field(walk, "slots")).iter().map(slot).collect(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: OrderedSet::new(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, &city.map)
}

fn lesson(name: &str) -> Lesson {
    [
        Lesson::AShutSidewalk,
        Lesson::NoiseWithLessRoom,
        Lesson::CrossingWithCars,
        Lesson::CrossingWithNoVan,
        Lesson::TimingTheYeller,
        Lesson::APinchOnHerSidewalk,
        Lesson::CrossingInTraffic,
    ]
    .into_iter()
    .find(|lesson| same_word(&format!("{lesson:?}"), name))
    .unwrap_or_else(|| panic!("no lesson {name:?}"))
}

fn slot(of: &Json) -> LessonSlot {
    let sidewalk = match said(field(of, "sidewalk")) {
        "LINE" => Sidewalk::Line,
        "FAR" => Sidewalk::Far,
        other => panic!("no sidewalk {other:?}"),
    };
    let from = match said(field(of, "from")) {
        "MIDDLE" => From::Middle,
        "ARRIVAL_BOX" => From::ArrivalBox,
        other => panic!("no end {other:?}"),
    };
    let row = lasting(field(of, "row_id")).expect("a row's id");
    LessonSlot::new(row, whole(field(of, "street")), sidewalk, from)
}

/// The run and the ground painted from it as the day began.
fn painted(city: &City, day: i64, at: &str) -> (RunState, Today) {
    let made = Dawn::default();
    let ground_rule = city.lattice.ground_rule();
    let over = Reading {
        made: &made,
        rows: &city.rows,
        sizes: &city.sizes,
        lattice: &city.lattice,
        ground_rule: &ground_rule,
        seed: city.seed,
        day,
    };
    let run = value(&format!("run-{at}"), RUN_FORM.name, &RUN_FORM);
    let mut run = RunState::from_json(&run, &over)
        .unwrap_or_else(|why| panic!("{at}: {} {}", why.at, why.why));
    let mut trace = RunTrace::new();
    run.begin_day(&mut trace);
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

/// Shuts what the day's closures, walls and seals shut, up to the ground the day was planned on.
fn seal(city: &City, today: &mut Today, at: &str) {
    let sealed = value(&format!("today-sealed-{at}"), "today-sealed", &TODAY_FORM);
    let closures: Vec<RoadClosure> = list(field(
        &value(
            &format!("closures-{at}"),
            CLOSURES_FORM.name,
            &CLOSURES_FORM,
        ),
        "closures",
    ))
    .iter()
    .filter_map(|closure| {
        let key = street(maybe(field(closure, "street"))?);
        let segments = city.map.street_network().segments();
        let shut = segments.iter().find(|segment| segment.key() == key);
        let kind = closure_kind(said(field(closure, "kind")));
        Some(RoadClosure::of_a_street(kind, *shut.expect("a street")))
    })
    .collect();
    today.set_closure_tree_pits(&tiles(field(&sealed, "closure_tree_pits")));
    // What a dug-up road shuts beside its bodies is read off the ground it left.
    let told = tiles(field(&sealed, "closed_tiles"));
    let mut bare = today.clone();
    bare.close_streets(&city.map, &closures, &[]);
    let pits: Vec<Cell> = told
        .iter()
        .copied()
        .filter(|tile| !bare.is_closed(*tile))
        .collect();
    let filling = rows::street_filling::roadworks(false);
    today.close_streets(
        &city.map,
        &closures,
        &[RoadDugUp::new(filling, Vec2::ZERO, &pits)],
    );
    today.clear_day_holds();
    for (key, reasons) in pairs(field(&sealed, "held")) {
        let whys = [
            HeldFor::Closure,
            HeldFor::Wall,
            HeldFor::Door,
            HeldFor::Home,
            HeldFor::Seal,
            HeldFor::Noise,
        ];
        for (bit, why) in whys.into_iter().enumerate() {
            if whole(reasons) & (1 << bit) != 0 {
                today.hold_segment(street(key), why);
            }
        }
    }
    for soft in tiles(field(&sealed, "soft_sealed_tiles")) {
        today.seal_soft_tile(soft);
    }
    today.set_seal_tree_pits(&tiles(field(&sealed, "seal_tree_pits")));
    let sorted = |mut all: Vec<Cell>| {
        all.sort_unstable();
        all
    };
    let now = CityNow {
        map: &city.map,
        today,
    };
    assert_eq!(
        sorted(today.closed_tile_set().iter().copied().collect()),
        sorted(told),
        "{at}: the closed tiles"
    );
    let kinds: String = now
        .tile_types()
        .iter()
        .map(|kind| format!("{kind:02x}"))
        .collect();
    assert!(
        kinds == said(field(&sealed, "tiles")),
        "{at}: the kinds of ground"
    );
}

fn closure_kind(name: &str) -> ClosureKind {
    match name {
        "ROADWORKS" => ClosureKind::Roadworks,
        "FALLEN_TREE" => ClosureKind::FallenTree,
        "CRASH" => ClosureKind::Crash,
        "CORDON" => ClosureKind::Cordon,
        "RUBBLE" => ClosureKind::Rubble,
        "CRANE" => ClosureKind::Crane,
        _ => panic!("no closure {name:?}"),
    }
}

fn routes(city: &City, today: &Today, at: &str) -> RouteTree {
    let found = value(&format!("routes-{at}"), ROUTES_FORM.name, &ROUTES_FORM);
    let ways = |of: &Json| -> Vec<Vec<Cell>> { list(of).iter().map(tiles).collect() };
    let grown = GrownRoutes {
        branches: list(field(&found, "branches"))
            .iter()
            .map(|branch| RouteBranch {
                area: tile(field(branch, "area")),
                routes: ways(field(branch, "routes")),
            })
            .collect(),
        parents: pairs(field(&found, "parents"))
            .map(|(node, parent)| (whole(node), whole(parent)))
            .collect(),
        branches_of_node: pairs(field(&found, "branches_of_node"))
            .map(|(node, of)| (whole(node), wholes(of).into_iter().collect()))
            .collect(),
        home_nodes: wholes(field(&found, "home_nodes")).into_iter().collect(),
        home_street: maybe(field(&found, "home_street")).map(street),
        streets: streets(field(&found, "streets")),
        adopted: ways(field(&found, "adopted")),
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
        home_street: maybe(field(corridor, "home_street")).map(street),
    };
    let now = CityNow {
        map: &city.map,
        today,
    };
    let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
    let corridor = Corridor::new(found_corridor, Rc::clone(&grid), &city.map);
    RouteTree::grown(grown, grid, corridor, &city.map)
}

/// A text the rows hold for as long as the program runs.
fn lasting(value: &Json) -> Option<&'static str> {
    value
        .as_str()
        .map(|said| &*Box::leak(said.to_owned().into_boxed_str()))
}

/// The row made again as the recorder's `row_form.gd` says it.
fn row(rows: &EventCatalogue, day: i64, value: &Json) -> Rc<EventDef> {
    let id = said(field(value, "id"));
    let mut start = rows.by_id(id).unwrap_or_else(|| panic!("no row {id}"));
    let level = whole(field(value, "level"));
    if level > 0 {
        start = rows.heated(&start, level);
    }
    if yes(field(value, "notice_of_the_day")) {
        start = start.for_day(day);
    }
    let change = field(value, "body");
    let mut body = start.body().clone();
    let mut is_changed = false;
    if let Some(heap) = lasting(field(change, "heap")) {
        let lattice = start.lattice();
        body =
            BodySpec::filling_a_street(heap, lattice.across().width_px(), lattice.up().width_px())
                .walked_round()
                .parked();
        is_changed = true;
    }
    if let Some(radius) = from_bits(field(change, "point")) {
        body = body.reshaped(GroundShape::point(radius));
        is_changed = true;
    }
    if let Some(wide) = from_bits(field(change, "as_wide_as")) {
        body = body.as_wide_as(wide);
        is_changed = true;
    }
    if yes(field(change, "spans_the_road")) {
        body = body.spanning(Span::Road);
        is_changed = true;
    }
    if let Some(vehicle) = lasting(field(change, "vehicle")) {
        body = body.as_the_vehicle(vehicle);
        is_changed = true;
    }
    let lane = lane(said(field(value, "lane")));
    let leaves_nothing = yes(field(value, "leaves_nothing"));
    let sides = wholes(field(value, "guard_sides"));
    let is_guarded_otherwise = start.look().guard_sides() != sides;
    if lane == start.sidewalk_lane() && !leaves_nothing && !is_guarded_otherwise && !is_changed {
        return start;
    }
    let mut draft = start.redraft();
    draft.pavement_side = lane;
    if leaves_nothing {
        draft.aftermath = Aftermath::none();
    }
    if is_guarded_otherwise {
        draft.look = start.look().guarded_on(&sides);
    }
    draft.body = body;
    draft.build()
}

fn lane(name: &str) -> Pavement {
    [
        Pavement::Any,
        Pavement::AtTheKerb,
        Pavement::AgainstTheBuilding,
        Pavement::AtTheFront,
        Pavement::Parked,
    ]
    .into_iter()
    .find(|lane| same_word(&format!("{lane:?}"), name))
    .unwrap_or_else(|| panic!("no lane {name:?}"))
}

/// The role by the old game's number.
pub fn role_of(number: i64) -> BlockerRole {
    [
        BlockerRole::None,
        BlockerRole::Wall,
        BlockerRole::Friction,
        BlockerRole::SetPiece,
    ][number as usize]
}

type Mark = fn(&mut EventPlan);

/// A recorded plan made again.
pub fn plan(city: &City, day: i64, value: &Json) -> EventPlan {
    let row = row(&city.rows, day, field(value, "row"));
    let way: Vec<Vec2> = list(field(value, "path")).iter().map(place).collect();
    let mut plan = EventPlan::new(&row, place(field(value, "position")), &way);
    plan.face(place(field(value, "facing")));
    let marks: [(&str, Mark); 4] = [
        ("is_door", EventPlan::stand_as_a_door),
        ("in_the_wall", EventPlan::stand_in_the_wall),
        ("is_a_seal", EventPlan::stand_as_a_seal),
        ("permanent", EventPlan::make_permanent),
    ];
    for (name, mark) in marks {
        if yes(field(value, name)) {
            mark(&mut plan);
        }
    }
    if yes(field(value, "silent_from_dawn")) {
        plan.silence_from_dawn();
    }
    let mast = said(field(value, "mast_id"));
    if !mast.is_empty() {
        plan.stand_as_a_mast(mast);
    }
    let role = said(field(value, "role"));
    let role = (0..4)
        .map(role_of)
        .find(|one| same_word(&format!("{one:?}"), role));
    plan.give_role(role.expect("a role"));
    plan
}
