//! The order the parts of a front are laid in, and where each of them stands.

use super::Front;
use crate::laid::Laid;
use crate::stone::{LOOKS, Look, Stone, window_at};
use base::{Color, FrontGrid, Rect, Vec2};
use rows::city_kit::drawn_art;
use rows::city_kit::{self, BAY, Cage, Door, Escape, FLOOR, Goods, Part, Sheet, Trade, WindowLook};

fn front(width: f64, floors: i64) -> Front<'static> {
    Front {
        grid: FrontGrid::new(2, 2),
        width,
        floors,
        from_floor: 0,
        color: Color::WHITE,
        burnt: false,
        ledge: vec![Vec2::new(0.0, width)],
        pipes: Vec::new(),
        windows: Vec::new(),
        ground_floor: Vec::new(),
        stone: None,
        on_the_wall: Vec::new(),
        escapes: Vec::new(),
    }
}

fn name(one: &Laid) -> &str {
    one.part.picture().rsplit('/').next().unwrap_or_default()
}

/// The px of the wall a part's picture covers, from the front's foot.
fn covered(one: &Laid) -> Rect {
    let art = drawn_art::picture(one.part.picture());
    let piece = one.piece(Vec2::new(art.width() as f64, art.height() as f64));
    Rect::at(
        one.at - one.part.ground_point() + piece.position,
        piece.size,
    )
}

fn a_window(look: WindowLook) -> Part {
    city_kit::window(look, false, Cage::Box)
}

/// An ordinary window lies under the ledge's shade and a burnt one's soot over it; a door's lintel over the band and the
/// windows; a sheet on the door's wall; and a fire escape before everything.
#[test]
fn the_parts_are_laid_in_the_order_they_cover_each_other() {
    let sheet = city_kit::sheet(Sheet::Rules);
    let mut house = front(3.0 * BAY, 2);
    house.pipes = vec![true];
    house.windows = vec![
        (window_at(0, 1), a_window(WindowLook::DarkBathroomTowels)),
        (window_at(2, 1), a_window(WindowLook::BurntUnderTheLedge)),
    ];
    house.ground_floor = vec![(0, city_kit::door(Door::Blue, false, false))];
    let on_the_wall = Laid::new(sheet.clone(), Vec2::new(BAY, 0.0), Vec2::new(0.0, 192.0));
    house.on_the_wall = vec![on_the_wall];
    house.escapes = vec![(1, vec![city_kit::escape(Escape::Lowest)])];
    let laid = house.laid();
    let names: Vec<&str> = laid.iter().map(name).collect();
    let sheet_name = sheet.picture().rsplit('/').next().unwrap_or_default();
    let order = [
        "bricks",
        "plinth",
        "course",
        "pipe",
        "edge",
        "window_dark_bathroom_towels",
        "cornice",
        "window_burnt",
        "door_blue",
        sheet_name,
        "escape_landing",
    ];
    let first = order.map(|start| names.iter().position(|one| one.starts_with(start)));
    assert!(first.iter().all(Option::is_some), "{names:?}");
    assert!(
        first.windows(2).all(|pair| pair[0] < pair[1]),
        "{first:?} {names:?}"
    );
}

/// The bricks cover the whole wall, on a house that ends inside a bay too, and lie nowhere past it.
#[test]
fn the_bricks_fill_the_wall_and_no_more() {
    for bays in [1.0, 3.0, 5.0, 5.5, 9.0] {
        for floors in [1, 2, 3, 4, 7] {
            let wide = bays * BAY;
            let high = floors as f64 * FLOOR;
            let wall = Rect::new(0.0, -high, wide, high);
            let mut area = 0.0;
            for one in front(wide, floors).laid() {
                if name(&one) == "bricks" {
                    let here = covered(&one);
                    assert!(wall.encloses(here), "{here:?} on {wall:?}");
                    area += here.size.x() * here.size.y();
                }
            }
            assert_eq!(area, wide * high);
        }
    }
}

#[test]
fn each_part_stands_in_its_bay_on_its_floor() {
    let mut house = front(6.0 * BAY, 3);
    house.windows = vec![(window_at(4, 2), a_window(WindowLook::LitLivingLamp))];
    house.ground_floor = vec![(3, city_kit::door(Door::Green, false, false))];
    let flights = [Escape::Lowest, Escape::Flight].map(city_kit::escape);
    house.escapes = vec![(1, flights.to_vec())];
    let laid = house.laid();
    let at = |start: &str| {
        let these = laid.iter().filter(|one| name(one).starts_with(start));
        these.map(|one| one.at).collect::<Vec<Vec2>>()
    };
    assert_eq!(at("window"), [Vec2::new(4.0 * BAY, -2.0 * FLOOR)]);
    assert_eq!(at("door"), [Vec2::new(3.0 * BAY, 0.0)]);
    let lines = [-FLOOR, -2.0 * FLOOR].map(|y| Vec2::new(BAY, y));
    assert_eq!(at("escape"), lines);
}

#[test]
fn a_floor_behind_another_roof_has_no_wall() {
    let mut house = front(4.0 * BAY, 3);
    house.pipes = vec![false, true];
    house.from_floor = 1;
    let laid = house.laid();
    assert!(!laid.is_empty());
    for one in &laid {
        assert!(covered(one).position.y() < -FLOOR, "{}", name(one));
        assert_ne!(name(one), "plinth");
    }
}

#[test]
fn the_ledge_runs_along_its_stretches_alone() {
    let mut house = front(4.0 * BAY, 2);
    house.ledge = vec![Vec2::new(0.0, BAY * 0.5), Vec2::new(2.0 * BAY, 3.5 * BAY)];
    let mut run = 0.0;
    for one in house.laid() {
        if name(&one).starts_with("cornice") {
            let here = covered(&one);
            let on = house
                .ledge
                .iter()
                .any(|stretch| here.position.x() >= stretch.x() && here.end().x() <= stretch.y());
            assert!(on, "{here:?}");
            run += here.size.x();
        }
    }
    assert_eq!(run, 2.0 * BAY);
}

