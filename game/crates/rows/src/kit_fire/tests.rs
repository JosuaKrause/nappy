//! Carried over from `tests/test_kit_fire.gd`: the table of the fire against the pictures it names, against the
//! numbers its scripts wrote beside them, and against the windows and doors of `city_kit` it burns in: the fire fills
//! its opening, stays behind the bars where it stays inside, leaves heavy stone whole, covers the boards of a burning
//! entrance, moves, ends before its bay does, and never runs into the fire on the roof.

use super::*;
use crate::city_kit::drawn_art::{self, Picture};
use crate::city_kit::{BAY, Cage, Door, Entrance, FLOOR, Part, WindowLook};
use crate::test_art;
use base::Rect;
use base::floats::floori;
use std::collections::{BTreeMap, BTreeSet};
use std::fs;
use std::rc::Rc;

/// Every loop of the table by the name its pictures share.
fn every_loop() -> BTreeMap<String, Loop> {
    let mut loops: Vec<Loop> = vec![door(), shop(), porch(), roof()];
    loops.extend(
        [
            city_kit::Entrance::WithAVase,
            city_kit::Entrance::FramingTheWindow,
            city_kit::Entrance::UnderAFace,
        ]
        .map(entrance),
    );
    for which in [
        Opening::Plain,
        Opening::Tall,
        Opening::Barred,
        Opening::InStone,
        Opening::BarredInStone,
    ] {
        loops.extend(
            [Flame::Tall, Flame::TallToo, Flame::Small, Flame::Inside]
                .map(|flame| window(which, flame)),
        );
    }
    loops
        .into_iter()
        .map(|a_loop| (a_loop.name.clone(), a_loop))
        .collect()
}

#[test]
fn every_loop_has_its_pictures_and_every_picture_is_a_loops() {
    let loops = every_loop();
    let on_the_familys_page = drawn_art::members_of(ATLAS_GROUP);
    let mut named = Vec::new();
    for a_loop in loops.values() {
        assert_eq!(a_loop.picture(FRAMES), a_loop.picture(0));
        for frame in 0..FRAMES {
            let picture = a_loop.picture(frame);
            assert!(test_art::exists(&picture), "{picture}");
            assert!(
                on_the_familys_page.contains(&picture),
                "{picture} is not on the page {ATLAS_GROUP}"
            );
            named.push(picture);
        }
    }
    let folder = test_art::root().join("art/illustrated/front-fire");
    for entry in fs::read_dir(folder).expect("the family's folder") {
        let file = entry.expect("a file of the folder").file_name();
        let file = file.to_string_lossy();
        if let Some(stem) = file.strip_suffix(".png") {
            assert!(
                named.contains(&format!("{FOLDER}{stem}")),
                "{stem} is no loop's"
            );
        }
    }
}

#[test]
fn the_table_has_the_scripts_numbers() {
    let loops = every_loop();
    let written: Vec<_> = ["places.json", "places_stone.json"]
        .iter()
        .map(|file| test_art::json(&format!("art/illustrated/front-fire/{file}")))
        .collect();
    let count: usize = written
        .iter()
        .filter_map(|file| file.as_record())
        .map(|record| record.len())
        .sum();
    assert_eq!(count, loops.len(), "as many loops as the table has");
    for (name, a_loop) in &loops {
        let place = written
            .iter()
            .find_map(|file| file.get(name))
            .expect("a place for every loop");
        assert_eq!(
            test_art::pair(place.get("ground_point")),
            Some(a_loop.ground_point()),
            "{name}"
        );
        let canvas = test_art::pair(place.get("canvas")).expect("a canvas");
        for frame in 0..FRAMES {
            assert_eq!(test_art::size(&a_loop.picture(frame)), canvas, "{name}");
        }
    }
}

#[test]
fn a_tall_flame_gives_way_to_a_small_one_beside_the_hole_in_the_roof() {
    for flame in [Flame::Tall, Flame::TallToo, Flame::Small] {
        assert_eq!(beside_the_hole(flame, MEETS_FROM), Flame::Small);
        assert_eq!(beside_the_hole(flame, MEETS_TO), Flame::Small);
        assert_eq!(beside_the_hole(flame, MEETS_FROM - 1.0), flame);
        assert_eq!(beside_the_hole(flame, MEETS_TO + 1.0), flame);
    }
    assert_eq!(beside_the_hole(Flame::Inside, MEETS_FROM), Flame::Inside);
}

