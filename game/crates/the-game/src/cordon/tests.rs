//! What the root adds to the cordon: what its look is made of, and that everything it is drawn from has a picture.

use super::*;
use crate::Made;

/// Every picture of an officer with the poles, his arm and the tape is on a sheet, and the table of their hands is read.
#[test]
fn nothing_the_cordon_is_drawn_from_is_missing() {
    let table = crate::tried::table();
    let made = Made::of(&table).expect("the table is read");
    assert_eq!(made.problems(), &[] as &[String]);
    let mut problems = Vec::new();
    cordon_look(&painter::Table::default(), &mut problems);
    assert!(
        problems
            .iter()
            .any(|said| said.contains("policeman-carrying"))
    );
}