#[test]
fn a_rain_pipe_ends_on_a_shops_roof() {
    let mut house = front(4.0 * BAY, 2);
    house.pipes = vec![false, true];
    house.ground_floor = vec![(0, city_kit::shop(Goods::Bread, Trade::Board, false))];
    let count = |house: &Front<'_>, which: &str| {
        let laid = house.laid();
        laid.iter().filter(|one| name(one) == which).count()
    };
    assert_eq!((count(&house, "pipe"), count(&house, "pipe_on")), (1, 2));
    // A shop at the east end stops the pipe there, and a door stops none.
    house.ground_floor = vec![(2, city_kit::shop(Goods::Bread, Trade::Board, false))];
    assert_eq!((count(&house, "pipe"), count(&house, "pipe_on")), (1, 2));
    house.ground_floor = vec![(0, city_kit::door(Door::Green, false, false))];
    assert_eq!((count(&house, "pipe"), count(&house, "pipe_on")), (2, 2));
}

/// The bricks' foot and the bands at the floors' lines run where the wall is brick: over the smooth stone, and beside it in
/// a bay at an alley, and nowhere on it.
#[test]
fn no_band_of_brick_runs_over_smooth_stone() {
    let open = vec![true, true, true, true, false];
    let mut met = [false; 3];
    for roll in 0..80 {
        let stone = Stone::new(
            Look::Vase,
            roll,
            FrontGrid::new(2, 2),
            (5.0 * BAY, 3),
            1,
            open.clone(),
        );
        let floors = stone.stone_floors();
        met[floors as usize] = true;
        let mut house = front(5.0 * BAY, 3);
        house.stone = Some(&stone);
        let found: Vec<(i64, i64)> = house
            .laid()
            .iter()
            .filter(|one| name(one).starts_with("plinth") || name(one).starts_with("course"))
            .map(|one| {
                let at = one.at;
                (
                    (at.x() / BAY).floor() as i64,
                    (-at.y() / FLOOR).floor() as i64,
                )
            })
            .collect();
        for (bay, is_open) in (0..).zip(&open) {
            for level in 0..2 {
                // The foot and the band over the ground floor are both on floor 0.
                let wanted = if *is_open && level < floors {
                    0
                } else if level == 0 {
                    2
                } else {
                    1
                };
                let here = found.iter().filter(|one| **one == (bay, level)).count();
                assert_eq!(
                    here, wanted,
                    "{floors} floors of stone, bay {bay}, floor {level}"
                );
            }
        }
    }
    assert_eq!(met, [true; 3]);
    assert!(LOOKS.contains(&Look::Vase));
}

/// Every bay begun has its foot and every floor over the ground its band, none under the ground.
#[test]
fn a_bay_begun_at_the_end_is_banded_too() {
    let laid = front(5.5 * BAY, 3).laid();
    let at = |start: &str| {
        let these = laid.iter().filter(|one| name(one).starts_with(start));
        these.map(|one| one.at.y()).collect::<Vec<f64>>()
    };
    assert_eq!(at("plinth").len(), 6);
    assert_eq!(at("course").len(), 12);
    assert!(at("course").iter().all(|y| *y <= 0.0));
}

/// A front with two floors of stone has it on both, the line over the upper one, the corner's stones at both ends of each,
/// and a surround round each window that has one.
#[test]
fn stone_is_laid_on_every_floor_it_takes() {
    let mut met = 0;
    for roll in 0..200 {
        let open = vec![true; 6];
        let stone = Stone::new(
            Look::Framed,
            roll,
            FrontGrid::new(2, 2),
            (6.0 * BAY, 3),
            2,
            open,
        );
        if stone.stone_floors() != 2 || !stone.has_corner_stones() {
            continue;
        }
        met += 1;
        let mut house = front(6.0 * BAY, 3);
        house.stone = Some(&stone);
        house.windows = (1..5)
            .map(|bay| {
                (
                    window_at(bay, 0),
                    city_kit::window(WindowLook::Boarded, true, Cage::Box),
                )
            })
            .collect();
        let laid = house.laid();
        let floors_of = |start: &str| {
            let these = laid.iter().filter(|one| name(one).contains(start));
            let mut floors: Vec<i64> = these.map(|one| (-one.at.y() / FLOOR) as i64).collect();
            floors.sort_unstable();
            floors.dedup();
            floors
        };
        let smooth = city_kit::smooth_stone(false);
        let smooth = smooth.picture().rsplit('/').next().unwrap_or_default();
        assert_eq!(floors_of(smooth), [0, 1]);
        let line = city_kit::stone_strip(stone.line_over_the_stone(), false);
        assert_eq!(
            floors_of(line.picture().rsplit('/').next().unwrap_or_default()),
            [1]
        );
        let corner = city_kit::corner_stones(false, false);
        let corner = corner.picture().rsplit('/').next().unwrap_or_default();
        assert_eq!(floors_of(corner), [0, 1]);
        let mut round = 0;
        for bay in 1..5 {
            if let Some(part) = stone.surround_at(window_at(bay, 0), false) {
                let at = Vec2::new(bay as f64 * BAY, 0.0);
                let is_it = |one: &&Laid| one.at == at && one.part.picture() == part.picture();
                assert_eq!(laid.iter().filter(is_it).count(), 1, "{bay}");
                round += 1;
            }
        }
        assert!(round > 0);
    }
    assert!(met > 0);
}