const FLAMES_OF_A_WINDOW: [Flame; 4] = [Flame::Tall, Flame::TallToo, Flame::Small, Flame::Inside];

fn frame_of(a_loop: &Loop, frame: i64) -> Rc<Picture> {
    drawn_art::picture(&a_loop.picture(frame))
}

fn part_of(part: &Part) -> Rc<Picture> {
    drawn_art::picture(part.picture())
}

/// A place from a picture's ground point, as the pixel it lands on.
fn on(point: Vec2, x: i64, y: i64) -> (i64, i64) {
    (x + point.x() as i64, y + point.y() as i64)
}

/// The whole pixels of an opening, from its part's ground point.
fn pixels_of(hole: Rect) -> impl Iterator<Item = (i64, i64)> {
    let (left, top) = (hole.position.x() as i64, hole.position.y() as i64);
    let (right, bottom) = (hole.end().x() as i64, hole.end().y() as i64);
    (top..bottom).flat_map(move |y| (left..right).map(move |x| (x, y)))
}

/// The alpha of a picture at a place measured from its ground point, 0 where the picture has ended.
fn alpha_at(art: &Picture, a_loop: &Loop, x: i64, y: i64) -> u8 {
    let point = a_loop.ground_point();
    let (x, y) = (floori(x as f64 + point.x()), floori(y as f64 + point.y()));
    if art.has(x, y) { art.pixel(x, y)[3] } else { 0 }
}

fn is_flame([r, _, b, a]: [u8; 4]) -> bool {
    a > 200 && r > 180 && b < 100
}

/// The least alpha of a pixel that covers what lies under it.
const COVERS: u8 = 250;
/// The most red a pixel of a loop has over a bar of the kit's window and still shows the bar and nothing of the fire.
const BAR_DARK: u8 = 80;

fn the_barred_window(cage: Cage) -> Part {
    city_kit::window(WindowLook::BurntUnderTheLedge, true, cage)
}

/// The parts that burn, each with the loops that burn in it.
fn what_burns() -> Vec<(Part, Loop)> {
    let mut burns = vec![
        (city_kit::door(Door::Burnt, false, false), door()),
        (city_kit::burnt_shop(false), shop()),
        (city_kit::portico(true, false), porch()),
    ];
    let windows = [
        (WindowLook::Burnt, false, Opening::Plain),
        (WindowLook::TallBurnt, false, Opening::Tall),
        (WindowLook::BurntUnderTheLedge, true, Opening::Barred),
        (WindowLook::Burnt, false, Opening::InStone),
        (WindowLook::Burnt, true, Opening::BarredInStone),
    ];
    for flame in FLAMES_OF_A_WINDOW {
        for (look, on_the_ground, which) in windows {
            burns.push((
                city_kit::window(look, on_the_ground, Cage::Box),
                window(which, flame),
            ));
        }
    }
    burns
}

/// Where one sees into the house nothing of the whole part under the fire shows.
#[test]
fn the_fire_fills_its_opening() {
    for (part, a_loop) in what_burns() {
        assert!(!part.openings().is_empty(), "{}", part.picture());
        let mut bare = 0;
        for frame in 0..FRAMES {
            let art = frame_of(&a_loop, frame);
            for &hole in part.openings() {
                bare += pixels_of(hole)
                    .filter(|&(x, y)| alpha_at(&art, &a_loop, x, y) < COVERS)
                    .count();
            }
        }
        assert_eq!(
            bare,
            0,
            "{} leaves {bare} px of the opening of {} bare",
            a_loop.picture(0),
            part.picture()
        );
    }
}

