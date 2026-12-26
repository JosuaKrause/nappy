//! What is fixed for the run: where it stands, what it looks like and what hides it.

use crate::StreetThings;
use crate::tests::{city, drawn, names, pictures};
use base::{Cell, Rect, Vec2};
use facts::{Today, TrafficSignals};
use paint::{DrawList, Look, PictureNow, Shape};
use rows::{PictureSizes, fixture};

#[test]
fn a_fallen_tree_leaves_its_row_with_its_bed() {
    let plain = city(&[]);
    let at = plain.laid().grid().middle_of(Cell::new(2, 2));
    let tree = rows::Fixture::new(
        fixture::Kind::StreetTree,
        at,
        Cell::new(2, 2),
        plain.laid().street_segments()[0].key(),
        Vec2::new(16.0, 16.0),
    );
    let draft = city(&[tree]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let mut things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let count = |things: &StreetThings| {
        drawn(things, &signals, &table, PictureNow::default())
            .iter()
            .filter(|name| name.starts_with("props/tree"))
            .count()
    };
    assert_eq!(count(&things), 2, "the bed and the tree");
    let mut today = Today::new(map);
    today.set_closure_tree_pits(&[Cell::new(2, 2)]);
    things.refresh_street_trees(&today);
    assert_eq!(count(&things), 0);
}

#[test]
fn a_lamp_is_lit_where_the_street_lamps_are() {
    let plain = city(&[]);
    let at = Vec2::new(80.0, 80.0);
    let draft = city(&[crate::tests::lamp(plain.laid(), at)]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let at_dusk = |strength| {
        let now = PictureNow {
            lamps: strength,
            ..PictureNow::default()
        };
        drawn(&things, &signals, &table, now)
            .into_iter()
            .filter(|name| name.contains("street_lamp"))
            .collect::<Vec<_>>()
    };
    let dark = at_dusk(0.0);
    assert!(dark.contains(&"illustrated/street-fixtures/street_lamp_south".to_string()));
    assert!(!dark.iter().any(|name| name.ends_with("_glass")));
    let lit = at_dusk(0.5);
    for wanted in [
        "illustrated/street-fixtures/street_lamp_south_lit",
        "illustrated/street-fixtures/street_lamp_south_glass",
        "props/street_lamp_light",
    ] {
        assert!(lit.contains(&wanted.to_string()), "{wanted}");
    }
}

#[test]
fn a_heads_picture_is_its_lamp_and_dark_without_power() {
    let draft = city(&[]);
    let map = draft.laid();
    let mut signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let seen = |signals: &TrafficSignals| {
        drawn(&things, signals, &table, PictureNow::default())
            .into_iter()
            .filter(|name| name.contains("/signal_") && name.contains("street-fixtures"))
            .collect::<Vec<_>>()
    };
    let lit = seen(&signals);
    assert!(!lit.is_empty());
    assert!(lit.iter().any(|name| name.ends_with("_green")));
    assert!(lit.iter().any(|name| name.ends_with("_red")));
    // The head facing up the screen shows its back in every state.
    assert!(
        lit.iter()
            .filter(|name| name.contains("_north_"))
            .all(|name| name.ends_with("_dark"))
    );
    signals.use_power(false);
    assert!(seen(&signals).iter().all(|name| name.ends_with("_dark")));
}

#[test]
fn what_lies_outside_the_view_is_not_written() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let now = PictureNow {
        view: base::Rect::new(-5000.0, -5000.0, 10.0, 10.0),
        ..PictureNow::default()
    };
    assert!(drawn(&things, &signals, &table, now).is_empty());
}

#[test]
fn a_picture_the_table_has_not_is_named_once() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&[]);
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let missing = things.missing_pictures();
    assert!(!missing.is_empty());
    let mut once = missing.to_vec();
    once.sort();
    once.dedup();
    assert_eq!(once.len(), missing.len());
}

#[test]
fn traffic_coming_down_the_screen_is_stopped_by_a_head_that_shows_its_back() {
    let draft = city(&[]);
    let map = draft.laid();
    let signals = TrafficSignals::new(map);
    let table = pictures(&names());
    let things = StreetThings::new(map, &signals, &PictureSizes::default(), &table);
    let mut list = DrawList::default();
    things.draw(&signals, 1.0, &table, &mut list);
    let head = signals
        .heads()
        .iter()
        .find(|head| head.heading().y() > 0.0)
        .expect("the main road has traffic going down");
    let back = Rect::at(head.place() - Vec2::new(10.0, 79.0), Vec2::new(10.0, 20.0));
    assert!(list.drawn().iter().any(|one| matches!(
        one.what,
        Shape::Picture { picture, on, .. }
            if on == back && paint::Pictures::name(&table, picture).ends_with("signal_north_dark")
    )));
}
