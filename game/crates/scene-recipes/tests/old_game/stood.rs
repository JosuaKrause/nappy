//! What stands in the city of every recipe as its day begins, beside the old game's: the walls, doors and seals the file
//! picks, its events, its posters and the army column's front truck, and what of them the day's ground knows. A few
//! changed recipes (`stood.cases`) say that what is refused here is refused in the old game's words.

use crate::{Game, RUN_SEED, Walks, answers, file, written};
use base::{Json, RunTrace, StreetId, Vec2, tuning};
use closures_and_regions::{DayToPlan, plan_walls_and_doors};
use facts::map::held_streets::HeldFor;
use facts::{
    CityNow, CityState, DawnWishes, DayStreets, DayWalk, EventPlan, FireStreets, RunState, Segment,
    Today,
};
use rows::DaySpec;
use scene_recipes::{Recipe, SceneDay};
use std::collections::BTreeMap;

/// What a street is held for, and the old mask's bit for it.
const REASONS: [(HeldFor, i64); 6] = [
    (HeldFor::Closure, 1),
    (HeldFor::Wall, 2),
    (HeldFor::Door, 4),
    (HeldFor::Home, 8),
    (HeldFor::Seal, 16),
    (HeldFor::Noise, 32),
];

fn whole(number: i64) -> Json {
    Json::Whole(number)
}

fn text(of: &str) -> Json {
    Json::Text(of.to_owned())
}

fn bits(number: f64) -> Json {
    Json::Text(format!("{:016x}", number.to_bits()))
}

fn place(at: &Vec2) -> Json {
    Json::List(vec![bits(at.x()), bits(at.y())])
}

fn street(key: StreetId) -> Json {
    let at = key.junction;
    let numbers = [at.x, at.y, i32::from(key.runs_up)];
    Json::List(numbers.map(|number| whole(number.into())).to_vec())
}

fn all<T>(of: impl IntoIterator<Item = T>, each: impl Fn(T) -> Json) -> Json {
    Json::List(of.into_iter().map(each).collect())
}

/// `SetPiece` as the old enum spells it.
fn old_name(of: impl std::fmt::Debug) -> String {
    let mut name = String::new();
    for letter in format!("{of:?}").chars() {
        if letter.is_uppercase() && !name.is_empty() {
            name.push('_');
        }
        name.push(letter.to_ascii_uppercase());
    }
    name
}

fn plan(of: &EventPlan) -> Json {
    Json::List(vec![
        text(&of.row_id()),
        place(&of.placed_at()),
        place(&of.faces()),
        all(of.walks(), place),
        text(&old_name(of.role())),
        text(of.mast_id()),
        bits(of.arrives_aged()),
        Json::Bool(of.is_in_the_wall()),
        Json::Bool(of.is_door()),
    ])
}

