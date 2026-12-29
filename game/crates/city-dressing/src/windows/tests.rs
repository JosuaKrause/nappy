use super::*;
use crate::fixtures::tests::{answers, bits, cells_of, same, summed};
use rows::city_kit::{Cage, WindowLook};

fn ask(columns: u32, floors: u32) -> WindowsAsk {
    let windows = (0..floors as i32)
        .flat_map(|y| (0..columns as i32).map(move |x| (Cell::new(x, y), WindowPlace::Open)))
        .collect();
    WindowsAsk {
        columns,
        floors,
        windows,
        to_the_west: Vec::new(),
        may_move: true,
    }
}

/// A house of every size up to eleven bays and three floors, and some so wide that a floor runs out of looks it has not
/// shown; some ground floor bays taken by a door or a shop, and in every fifth a landing or an alley at its first two bays.
fn houses_of_every_size() -> Vec<WindowsAsk> {
    let mut houses = Vec::new();
    for number in 0..390_i32 {
        let wide = if number < 330 { 0 } else { 20 };
        let (columns, floors) = (1 + number % 11 + wide, 1 + number / 11 % 3);
        let mut asked = ask(columns as u32, floors as u32);
        asked
            .windows
            .retain(|(cell, _)| cell.y > 0 || (cell.x + number).rem_euclid(7) != 0);
        for (cell, there) in &mut asked.windows {
            if number % 5 == 0 && cell.x < 2 && cell.y > 0 {
                *there = WindowPlace::BehindALanding;
            } else if number % 5 == 1 {
                *there = WindowPlace::Plain;
            }
        }
        houses.push(asked);
    }
    houses
}

/// Carried from `tests/test_window_deal.gd` and `tests/test_front_grid_readers.gd`. By day and by night no window shows
/// what the one west of it does, nor what the one under it does, though both be of one room; one with a cooling machine
/// alone may hang over its like, and does. A house of a dozen windows shows four looks or more.
#[test]
fn no_two_windows_of_a_house_look_alike_by_day_or_by_night() {
    let mut stacked = 0;
    for (number, asked) in houses_of_every_size().iter().enumerate() {
        let deals = dealt(asked, number as i64);
        let looks = |cell: Cell| [true, false].map(|is_lit| deals.look_at(0, cell, is_lit));
        for &(cell, _) in &asked.windows {
            let own = looks(cell);
            for (other, is_under) in [(cell + Cell::LEFT, false), (cell + Cell::UP, true)] {
                for there in looks(other).into_iter().flatten() {
                    for look in own.into_iter().flatten().filter(|&look| look == there) {
                        let hangs_over_its_like = is_under && city_kit::has_a_machine(look);
                        assert!(
                            hangs_over_its_like,
                            "house {number}: {look:?} at {cell:?} and {other:?}"
                        );
                        stacked += 1;
                    }
                }
            }
        }
        if asked.windows.len() >= 12 {
            for is_lit in [true, false] {
                let mut kinds: Vec<WindowLook> = Vec::new();
                for &(cell, _) in &asked.windows {
                    let look = deals.look_at(0, cell, is_lit).expect("dealt");
                    if !kinds.contains(&look) {
                        kinds.push(look);
                    }
                }
                assert!(kinds.len() >= 4, "house {number}: {kinds:?}");
            }
        }
    }
    assert!(stacked > 0, "cooling machines hang over each other");
}

/// A window with a cooling machine stands over its like, floor by floor.
#[test]
fn every_window_shows_a_look_unlike_the_one_left_of_it_and_the_one_under_it() {
    let cooled = window_rooms::rooms(Kind::Cooled, false)[0].looks()[0].dark();
    for seed in 0..200 {
        let mut deals = WindowDeals::new();
        deals.deal(0, &ask(6, 4), &mut Random::new(seed));
        for y in 0..4 {
            for x in 0..6 {
                let at = Cell::new(x, y);
                let own = deals
                    .look_at(0, at, false)
                    .expect("an open window is dealt");
                for beside in [at + Cell::LEFT, at + Cell::UP] {
                    if let Some(there) = deals.look_at(0, beside, false) {
                        let shared = deals.lights_with(0, at) == deals.lights_with(0, beside);
                        assert!(
                            there != own || shared || own == cooled,
                            "seed {seed} at {at:?}"
                        );
                    }
                }
            }
        }
    }
}

