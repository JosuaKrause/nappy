//! What a day asks for, on the recorded city with the bake's own list of sheets.

use super::*;
use crate::tried::sheets;

/// One that is named wrongly is asked for on every day, and nothing says so.
#[test]
fn the_sheets_of_some_days_only_are_sheets_of_the_bake() {
    let there = sheets();
    for name in ONLY_SOME_DAYS {
        assert!(there.contains_key(name), "{name}");
    }
}
