//! The rules of the gate and of the names that wait for the counter.

use super::*;
use base::THE_NEW_GAME_HAS_TAKEN_OVER;
use ports::FakePage;

fn build(channel: &'static str) -> BuildInfo {
    BuildInfo {
        version: "v1",
        commit: "abc",
        channel,
    }
}

#[test]
fn a_page_counts_only_when_every_one_of_the_five_allows_it() {
    for bits in 0..32 {
        let [taken_over, on_web, debug_build, asks, candidate] =
            [1, 2, 4, 8, 16].map(|bit| bits & bit != 0);
        let channel = if candidate {
            BuildInfo::RELEASE_CANDIDATE
        } else {
            BuildInfo::RELEASE
        };
        let query = if asks { "?debug=1" } else { "" };
        let config = RunConfig::parse(&[], query, debug_build, false, None, false);
        let counts = Gate::of(taken_over, &config, &build(channel), on_web).may_send();
        assert_eq!(
            counts,
            taken_over && on_web && !debug_build && !asks && !candidate,
            "{bits:05b}"
        );
    }
}

#[test]
fn the_new_game_counts_nothing_before_it_takes_the_old_ones_place() {
    let config = RunConfig::parse(&[], "", false, false, None, false);
    let build = build(BuildInfo::RELEASE);
    assert!(!Gate::of(THE_NEW_GAME_HAS_TAKEN_OVER, &config, &build, true).may_send());
}

#[test]
fn the_old_games_save_is_left_alone_before_the_new_one_takes_its_place() {
    for channel in [BuildInfo::RELEASE, BuildInfo::RELEASE_CANDIDATE] {
        assert_eq!(old_file_to_ask_for(&build(channel)), None);
    }
}

#[test]
fn what_is_asked_before_the_counter_loads_goes_out_after_in_order_with_the_next() {
    let mut outbox = Outbox::default();
    let mut page = FakePage {
        counter_is_missing: true,
        ..FakePage::default()
    };
    outbox.send("first", &mut page);
    outbox.send("second", &mut page);
    assert!(page.counts.is_empty());
    page.counter_is_missing = false;
    assert!(page.counts.is_empty());
    outbox.send("third", &mut page);
    outbox.send("fourth", &mut page);
    assert_eq!(page.counts, ["first", "second", "third", "fourth"]);
}