#[test]
fn a_house_moves_in_some_rooms_and_the_column_says_which() {
    let mut moving = 0;
    for seed in 0..50 {
        let mut deals = WindowDeals::new();
        deals.deal(7, &ask(6, 4), &mut Random::new(seed));
        for window in deals.moving_windows(7) {
            moving += 1;
            let in_column = deals.moving_in_column(7, window.x);
            assert!(in_column.iter().any(|&(floor, _)| floor == window.y));
        }
    }
    assert!(moving > 0);
}

fn name_of(look: WindowLook) -> String {
    let part = city_kit::window(look, false, Cage::Box);
    part.picture()
        .rsplit('/')
        .next()
        .expect("a name")
        .to_owned()
}

fn seen(piece: Option<&room_moves::Piece>) -> String {
    let Some(piece) = piece else {
        return "-".to_owned();
    };
    let name = piece.picture().rsplit('/').next().expect("a name");
    let part = piece.part();
    format!(
        "{name} {} {} {}",
        bits(part.position),
        bits(part.size),
        bits(piece.corner())
    )
}

fn two(of: &str) -> (i32, i32) {
    let mut parts = of.split(',').map(|part| part.parse().expect("a number"));
    (parts.next().expect("one"), parts.next().expect("another"))
}

const SECONDS: [f64; 9] = [0.0, 0.13, 1.7, 9.4, 33.3, 118.0, 241.5, 601.5, 1803.25];

/// The number of a house and what it is asked with, from the line that says both.
fn asked_with(line: &str) -> (u32, WindowsAsk) {
    let mut parts = line.split('|');
    let head: Vec<u32> = parts
        .next()
        .expect("a head")
        .split(' ')
        .skip(1)
        .map(|word| word.parse().expect("a number"))
        .collect();
    let [number, columns, floors, moving] = head[..] else {
        panic!("four numbers")
    };
    let windows: Vec<(Cell, WindowPlace)> = parts
        .next()
        .expect("windows")
        .split_whitespace()
        .map(|word| {
            let mut n = word.split(',').map(|part| part.parse().expect("a number"));
            let cell = Cell::new(n.next().expect("x"), n.next().expect("y"));
            let place = match n.next().expect("place") {
                0 => WindowPlace::Open,
                1 => WindowPlace::Plain,
                _ => WindowPlace::BehindALanding,
            };
            (cell, place)
        })
        .collect();
    let kinds = [
        room_moves::Kind::Television,
        room_moves::Kind::Pot,
        room_moves::Kind::Shower,
        room_moves::Kind::Cat,
        room_moves::Kind::Curtains,
        room_moves::Kind::Light,
    ];
    let to_the_west = parts
        .next()
        .expect("what is beside")
        .split_whitespace()
        .map(|word| {
            let (floor, kind) = two(word);
            (floor, kinds[kind as usize])
        })
        .collect();
    let asked = WindowsAsk {
        columns,
        floors,
        windows,
        to_the_west,
        may_move: moving == 1,
    };
    (number, asked)
}