/// "You can put one layer behind and one in front" (inbox #2613 in merry-alpaca). A barred window burns as a plain
/// one does but for the bars: a fire that stays inside is wholly behind them, and of flames that come out the inner
/// layer is behind them and the outer in front, so the bars are seen over a flame's foot and nowhere higher on it.
#[test]
fn the_bars_stand_between_the_room_and_the_flame() {
    let hole = the_barred_window(Cage::Box).openings()[0];
    for flame in FLAMES_OF_A_WINDOW {
        let plain = window(Opening::Plain, flame);
        let barred = window(Opening::Barred, flame);
        let (mut over_the_foot, mut over_the_flame) = (0, 0);
        for frame in 0..FRAMES {
            let (without, with_bars) = (frame_of(&plain, frame), frame_of(&barred, frame));
            for (x, y) in pixels_of(hole) {
                let (px, py) = on(plain.ground_point(), x, y);
                let fire = without.pixel(px, py);
                let (px, py) = on(barred.ground_point(), x, y);
                if is_flame(fire) && !is_flame(with_bars.pixel(px, py)) {
                    if y as f64 >= hole.center().y() {
                        over_the_foot += 1;
                    } else {
                        over_the_flame += 1;
                    }
                }
            }
        }
        assert!(
            over_the_foot > 0,
            "{flame:?}: no bar before the fire in the room"
        );
        if flame != Flame::Inside {
            assert_eq!(
                over_the_flame, 0,
                "{flame:?}: the flame does not come out before the bars"
            );
        }
    }
}

/// Where the kit's burnt window of a ground floor has its bars, each place from the part's ground point: where its
/// picture is solid and far from that of the same window without bars.
fn bar_places() -> Vec<(i64, i64)> {
    // How far, of 255, a pixel of the barred window is from the same one of the window without bars to be a bar's.
    const A_BAR: i32 = 100;
    let barred = the_barred_window(Cage::Box);
    let bare = city_kit::window(WindowLook::BurntUnderTheLedge, false, Cage::Box);
    let (with_bars, without) = (part_of(&barred), part_of(&bare));
    pixels_of(barred.openings()[0])
        .filter(|&(x, y)| {
            let (bx, by) = on(barred.ground_point(), x, y);
            let (rx, ry) = on(bare.ground_point(), x, y);
            let (bar, room) = (with_bars.pixel(bx, by), without.pixel(rx, ry));
            let apart = (0..3)
                .map(|at| (i32::from(bar[at]) - i32::from(room[at])).abs())
                .max();
            bar[3] >= COVERS && apart > Some(A_BAR)
        })
        .collect()
}

/// "Keeping the fire behind the bar is fine if the fire stays inside", and of the two layers "Inner later is
/// completely behind" (inbox #2613 in merry-alpaca). A window that burns only in the room shows every bar of the
/// kit's window in every picture of its loop, from the sill to the head, with the fire of a plain window behind them.
#[test]
fn a_fire_that_stays_inside_is_behind_its_bars() {
    let middle = the_barred_window(Cage::Box).openings()[0].center().y();
    let plain = window(Opening::Plain, Flame::Inside);
    let barred = window(Opening::Barred, Flame::Inside);
    let places = bar_places();
    let (mut over_a_bar, mut behind_high_up) = (0, 0);
    for frame in 0..FRAMES {
        let (without, with_bars) = (frame_of(&plain, frame), frame_of(&barred, frame));
        for &(x, y) in &places {
            let (px, py) = on(barred.ground_point(), x, y);
            let seen = with_bars.pixel(px, py);
            over_a_bar += usize::from(seen[3] < COVERS || seen[0] > BAR_DARK);
            let (px, py) = on(plain.ground_point(), x, y);
            behind_high_up += usize::from((y as f64) < middle && is_flame(without.pixel(px, py)));
        }
    }
    assert!(
        behind_high_up > 0,
        "no fire behind the upper part of the bars"
    );
    assert_eq!(over_a_bar, 0, "px of bar lost to a fire that stays inside");
}

