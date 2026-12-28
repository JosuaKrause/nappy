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

/// The same on a city that is built already, which what a file stands does not change.
fn on_city(
    recipe: &Json,
    city: &SceneCity,
    walls: &[Cell],
    leave: &[Rect],
) -> (Result<SceneSetUp, Vec<String>>, Today) {
    let (rows, sizes) = (catalogue(), sizes());
    let read = Recipe::read(&rows, &AnyWalk, "a", Some(&recipe.write("", false)), &[]);
    let read = read.expect("a recipe that reads");
    let map = city.map();
    let day = crate::playrules::day_of(object(recipe, "setup"));
    let spec = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS);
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
    let day = SceneDay {
        spec: &spec,
        streets: &streets,
        leave_alone: leave,
        poster_walls: walls,
    };
    (read.stand(city, &mut today, with, day), today)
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
    assert!(!today.soft_sealed_tiles().is_empty());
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
    let escape = with(&recipe_of("trailer-chase.json"), "setup.day", "14");
    assert_eq!(
        refused(&escape),
        "kind: the escape's city is not planned here"
    );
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
fn no_barrier_stands_on_her_routes() {
    let trucks = with(&recipe_of("trailer-trucks.json"), "setup.posters", "[]");
    let city = built(&trucks).expect("a city");
    let why = "setup.barriers: production barriers require an off-route street on an eligible day";
    let on = |street: &Segment| {
        let recipe = with(&trucks, "setup.barriers.0.segment", &named(street));
        on_city(&recipe, &city, &[], &[])
            .0
            .err()
            .unwrap_or_default()
            .join("; ")
    };
    assert!(
        city.map()
            .street_segments()
            .iter()
            .any(|street| on(street) == why)
    );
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