/// One house of `dressing.gd`, dealt from the line it was asked with.
fn a_house(line: &str) -> Vec<String> {
    let (number, asked) = asked_with(line);
    let columns = asked.columns;
    let mut draws = Random::new(base::hash::hash_text(&format!("deal:{number}")));
    let mut deals = WindowDeals::new();
    deals.deal(0, &asked, &mut draws);
    let mut lines = vec![line.to_owned()];
    lines.push(format!(
        "then {number} {} {}",
        deals.cage(0) as i32,
        draws.randi()
    ));
    for &(cell, _) in &asked.windows {
        let look = |lit| name_of(deals.look_at(0, cell, lit).expect("a dealt window"));
        lines.push(format!(
            "window {number} {} {} {} {} {}",
            cells_of([cell]),
            look(true),
            look(false),
            cells_of([deals.lights_with(0, cell)]),
            i32::from(deals.is_tall(0, cell))
        ));
    }
    let moving = deals.moving_windows(0);
    let movers: Vec<String> = moving
        .iter()
        .map(|&cell| {
            let in_column = deals.moving_in_column(0, cell.x);
            let (_, kind) = in_column
                .iter()
                .find(|(floor, _)| *floor == cell.y)
                .expect("it moves");
            format!("{}:{}", cells_of([cell]), *kind as i32)
        })
        .collect();
    lines.push(format!("movers {number} {}", movers.join(" ")));
    let east: Vec<String> = deals
        .moving_in_column(0, columns as i32 - 1)
        .iter()
        .map(|&(floor, kind)| format!("{floor},{}", kind as i32))
        .collect();
    lines.push(format!("east {number} {}", east.join(" ")));
    for &cell in &moving {
        let mut pieces = Vec::new();
        for lit in [true, false, true] {
            for seconds in SECONDS {
                pieces.push(seen(deals.mover_at(0, cell, lit, seconds)));
            }
        }
        let hash = base::hash::hash_text(&pieces.join(";"));
        lines.push(format!(
            "pieces {number} {} {} {hash}",
            cells_of([cell]),
            pieces.len()
        ));
    }
    lines
}

/// The first houses line by line, and two thousand more by the sum of each hundred. The houses of a block are
/// drawn as `dressing.gd` draws what it asks with.
#[test]
fn two_thousand_houses_are_dealt_as_the_old_game_dealt_them() {
    let theirs = answers("windows.txt");
    let mut ours = Vec::new();
    for line in theirs.iter().filter(|line| line.starts_with("house ")) {
        ours.extend(a_house(line));
    }
    let mut block = Vec::new();
    for number in 40..2040 {
        block.extend(a_house(&an_ask(number)));
        if number % 100 == 99 || number == 2039 {
            ours.push(format!("houses {number} {}", summed(&block)));
            block.clear();
        }
    }
    assert!(
        theirs.iter().any(|line| line.starts_with("pieces ")),
        "something moves in a house that is written in full"
    );
    same(&ours, &theirs);
}

/// The line `dressing.gd` asks the house `number` with, drawn the same way.
fn an_ask(number: i64) -> String {
    let mut made = Random::new(number * 7919 + 1);
    let columns = made.randi_range(1, 9);
    let floors = made.randi_range(1, 6);
    let mut windows = Vec::new();
    for level in 0..floors {
        for bay in 0..columns {
            if made.randf() >= 0.9 {
                continue;
            }
            let roll = made.randf();
            let place = if roll >= 0.85 {
                2
            } else {
                i32::from(roll >= 0.7)
            };
            windows.push(format!("{bay},{level},{place}"));
        }
    }
    let moving = i32::from(made.randf() < 0.85);
    let mut beside = Vec::new();
    for level in 0..floors {
        if made.randf() < 0.3 {
            beside.push(format!("{level},{}", made.randi_range(0, 5)));
        }
    }
    format!(
        "house {number} {columns} {floors} {moving}|{}|{}",
        windows.join(" "),
        beside.join(" ")
    )
}

#[test]
fn a_house_where_nothing_may_move_moves_nothing_and_draws_nothing_for_it() {
    let mut with = ask(6, 4);
    let mut draws = Random::new(11);
    let mut deals = WindowDeals::new();
    deals.deal(0, &with, &mut draws);
    with.may_move = false;
    let mut fewer = Random::new(11);
    deals.deal(1, &with, &mut fewer);
    assert!(!deals.moving_windows(0).is_empty());
    assert!(deals.moving_windows(1).is_empty());
    assert_ne!(draws.randi(), fewer.randi());
}

