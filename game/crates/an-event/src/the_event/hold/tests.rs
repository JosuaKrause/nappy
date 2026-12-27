//! A talk that holds her: what it costs, how long it lasts, and what becomes of who had it.

use super::Hold;
use crate::the_event::testing::*;
use base::tuning;
use ports::{Ability, AbilityAsk, Begin, CoreWord, FakeCore};
use rows::HoldSpec;

#[test]
fn a_talk_is_as_loud_as_it_is_short_until_it_is_over_and_only_who_holds_again_stays() {
    for again in [false, true] {
        let row = row_of(|d| {
            let hold = HoldSpec::for_seconds(2.0);
            d.hold = if again { hold.again() } else { hold };
        });
        let mut core = FakeCore::of(&row, here());
        let mut hold = Hold::default();
        assert_eq!(hold.loudness(&core), None, "its own noise before");
        assert!(!hold.says(AbilityAsk::IsChatting) && !hold.says(AbilityAsk::HasChatted));
        let mut street = Street::new();
        street.around(|around| {
            assert!(!hold.begin(&Begin::ForgettingHerRun, &mut core, None, &mut around.on));
            assert!(hold.begin(&Begin::TheChat, &mut core, None, &mut around.on));
            hold.step(&mut core, around, 1.5);
        });
        assert_eq!(hold.loudness(&core), Some(tuning::CHAT_EXCITEMENT / 2.0));
        assert!(hold.says(AbilityAsk::IsChatting) && core.ended.is_empty());
        street.around(|around| hold.step(&mut core, around, 0.5));
        assert_eq!(hold.loudness(&core), None, "its own noise again");
        assert!(!hold.says(AbilityAsk::IsChatting) && hold.says(AbilityAsk::HasChatted));
        let goes = [CoreWord::Done { may_park: true }];
        assert_eq!(core.ended, if again { &goes[..0] } else { &goes[..] });
    }
}
