//! What a file may stand in its city, and what it is refused for, on the maker's real city and the real planners of a day:
//! that a scene's thing stands by the day's own rule is what is held, and only the rule's own part knows it.

use super::*;
use crate::city::tests::{Checks, built, json, recipe_of, sizes, with};
use crate::tests::{AnyWalk, catalogue};
use base::{RunTrace, TileType, tuning};
use closures_and_regions::{DayToPlan, plan_walls_and_doors};
use facts::{CityState, DawnWishes, DayWalk, FireStreets};

/// `recipe` stood on its own day, with the held ground after it. `walls` takes posters.
fn stood_on(
    recipe: &Json,
    walls: &[Cell],
    leave: &[Rect],
) -> (Result<SceneSetUp, Vec<String>>, Today) {
    on_city(recipe, &built(recipe).expect("a city"), walls, leave)
}

fn escape_spec() -> DaySpec {
    let length = rows::run_config::FINALE_LENGTH_SECONDS;
    DaySpec::for_section(2, length, "", rows::day_spec::DEFAULT_ESCAPE_BAG)
}

/// The day of `recipe` on `city`, lent with the ground painted for it to `then`, and the ground after. `walls` takes
/// posters and no event stands on `leave`.
pub(super) fn with_day<R>(
    recipe: &Json,
    city: &SceneCity,
    (walls, leave): (&[Cell], &[Rect]),
    then: impl FnOnce(SceneDay<'_>, &mut Today, BuiltWith<'_>) -> R,
) -> (R, Today) {
    let (rows, sizes) = (catalogue(), sizes());
    let map = city.map();
    let day = crate::playrules::day_of(object(recipe, "setup"));
    let spec = if recipe.get("kind").and_then(Json::as_str) == Some("escape") {
        escape_spec()
    } else {
        DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS)
    };
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    let mut today = Today::new(map);
    today.repaint(map, &state, &DawnWishes::default(), &mut RunTrace::new());
    let whole = map.whole_city();
    let now = CityNow {
        map: &whole,
        today: &today,
    };
    let tree = routes::routes_for_day(now, day, None);
    let region = plan_walls_and_doors(
        DayToPlan {
            spec: &spec,
            tree: &tree,
        },
        &rows,
        now,
        None,
    );
    let walk = DayWalk::Routes(Box::new(tree));
    let streets = DayStreets::new(now, walk, None, region, Vec::new(), FireStreets::default());
    let with = BuiltWith {
        rows: &rows,
        sizes: &sizes,
        checks: &Checks,
    };
    let mut run = RunState::new();
    run.start_run(11);
    run.header_mut().set_day(day);
    let day = SceneDay {
        run: &run,
        spec: &spec,
        streets: &streets,
        leave_alone: leave,
        poster_walls: walls,
    };
    let answer = then(day, &mut today, with);
    (answer, today)
}

/// The same on a city that is built already, which what a file stands does not change.
fn on_city(
    recipe: &Json,
    city: &SceneCity,
    walls: &[Cell],
    leave: &[Rect],
) -> (Result<SceneSetUp, Vec<String>>, Today) {
    let rows = catalogue();
    let read = Recipe::read(&rows, &AnyWalk, "a", Some(&recipe.write("", false)), &[]);
    let read = read.expect("a recipe that reads");
    with_day(recipe, city, (walls, leave), |day, today, with| {
        read.stand(city, today, with, day)
    })
}

/// What the events of `recipe` alone are refused for where the doors are those of `region`, with nothing else standing.
fn events_on(recipe: &Json, city: &SceneCity, region: &RegionPlan) -> Vec<String> {
    let setup = object(recipe, "setup");
    with_day(recipe, city, (&[], &[]), |day, today, with| {
        let asked = Asked {
            setup,
            city,
            with,
            day,
        };
        let whole = city.map().whole_city();
        let now = CityNow { map: &whole, today };
        let mut errors = Vec::new();
        let at = object(setup, "player").get("at");
        let starts_at = asked.position(at, &mut errors).expect("her place");
        let stood = (starts_at, region);
        events::stand(&asked, now, stood, None, &mut Vec::new(), &mut errors);
        errors
    })
    .0
}

fn stood(recipe: &Json) -> SceneSetUp {
    stood_on(recipe, &[], &[])
        .0
        .unwrap_or_else(|why| panic!("{why:?}"))
}