/// Houses with no window or one floor, and with many windows behind landings, asked late in a day.
#[test]
#[ignore = "the large set, which is not checked in"]
fn a_house_of_an_odd_size_is_dealt_as_the_old_game_dealt_it() {
    let theirs = crate::dressing::tests::large::theirs("odd-houses.txt");
    let mut ours = Vec::new();
    for line in &theirs {
        let (number, asked) = asked_with(line);
        let mut draws = Random::new(i64::from(number));
        let mut deals = WindowDeals::new();
        deals.deal(3, &asked, &mut draws);
        let mut said = vec![format!("{} {}", deals.cage(3) as i32, draws.randi())];
        for &(cell, _) in &asked.windows {
            let look = |lit| name_of(deals.look_at(3, cell, lit).expect("a dealt window"));
            said.push(format!(
                "{} {} {} {} {}",
                cells_of([cell]),
                look(true),
                look(false),
                cells_of([deals.lights_with(3, cell)]),
                i32::from(deals.is_tall(3, cell))
            ));
        }
        for cell in deals.moving_windows(3) {
            let mut pieces = Vec::new();
            for lit in [false, true, true, false] {
                for seconds in SECONDS {
                    pieces.push(seen(deals.mover_at(3, cell, lit, seconds + 5000.0)));
                }
            }
            let in_column = deals.moving_in_column(3, cell.x);
            let kind = in_column.iter().find(|(floor, _)| *floor == cell.y);
            let kind = kind.expect("it moves").1 as i32;
            said.push(format!("{}:{kind} {}", cells_of([cell]), pieces.join(";")));
        }
        let (asked, _) = line.rsplit_once('|').expect("a sum");
        ours.push(format!(
            "{asked}|{}",
            base::hash::hash_text(&said.join("\n"))
        ));
    }
    assert!(theirs.len() > 1000);
    same(&ours, &theirs);
}

/// A house of so many columns and floors, each window as `place` says.
fn house_of(columns: u32, floors: u32, place: impl Fn(Cell) -> WindowPlace) -> WindowsAsk {
    let mut asked = ask(columns, floors);
    for (cell, there) in &mut asked.windows {
        *there = place(*cell);
    }
    asked
}

fn dealt(asked: &WindowsAsk, seed: i64) -> WindowDeals {
    let mut deals = WindowDeals::new();
    deals.deal(0, asked, &mut Random::new(seed));
    deals
}

/// The kind that moves at `cell`, none where nothing does.
fn kind_at(deals: &WindowDeals, cell: Cell) -> Option<room_moves::Kind> {
    let there = deals.moving_in_column(0, cell.x);
    there
        .iter()
        .find(|(floor, _)| *floor == cell.y)
        .map(|&(_, kind)| kind)
}

/// Behind a fire escape's landing only what may stand there is seen, whatever moves; and in the windows beside it that
/// and a cooling machine.
#[test]
fn what_may_not_stand_behind_a_landing_is_not_there() {
    let landing = |cell: Cell| match cell.x {
        2 => WindowPlace::BehindALanding,
        3 => WindowPlace::Plain,
        _ => WindowPlace::Open,
    };
    let asked = house_of(6, 4, landing);
    let cooled = window_rooms::rooms(Kind::Cooled, false)[0].looks()[0].dark();
    let mut elsewhere = 0;
    for seed in 0..200 {
        let deals = dealt(&asked, seed);
        for &(cell, place) in &asked.windows {
            let look = deals.look_at(0, cell, false).expect("a dealt window");
            let may = city_kit::stands_behind_an_escape(look);
            let cools = look == cooled && place == WindowPlace::Plain;
            assert!(
                may || cools || place == WindowPlace::Open,
                "{look:?} at {cell:?}"
            );
            elsewhere += i32::from(!may);
        }
    }
    assert!(elsewhere > 100, "in the open other things are seen");
}

/// A house of more than one floor has tall windows about nine times in twenty, all on one floor and never on the ground
/// floor, each room of them with both its windows; and one of one floor has none.
#[test]
fn tall_windows_are_on_one_upper_floor() {
    let mut houses = 0;
    let mut floors = std::collections::BTreeSet::new();
    for seed in 0..400 {
        let deals = dealt(&ask(8, 3), seed);
        let tall: Vec<Cell> = (0..3)
            .flat_map(|y| (0..8).map(move |x| Cell::new(x, y)))
            .filter(|&cell| deals.is_tall(0, cell))
            .collect();
        houses += i32::from(!tall.is_empty());
        for cell in &tall {
            assert_eq!(cell.y, tall[0].y);
            let first = deals.lights_with(0, *cell);
            assert!(tall.contains(&first), "a room is tall as a whole");
            assert!(
                tall.iter()
                    .any(|other| other != cell && deals.lights_with(0, *other) == first)
            );
            floors.insert(cell.y);
        }
        let low = dealt(&ask(8, 1), seed);
        assert!((0..8).all(|x| !low.is_tall(0, Cell::new(x, 0))));
    }
    assert!((145..=185).contains(&houses), "{houses} of 400");
    assert_eq!(floors.into_iter().collect::<Vec<_>>(), [1, 2]);
}

