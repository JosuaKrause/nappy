//! What is written on the list of a picture: of what stands, everything in view and in the order it was stood. What each
//! kind looks like, and that each is kept to its last px in view, is held by the suites of the modules that stand them.

use crate::StreetThings;
use crate::tests::{city, drawn, names, pictures};
use crate::thing::Thing;
use base::{Rect, Vec2};
use facts::TrafficSignals;
use paint::{Drawn, FakePictures, Layer, PictureNow, Shape};

/// One picture that sorts at 100, as every one of these does.
fn level(table: &FakePictures, name: &str) -> Thing {
    let picture = paint::Pictures::find(table, name).expect("in the table");
    let on = Rect::new(0.0, 80.0, 10.0, 20.0);
    let drawn = Drawn::new(Layer::Entities, 100.0, Shape::picture(picture, on));
    Thing::still(100.0, vec![drawn], Vec::new(), table)
}

/// Where two stand level, the one written later is before the other: her yards' shadow, what is fixed, the day's props,
/// what shuts the streets and the sacks, as the old game's children come.
#[test]
fn what_stands_level_is_written_in_the_order_it_was_put_up() {
    let order = ["yard", "fixed", "day", "closure", "sack"];
    let table = pictures(&order.map(String::from));
    let things = StreetThings {
        ground_marks: vec![level(&table, "yard")],
        fixed: vec![level(&table, "fixed")],
        day: vec![level(&table, "day")],
        closures: vec![level(&table, "closure")],
        sacks: vec![level(&table, "sack")],
        ..StreetThings::default()
    };
    let draft = city(&[]);
    let signals = TrafficSignals::new(draft.laid());
    assert_eq!(
        drawn(&things, &signals, &table, PictureNow::default()),
        order
    );
}

#[test]
fn a_hidden_thing_is_not_written() {
    let table = pictures(&names());
    let mut hidden = level(&table, "props/tree_a");
    hidden.is_hidden = true;
    let things = StreetThings {
        day: vec![hidden, level(&table, "props/tree_b")],
        ..StreetThings::default()
    };
    let draft = city(&[]);
    let signals = TrafficSignals::new(draft.laid());
    let now = PictureNow {
        view: Rect::at(Vec2::ZERO, Vec2::new(500.0, 500.0)),
        ..PictureNow::default()
    };
    assert_eq!(drawn(&things, &signals, &table, now), ["props/tree_b"]);
}

/// Litter and tree beds lie on the one layer of the ground, where a later one is over an earlier: the beds over the
/// litter, as the old game lays them.
#[test]
fn a_trees_bed_lies_over_the_litter() {
    let table = pictures(&["litter", "bed"].map(String::from));
    let things = StreetThings {
        litter: vec![level(&table, "litter")],
        pits: vec![(base::Cell::ZERO, level(&table, "bed"))],
        ..StreetThings::default()
    };
    let draft = city(&[]);
    let signals = TrafficSignals::new(draft.laid());
    assert_eq!(
        drawn(&things, &signals, &table, PictureNow::default()),
        ["litter", "bed"]
    );
}

/// A thing whose picture the table has not takes no room: a post without one stops nobody.
#[test]
fn a_missing_picture_has_no_size() {
    let table = pictures(&[]);
    let mut missing = Vec::new();
    let mut asked = crate::thing::Asked {
        pictures: &table,
        missing: &mut missing,
    };
    assert_eq!(asked.size("nothing"), Vec2::ZERO);
    assert_eq!(asked.size("nothing"), Vec2::ZERO);
    assert_eq!(missing, ["nothing"]);
}
