//! The routes and the lesson walks of whole dawns the old game played (`game/recordings/dawn/`), each on the ground as that
//! dawn had painted it.

use crate::files::{cell, cells, city, ground, of, parsed, text, whole};
use crate::written;
use base::{Json, tuning};
use facts::{CityNow, CityState, RunState};
use ports::LessonRoutes;
use routes::{LaidWalks, routes_for_day};
use rows::DaySpec;
use std::path::Path;

/// Asked for by hand, since the large set stands outside the repository.
#[test]
#[ignore = "needs OLD_GAME_DAWNS, a folder of game/recordings/dawn/record.sh"]
fn every_recorded_dawn_has_the_old_games_routes() {
    let folder = std::env::var_os("OLD_GAME_DAWNS").expect("OLD_GAME_DAWNS names a folder");
    let folder = Path::new(&folder);
    let sizes = text(folder, "cities.list");
    let (mut trees, mut walks) = (0, 0);
    for line in sizes.lines() {
        let (seed, asked) = line.split_once(' ').expect("a seed and its sizes");
        let seed: i64 = seed.parse().expect("a seed");
        let days: Vec<i64> = (1..=14)
            .filter(|day| folder.join(format!("routes-{seed}-{day}.json")).exists())
            .collect();
        if days.is_empty() {
            continue;
        }
        let map = city(folder, seed, &Json::parse(asked).expect("the sizes"));
        let first_day = ground(&map, CityState::new(), 1, Vec::new(), None);
        let laid = LaidWalks::on(CityNow {
            map: &map,
            today: &first_day,
        });
        for day in days {
            let read = |what: &str| parsed(folder, &format!("{what}-{seed}-{day}.json"));
            let painted = read("today-painted");
            let painted = of(&painted, "value");
            let fenced = of(painted, "fenced_park");
            let fenced = (*fenced != Json::Null)
                .then(|| (cell(fenced), whole(of(painted, "fenced_park_act"))));
            let run = read("run");
            let run = of(of(&run, "value"), "data").as_str().expect("a run");
            let mut state = RunState::new();
            state.restore_run_data(&Json::parse(run).expect("a run"));
            let state = state.attempt_spend().block_arcs().clone();
            let today = ground(&map, state, day, cells(of(painted, "shut_calm")), fenced);
            let now = CityNow {
                map: &map,
                today: &today,
            };
            let tiles: String = now
                .tile_types()
                .iter()
                .map(|kind| format!("{kind:02x}"))
                .collect();
            assert!(
                of(painted, "tiles").as_str() == Some(tiles.as_str()),
                "{seed}, day {day}: this is not the ground of that dawn"
            );
            assert_eq!(today.shut_calm(), cells(of(painted, "shut_calm")));
            let which = DaySpec::for_day(day, tuning::DAY_LENGTH_SECONDS).tutorial_walk();
            // The day has its walk only where its park is not used up, which the file tells.
            let is_walked = folder
                .join(format!("lesson-walk-{seed}-{day}.json"))
                .exists();
            let walk = laid.route_for(which).filter(|_| is_walked);
            assert_eq!(
                walk.is_some(),
                is_walked,
                "{seed}, day {day}: a lesson walk"
            );
            if let Some(walk) = walk {
                let old = read("lesson-walk");
                let old = as_pairs(of(&old, "value"));
                written::hold(
                    &written::walk(walk),
                    &old,
                    &format!("{seed}, day {day}: walk"),
                );
                walks += 1;
            }
            let tree = routes_for_day(now, day, walk);
            let old = read("routes");
            written::hold(
                &written::routes(&tree),
                of(&old, "value"),
                &format!("{seed}, day {day}"),
            );
            trees += 1;
        }
    }
    assert!(trees > 0, "no dawn in the folder");
    println!("{trees} trees, {walks} walks");
}

/// The mouths of a walk as lists, where this file has records of the same values in the same order.
fn as_pairs(walk: &Json) -> Json {
    let mut walk = walk.as_record().expect("a walk").clone();
    for name in ["side_street_mouths", "alley_mouths", "named_mouths"] {
        let mouths = walk
            .get(&name.to_string())
            .and_then(Json::as_list)
            .expect("the mouths");
        let mouths = mouths
            .iter()
            .map(|mouth| {
                let fields = mouth.as_record().expect("a mouth");
                Json::List(fields.values().cloned().collect())
            })
            .collect();
        walk.insert(name.to_string(), Json::List(mouths));
    }
    Json::Record(walk)
}