/// Kitchens and bathrooms stand over each other: a column keeps its room from floor to floor in most houses, and a house
/// of four columns or more is two homes, the rooms of one the other way round than those of the other.
#[test]
fn a_column_keeps_its_room_up_the_house() {
    let mut alike = 0;
    let mut all = 0;
    for seed in 0..200 {
        let deals = dealt(&ask(6, 4), seed);
        for x in 0..6 {
            for y in 1..4 {
                let of = |y: i32| deals.lights_with(0, Cell::new(x, y)).x;
                all += 1;
                alike += i32::from(of(y) == of(y - 1));
            }
        }
    }
    let share = f64::from(alike) / f64::from(all);
    assert!(share > 0.7, "{share}");
}

/// What moves can be seen and is not beside its like: never behind a landing or in the ground floor's window under one,
/// never in a tall window, and never two of a kind side by side or over each other, nor beside the same in the house
/// to the west.
#[test]
fn what_moves_stands_free_and_beside_no_other_of_its_kind() {
    let landing = |cell: Cell| {
        if cell.x == 3 && cell.y > 0 {
            WindowPlace::BehindALanding
        } else {
            WindowPlace::Open
        }
    };
    let mut asked = house_of(6, 4, landing);
    let mut in_the_west = 0;
    let mut kinds = std::collections::BTreeSet::new();
    for seed in 0..80 {
        for beside in MOVES
            .into_iter()
            .filter(|&kind| kind != room_moves::Kind::Light)
        {
            asked.to_the_west = (0..4).map(|floor| (floor, beside)).collect();
            let deals = dealt(&asked, seed);
            for cell in deals.moving_windows(0) {
                let kind = kind_at(&deals, cell).expect("it moves");
                kinds.insert(kind as i32);
                assert_ne!(cell.x, 3, "behind the landing or under it");
                assert!(!deals.is_tall(0, cell));
                assert!(cell.x != 0 || kind != beside, "beside its like in the west");
                in_the_west += i32::from(cell.x == 0);
                for next in round(cell) {
                    let own = deals.lights_with(0, next) == deals.lights_with(0, cell);
                    assert!(
                        own || kind_at(&deals, next) != Some(kind),
                        "{kind:?} at {cell:?}"
                    );
                }
            }
        }
    }
    assert!(in_the_west > 0);
    assert_eq!(kinds.len(), 6, "every kind moves somewhere");
    assert!(in_the_west > 20, "{in_the_west}");
}

/// The rooms of a house where something loops, in windows.
fn looping(deals: &WindowDeals) -> usize {
    let moving = deals.moving_windows(0);
    let of_a_light = Some(room_moves::Kind::Light);
    let loops = |cell: &&Cell| {
        deals.lights_with(0, **cell) == **cell && kind_at(deals, **cell) != of_a_light
    };
    moving.iter().filter(loops).count()
}

