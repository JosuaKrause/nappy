use super::{asks_for_telemetry, keeps_a_log, may_keep, was_asked_for};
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
fn the_page_as_it_stands_is_logged_unasked_and_a_run_that_refuses_is_not() {
    assert!(keeps_a_log(&started(&[], "", false), true));
    assert!(keeps_a_log(&started(&[], "", true), false));
    assert!(!keeps_a_log(&started(&["--no-telemetry"], "", true), false));
}

#[test]
fn a_release_page_that_has_taken_over_logs_nobody() {
    // On the web, after the switch: only a run that was asked for.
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
