//! One picture: what of it has anything on it.

use super::{Finder, Picture};
use base::{Rect, Vec2};
use paint::{FakePictures, PictureId, Region, SheetId};

#[test]
fn the_ground_inked_leaves_the_empty_rows_and_columns_out() {
    let picture = Picture {
        id: PictureId(0),
        region: Region {
            sheet: SheetId(0),
            rect: Rect::new(100.0, 100.0, 10.0, 30.0),
            at: Vec2::new(3.0, 5.0),
            size: Vec2::new(20.0, 40.0),
            is_by_number: false,
        },
    };
    // The whole picture would lie from (-10, -40) round its foot.
    assert_eq!(
        picture.inked(Vec2::new(50.0, 90.0)),
        Rect::new(43.0, 55.0, 10.0, 30.0)
    );
}

#[test]
fn a_name_the_table_has_not_is_kept_to_be_said() {
    let pictures = FakePictures(vec![("here".to_owned(), Vec2::new(1.0, 1.0))]);
    let mut finder = Finder::new(&pictures);
    assert!(finder.find("here").is_some());
    assert!(finder.find("gone").is_none());
    assert_eq!(finder.missing(), ["gone"]);
}

#[test]
fn the_names_it_has_not_are_said_once_each_and_in_order() {
    let pictures = FakePictures::default();
    let mut finder = Finder::new(&pictures);
    for name in ["trim", "body", "trim", "body"] {
        assert!(finder.find(name).is_none());
    }
    assert_eq!(finder.missing(), ["body", "trim"]);
}