/// One room in so many windows moves, rounded over the house, and what a floor behind landings cannot take moves on the
/// floors under it. A light by itself comes in some houses and once.
#[test]
fn a_houses_rooms_move_by_its_windows_and_a_floor_passes_on_what_it_cannot_take() {
    let (mut lights, mut exact) = (0, 0);
    let wanted = (24.0 / room_moves::WINDOWS_TO_A_ROOM as f64 + 0.5) as usize;
    let mut most_below = 0;
    let mut most_with_a_top = 0;
    for seed in 0..200 {
        let deals = dealt(&ask(6, 4), seed);
        assert!(looping(&deals) <= wanted);
        exact += i32::from(looping(&deals) == wanted);
        let of_a_light: Vec<Cell> = deals
            .moving_windows(0)
            .into_iter()
            .filter(|&cell| kind_at(&deals, cell) == Some(room_moves::Kind::Light))
            .map(|cell| deals.lights_with(0, cell))
            .collect();
        assert!(
            of_a_light.iter().all(|first| *first == of_a_light[0]),
            "one room"
        );
        lights += i32::from(!of_a_light.is_empty());
        most_below = most_below.max(looping(&dealt(&ask(8, 2), seed)));
        let top = |cell: Cell| {
            if cell.y == 2 {
                WindowPlace::BehindALanding
            } else {
                WindowPlace::Open
            }
        };
        let landed = dealt(&house_of(8, 3, top), seed);
        most_with_a_top = most_with_a_top.max(looping(&landed));
    }
    assert!(exact > 160, "{exact} of 200 move {wanted} rooms");
    let houses = 200.0 * room_moves::HOUSES_WITH_A_LIGHT;
    assert!(
        (f64::from(lights) - houses).abs() < 25.0,
        "{lights} for {houses}"
    );
    assert!(
        most_with_a_top > most_below,
        "{most_with_a_top} and {most_below}"
    );
}

/// A room moves only while it is lit, each from a moment of its own; one whose light goes by itself shows the other glass
/// once the light changed: over a lit window the dark one.
#[test]
fn a_room_moves_while_it_is_lit_and_a_light_shows_the_other_glass() {
    let mut began = std::collections::BTreeSet::new();
    let mut lit_and_dark = 0;
    for seed in 0..60 {
        let deals = dealt(&ask(6, 4), seed);
        let mut rooms = std::collections::BTreeMap::new();
        for cell in deals.moving_windows(0) {
            if kind_at(&deals, cell) != Some(room_moves::Kind::Light) {
                let seconds = (0..600).map(|step| f64::from(step) * 0.5);
                let pieces: Vec<_> = seconds
                    .map(|at| seen(deals.mover_at(0, cell, true, at)))
                    .collect();
                let first = deals.lights_with(0, cell);
                let moves = pieces.iter().any(|piece| piece != "-");
                *rooms.entry((first.x, first.y)).or_insert(false) |= moves;
                began.insert(pieces);
                assert!((0..40).all(|at| deals.mover_at(0, cell, false, f64::from(at)).is_none()));
                continue;
            }
            for is_lit in [true, false] {
                let deals = dealt(&ask(6, 4), seed);
                assert!(deals.mover_at(0, cell, is_lit, 0.0).is_none(), "not yet");
                let other = deals.look_at(0, cell, !is_lit).expect("a dealt window");
                let changed =
                    (0..=360).find_map(|at| deals.mover_at(0, cell, is_lit, f64::from(at)));
                let changed = changed.expect("within six minutes");
                let wanted = room_moves::glass_of(other, cell.y == 0);
                assert_eq!(seen(Some(changed)), seen(Some(&wanted)));
                lit_and_dark += 1;
            }
        }
        assert!(
            rooms.values().all(|&moves| moves),
            "in one window of a room at least"
        );
    }
    assert!(began.len() > 20, "each at its own moment: {}", began.len());
    assert!(lit_and_dark > 0);
}

/// The kind of the room whose window looks so in the dark, none for a covered or a cooled one.
fn kind_of(look: WindowLook) -> Option<Kind> {
    KINDS.into_iter().find(|&kind| {
        let rooms = [false, true].map(|mirrored| window_rooms::rooms(kind, mirrored));
        let mut looks = rooms.into_iter().flatten().flat_map(Room::looks);
        looks.any(|there| there.dark() == look)
    })
}

