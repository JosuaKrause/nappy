//! A hand-drawn city and a table of pictures, which the suites of this crate's modules share.

use super::*;
use base::{Cell, CitySizes, StreetLattice};
use facts::{CityDraft, CityFixtures, CityMap, TrafficSignals};
use paint::{DrawList, FakePictures, Look, PictureNow, Shape};
use rows::fixture;

/// Streets over the first three blocks each way, the main road the second running up, with these fixtures.
pub(crate) fn city(fixtures: &[rows::Fixture]) -> CityDraft {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let size = lattice.box_origin(Cell::ONE * 3) + lattice.box_size();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let across = lattice.up().offset_at(i64::from(x));
                    let down = lattice.across().offset_at(i64::from(y));
                    let up_road = across >= 0 && lattice.up().is_road(across);
                    let road = down >= 0 && lattice.across().is_road(down);
                    if up_road || road {
                        '='
                    } else if across >= 0 || down >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(2);
    let grid = draft.laid().grid().clone();
    draft.lay_fixtures(CityFixtures::new(fixtures, &grid));
    draft
}

/// A table that has these pictures, each `10 x 20`.
pub(crate) fn pictures(names: &[String]) -> FakePictures {
    FakePictures(
        names
            .iter()
            .map(|name| (name.clone(), Vec2::new(10.0, 20.0)))
            .collect(),
    )
}

/// Every name the things fixed for the run and the closures of these tests ask for.
pub(crate) fn names() -> Vec<String> {
    let mut names: Vec<String> = [
        "props/tree_pit",
        "props/tree_a",
        "props/tree_b",
        "props/street_lamp_light",
        "closures/crashed_car",
        "closures/crashed_car_vertical",
        "illustrated/garbage/litter_cup",
        "illustrated/garbage/sack_a",
        "illustrated/garbage/sack_a_shadow",
        "shadows/oval",
    ]
    .map(String::from)
    .to_vec();
    for way in ["north", "south", "east", "west"] {
        for lamp in ["red", "amber", "green", "dark"] {
            names.push(format!("illustrated/street-fixtures/signal_{way}_{lamp}"));
        }
        names.push(format!("illustrated/long-shadows/signal_{way}"));
        names.push(format!("illustrated/long-shadows/street_lamp_{way}"));
        for state in ["", "_lit", "_glass"] {
            names.push(format!(
                "illustrated/street-fixtures/street_lamp_{way}{state}"
            ));
        }
        for figure in ["stop", "walk", "dark", "stop_glow", "walk_glow"] {
            names.push(format!("illustrated/street-fixtures/walk_{way}_{figure}"));
        }
        names.push(format!("illustrated/long-shadows/walk_{way}"));
    }
    names
}

/// The names of the pictures written for `things` in one picture, in order.
pub(crate) fn drawn(
    things: &StreetThings,
    signals: &TrafficSignals,
    table: &FakePictures,
    now: PictureNow,
) -> Vec<String> {
    let mut list = DrawList::default();
    list.begin(now);
    things.draw(signals, 1.0, table, &mut list);
    list.drawn()
        .iter()
        .filter_map(|one| match one.what {
            Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
                Some(paint::Pictures::name(table, picture).to_string())
            }
            _ => None,
        })
        .collect()
}

/// Everything written in one picture, each with the name of its picture, or an empty one for what is no picture.
pub(crate) fn written(
    things: &StreetThings,
    signals: &TrafficSignals,
    table: &FakePictures,
    now: PictureNow,
) -> Vec<(String, paint::Drawn)> {
    let mut list = DrawList::default();
    list.begin(now);
    things.draw(signals, 1.0, table, &mut list);
    list.drawn()
        .iter()
        .map(|one| {
            let name = match one.what {
                Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
                    paint::Pictures::name(table, picture).to_string()
                }
                _ => String::new(),
            };
            (name, one.clone())
        })
        .collect()
}

/// Where a picture is laid.
pub(crate) fn laid_on(drawn: &paint::Drawn) -> base::Rect {
    match drawn.what {
        Shape::Picture { on, .. } | Shape::Part { on, .. } => on,
        _ => panic!("no picture: {drawn:?}"),
    }
}

/// The table with these pictures at these sizes, in place of the size the rest have.
pub(crate) fn sized(mut table: FakePictures, sizes: &[(&str, Vec2)]) -> FakePictures {
    for &(name, size) in sizes {
        match table.0.iter_mut().find(|(of, _)| of == name) {
            Some(entry) => entry.1 = size,
            None => table.0.push((name.to_string(), size)),
        }
    }
    table
}

/// A street lamp at `at`, facing down the screen.
pub(crate) fn lamp(map: &CityMap, at: Vec2) -> rows::Fixture {
    rows::Fixture::in_a_crossing(
        fixture::Kind::StreetLamp,
        at,
        map.grid().tile_at(at),
        Cell::DOWN,
    )
}