/// The quantities of one scene: the file `name`, or the changed recipe `text_of`.
fn stood(game: &Game, name: &str, text_of: String) -> Vec<(&'static str, Json)> {
    let recipe = Recipe::read(&game.rows, &Walks, name, Some(&text_of), &[]).expect(name);
    let city = game.loads(name, Some(&text_of), &[]).expect(name);
    let setup = recipe.played().get("setup").expect("a setup");
    let day = setup.get("day").and_then(Json::as_f64).expect("a day") as i64;
    let map = city.map();
    let spec = if recipe.played().get("kind").and_then(Json::as_str) == Some("escape") {
        let length = rows::run_config::FINALE_LENGTH_SECONDS;
        DaySpec::for_section(2, length, "", rows::day_spec::DEFAULT_ESCAPE_BAG)
    } else {
        DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS)
    };
    let mut trace = RunTrace::new();
    let mut state = CityState::new();
    state.begin_day(map.plans_by_block(), day, &mut trace);
    let mut today = Today::new(map);
    today.repaint(map, &state, &DawnWishes::default(), &mut trace);
    let whole_city = map.whole_city();
    let now = CityNow {
        map: &whole_city,
        today: &today,
    };
    let tree = routes::routes_for_day(now, day, None);
    let asked = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    let region = plan_walls_and_doors(asked, &game.rows, now, None);
    let closures = map.scene().expect("a scene").closures.clone();
    let streets = DayStreets::new(
        now,
        DayWalk::Routes(Box::new(tree)),
        None,
        region,
        closures,
        FireStreets::default(),
    );
    let listed = setup
        .get("posters")
        .and_then(Json::as_list)
        .unwrap_or_default();
    let walls: Vec<base::Cell> = listed
        .iter()
        // A sheet at a named place is one of the files' none; a changed recipe's names nothing.
        .filter_map(|entry| entry.get("at").and_then(Json::as_list))
        .map(|at| {
            let part = |index: usize| at[index].as_f64().expect("a number");
            map.grid().tile_at(Vec2::new(part(0), part(1)))
        })
        .collect();
    let mut run = RunState::new();
    run.start_run(RUN_SEED);
    run.header_mut().set_day(day);
    let scene_day = SceneDay {
        run: &run,
        spec: &spec,
        streets: &streets,
        leave_alone: &[],
        poster_walls: &walls,
    };
    let answer = recipe.stand(&city, &mut today, game.with(), scene_day);
    let (errors, set_up) = match answer {
        Ok(set_up) => (Vec::new(), Some(set_up)),
        Err(errors) => (errors, None),
    };
    let nothing = facts::RegionPlan::new();
    let region = set_up.as_ref().map_or(&nothing, |set_up| &set_up.region);
    let plans = set_up.as_ref().map_or(&[][..], |set_up| &set_up.plans);
    let posters = set_up.as_ref().map_or(&[][..], |set_up| &set_up.posters);
    let key = |segment: &Segment| street(segment.key());
    let sheet = |(tile, kind): &(base::Cell, rows::poster_art::Kind)| {
        text(&format!(
            "{} {{\"kind\":{},\"side\":1,\"tear\":-1,\"under\":-1,\"under_tear\":-1}}",
            base::words::cell(*tile),
            *kind as i64
        ))
    };
    let column = set_up.as_ref().and_then(|set_up| set_up.column);
    vec![
        ("errors", all(&errors, |why| text(why))),
        ("plans", all(plans, plan)),
        ("doors", all(region.door_segments(), key)),
        ("walls", all(region.wall_segments(), key)),
        ("gates", whole(region.gates().all().len() as i64)),
        (
            "soft",
            all(today.soft_sealed_tiles().iter(), |tile| {
                Json::List(vec![whole(tile.x.into()), whole(tile.y.into())])
            }),
        ),
        (
            "held",
            all(today.held_streets().keys(), |key| {
                let is_for = |why| today.held_streets().is_for(key, why);
                let mask = REASONS.iter().filter(|(why, _)| is_for(*why));
                let mask = mask.map(|(_, bit)| bit).sum();
                Json::List(vec![street(key), whole(mask)])
            }),
        ),
        ("posters", all(posters, sheet)),
        (
            "column",
            column.map_or_else(
                || Json::List(Vec::new()),
                |(at, going)| Json::List(vec![place(&at), bits(going)]),
            ),
        ),
    ]
}

#[test]
fn what_stands_in_each_scene_is_the_old_games() {
    let game = Game::new();
    let said = answers("stood.lines");
    let mut old: BTreeMap<&str, Vec<(&str, &str)>> = BTreeMap::new();
    for line in said.lines() {
        let mut parts = line.splitn(3, '\t');
        let mut part = || parts.next().expect("a file, a quantity and its text");
        let name = part();
        old.entry(name).or_default().push((part(), part()));
    }
    let cases = file("game/recordings/scene-recipes/stood.cases");
    let changed: BTreeMap<String, String> = cases
        .lines()
        .map(|line| {
            let case = Json::parse(line).expect("a case");
            let name = case.get("name").and_then(Json::as_str).expect("a name");
            let of = case.get("of").and_then(Json::as_str).expect("a file");
            let whole = Json::parse(&file(&format!("scene-recipes/{of}.json")));
            let recipe = crate::refusals::put_down(&case, whole.expect("a recipe"));
            (name.to_owned(), written(&recipe))
        })
        .collect();
    assert_eq!(
        old.len(),
        27 + changed.len(),
        "every recipe and every changed one"
    );
    let mut different = Vec::new();
    for (name, old) in &old {
        let text_of = changed
            .get(*name)
            .cloned()
            .unwrap_or_else(|| file(&format!("scene-recipes/{name}.json")));
        let new = stood(&game, name, text_of);
        assert_eq!(new.len(), old.len(), "{name}: as many quantities");
        let is_refused = old
            .iter()
            .any(|(quantity, text)| *quantity == "errors" && *text != "[]");
        for ((quantity, new), (old_quantity, old)) in new.iter().zip(old) {
            assert_eq!(quantity, old_quantity, "{name}");
            // Where the old game refuses, what it had stood by then is the scene's no more.
            if is_refused && *quantity != "errors" {
                continue;
            }
            let new = written(new);
            if new != **old {
                different.push(format!("{name} {quantity}\n   old {old}\n   new {new}"));
            }
        }
    }
    assert!(different.is_empty(), "{}", different.join("\n"));
}
