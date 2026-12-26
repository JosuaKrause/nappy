//! The large set of the old game's answers, which `game/recordings/city-dressing/large.gd` asks: three other cities on
//! seven days as the arcs of their blocks paint them, houses of odd sizes, and every scene that shows less than its
//! city. The files are not checked in, so each test here is ignored until `OLD_GAME_ANSWERS` names their folder.

use super::*;
use crate::fixtures::tests::{
    corners_in, every_kind_is_laid_as_the_old_game_lays_it, laid_anew, lines,
};
use crate::graffiti::Graffiti;
use base::{CitySizes, OrderedSet, RunTrace, StreetLattice};
use facts::map::city_draft::CityDraft;
use facts::{CityState, DawnWishes};
use rows::fixture_kinds;

pub(crate) fn read(name: &str) -> String {
    let folder = std::env::var("OLD_GAME_ANSWERS").expect("OLD_GAME_ANSWERS names the large set");
    std::fs::read_to_string(format!("{folder}/{name}")).expect("a file of the large set")
}

pub(crate) fn theirs(name: &str) -> Vec<String> {
    read(name).lines().map(str::to_owned).collect()
}

/// The ground of `day` when the arcs of the blocks were told of each day before.
pub(super) fn painted(map: &CityMap, today: &Today, day: i64) -> Today {
    let mut now = today.clone();
    let mut state = CityState::new();
    let mut trace = RunTrace::new();
    for each in 1..=day {
        state.begin_day(map.plans_by_block(), each, &mut trace);
    }
    let wishes = DawnWishes {
        day,
        ..DawnWishes::default()
    };
    now.repaint(map, &state, &wishes, &mut trace);
    now
}

/// Things told after dawn in every way: a plan moved and told again, a thing with no plan, somebody who walks.
fn moved(map: &Rc<CityMap>, today: &Today, seed: i64, day: i64, rows: &EventCatalogue) -> String {
    let mut now = today.clone();
    let mut dressing = of_a_run(map);
    dressing.lay_the_day(&mut now, day, &[], &[], &[]);
    let out = things(&dressing);
    let places = places_of(&dressing);
    let row = |id: &str| rows.by_id(id).expect("a row of the catalogue");
    let (van, stall, dog) = (row("delivery_van"), row("market_stall"), row("dog_walker"));
    let mut plans = FakePlans::default();
    let mut mover = None;
    for (index, (&at, (stops, _, _))) in places.iter().zip(&out).enumerate() {
        if index % 13 == 0 {
            let sited = EventPlan::new(&van, at, &[]);
            let id = if let Some(id) = mover {
                plans.stand_where(id, &sited);
                id
            } else {
                plans.add(sited)
            };
            mover = Some(id);
            dressing.make_way_for(WhatComesToStand::Plan(id), &plans, &mut now);
        } else if index % 13 == 5 {
            let stands = EventPlan::as_it_stands(&stall, at, Vec2::RIGHT);
            dressing.make_way_for(WhatComesToStand::WithNoPlan(&stands), &plans, &mut now);
        } else if index % 13 == 9 || *stops {
            let up = Vec2::new(0.0, 300.0);
            let id = plans.add(EventPlan::new(&dog, at, &[at - up, at + up]));
            dressing.make_way_for(WhatComesToStand::Plan(id), &plans, &mut now);
        }
    }
    the_solid_ground_is_that_of_the_heaps(map, &now, &dressing);
    let mut written = lines_of(&things(&dressing));
    written.sort();
    format!("moved {seed} {day} {}", summed(&written))
}

