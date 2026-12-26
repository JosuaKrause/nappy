//! What each thing on a roof throws. The outlines come from the pictures themselves, traced here ([`trace`]), until the bake
//! makes their table; the power station's stack is a drawing and has none here.

mod trace;

use super::{RoofSilhouettes, traced_pictures};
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

#[test]
fn every_picture_of_a_roofs_equipment_throws_a_shadow_to_its_south_west() {
    let mut outlines = OrderedMap::new();
    for name in traced_pictures().filter(|name| *name != STATION_STACK) {
        let picture = drawn_art::picture(name);
        let (wide, high) = (picture.width(), picture.height());
        let px = (0..high).flat_map(|y| (0..wide).map(move |x| (x, y)));
        let solid = Solid {
            wide: wide as i32,
            high: high as i32,
            is_solid: px.map(|(x, y)| picture.alpha(x, y) > SOLID).collect(),
        };
        let foot = Vec2::new(wide as f64 * 0.5, high as f64);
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