/// A house of four columns or more is two homes with the stairs between them, so no room lies on both sides of its
/// middle, and the one home is laid out the other way round than the other.
#[test]
fn a_wide_house_is_two_homes_of_which_one_is_mirrored() {
    let mut turned = [0; 2];
    for seed in 0..600 {
        for columns in [4_u32, 6, 7, 9] {
            let deals = dealt(&ask(columns, 2), seed);
            let stairs = columns as i32 / 2;
            for level in 0..2 {
                let first = deals.lights_with(0, Cell::new(stairs, level));
                assert_eq!(first.x, stairs, "a room over the stairs of {columns}");
            }
            // Which way round the rooms of two windows are, in each home.
            let way = |from: i32, to: i32| {
                (from..to - 1).find_map(|x| {
                    let cell = Cell::new(x, 1);
                    let next = Cell::new(x + 1, 1);
                    if deals.is_tall(0, cell) || deals.lights_with(0, next) != cell {
                        return None;
                    }
                    let own = [cell, next].map(|at| deals.look_at(0, at, false).expect("dealt"));
                    KINDS.iter().find_map(|&kind| {
                        [false, true].into_iter().find(|&mirrored| {
                            let rooms = window_rooms::rooms(kind, mirrored);
                            rooms.iter().any(|room| {
                                let looks: Vec<_> = room.looks().iter().map(Look::dark).collect();
                                looks == own
                            })
                        })
                    })
                })
            };
            if let (Some(west), Some(east)) = (way(0, stairs), way(stairs, columns as i32)) {
                turned[usize::from(west != east)] += 1;
            }
        }
    }
    assert!(
        2 * turned[1] > 3 * turned[0] && turned[1] > 50,
        "{turned:?}"
    );
}

/// Kitchens and bathrooms keep their column from floor to floor, two cooling machines hang in no two columns side by
/// side, no look is seen twice on a floor while another is left, and few windows are covered.
#[test]
fn rooms_stand_over_their_like_and_no_floor_shows_a_look_twice() {
    let cooled = window_rooms::rooms(Kind::Cooled, false)[0].looks()[0].dark();
    let covered = window_rooms::rooms(Kind::Covered, false);
    let covered: Vec<WindowLook> = covered.iter().map(|room| room.looks()[0].dark()).collect();
    let (mut over_its_like, mut rooms, mut behind, mut windows, mut beside) = (0, 0, 0, 0, 0);
    let mut asked = ask(6, 4);
    asked.may_move = false;
    for seed in 0..150 {
        let deals = dealt(&asked, seed);
        let look = |x: i32, y: i32| deals.look_at(0, Cell::new(x, y), false).expect("dealt");
        let is_cooled = |x: i32| (0..4).any(|y| look(x, y) == cooled);
        for x in 0..6 {
            assert!(
                x == 0 || !(is_cooled(x) && is_cooled(x - 1)),
                "side by side at {x}"
            );
            for y in 0..4 {
                windows += 1;
                behind += i32::from(covered.contains(&look(x, y)));
                let twice = (0..x).any(|other| look(other, y) == look(x, y));
                let may = look(x, y) == cooled || covered.contains(&look(x, y));
                assert!(!twice || may, "{:?} twice on a floor", look(x, y));
                let kind = kind_of(look(x, y));
                if y > 0 && [Some(Kind::Kitchen), Some(Kind::Bathroom)].contains(&kind) {
                    rooms += 1;
                    over_its_like += i32::from(kind_of(look(x, y - 1)) == kind);
                }
                let next = Cell::new(x + 1, y);
                if kind.is_some() && x + 1 < 6 && x != 2 && deals.lights_with(0, next) == next {
                    beside += i32::from(kind_of(look(x + 1, y)) == kind);
                }
            }
        }
    }
    let share = |some: i32, all: i32| f64::from(some) / f64::from(all);
    let over = share(over_its_like, rooms);
    assert!(over > 0.55, "{over} of them stand over their like");
    let behind = share(behind, windows);
    assert!((0.14..0.25).contains(&behind), "{behind} are covered");
    let beside = share(beside, windows);
    assert!(beside < 0.04, "{beside} stand beside their like");
}

