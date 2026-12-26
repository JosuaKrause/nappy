//! The walls that can fall, and every house without them, beside the old game's own, to the bit.
//! `game/recordings/houses/falls.gd` wrote what the old game has; the questions are the whole city's, so the modules of
//! this crate stand together here as they do in the questions about the houses.

use super::super::{Houses, light_of};
use super::tests::{
    OldWindows, a_dawn, hung_of, parts_of, pieces_of, places_on, standing_in, what_stays,
    windows_of,
};
use crate::house::Condition;
use crate::old_answers::{self as old, Beside};
use facts::{CityMap, CityNow, RunState, Today};
use paint::PictureNow;
use ports::{FrontOrder, Fronts, Pasting};
use rows::event_pictures;
use rows::{WallFall, wall_fall::Wall};
use std::rc::Rc;

/// The cities the large set asks beside those of the houses: two of its own and the facts' large set.
fn large_seeds() -> impl Iterator<Item = i64> {
    old::SEEDS.into_iter().chain([4243, 4250]).chain(1..=24)
}

fn wall_of(fall: &WallFall) -> String {
    format!(
        "{} {} {} {} {}",
        old::of_cells(fall.lot_of_the_house()),
        fall.side() as i64,
        old::at(fall.middle()),
        fall.floors(),
        fall.bricks()
    )
}

/// The house on the line `line` without this wall, everything else whole.
fn without(
    file: &mut Beside,
    houses: &mut Houses,
    map: &CityMap,
    run: &RunState,
    line: usize,
    fall: &WallFall,
) {
    let words = file.line("without");
    let what = format!("house {line} without {}", wall_of(fall));
    let mine = format!("{line} {}", wall_of(fall));
    file.same(&what, &words.join(" "), &mine);
    let orders = [FrontOrder::StandWhole, FrontOrder::LoseAWall(*fall)];
    houses.carry_out(&orders, map, run, &mut base::RunTrace::new());
    let sizes = Rc::clone(&houses.sizes);
    let size_of = |name: &str| event_pictures::native_size(&sizes, name);
    let house = &houses.standing[line].house;
    let dressed = house.dressed(houses.light, &size_of);
    let has_shade = file.next_count() > pieces_of(&dressed, false).len() as i64;
    file.summed(&what, "pieces", &pieces_of(&dressed, has_shade));
    let parts = house.parts(houses.light, &sizes);
    let told = parts.as_ref().map_or_else(Vec::new, parts_of);
    file.summed(&what, "parts", &told);
    file.summed(&what, "places", &places_on(house, map));
}

fn a_state(
    file: &mut Beside,
    houses: &mut Houses,
    map: &CityMap,
    run: &RunState,
    (state, daylight): (&str, f64),
) -> usize {
    assert_eq!(file.line("state"), [state]);
    houses.light = light_of(&PictureNow {
        daylight,
        is_powered: true,
        ..PictureNow::default()
    });
    for line in 0..houses.standing.len() {
        let words = file.line("now");
        houses.hang(line as u32, hung_of(&words[2..]));
        let house = &houses.standing[line].house;
        let condition = match house.today.condition {
            Condition::LivedIn => "0",
            Condition::Boarded => "1",
            Condition::Burnt => "2",
        };
        file.same(
            &format!("house {line}: its condition"),
            &words[1],
            condition,
        );
    }
    let today = Today::new(map);
    let falls = houses.falls(CityNow { map, today: &today });
    // By house and side, the first wall found and the last.
    let mut chosen: Vec<[Option<(WallFall, WallFall)>; 4]> = vec![[None; 4]; houses.standing.len()];
    for segment in map.street_segments() {
        let walls = falls.on(segment.key(), 0);
        for fall in &walls {
            let line = houses
                .standing
                .iter()
                .position(|one| one.house.lot == fall.lot_of_the_house())
                .expect("a wall of a house that stands");
            let found = &mut chosen[line][fall.side() as usize];
            let first = found.map_or(*fall, |(first, _)| first);
            *found = Some((first, *fall));
        }
        let told: Vec<String> = walls.iter().map(wall_of).collect();
        let key = base::words::street(segment.key());
        file.summed(&format!("the walls of street {key}"), "street", &told);
    }
    let is_large = std::env::var_os("OLD_GAME_ANSWERS").is_some();
    let mut asked = 0;
    for (line, sides) in chosen.iter().enumerate() {
        for side in Wall::ALL {
            let Some((first, last)) = sides[side as usize] else {
                continue;
            };
            without(file, houses, map, run, line, &first);
            if is_large && wall_of(&last) != wall_of(&first) {
                without(file, houses, map, run, line, &last);
            }
            asked += 1;
        }
    }
    let whole = [FrontOrder::StandWhole];
    houses.carry_out(&whole, map, run, &mut base::RunTrace::new());
    asked
}

/// A city the small set does not hold has the windows of its houses, and what no day changes of them, in its own file.
fn a_city_of_falls(seed: i64) -> (Beside, CityMap, OldWindows, bool) {
    let name = format!("falls-{seed}.txt");
    let file = Beside::of(&name).unwrap_or_else(|| panic!("{name} was not asked"));
    let has_houses = old::SEEDS.contains(&seed);
    let windows = windows_of(&if has_houses {
        format!("houses-{seed}.txt")
    } else {
        name
    });
    (file, old::city(seed), windows, has_houses)
}

#[test]
fn the_walls_that_fall_and_every_house_without_them_are_the_old_games() {
    let seeds: Vec<i64> = if std::env::var_os("OLD_GAME_ANSWERS").is_some() {
        large_seeds().collect()
    } else {
        old::SEEDS.to_vec()
    };
    let mut sides = [0usize; 2];
    for seed in seeds {
        let (mut file, map, mut windows, has_houses) = a_city_of_falls(seed);
        let mut houses = standing_in(&map, &mut windows);
        if !has_houses {
            assert_eq!(houses.standing.len(), windows.houses.len(), "{seed}");
            for (line, one) in houses.standing.iter().enumerate() {
                let asked = windows.asked.iter().find(|(of, _)| *of as usize == line);
                let (_, asked) = asked.expect("each house is dealt its windows");
                what_stays(&mut file, line, one, asked);
            }
        }
        let mut run = RunState::new();
        a_dawn(&mut houses, &map, &mut run, 1);
        sides[0] += a_state(&mut file, &mut houses, &map, &run, ("day", 1.0));
        for day in [5, 9, 14] {
            a_dawn(&mut houses, &map, &mut run, day);
        }
        sides[1] += a_state(&mut file, &mut houses, &map, &run, ("night", 0.1));
        file.all_the_same();
    }
    assert!(sides[0] > 300 && sides[1] > 300, "{sides:?}");
}
