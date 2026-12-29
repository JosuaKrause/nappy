use super::*;
use crate::tried::{table, without};
use paint::Letters;

#[test]
fn the_bakes_own_table_lacks_nothing() {
    let made = Made::of(&table()).expect("a table");
    assert!(made.problems().is_empty(), "{:?}", made.problems());
    assert_eq!(made.sheet(SheetId(0)), Some("barrier_kit"));
    assert_eq!(made.sheet(SheetId(u16::MAX)), None);
}

/// A picture that is missing stops no game, and each is told by its name.
#[test]
fn what_no_sheet_has_is_told_and_stops_nothing() {
    for lost in ["illustrated/mother/", "illustrated/city-edge/tunnel"] {
        let made = Made::of(&without(|line| line.starts_with(lost))).expect("a table");
        let told = |line: &String| line.contains(&format!("no sheet has the picture {lost}"));
        assert!(
            made.problems().iter().any(told),
            "{lost}: {:?}",
            made.problems()
        );
    }
    let bare = table().replace("\"roof_outlines\"", "\"of_roofs\"");
    let made = Made::of(&bare).expect("a table");
    assert!(made.problems()[0].contains("roofs throws no shade"));
    assert!(Made::of("pictures 1\n").is_err());
}

/// The page fetches them by the name `page-files.py` gives their file, and only once something is written.
#[test]
fn the_letters_are_the_sheet_after_the_last_and_needed_for_words_alone() {
    let made = Made::of(&table()).expect("a table");
    let count = (0..)
        .take_while(|line| made.sheet(SheetId(*line)).is_some())
        .count();
    let last = SheetId(u16::try_from(count - 1).expect("a few sheets"));
    assert_eq!(made.sheet(last), Some("letters"));
    let letter = made
        .letters()
        .letter('a', 20.0, None)
        .expect("on the sheet");
    assert_eq!(letter.sheet, last);
    let mut list = DrawList::default();
    let picture = made
        .pictures()
        .find("ui/pause")
        .expect("the pause's symbol");
    let own = made.pictures().region(picture);
    let on = base::Rect::at(base::Vec2::ZERO, own.size);
    list.add(Drawn::new(
        paint::Layer::Screen,
        0.0,
        Shape::picture(picture, on),
    ));
    assert_eq!(made.sheets_of(&list), [own.sheet]);
    let what = Shape::Text {
        words: "a".to_owned(),
        at: base::Vec2::ZERO,
        size: 20.0,
        outline: None,
    };
    list.add(Drawn::new(paint::Layer::Screen, 0.0, what));
    assert_eq!(made.sheets_of(&list), [own.sheet, last]);
}
