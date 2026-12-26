use super::{Region, SheetId};
use base::{Rect, Vec2};

/// A picture of 40 by 60 px of which the sheet holds the 20 by 30 from (10, 20) on.
fn trimmed() -> Region {
    Region {
        sheet: SheetId(0),
        rect: Rect::new(100.0, 200.0, 20.0, 30.0),
        at: Vec2::new(10.0, 20.0),
        size: Vec2::new(40.0, 60.0),
        is_by_number: false,
    }
}

#[test]
#[ignore = "runs once the bodies of base are in"]
fn what_was_cut_away_is_left_free_where_the_picture_is_laid() {
    let whole = Rect::new(0.0, 0.0, 40.0, 60.0);
    let on = Rect::new(500.0, 500.0, 80.0, 60.0);
    let (from, laid) = trimmed().cut(whole, on).expect("something of it is held");
    assert_eq!(from, Rect::new(100.0, 200.0, 20.0, 30.0));
    assert_eq!(laid, Rect::new(520.0, 520.0, 40.0, 30.0));
}

#[test]
#[ignore = "runs once the bodies of base are in"]
fn a_part_is_named_on_the_whole_picture() {
    let part = Rect::new(0.0, 0.0, 15.0, 40.0);
    let (from, laid) = trimmed().cut(part, part).expect("a corner of it");
    assert_eq!(from, Rect::new(100.0, 200.0, 5.0, 20.0));
    assert_eq!(laid, Rect::new(10.0, 20.0, 5.0, 20.0));
}

#[test]
#[ignore = "runs once the bodies of base are in"]
fn a_part_that_is_empty_is_laid_nowhere() {
    let empty = Rect::new(0.0, 0.0, 10.0, 60.0);
    assert_eq!(trimmed().cut(empty, empty), None);
}