/// A window in heavy stone burns as one with a frame of its own does, bars and all, and of what lies round its
/// opening the loop has nothing solid but the flame: a room's fire, which stays inside, covers only what the dark
/// ends of the bars do.
#[test]
fn heavy_stone_stays_whole_round_its_fire() {
    let opening = city_kit::window(WindowLook::Burnt, false, Cage::Box).openings()[0];
    for (framed, bare) in [
        (Opening::Plain, Opening::InStone),
        (Opening::Barred, Opening::BarredInStone),
    ] {
        for flame in FLAMES_OF_A_WINDOW {
            let (own, in_stone) = (window(framed, flame), window(bare, flame));
            let (mut differs, mut over_the_stone) = (0, 0);
            for frame in 0..FRAMES {
                let (one, other) = (frame_of(&own, frame), frame_of(&in_stone, frame));
                for y in 0..other.height() {
                    for x in 0..other.width() {
                        let (ix, iy) = on(in_stone.ground_point(), 0, 0);
                        let (px, py) = (x - ix, y - iy);
                        let seen = other.pixel(x, y);
                        if opening.has_point(Vec2::new(px as f64, py as f64)) {
                            let (ox, oy) = on(own.ground_point(), px, py);
                            differs += usize::from(seen != one.pixel(ox, oy));
                        } else if flame == Flame::Inside {
                            over_the_stone += usize::from(seen[3] >= COVERS && seen[0] > BAR_DARK);
                        }
                    }
                }
            }
            assert_eq!(
                differs,
                0,
                "{} shows another fire in its opening than {}",
                in_stone.picture(0),
                own.picture(0)
            );
            assert_eq!(
                over_the_stone,
                0,
                "{}: a room's fire covers some of the stone",
                in_stone.picture(0)
            );
        }
    }
}

/// The boards of the burnt entrance belong to the days after: while it burns, the fire covers every one of them, and
/// nothing outside the doorway.
#[test]
fn no_board_shows_across_a_burning_entrance() {
    // How much more red than blue, of 255, a pixel of a burnt entrance has to be one of the raw boards across it.
    const A_BOARD: i32 = 50;
    for which in [
        Entrance::WithAVase,
        Entrance::FramingTheWindow,
        Entrance::UnderAFace,
    ] {
        let part = city_kit::entrance(which, true);
        let a_loop = entrance(which);
        let burnt = part_of(&part);
        let point = part.ground_point();
        let mut boards = Vec::new();
        for y in 0..burnt.height() {
            for x in 0..burnt.width() {
                let [r, _, b, a] = burnt.pixel(x, y);
                if a >= COVERS && i32::from(r) - i32::from(b) > A_BOARD {
                    boards.push((x - point.x() as i64, y - point.y() as i64));
                }
            }
        }
        assert!(boards.len() > 40, "{}: no boards across it", part.picture());
        let (mut bare, mut outside) = (0, 0);
        let doorway = part.openings()[0];
        for frame in 0..FRAMES {
            let art = frame_of(&a_loop, frame);
            bare += boards
                .iter()
                .filter(|&&(x, y)| alpha_at(&art, &a_loop, x, y) < COVERS)
                .count();
            for y in 0..art.height() {
                for x in 0..art.width() {
                    let place = Vec2::new(x as f64, y as f64) - a_loop.ground_point();
                    outside += usize::from(art.pixel(x, y)[3] > 0 && !doorway.has_point(place));
                }
            }
        }
        assert_eq!(bare, 0, "{} leaves boards bare", a_loop.picture(0));
        assert_eq!(outside, 0, "{} leaves its doorway", a_loop.picture(0));
    }
}

#[test]
fn every_loop_moves_from_each_picture_to_the_next() {
    // How far a color moves for an eye to see it, and in how many pixels it has to in the smallest opening.
    const SEEN: u8 = 24;
    const MOVING: usize = 40;
    for (name, a_loop) in every_loop() {
        for frame in 0..FRAMES {
            let (one, next) = (frame_of(&a_loop, frame), frame_of(&a_loop, frame + 1));
            let mut moved = 0;
            for y in 0..one.height() {
                for x in 0..one.width() {
                    let (a, b) = (one.pixel(x, y), next.pixel(x, y));
                    // Red and green, the two a flame and its light are seen to move by.
                    moved += usize::from((0..2).any(|at| a[at].abs_diff(b[at]) > SEEN));
                }
            }
            assert!(
                moved > MOVING,
                "{name} moves {moved} px after its picture {frame}"
            );
        }
    }
}

