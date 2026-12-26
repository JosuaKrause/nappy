//! What each thing on a roof throws. The outlines come from the pictures themselves, traced here ([`trace`]), until the bake
//! makes their table; the power station's stack is a drawing and has none here.

mod trace;

use super::{RoofSilhouettes, traced_pictures};
use crate::old_answers as old;
use crate::roof_units::STATION_STACK;
use base::{Json, OrderedMap, Rect, Vec2};
use paint::{RoofOutlines, Shade};
use rows::city_kit::drawn_art;
use rows::{PictureSizes, picture_sizes::PictureSize};
use trace::Solid;

/// How opaque a px is to belong to the thing rather than to a soft shade round its foot, and how far its outline may stand
/// from it.
const SOLID: f64 = 0.5;
const SLACK: f32 = 0.75;

fn drawn(rows: &[&str]) -> Solid {
    Solid {
        wide: rows[0].len() as i32,
        high: rows.len() as i32,
        is_solid: rows.concat().chars().map(|px| px == '#').collect(),
    }
}

fn places(of: &[(f64, f64)]) -> Vec<Vec2> {
    of.iter().map(|(x, y)| Vec2::new(*x, *y)).collect()
}

/// The table of one picture 10 px wide and 20 high, whose outline is this.
fn table(outline: &str) -> (Json, PictureSizes) {
    let mut sizes = OrderedMap::new();
    let mut lines = Vec::new();
    for name in traced_pictures() {
        let native = base::Cell::new(10, 20);
        let drawn = base::CellRect::new(0, 0, 10, 20);
        sizes.insert(name.to_owned(), PictureSize { native, drawn });
        lines.push(format!("\"{name}\": [{outline}]"));
    }
    let text = format!("{{\"roof_outlines\": {{{}}}}}", lines.join(", "));
    let file = Json::parse(&text).expect("the test's own table");
    (file, PictureSizes::new(sizes, OrderedMap::new()))
}

/// The px of a picture that are more than half opaque, read from its own file.
fn solid_px_of(name: &str) -> Solid {
    let picture = drawn_art::picture(name);
    let (wide, high) = (picture.width(), picture.height());
    let px = (0..high).flat_map(|y| (0..wide).map(move |x| (x, y)));
    Solid {
        wide: wide as i32,
        high: high as i32,
        is_solid: px.map(|(x, y)| picture.alpha(x, y) > SOLID).collect(),
    }
}

fn bounds(shade: &Shade) -> Rect {
    shade.bounds()
}

#[test]
fn an_upright_thing_falls_south_west_from_its_lowest_solid_row() {
    // 4 px wide and 10 high, its lowest row 2 px over the picture's end.
    let (file, sizes) = table("[3, 8, 7, 8, 7, 18, 3, 18]");
    let read = RoofSilhouettes::read(&file, &sizes).expect("a whole table");
    let shade = read.shadow_of(STATION_STACK, 1.0, None);
    let on = bounds(&shade);
    // Its top lands 6.5 px to the west and south of its foot row; it is 8 px deep to the north.
    let near = |one: f64, other: f64| (one - other).abs() < 0.01;
    assert!(near(on.position.x(), -2.0 - 6.5), "{on:?}");
    assert!(near(on.end().x(), 2.0), "{on:?}");
    assert!(near(on.position.y(), -2.0 - 8.0), "{on:?}");
    assert!(near(on.end().y(), -2.0 + 6.5), "{on:?}");
    let twice = bounds(&read.shadow_of(STATION_STACK, 2.0, None));
    assert!(near(twice.size.x(), on.size.x() * 2.0), "{twice:?}");
}

#[test]
fn a_duct_throws_the_box_of_each_of_its_runs() {
    let read = RoofSilhouettes::of(OrderedMap::new());
    let straight = bounds(&read.shadow_of("a duct", 1.0, Some(3)));
    let fall = 0.65 * 14.0;
    assert!((straight.position.x() - (-16.0 - fall)).abs() < 0.01);
    assert!((straight.end().x() - 16.0).abs() < 0.01);
    assert!((straight.position.y() + 10.0).abs() < 0.01);
    let north = bounds(&read.shadow_of("a duct", 1.0, Some(8)));
    let south = bounds(&read.shadow_of("a duct", 1.0, Some(4)));
    assert!((north.position.y() + 32.0).abs() < 0.01);
    assert!((south.position.y() + 16.0).abs() < 0.01);
    assert!(read.shadow_of("a duct", 1.0, Some(0)).is_empty());
}

#[test]
fn a_table_that_lacks_a_picture_or_has_no_places_is_refused() {
    let (file, sizes) = table("[3, 8, 7, 8, 7, 18]");
    assert!(RoofSilhouettes::read(&file, &sizes).is_ok());
    let (file, sizes) = table("[3, 8, 7, 8, 7]");
    let refused = RoofSilhouettes::read(&file, &sizes).expect_err("five numbers");
    assert!(refused.contains("no list of places"), "{refused}");
    let empty = Json::parse("{\"roof_outlines\": {}}").expect("an empty table");
    let refused = RoofSilhouettes::read(&empty, &sizes).expect_err("no picture");
    assert!(refused.contains("has no outlines"), "{refused}");
}

#[test]
fn what_the_table_does_not_have_throws_nothing() {
    let read = RoofSilhouettes::of(OrderedMap::new());
    assert!(read.shadow_of("no such picture", 1.0, None).is_empty());
}

#[test]
fn a_patch_is_walked_round_from_its_first_px() {
    let found = drawn(&["....", ".##.", ".##.", "...."]).outlines(SLACK);
    let round = places(&[(1.0, 3.0), (3.0, 3.0), (3.0, 1.0), (1.0, 1.0)]);
    assert_eq!(found, vec![round]);
}

