//! What a page says of the build it is, by the words its compiler was handed: the version on the title and at the head of
//! a log, what the line under the picture shows, and whether the page is a release build that counts.

use super::kept::to_the_title;
use super::*;

/// A page built as `channel` says, up to its title, with the switch as `has_taken_over` has it.
fn built(channel: Option<&'static str>, has_taken_over: bool, query: &str) -> (Page, Desk, Asks) {
    let start = start(table(), query, false);
    let build = BuildInfo::handed_in(Some("v9.9.9"), Some("abc1234"), channel);
    let (mut page, asks) = Page::standing(&start, has_taken_over, build);
    let mut desk = Desk::around(Browser::default(), &start, &asks, WIDE, false);
    to_the_title(&mut page, &mut desk);
    (page, desk, asks)
}

#[test]
fn the_version_stands_on_the_title_and_heads_the_log_and_the_files_name_the_commit_with_it() {
    let (page, desk, asks) = built(Some("rc"), true, "");
    assert!(is_said(&page, "v9.9.9"), "on the title");
    assert!(!is_said(&page, "v9.9.9 ("), "without its commit");
    assert_eq!(
        desk.page.lines.first().map(String::as_str),
        Some("nappy run log  2026-01-31T17:05:09  version v9.9.9")
    );
    assert_eq!(asks.build, "v9.9.9 (abc1234)");
}

/// A page built with no channel says no version on its title; its log and its files name the build as
/// every page's do.
#[test]
fn a_page_that_is_not_published_says_no_version_on_its_title() {
    let (page, desk, asks) = built(None, false, "");
    assert!(!is_said(&page, "v9.9.9") && !is_said(&page, "abc1234"));
    assert_eq!(
        desk.page.lines.first().map(String::as_str),
        Some("nappy run log  2026-01-31T17:05:09  version v9.9.9")
    );
    assert_eq!(asks.build, "v9.9.9 (abc1234)");
}

/// A run thrown away makes the screens anew, and the next one's title says the version as the first did.
#[test]
fn the_title_after_a_restart_says_the_version_too() {
    let (mut page, mut desk, _) = built(Some("rc"), false, "");
    page.leads_to = Some(Anew::ARun);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!matches!(page.stage, Some(Stage::Walked(_))), "a new city");
    to_the_title(&mut page, &mut desk);
    assert!(is_said(&page, "v9.9.9"));
}

/// A page built with no channel has the words and the links. The candidate is there to be tried and has the links alone;
/// the release shows neither, and its links come back for whoever asks for the readout.
#[test]
fn the_releases_page_shows_no_line_and_its_candidates_the_two_links() {
    let shown = [
        (None, "", (true, true)),
        (None, "debug=1", (true, true)),
        (Some("release"), "", (false, false)),
        (Some("release"), "debug=1", (false, true)),
        (Some("rc"), "", (false, true)),
        (Some("rc"), "debug=1", (false, true)),
    ];
    for has_taken_over in [false, true] {
        for (channel, query, line) in shown {
            let (_, _, asks) = built(channel, has_taken_over, query);
            assert_eq!(
                (asks.is_a_first_look, asks.shows_figures),
                line,
                "{channel:?} ?{query} {has_taken_over}"
            );
        }
    }
}

/// The release's page is a release build, which counts; its candidate is one that counts nothing, and a page built with no
/// channel is a developer's, with every flag. With the switch unset no page counts.
#[test]
fn only_the_releases_page_counts_and_only_from_the_switch_on() {
    let counted = [
        (Some("release"), true, "", true),
        (Some("release"), true, "debug=1", false),
        (Some("release"), false, "", false),
        (Some("rc"), true, "", false),
        (None, true, "", false),
    ];
    for (channel, has_taken_over, query, is_counted) in counted {
        let (_, desk, _) = built(channel, has_taken_over, query);
        let first = desk.page.counts.first().map(String::as_str);
        assert_eq!(
            first,
            is_counted.then_some("nappy-run-fresh"),
            "{channel:?} {has_taken_over} ?{query}"
        );
    }
}

/// A flag without `?debug=1` is a developer's: the published page takes none of it.
#[test]
fn a_developers_flag_reaches_no_published_page_after_the_switch() {
    for (channel, has_taken_over, is_taken) in [
        (Some("release"), true, false),
        (Some("rc"), true, false),
        (Some("release"), false, true),
        (None, true, true),
    ] {
        let (page, _, _) = built(channel, has_taken_over, "seed=77");
        let seed = play_of(&page).run().header().run_seed();
        assert_eq!(seed == 77, is_taken, "{channel:?} {has_taken_over}");
    }
}

/// The words that put her down elsewhere are a developer's too: the run of a published page is the player's own.
#[test]
fn only_a_developers_page_puts_her_down_where_the_address_says() {
    let place_on = |channel, has_taken_over, query| {
        let (page, _, _) = built(channel, has_taken_over, query);
        play_of(&page).day().her().now().place
    };
    let door = place_on(None, false, "");
    for (channel, has_taken_over, is_taken) in [
        (Some("release"), true, false),
        (Some("rc"), true, false),
        (None, true, true),
    ] {
        for query in ["at=700,1000", "tile=30,20"] {
            let place = place_on(channel, has_taken_over, query);
            assert_eq!(place != door, is_taken, "{channel:?} ?{query}");
        }
    }
}
