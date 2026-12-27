use super::*;
use crate::tried::{table, without};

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