#[test]
fn two_patches_have_an_outline_each_and_a_slant_is_straightened() {
    assert_eq!(drawn(&["#..#", "#..#"]).outlines(SLACK).len(), 2);
    let stairs = [
        "#.......", "##......", "###.....", "####....", "#####...", "######..", "#######.",
        "########",
    ];
    let found = drawn(&stairs).outlines(SLACK);
    assert!(found[0].len() <= 5, "{found:?}");
}

/// Two px that touch by a corner alone are one patch, walked round through the corner as the engine walks it: which way
/// it turns there goes by where it came from. The answers are the engine's own.
#[test]
fn px_that_touch_by_a_corner_are_walked_as_the_engine_walks_them() {
    let found = drawn(&[".#", "#."]).outlines(SLACK);
    let first = places(&[(1.0, 1.0), (2.0, 1.0), (2.0, 0.0), (1.0, 0.0)]);
    let second = places(&[(0.0, 1.0), (0.0, 2.0), (1.0, 2.0), (1.0, 1.0)]);
    assert_eq!(found, vec![first, second]);
}

#[test]
fn every_picture_of_a_roofs_equipment_throws_a_shadow_to_its_south_west() {
    let mut outlines = OrderedMap::new();
    for name in traced_pictures().filter(|name| *name != STATION_STACK) {
        let solid = solid_px_of(name);
        let foot = Vec2::new(f64::from(solid.wide) * 0.5, f64::from(solid.high));
        let about_its_foot = |outline: Vec<Vec2>| outline.iter().map(|at| *at - foot).collect();
        let found: Vec<Vec<Vec2>> = solid
            .outlines(SLACK)
            .into_iter()
            .map(about_its_foot)
            .collect();
        assert!(!found.is_empty(), "{name} has no solid px");
        outlines.insert(name.to_owned(), found);
    }
    let read = RoofSilhouettes::of(outlines);
    for name in traced_pictures().filter(|name| *name != STATION_STACK) {
        let on = bounds(&read.shadow_of(name, 1.0, None));
        assert!(on.has_area(), "{name}");
        assert!(
            -on.position.x() > on.end().x(),
            "{name} falls to the west: {on:?}"
        );
        assert!(on.end().y() > 0.0, "{name} falls to the south: {on:?}");
    }
}

/// The outlines the engine traced, by picture, as numbers in their written form: `game/recordings/houses/outlines.gd`.
fn traced_by_the_engine() -> OrderedMap<String, String> {
    let lines = old::lines_of("outlines.txt").expect("every set has the outlines");
    let mut found = OrderedMap::new();
    for line in lines.iter().filter(|line| line.starts_with("outline ")) {
        let words: Vec<&str> = line.split(' ').collect();
        found.insert(words[1].to_owned(), words[3].to_owned());
    }
    found
}

/// The stack is a drawing whose px only the engine's own reader of drawings gives, so its outline is not traced here.
#[test]
fn a_pictures_outline_is_the_one_the_engine_traces() {
    let engine = traced_by_the_engine();
    for name in traced_pictures().filter(|name| *name != STATION_STACK) {
        let mine: Vec<String> = solid_px_of(name)
            .outlines(SLACK)
            .iter()
            .map(|outline| {
                let numbers = outline.iter().flat_map(|at| [at.x, at.y]);
                let numbers: Vec<String> = numbers.map(|number| number.to_string()).collect();
                numbers.join(",")
            })
            .collect();
        assert_eq!(
            engine.get(&name.to_owned()),
            Some(&mine.join(";")),
            "{name}"
        );
    }
}

#[test]
fn each_thing_on_a_roof_throws_the_old_games_shadow() {
    let records: Vec<String> = traced_by_the_engine()
        .iter()
        .map(|(name, outlines)| format!("\"{name}\": [[{}]]", outlines.replace(';', "],[")))
        .collect();
    let table = format!("{{\"roof_outlines\": {{{}}}}}", records.join(", "));
    let table = Json::parse(&table).expect("the engine's outlines as the bake writes them");
    let read = RoofSilhouettes::read(&table, &old::sizes()).expect("a whole table");
    let lines = old::lines_of("outlines.txt").expect("every set has the outlines");
    let thrown: Vec<&String> = lines
        .iter()
        .filter(|it| it.starts_with("thrown "))
        .collect();
    assert_eq!(thrown.len(), traced_pictures().count() + 16);
    for line in thrown {
        let words: Vec<&str> = line.split(' ').collect();
        let links = u32::try_from(old::whole(words[3])).ok();
        let shade = read.shadow_of(words[1], old::long(words[2]), links);
        let mine: Vec<String> = shade.0.iter().map(|one| old::of_places(one)).collect();
        assert_eq!(words[4], mine.join(";"), "{} {}", words[1], words[3]);
    }
}

#[test]
fn a_thing_shown_at_half_its_size_throws_half_the_shadow() {
    let (file, sizes) = table("[2,4,8,4,8,20,2,20]");
    let silhouettes = RoofSilhouettes::read(&file, &sizes).expect("a table");
    let name = traced_pictures().next().expect("a picture");
    let [whole, half] = [1.0, 0.5].map(|scale| bounds(&silhouettes.shadow_of(name, scale, None)));
    assert!(
        (half.size.x() - whole.size.x() * 0.5).abs() < 0.01,
        "{half:?} {whole:?}"
    );
    assert!((half.size.y() - whole.size.y() * 0.5).abs() < 0.01);
}
