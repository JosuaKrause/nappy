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