fn few_tags(seed: i64) -> Vec<String> {
    [0_i32, 1, 3, 9]
        .into_iter()
        .map(|count| {
            let cells: Vec<Cell> = (0..count)
                .map(|index| Cell::new(100 - index * 7, (index * 37) % 50))
                .collect();
            let mut draws = Random::new(seed + i64::from(count));
            let mut graffiti =
                Graffiti::new(GraffitiPlaces::of(&cells, Cell::new(3, 4), &mut draws));
            graffiti.count_the_tasks(8);
            let tags: Vec<String> = cells
                .iter()
                .map(|&tile| {
                    graffiti.tag_at(tile).map_or("-".to_owned(), |tag| {
                        let bare = i32::from(graffiti.keeps_bare(tile));
                        let shift = tag.shift as i64;
                        format!("{}:{}:{shift}:{bare}", tag.sign as i32, tag.picture)
                    })
                })
                .collect();
            format!("few {seed} {count} {} {}", tags.join(" "), draws.randi())
        })
        .collect()
}

#[test]
#[ignore = "the large set, which is not checked in"]
fn three_other_cities_are_the_same_on_the_days_something_begins() {
    for (seed, uneven) in [(31, false), (90210, false), (20, true)] {
        let file = Json::parse(&read(&format!("city-{seed}.json"))).expect("JSON");
        let (map, draft) = crate::fixtures::tests::drafted(&file, uneven);
        let mut old = theirs(&format!("city-{seed}.txt"));
        let walked = corners_in(&old);
        every_kind_is_laid_as_the_old_game_lays_it(seed, &map, &draft, &walked, &old);
        let made = laid_anew(&draft, &walked);
        for kind in fixture_kinds::laid() {
            same(&lines(&made, kind), &lines(map.fixtures(), kind));
        }
        let lattice = Rc::new(draft.so_far().map.lattice().clone());
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let map = Rc::new(map);
        let today = draft.so_far().today.clone();
        let mut ours = vec![before_the_large_heaps(&map, &today, seed)];
        ours.extend(the_tags_of(&map, &today, seed));
        ours.extend(few_tags(seed));
        for day in [4_u32, 6, 7, 8, 11, 12, 13] {
            let now = painted(&map, &today, i64::from(day));
            ours.extend(a_day_of(&map, &now, seed, &rows, day));
            ours.push(moved(&map, &now, seed, i64::from(day), &rows));
        }
        old.retain(|line| !line.starts_with("walk ") && !line.starts_with("fixture "));
        same(&ours, &old);
    }
}

fn whole_numbers(of: &Json) -> Vec<i32> {
    let numbers = of.as_list().unwrap_or_default().iter();
    numbers
        .map(|one| one.as_f64().expect("a number") as i32)
        .collect()
}

fn cells_in(of: Option<&Json>) -> Vec<Cell> {
    let listed = of.and_then(Json::as_list).unwrap_or_default().iter();
    listed
        .map(|cell| match whole_numbers(cell)[..] {
            [x, y] => Cell::new(x, y),
            _ => panic!("a tile has two numbers"),
        })
        .collect()
}

/// The scene `name` over its city: the window or the stretch the file says it shows, and what its recipe lists on it.
fn scene_of(name: &str, draft: &CityDraft, file: &Json, recipe: &Json) -> AuthoredScene {
    let mut scene = AuthoredScene::default();
    let mut trees = cells_in(
        recipe
            .get("context")
            .and_then(|it| it.get("street_trees").or(it.get("trees"))),
    );
    if let [x, y, w, h] = whole_numbers(file.get("window").expect("a window or null"))[..] {
        scene.window = CellRect::new(x, y, w, h);
        scene.has_exterior = true;
    }
    if let Some(runs) = file.get("stretch").and_then(Json::as_list) {
        let said = recipe.get("stretch").expect("the recipe has it");
        let list = |field: &str| said.get(field).and_then(Json::as_list).unwrap_or_default();
        let mut stretch = Stretch {
            props: list("props").to_vec(),
            litter: list("litter").to_vec(),
            ..Stretch::default()
        };
        for run in runs {
            let [y, first, last] = whole_numbers(run)[..] else {
                panic!("{name}: a run of tiles has three numbers");
            };
            for x in first..=last {
                let tile = Cell::new(x, y);
                stretch.tiles.insert(tile, draft.laid().laid_tile(tile));
            }
        }
        for crack in list("cracks") {
            let [x, y, left, top] = whole_numbers(crack)[..] else {
                panic!("{name}: a crack has four numbers");
            };
            stretch.cracks.insert(Cell::new(x, y), Cell::new(left, top));
        }
        trees.retain(|&tile| !stretch.tiles.has(&tile));
        trees.extend(cells_in(said.get("trees")));
        scene.stretch = Some(stretch);
        scene.dawn_tiles = draft.tiles_snapshot();
        scene.trees = trees;
    }
    scene
}

