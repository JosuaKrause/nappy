use super::{asks_for_telemetry, keeps_a_log, may_keep, was_asked_for};
use base::BuildInfo;
use rows::RunConfig;

fn started(args: &[&str], query: &str, is_debug: bool) -> RunConfig {
    let args: Vec<String> = args.iter().map(ToString::to_string).collect();
    RunConfig::parse(&args, query, is_debug, false, None, true)
}

#[test]
fn only_a_debug_build_is_asked_by_its_address() {
    assert!(was_asked_for(&started(&[], "?telemetry=1", true)));
    assert!(!was_asked_for(&started(&[], "?telemetry=1", false)));
    assert!(!was_asked_for(&started(&[], "?seed=1", true)));
}

#[test]
fn a_page_there_to_be_tried_is_logged_unasked_and_the_releases_is_not() {
    let is_logged = |channel, args: &[&str], query, is_debug| {
        let build = BuildInfo::handed_in(None, None, channel);
        keeps_a_log(&started(args, query, is_debug), &build, true)
    };
    assert!(!is_logged(Some("release"), &[], "", false));
    assert!(!is_logged(Some("release"), &[], "?telemetry=1", false));
    assert!(is_logged(Some("rc"), &[], "", false));
    assert!(is_logged(None, &[], "", true));
    assert!(!is_logged(None, &["--no-telemetry"], "", true));
}

#[test]
fn the_releases_page_logs_only_a_run_that_was_asked_for() {
    assert!(!may_keep(true, true, true, false));
    assert!(may_keep(true, true, true, true));
}

#[test]
fn the_page_for_trying_out_and_every_run_outside_a_browser_are_logged() {
    assert!(may_keep(true, true, false, false));
    assert!(may_keep(true, false, true, false));
}

#[test]
fn a_run_that_refuses_is_not_logged_anywhere() {
    assert!(!may_keep(false, false, false, true));
    assert!(!may_keep(false, true, false, true));
    assert!(!may_keep(false, true, true, true));
}

#[test]
fn the_address_asks_by_telemetry_one_alone() {
    for query in ["?telemetry=1", "telemetry=1", "?seed=3&telemetry=1&x"] {
        assert!(asks_for_telemetry(query), "{query}");
    }
    for query in [
        "",
        "?",
        "?telemetry",
        "?telemetry=0",
        "?telemetry=1=1",
        "?telemetry=true",
        "?atelemetry=1",
        "?telemetry=0&telemetry=1",
    ] {
        assert!(!asks_for_telemetry(query), "{query}");
    }
}
