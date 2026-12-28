//! What the root adds to the cordon: that everything it is drawn from is there.

use super::HANDS;
use crate::Made;

/// Every picture of an officer with the poles, his arm and the tape is on a sheet, and the table of their hands is read. A file
/// of the pictures without it says so.
#[test]
fn nothing_the_cordon_is_drawn_from_is_missing() {
    let table = crate::tried::table();
    let made = Made::of(&table).expect("the table is read");
    assert_eq!(made.problems(), &[] as &[String]);
    let without = table.replace(HANDS, "something_else");
    let made = Made::of(&without).expect("the table is read");
    assert_eq!(made.problems().len(), 1);
    assert!(made.problems()[0].contains(HANDS));
}