/// What is seen of the garbage, in one order whatever the two games keep it in.
fn seen_garbage(word: &str, name: &str, day: i64, dressing: &Dressing) -> String {
    let garbage = dressing.garbage.as_ref().expect("the day has its garbage");
    let out = garbage.sacks.placed().zip(things(dressing));
    let seen: Vec<_> = out
        .filter(|((at, _), _)| !garbage.unseen.contains(at))
        .map(|(_, thing)| thing)
        .collect();
    let mut written = lines_of(&seen);
    written.sort();
    let mut under: Vec<String> = seen
        .iter()
        .filter(|(stops, _, _)| *stops)
        .map(|(_, under, _)| cells_of(under.iter().copied()))
        .collect();
    under.sort();
    format!(
        "{word} {name} {day} {} # {}",
        summed(&written),
        summed(&under)
    )
}

#[test]
#[ignore = "the large set, which is not checked in"]
fn a_scene_is_laid_as_the_old_game_lays_it() {
    let all = theirs("scenes.txt");
    let mut asked: Vec<(String, i64)> = Vec::new();
    for line in &all {
        let words: Vec<&str> = line.split(' ').collect();
        let one = (words[1].to_owned(), words[2].parse().expect("a day"));
        if !asked.contains(&one) {
            asked.push(one);
        }
    }
    assert!(asked.len() > 10, "every scene that shows a part");
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice.clone()),
    );
    let stall = rows.by_id("market_stall").expect("a row of the catalogue");
    let mut ours = Vec::new();
    for (name, day) in &asked {
        let file = Json::parse(&read(&format!("scene-{name}.json"))).expect("JSON");
        let root = env!("CARGO_MANIFEST_DIR");
        let recipe = std::fs::read_to_string(format!("{root}/../../../scene-recipes/{name}.json"));
        let recipe = Json::parse(&recipe.expect("the scene's own file")).expect("JSON");
        let value = file.get("city").and_then(|city| city.get("value"));
        let mut draft =
            CityDraft::of_a_file(value.expect("a city"), &lattice, &lattice.ground_rule())
                .expect("a drafted city");
        let scene = scene_of(name, &draft, &file, &recipe);
        draft.lay_a_scene(scene);
        let planted = laid_anew(&draft, &OrderedSet::new());
        let shown = Rc::new(draft.finish());
        let whole = Rc::new(shown.whole_city());
        let mut now = painted(&shown, &Today::new(&shown), *day);
        let mut dressing = Dressing::new(Rc::clone(&shown), Rc::clone(&whole));
        ours.extend(the_ground_of(&dressing, &shown, &now, name, *day as u32));
        dressing.lay_the_day(&mut now, *day, &[], &[], &[]);
        let litter: Vec<String> = dressing
            .litter
            .iter()
            .map(|&(picture, at)| format!("{picture} {}", bits(at)))
            .collect();
        ours.push(format!("litter {name} {day} {}", summed(&litter)));
        ours.push(seen_garbage("sacks", name, *day, &dressing));
        let mut plans = FakePlans::default();
        for at in places_of(&dressing).into_iter().step_by(3) {
            let id = plans.add(EventPlan::new(&stall, at, &[]));
            dressing.make_way_for(WhatComesToStand::Plan(id), &plans, &mut now);
        }
        ours.push(seen_garbage("walked", name, *day, &dressing));
        let trees: Vec<String> = planted
            .of_kind(rows::fixture::Kind::StreetTree)
            .iter()
            .map(|tree| bits(tree.place()))
            .collect();
        ours.push(format!("trees {name} {day} {}", trees.join(" ")));
    }
    same(&ours, &all);
}