fn refused(recipe: &Json) -> String {
    let why = stood_on(recipe, &[], &[]).0.err();
    why.unwrap_or_else(|| vec!["nothing is refused".to_owned()])
        .join("; ")
}

#[test]
fn a_door_is_the_days_own_and_stands_where_the_day_could_have_one() {
    let gate = recipe_of("trailer-gatehouse.json");
    let set_up = stood(&gate);
    let doors: Vec<StreetId> = set_up
        .region
        .door_segments()
        .iter()
        .map(Segment::key)
        .collect();
    assert_eq!(
        doors,
        [key(&json(r#"{"segment": [7, 6, 0]}"#)).expect("a street")]
    );
    assert_eq!(set_up.region.gates().all().len(), 1);
    assert_eq!(set_up.plans.len(), 3, "two huts and a gate");
    assert!(set_up.plans.iter().all(EventPlan::is_door));
    let elsewhere = with(&gate, "setup.gates.0.segment", "[5, 6, 0]");
    assert!(
        refused(&elsewhere)
            .contains("is not an eligible production checkpoint; eligible streets: [(")
    );
    let early = with(&gate, "setup.day", "1");
    assert!(refused(&early).contains("setup.gates: checkpoints are not available on this day"));
}

#[test]
fn a_barrier_stands_in_the_wall_off_her_routes() {
    let mut trucks = recipe_of("trailer-trucks.json");
    trucks = with(&trucks, "setup.posters", "[]");
    let set_up = stood(&trucks);
    assert_eq!(set_up.region.wall_segments().len(), 1);
    assert!(!set_up.plans.is_empty() && set_up.plans.iter().all(EventPlan::is_in_the_wall));
    let other = with(&trucks, "setup.barriers.0.end", r#""b""#);
    assert_ne!(
        stood(&other).plans[0].placed_at(),
        set_up.plans[0].placed_at()
    );
    let map = built(&trucks).expect("a city");
    let house = map.map().building_lots()[0].position;
    let middle = map.map().grid().middle_of(house);
    let inside = format!("[{}, {}]", middle.x(), middle.y());
    let door = with(&trucks, "setup.player.at", &inside);
    assert!(refused(&door).contains("setup.player.at must be open ground"));
}

#[test]
fn a_seal_shuts_its_street_and_is_told_to_the_day() {
    let choice = with(&recipe_of("trailer-choice.json"), "playback", "{}");
    let choice = with(&choice, "setup.events", "[]");
    let (set_up, today) = stood_on(&choice, &[], &[]);
    let set_up = set_up.expect("the pair of cafes");
    assert_eq!(set_up.plans.len(), 2);
    let sidewalk = base::StreetLattice::new(&base::CitySizes::of_the_game(), None).sidewalk();
    assert_eq!(
        today.soft_sealed_tiles().len() as i64,
        2 * sidewalk,
        "both sidewalks are shut to walkers and the road is not"
    );
    let home = StreetId {
        junction: Cell::new(5, 6),
        runs_up: false,
    };
    assert!(today.held_streets().is_for(home, HeldFor::Home));
    let hers = with(&choice, "setup.seals.0.segment", "[5, 6, 0]");
    assert!(refused(&hers).contains("setup.seals: requires a production off-route, non-home"));
}

#[test]
fn an_event_stands_where_its_row_may_or_the_scene_is_refused() {
    let shouting = recipe_of("walk-into-people.json");
    let set_up = stood(&shouting);
    assert_eq!((set_up.events.len(), set_up.events[0].at), (1, 0));
    assert_eq!(set_up.plans[0].row_id(), "homeless_yeller");
    let at = set_up.plans[0].placed_at();
    let on_the_road = with(
        &shouting,
        "setup.events.0.at",
        &format!("[{}, {}]", at.x() + 1.0, at.y()),
    );
    assert!(refused(&on_the_road).contains("fails ordinary day/ground/route/spacing placement: "));
    let path = with(&shouting, "setup.events.0.path", "[[1, 2]]");
    assert_eq!(
        refused(&path),
        "event shouting.path is not its production route for route_seed"
    );
    let late = with(&shouting, "setup.events.0.age", "3600");
    assert!(refused(&late).contains("event shouting.age cannot skip active simulation"));
    let held = with(&shouting, "setup.events.0.hold", "true");
    assert!(
        refused(&held)
            .contains("event shouting.hold is refused: row homeless_yeller does not pursue her")
    );
    let ground = Rect::new(at.x() - 200.0, at.y() - 200.0, 400.0, 400.0);
    let (kept, _) = stood_on(&shouting, &[], &[ground]);
    assert!(
        kept.expect_err("calm ground she has not used")
            .join("")
            .contains("the day's rules refuse")
    );
    let nameless = with(&shouting, "setup.events.0.at", r#""nowhere""#);
    assert_eq!(refused(&nameless), "unresolved anchor: nowhere");
}

#[test]
fn one_that_is_sent_to_her_stands_where_the_day_would_send_it_from() {
    let dog = recipe_of("trailer-dog.json");
    let set_up = stood(&dog);
    assert!(set_up.events[0].is_held && !set_up.events[0].charges);
    let at = set_up.plans[0].placed_at();
    assert_eq!(set_up.plans[0].walks(), [at]);
    let nearer = with(
        &dog,
        "setup.events.0.at",
        &format!("[{}, {}]", at.x() - 8.0, at.y()),
    );
    assert_eq!(
        refused(&nearer),
        "event dog fails its ordinary director siting"
    );
}

#[test]
fn a_mast_has_a_name_and_stands_on_a_day_of_masts() {
    let masts = with(&recipe_of("task-11-two-masts.json"), "setup.posters", "[]");
    let set_up = stood(&masts);
    let ids: Vec<&str> = set_up.plans.iter().map(EventPlan::mast_id).collect();
    assert_eq!(ids, ["south", "north"]);
    let one =
        json(r#"[{"name": "mast", "row": "loudspeaker", "at": [4316, 3104]}]"#).write("", false);
    let own = stood(&with(&masts, "setup.events", &one));
    let foot = own.plans[0].placed_at();
    assert_eq!(
        own.plans[0].mast_id(),
        rows::event_rules::added_mast_id(foot)
    );
    let fifth = with(&recipe_of("walk-into-people.json"), "setup.events", &one);
    let fifth = with(&fifth, "playback", "{}");
    let city = built(&fifth).expect("a city");
    let today = Today::new(city.map());
    let now = CityNow {
        map: city.map(),
        today: &today,
    };
    let site = dawn_phases::mast_sites_of(&catalogue(), now)[0].foot;
    let at = format!("[{}, {}]", site.x(), site.y());
    let fifth = with(&fifth, "setup.events.0.at", &at);
    assert_eq!(stood(&fifth).plans.len(), 1, "the first day of masts");
    let early = refused(&with(&fifth, "setup.day", "4"));
    assert!(early.contains("event mast fails ordinary day/ground/route/spacing placement"));
    let map = built(&masts).expect("a city");
    let stretch = map.map().stretch().expect("a stretch").clone();
    let (road, _) = stretch
        .tiles
        .iter()
        .find(|(_, kind)| **kind == TileType::Road)
        .expect("a road");
    let at = map.map().grid().middle_of(*road);
    let on_it = with(
        &with(&masts, "setup.events", &one),
        "setup.events.0.at",
        &format!("[{}, {}]", at.x(), at.y()),
    );
    assert!(refused(&on_it).contains("event mast fails ordinary"));
}

#[test]
fn a_poster_hangs_once_on_a_wall_that_takes_one() {
    let slide = recipe_of("tear-slide.json");
    let entries = list(object(&slide, "setup"), "posters");
    let city = built(&slide).expect("a city");
    let grid = city.map().grid();
    let walls: Vec<Cell> = entries
        .iter()
        .map(|entry| grid.tile_at(place(entry.get("at").expect("a place"))))
        .collect();
    let hung = stood_on(&slide, &walls, &[])
        .0
        .expect("three sheets")
        .posters;
    use poster_art::Kind::{Curfew, Leader, Rules};
    assert_eq!(
        hung,
        [(walls[0], Rules), (walls[1], Curfew), (walls[2], Leader)]
    );
    let why = "poster must name a distinct production wall cell inside the scene";
    let less = stood_on(&slide, &walls[1..], &[])
        .0
        .expect_err("no wall there");
    assert_eq!(less, [why]);
    let first = entries[0].get("at").expect("a place").write("", false);
    let same = with(&slide, "setup.posters.1.at", &first);
    assert_eq!(
        stood_on(&same, &walls, &[])
            .0
            .expect_err("twice on one wall"),
        [why]
    );
}

#[test]
fn what_leaves_the_scene_is_refused() {
    let hall = with(&recipe_of("power-station-hall.json"), "setup.day", "13");
    let gate = with(&hall, "setup.gates", r#"[{"segment": [2, 6, 0]}]"#);
    assert_eq!(
        refused(&gate),
        "setup.gates: selected street leaves the authored extent"
    );
    let wall = with(
        &hall,
        "setup.barriers",
        r#"[{"segment": [2, 6, 0], "end": "a"}]"#,
    );
    assert_eq!(
        refused(&wall),
        "setup.barriers: selected street leaves the authored extent"
    );
    let seal = with(
        &hall,
        "setup.seals",
        r#"[{"segment": [2, 6, 0], "candidate": "cafe_pair"}]"#,
    );
    assert_eq!(
        refused(&seal),
        "setup.seals: selected street leaves the authored extent"
    );
    let far = with(
        &hall,
        "setup.events",
        r#"[{"name": "far", "row": "roadblock", "at": [100, 6000]}]"#,
    );
    assert_eq!(refused(&far), "event far is outside authored bounds");
}

/// The street as a file names it.
fn named(street: &Segment) -> String {
    let at = street.a();
    format!(
        "[{}, {}, {}]",
        at.x,
        at.y,
        i32::from(!street.is_horizontal())
    )
}

#[test]
fn a_fallen_tree_needs_a_tree_and_leaves_its_pit_empty() {
    let choice = with(&recipe_of("trailer-choice.json"), "playback", "{}");
    let choice = with(&choice, "setup.events", "[]");
    let choice = with(&choice, "setup.seals.0.candidate", r#""fallen_tree_seal""#);
    let city = built(&choice).expect("a city");
    let lined = city.map().fixtures().streets_with(Kind::StreetTree);
    let (with_trees, bare): (Vec<Segment>, Vec<Segment>) = city
        .map()
        .street_segments()
        .into_iter()
        .partition(|street| lined.has(&street.key()));
    let on = |street: &Segment| {
        on_city(
            &with(&choice, "setup.seals.0.segment", &named(street)),
            &city,
            &[],
            &[],
        )
    };
    let emptied = with_trees.iter().find_map(|street| {
        let (set_up, today) = on(street);
        set_up.ok()?;
        let trees = city.map().fixtures().of_kind(Kind::StreetTree);
        let empty = |tree: &&&rows::fixture::Fixture| today.is_tree_pit_emptied(tree.tile());
        Some(trees.iter().filter(empty).count())
    });
    assert_eq!(emptied, Some(1));
    let why = "setup.seals: candidate is unavailable on this day or street";
    let is_refused = |street: &Segment| on(street).0.is_err_and(|errors| errors == [why]);
    assert!(bare.iter().any(is_refused));
}

#[test]
fn an_event_is_the_row_the_file_asks_for() {
    let title = recipe_of("trailer-title.json");
    let walked = |seed: Option<i64>| {
        let recipe = seed.map_or(title.clone(), |seed| {
            with(&title, "setup.events.0.route_seed", &seed.to_string())
        });
        stood(&recipe).plans[0].walks().to_vec()
    };
    assert_eq!(stood(&title).plans[0].arrives_aged(), 1.4);
    assert_eq!(walked(None), walked(Some(1)));
    assert!(
        (2..9).any(|seed| walked(Some(seed)) != walked(None)),
        "its way is drawn from the seed"
    );
    let car = recipe_of("patrol-car-stops.json");
    let row = |recipe: &Json| format!("{:?}", stood(recipe).plans[0].row());
    assert_ne!(row(&car), row(&with(&car, "setup.events.0.heat", "0")));
}

#[test]
fn an_event_keeps_off_the_scenes_door_and_a_mast_off_another() {
    let gate = with(&recipe_of("trailer-gatehouse.json"), "playback", "{}");
    let open = with(&gate, "setup.gates", "[]");
    let city = built(&gate).expect("a city");
    let map = city.map();
    let street = map
        .street_network()
        .by_key(key(&json(r#"{"segment": [7, 6, 0]}"#)).expect("a key"));
    let near = street
        .expect("a street")
        .tile_rect()
        .cells()
        .step_by(3)
        .find_map(|tile| {
            let at = map.grid().middle_of(tile);
            let events = format!(
                r#"[{{"name": "near", "row": "homeless_yeller", "at": [{}, {}]}}]"#,
                at.x(),
                at.y()
            );
            on_city(&with(&open, "setup.events", &events), &city, &[], &[])
                .0
                .ok()
                .map(|_| events)
        });
    let near = near.expect("the street takes one while it has no door");
    assert!(refused(&with(&gate, "setup.events", &near)).contains("the day's rules refuse"));

    let masts = with(&recipe_of("task-11-two-masts.json"), "setup.posters", "[]");
    let same = with(&masts, "setup.events.1.at", "[4316, 3104]");
    let why = "event north_mast fails ordinary day/ground/route/spacing placement";
    assert_eq!(refused(&same), why);
}

/// The first street of `city` that `is` answers for, on the day of `recipe` with its routes.
fn a_street(
    recipe: &Json,
    city: &SceneCity,
    is: impl Fn(&CityMap, &DaySpec, &DayStreets, &Segment) -> bool,
) -> String {
    with_day(recipe, city, (&[], &[]), |day, _, _| {
        let whole = city.map().whole_city();
        let streets = whole.street_segments();
        let found = streets
            .iter()
            .find(|street| is(&whole, day.spec, day.streets, street));
        named(found.expect("such a street"))
    })
    .0
}

#[test]
fn a_street_takes_no_seal_it_does_not_offer() {
    let choice = with(&recipe_of("trailer-choice.json"), "playback", "{}");
    let choice = with(&choice, "setup.events", "[]");
    let city = built(&choice).expect("a city");
    let bare = a_street(&choice, &city, |map, spec, streets, street| {
        let lined = map.fixtures().streets_with(Kind::StreetTree);
        seals::may_seal(map, spec, streets.walk(), street) && !lined.has(&street.key())
    });
    let seal = format!(r#"[{{"segment": {bare}, "candidate": "fallen_tree_seal"}}]"#);
    let refused = on_city(&with(&choice, "setup.seals", &seal), &city, &[], &[]).0;
    assert_eq!(
        refused.expect_err("a tree has to stand there to fall"),
        ["setup.seals: candidate is unavailable on this day or street"]
    );
}

#[test]
fn a_barrier_on_her_route_is_refused() {
    let trucks = with(&recipe_of("trailer-trucks.json"), "setup.posters", "[]");
    let city = built(&trucks).expect("a city");
    let walked = a_street(&trucks, &city, |map, _, streets, street| {
        map.has_street(street.key()) && streets.walk().walks_the_street(street, None)
    });
    let recipe = with(&trucks, "setup.barriers.0.segment", &walked);
    let refused = on_city(&recipe, &city, &[], &[]).0;
    assert_eq!(
        refused.expect_err("her route stays open"),
        ["setup.barriers: production barriers require an off-route street on an eligible day"]
    );
}

#[test]
fn an_event_is_judged_with_the_scenes_doors() {
    let gate = with(&recipe_of("trailer-gatehouse.json"), "playback", "{}");
    let city = built(&gate).expect("a city");
    let map = city.map();
    let street = key(&json(r#"{"segment": [7, 6, 0]}"#)).expect("a key");
    let street = *map.street_network().by_key(street).expect("a street");
    let mut doors = RegionPlan::new();
    with_day(&gate, &city, (&[], &[]), |_, today, with| {
        let whole = map.whole_city();
        let now = CityNow { map: &whole, today };
        closures_and_regions::stand_a_door(with.rows, now, &street, &mut doors);
    });
    let near = |at: Vec2| {
        let bodies = doors.door_plans().iter();
        bodies
            .map(|body| body.placed_at().distance_to(at))
            .any(|far| far < tuning::CHECKPOINT_EVENT_GAP)
    };
    let one = |at: Vec2, doors: &RegionPlan| {
        let events = format!(
            r#"[{{"name": "near", "row": "homeless_yeller", "at": [{}, {}]}}]"#,
            at.x(),
            at.y()
        );
        events_on(&with(&gate, "setup.events", &events), &city, doors)
    };
    let tiles = street.tile_rect().grow(3);
    let taken = tiles
        .cells()
        .map(|tile| map.grid().middle_of(tile))
        .filter(|at| near(*at))
        .find(|at| one(*at, &RegionPlan::new()).is_empty())
        .expect("the street takes one by where a door would stand");
    let why = one(taken, &doors).join("; ");
    assert!(why.contains("the day's rules refuse"), "{why}");
}

#[test]
fn one_sent_to_her_keeps_clear_of_a_door_by_its_field() {
    let dog = recipe_of("trailer-dog.json");
    let city = built(&dog).expect("a city");
    let rows = catalogue();
    let row = rows.by_id("charging_dog").expect("the dog's row");
    let at = stood(&dog).plans[0].placed_at();
    let clear = tuning::CHECKPOINT_EVENT_GAP + row.field_reach();
    let door_at = |far: f64| {
        let mut region = RegionPlan::new();
        let place = at + Vec2::new(0.0, far);
        region.add_door_plan(EventPlan::new(&row, place, &[]));
        events_on(&dog, &city, &region)
    };
    assert_eq!(door_at(clear + 1.0), Vec::<String>::new());
    assert_eq!(
        door_at(clear - 1.0),
        ["event dog fails its ordinary director siting"]
    );
}

#[test]
fn a_row_stands_no_more_often_than_its_day_holds() {
    let dog = recipe_of("trailer-dog.json");
    let city = built(&dog).expect("a city");
    let most = catalogue()
        .by_id("charging_dog")
        .expect("the dog's row")
        .most_in_a_day();
    let dogs = |count: i64| {
        let entries: Vec<String> = (0..count)
            .map(|n| format!(r#"{{"name": "dog{n}", "row": "charging_dog", "at": "dog"}}"#))
            .collect();
        let recipe = with(&dog, "setup.events", &format!("[{}]", entries.join(", ")));
        events_on(&recipe, &city, &RegionPlan::new())
    };
    assert_eq!(dogs(most), Vec::<String>::new());
    assert_eq!(
        dogs(most + 1),
        [format!("event dog{most} exceeds the ordinary per-day cap")]
    );
}

/// The city of the old game's case of a row across the main road, on day 11.
fn on_the_main_road() -> Json {
    json(
        r#"{"version": 1, "name": "task", "seed": 11, "extent": {"scope": "full"},
        "city": {"context_seed": 4242}, "setup": {"day": 11, "player": {"at": [16, 16]}}, "playback": {}}"#,
    )
}

#[test]
fn a_row_across_the_main_road_is_refused_for_a_day_and_not_for_the_escape() {
    let plain = on_the_main_road();
    let city = built(&plain).expect("a city");
    let map = city.map().whole_city();
    let size = map.size_in_tiles();
    let (tile, _) = with_day(&plain, &city, (&[], &[]), |_, today, _| {
        let now = CityNow { map: &map, today };
        CellRect::new(0, 0, size.x, size.y).cells().find(|tile| {
            now.tile_at(*tile) == TileType::Road
                && map.street_network().segment_containing(*tile).is_some()
                && map.main_road_has_any_of(&[*tile])
        })
    });
    let tile = tile.expect("a tile of the main road");
    let at = map.grid().middle_of(tile);
    let events = format!(
        r#"[{{"name": "roadblock", "row": "roadblock", "at": [{}, {}]}}]"#,
        at.x(),
        at.y()
    );
    let recipe = with(&plain, "setup.events", &events);
    let why = "event roadblock fails ordinary day/ground/route/spacing placement";
    assert!(refused(&recipe).contains(why));
    let escape = escape_spec();
    let (under_the_escape, _) = with_day(&recipe, &city, (&[], &[]), |day, today, with| {
        let day = SceneDay {
            spec: &escape,
            ..day
        };
        let read = Recipe::read(
            with.rows,
            &AnyWalk,
            "a",
            Some(&recipe.write("", false)),
            &[],
        );
        read.expect("a recipe").stand(&city, today, with, day)
    });
    let errors = under_the_escape.err().unwrap_or_default();
    assert!(!errors.join("; ").contains(why), "{errors:?}");
}

#[test]
fn a_fallen_tree_keeps_off_the_main_roads_carriageway() {
    let recipe = with(&on_the_main_road(), "city.context_seed", "10");
    let recipe = with(
        &recipe,
        "setup.seals",
        r#"[{"segment": [8, 0, 0], "candidate": "fallen_tree_seal"}]"#,
    );
    let city = built(&recipe).expect("a city");
    let set_up = on_city(&recipe, &city, &[], &[]).0.expect("it installs");
    let map = city.map();
    let fallen: Vec<&EventPlan> = set_up
        .plans
        .iter()
        .filter(|plan| plan.row_id() == "fallen_tree")
        .collect();
    assert!(!fallen.is_empty());
    for plan in fallen {
        let tiles = plan.shut_ground().tiles_within(map.grid(), 0.0);
        assert!(!map.main_road_has_any_of(&tiles));
    }
}

#[test]
fn a_scene_of_the_escape_is_stood_on_its_ways() {
    let chase = recipe_of("trailer-chase.json");
    let city = built(&chase).expect("the city of the last night");
    let (set_up, today) = on_city(&chase, &city, &[], &[]);
    let set_up = set_up.expect("the guards on the way");
    let guards = &set_up.events[0];
    assert!(guards.charges && guards.is_relentless);
    let rows = catalogue();
    let field = |row: &rows::EventDef| format!("{:?}", row.field());
    let plain = rows.by_id("roadblock").expect("the catalogue's");
    assert_ne!(field(&plain), field(&rows.escape_roadblock()));
    assert_eq!(
        field(set_up.plans[0].row()),
        field(&rows.escape_roadblock()),
        "the row the walk's bag stands, not the catalogue's"
    );
    assert!(
        today
            .held_streets()
            .keys()
            .iter()
            .all(|key| !today.held_streets().is_for(*key, HeldFor::Seal)),
        "none is written down as held"
    );

    let why = "event guards fails ordinary day/ground/route/spacing placement";
    let moved = |to: &str| on_city(&with(&chase, "setup.events.0.at", to), &city, &[], &[]).0;
    for (to, because) in [
        ("[3377, 768]", "not the middle of a tile"),
        ("[3376, 2800]", "off the two ways"),
        ("[3120, 768]", "on top of where she starts"),
    ] {
        assert_eq!(moved(to).expect_err(because), [why], "{because}");
    }
    let other = with(&chase, "setup.events.0.row", r#""burning_building""#);
    assert_eq!(
        on_city(&other, &city, &[], &[])
            .0
            .expect_err("not in the bag"),
        [why]
    );
    let one = r#"{"name": "guards", "row": "roadblock", "at": "guards"}"#;
    let two = format!(
        r#"[{one}, {}]"#,
        one.replace("guards\", \"row", "more\", \"row")
    );
    let crowded = on_city(&with(&chase, "setup.events", &two), &city, &[], &[]).0;
    assert!(
        crowded
            .expect_err("no room for a second on the same spot")
            .iter()
            .any(|said| said.starts_with("event more fails ordinary"))
    );
}

/// The middle of a street across the screen that neither way goes along is ground a day would offer a roadblock.
#[test]
fn nothing_of_the_escape_stands_off_its_ways() {
    let chase = recipe_of("trailer-chase.json");
    let city = built(&chase).expect("the city of the last night");
    let (tiles, _) = with_day(&chase, &city, (&[], &[]), |_, today, _| {
        let whole = city.map().whole_city();
        let now = CityNow { map: &whole, today };
        let route = escape_building::EscapeRoute::through(now);
        let streets = whole.street_segments();
        let off = streets.iter().filter(|street| {
            street.is_horizontal() && !route.walk().streets.contains(&street.key())
        });
        off.map(|street| {
            let tiles = street.tile_rect();
            now.tile_to_world(tiles.position + Cell::new(tiles.size.x / 2, tiles.size.y / 2))
        })
        .step_by(9)
        .collect::<Vec<Vec2>>()
    });
    assert!(tiles.len() > 3);
    for at in tiles {
        let moved = with(
            &chase,
            "setup.events.0.at",
            &format!("[{}, {}]", at.x(), at.y()),
        );
        let refused = on_city(&moved, &city, &[], &[]).0;
        assert_eq!(
            refused.expect_err("off the two ways"),
            ["event guards fails ordinary day/ground/route/spacing placement"]
        );
    }
}

#[test]
fn the_column_stands_where_its_whole_formation_fits_the_lane() {
    let trucks = with(&recipe_of("trailer-trucks.json"), "setup.posters", "[]");
    let city = built(&trucks).expect("a city");
    let set_up = on_city(&trucks, &city, &[], &[]).0.expect("the column");
    assert_eq!(set_up.column, Some((Vec2::new(2608.0, 1252.0), -1.0)));
    let south = with(&trucks, "setup.column.direction", r#""south""#);
    let refused = on_city(&south, &city, &[], &[]).0;
    assert_eq!(
        refused.expect_err("the other lane is south's"),
        ["setup.column.at must fit the actual main-road lane and whole formation"]
    );
    let none = with(&recipe_of("trailer-choice.json"), "playback", "{}");
    assert_eq!(stood(&with(&none, "setup.events", "[]")).column, None);
}
