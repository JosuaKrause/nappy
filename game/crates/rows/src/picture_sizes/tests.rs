//! The data file: read as it was written, and refused with what is wrong with it.

use super::*;

fn refused(text: &str) -> String {
    PictureSizes::read(&Json::parse(text).expect("the case is JSON"))
        .expect_err("the case is wrong")
}

#[test]
fn what_is_written_is_read_again() {
    let text = r#"{"pictures": {"b": [40, 30, 1, 2, 20, 10], "a": [8, 8, 0, 0, 8, 8]},
        "figures": {"DOG_WALKER": [[-1.5, -2, 3, 4, 5, 6, 7, 8.25], [0, 0, 1, 1, 0, 0, 2, 2]]}}"#;
    let sizes = PictureSizes::read(&Json::parse(text).expect("JSON")).expect("a whole table");
    assert_eq!(
        sizes.picture("b").expect("it is there").drawn,
        CellRect::new(1, 2, 20, 10)
    );
    assert_eq!(sizes.picture("c"), None);
    let figures = sizes.figures(event_def::Look::DogWalker);
    assert_eq!(figures[0].shadow, Rect::new(5.0, 6.0, 7.0, 8.25));
    assert_eq!(figures.len(), 2);
    assert_eq!(PictureSizes::read(&sizes.to_json()), Ok(sizes));
}

#[test]
fn a_file_that_is_something_else_says_what_is_wrong() {
    assert!(refused("{}").contains("pictures"));
    assert!(refused(r#"{"pictures": {"a": [1, 2]}, "figures": {}}"#).contains("picture a"));
    assert!(refused(r#"{"pictures": {}, "figures": {"NOBODY": []}}"#).contains("NOBODY"));
    assert!(refused(r#"{"pictures": {}, "figures": {"RAT": [[1]]}}"#).contains("RAT"));
}

#[test]
fn every_look_is_found_by_its_name() {
    for (number, look) in LOOKS.into_iter().enumerate() {
        assert_eq!(look as usize, number);
        assert_eq!(event_def::Look::named(look.name()), Some(look));
    }
}
