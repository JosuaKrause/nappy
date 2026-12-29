//! What a place set off: it is counted as warned and as charging.

use super::SetOffRun;
use crate::the_event::testing::*;
use ports::{Ability, CoreWord, FakeCore};

#[test]
fn its_warning_was_its_badge_and_its_run_is_its_charge() {
    let mut core = FakeCore::of(&row_of(|_| {}), here());
    Street::new().around(|around| SetOffRun.step(&mut core, around, STEP));
    assert_eq!(core.ended, [CoreWord::WarningWentUp, CoreWord::ChargeBegan]);
}
