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

/// Trees of `40 x 60` and `50 x 80`: with the default table a tree has no size, and so no shadow and no canopy.
pub(crate) fn tree_sizes() -> rows::PictureSizes {
    let text = r#"{"pictures": {"props/tree_a": [40, 60, 0, 0, 40, 60],
        "props/tree_b": [50, 80, 0, 0, 50, 80]}, "figures": {}}"#;
    rows::PictureSizes::read(&base::Json::parse(text).expect("JSON")).expect("a whole table")
}

/// The box of an entry: where its picture is laid, or what its outline reaches.
pub(crate) fn reach_of(drawn: &paint::Drawn) -> base::Rect {
    match &drawn.what {
        Shape::Outline(corners) => corners
            .iter()
            .fold(base::Rect::at(corners[0], Vec2::ZERO), |so_far, &corner| {
                so_far.expand(corner)
            }),
        _ => laid_on(drawn),
    }
}

/// Every thing of `things`, each alone, so that no other keeps an entry on the list for it.
pub(crate) fn alone(things: &StreetThings) -> Vec<StreetThings> {
    things
        .litter
        .iter()
        .chain(things.pits.iter().map(|(_, pit)| pit))
        .chain(&things.ground_marks)
        .chain(&things.fixed)
        .chain(&things.day)
        .chain(&things.closures)
        .chain(&things.sacks)
        .map(|thing| StreetThings {
            day: vec![thing.clone()],
            ..StreetThings::default()
        })
        .collect()
}

/// Nothing of a thing is left out while any side of it is in view: each entry is written again for a view that holds
/// only a strip of 1 px along its left, its right, its top and its bottom. Answers how many entries were asked.
pub(crate) fn kept_to_each_side(
    things: &StreetThings,
    signals: &TrafficSignals,
    table: &FakePictures,
    now: PictureNow,
) -> usize {
    let mut asked = 0;
    for one in alone(things) {
        for (name, entry) in written(&one, signals, table, now) {
            let on = reach_of(&entry);
            let (left, top) = (on.position.x(), on.position.y());
            let (wide, high) = (on.size.x(), on.size.y());
            for view in [
                base::Rect::new(left, top, 1.0, high),
                base::Rect::new(left + wide - 1.0, top, 1.0, high),
                base::Rect::new(left, top, wide, 1.0),
                base::Rect::new(left, top + high - 1.0, wide, 1.0),
            ] {
                let seen = written(&one, signals, table, PictureNow { view, ..now });
                assert!(
                    seen.contains(&(name.clone(), entry.clone())),
                    "{name} is left out of {view:?}"
                );
            }
            asked += 1;
        }
    }
    asked
}

/// And nothing of a thing is written for a view that only touches what it covers, from any of the four sides. For things
/// whose every state covers the same.
pub(crate) fn left_out_just_beyond(
    things: &StreetThings,
    signals: &TrafficSignals,
    table: &FakePictures,
    now: PictureNow,
) {
    for one in alone(things) {
        let all = written(&one, signals, table, now);
        let Some(on) = all
            .iter()
            .map(|(_, entry)| reach_of(entry))
            .reduce(base::Rect::merge)
        else {
            continue;
        };
        let (left, top) = (on.position.x(), on.position.y());
        let (right, bottom) = (on.end().x(), on.end().y());
        for view in [
            base::Rect::new(left - 50.0, top, 50.0, on.size.y()),
            base::Rect::new(right, top, 50.0, on.size.y()),
            base::Rect::new(left, top - 50.0, on.size.x(), 50.0),
            base::Rect::new(left, bottom, on.size.x(), 50.0),
        ] {
            let seen = written(&one, signals, table, PictureNow { view, ..now });
            assert!(seen.is_empty(), "{:?} from {view:?}", all[0].0);
        }
    }
}

/// Lays an authored scene that shows only `window` of the city.
pub(crate) fn show_only(draft: &mut CityDraft, window: base::CellRect) {
    draft.lay_a_scene(facts::AuthoredScene {
        window,
        has_exterior: true,
        ..facts::AuthoredScene::default()
    });
}