/// In a house of twelve columns each floor moves two rooms or more, as many in all as its windows call for, of as many
/// kinds as there are rooms; nearly all keep the windows they had, and every other window is what it is where nothing
/// moves.
#[test]
fn what_moves_is_spread_over_the_floors_and_the_kinds() {
    let (mut exact, mut kept, mut rooms, mut spread, mut repeated) = (0, 0, 0, 0, 0);
    for seed in 0..100 {
        let mut asked = ask(12, 3);
        let deals = dealt(&asked, seed);
        asked.may_move = false;
        let still = dealt(&asked, seed);
        let moving = deals.moving_windows(0);
        for &(cell, _) in &asked.windows {
            if !moving.contains(&cell) {
                assert_eq!(deals.look_at(0, cell, true), still.look_at(0, cell, true));
            }
        }
        // 36 windows, a room to every five, and a half: seven.
        exact += i32::from(looping(&deals) == 7);
        let mut kinds = Vec::new();
        let mut floors = [0; 3];
        for &cell in &moving {
            let kind = kind_at(&deals, cell).expect("it moves");
            if deals.lights_with(0, cell) == cell && kind != room_moves::Kind::Light {
                rooms += 1;
                kept += i32::from(deals.look_at(0, cell, false) == still.look_at(0, cell, false));
                floors[cell.y as usize] += 1;
                kinds.push(kind);
            }
        }
        spread += i32::from(floors.iter().all(|&count| count >= 2));
        repeated += i32::from(
            (0..kinds.len()).any(|i| kinds.iter().filter(|&&kind| kind == kinds[i]).count() > 2),
        );
    }
    assert!(exact >= 90, "{exact} of 100 move seven rooms");
    assert!(spread >= 80, "{spread} of 100 move two on every floor");
    assert!(repeated <= 35, "{repeated} of 100 have three of a kind");
    let share = f64::from(kept) / f64::from(rooms);
    assert!(share > 0.38, "{share} keep their windows");
}

/// Behind the bars of a ground floor things move as they do there, and each room begins at a moment of its own.
#[test]
fn a_room_moves_behind_its_own_bars_from_its_own_moment() {
    let mut behind_bars = 0;
    let mut starts = std::collections::BTreeMap::new();
    for seed in 0..60 {
        let deals = dealt(&ask(6, 2), seed);
        for cell in deals.moving_windows(0) {
            if kind_at(&deals, cell) == Some(room_moves::Kind::Light) {
                continue;
            }
            let look = deals.look_at(0, cell, true).expect("dealt");
            let of = |barred: bool| -> std::collections::BTreeSet<String> {
                let times = (0..1200).map(|at| f64::from(at) * 0.1);
                times
                    .map(|at| seen(room_moves::piece_at(look, barred, at)))
                    .collect()
            };
            let own: Vec<String> = (0..40)
                .map(|at| seen(deals.mover_at(0, cell, true, f64::from(at) * 0.25)))
                .collect();
            let (barred, open) = (of(true), of(false));
            if barred != open {
                behind_bars += i32::from(cell.y == 0);
                let there = if cell.y == 0 { &barred } else { &open };
                assert!(own.iter().all(|piece| there.contains(piece)), "{look:?}");
            }
            let of_it: &mut std::collections::BTreeSet<Vec<String>> = starts
                .entry((format!("{look:?}"), cell.y == 0))
                .or_default();
            of_it.insert(own);
        }
    }
    assert!(
        starts.values().any(|own| own.len() > 3),
        "alike rooms begin apart"
    );
    assert!(behind_bars > 20, "{behind_bars}");
}

/// Carried from `tests/test_room_moves.gd`: every room with a light of its own has turns of its own, so the lights of a
/// town do not change together.
#[test]
fn the_lights_of_different_rooms_change_at_different_moments() {
    let mut moments = Vec::new();
    for seed in 0..60 {
        let deals = dealt(&ask(6, 4), seed);
        let lights = deals.moving_windows(0).into_iter().filter(|&cell| {
            kind_at(&deals, cell) == Some(room_moves::Kind::Light)
                && deals.lights_with(0, cell) == cell
        });
        for cell in lights {
            let changed =
                (0..=360).find(|&at| deals.mover_at(0, cell, false, f64::from(at)).is_some());
            moments.push(changed.expect("within six minutes"));
        }
    }
    let rooms = moments.len();
    moments.sort_unstable();
    moments.dedup();
    assert!(rooms >= 10, "{rooms}");
    assert!(
        moments.len() * 2 > rooms,
        "{} moments of {rooms} rooms",
        moments.len()
    );
}