#[test]
fn the_light_of_a_window_is_gone_where_its_bay_ends() {
    // The most alpha, of 255, a light may still have where its bay ends.
    const FADED: u8 = 6;
    for which in [
        Opening::Plain,
        Opening::Tall,
        Opening::Barred,
        Opening::InStone,
        Opening::BarredInStone,
    ] {
        let a_loop = window(which, Flame::Inside);
        for frame in 0..FRAMES {
            let art = frame_of(&a_loop, frame);
            assert!(
                art.width() <= BAY as i64,
                "{} is wider than a bay",
                a_loop.picture(frame)
            );
            let sides = (0..art.height()).flat_map(|y| [(0, y), (art.width() - 1, y)]);
            let foot = (0..art.width()).map(|x| (x, art.height() - 1));
            let most = sides.chain(foot).map(|(x, y)| art.pixel(x, y)[3]).max();
            assert!(
                most <= Some(FADED),
                "{}: an edge of {most:?} of 255 where its bay ends",
                a_loop.picture(frame)
            );
        }
    }
}

#[test]
fn a_tall_flame_rises_over_a_small_one_and_that_over_a_rooms_fire() {
    for which in [
        Opening::Plain,
        Opening::Tall,
        Opening::Barred,
        Opening::InStone,
        Opening::BarredInStone,
    ] {
        let over = |flame| window(which, flame).ground_point().y() - FLOOR;
        let high = base::floats::minf(over(Flame::Tall), over(Flame::TallToo));
        assert!(
            high > over(Flame::Small) && over(Flame::Small) > over(Flame::Inside),
            "{which:?}"
        );
    }
}

/// Where a loop is flame in any of its pictures, by the row, each from its ground point.
fn flame_of(a_loop: &Loop) -> BTreeMap<i64, BTreeSet<i64>> {
    let pictures: Vec<_> = (0..FRAMES).map(|frame| frame_of(a_loop, frame)).collect();
    let point = a_loop.ground_point();
    let (px, py) = (point.x() as i64, point.y() as i64);
    let mut rows: BTreeMap<i64, BTreeSet<i64>> = BTreeMap::new();
    for y in 0..pictures[0].height() {
        for x in 0..pictures[0].width() {
            if pictures.iter().any(|art| is_flame(art.pixel(x, y))) {
                rows.entry(y - py).or_default().insert(x - px);
            }
        }
    }
    rows
}

/// How far east of a window's bay the hole in the roof may lie for `flame` to touch the fire in it, as every whole px
/// at which it does.
fn where_they_touch(
    flame: &BTreeMap<i64, BTreeSet<i64>>,
    hole: &BTreeMap<i64, BTreeSet<i64>>,
) -> BTreeSet<i64> {
    let up = (FLOOR + HOLE_OVER_THE_HEAD) as i64;
    let mut touching = BTreeSet::new();
    for (row, on_the_roof) in hole {
        for x in flame.get(&(row - up)).into_iter().flatten() {
            touching.extend(on_the_roof.iter().map(|on_it| x - on_it));
        }
    }
    touching
}

#[test]
fn no_windows_flame_runs_into_the_fire_on_the_roof() {
    let hole = flame_of(&roof());
    for which in [
        Opening::Plain,
        Opening::Tall,
        Opening::Barred,
        Opening::InStone,
        Opening::BarredInStone,
    ] {
        let touching: BTreeMap<Flame, BTreeSet<i64>> = FLAMES_OF_A_WINDOW
            .map(|flame| {
                (
                    flame,
                    where_they_touch(&flame_of(&window(which, flame)), &hole),
                )
            })
            .into_iter()
            .collect();
        assert!(
            !touching[&Flame::Tall].is_empty() && !touching[&Flame::TallToo].is_empty(),
            "{which:?}: a tall flame of the top floor does not reach the roof's fire"
        );
        for flame in FLAMES_OF_A_WINDOW {
            for away in -100..200 {
                let burns = beside_the_hole(flame, f64::from(away));
                assert!(
                    !touching[&burns].contains(&i64::from(away)),
                    "{which:?} {flame:?}: it runs into the roof's fire {away} px east"
                );
            }
        }
    }
}
