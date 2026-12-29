use super::*;
use DebugLayer::{Bodies, EventWays, Fields, Graph as Bars, Readout, Routes, Shadows};

fn switches(query: &str, debug: bool) -> Switches {
    let channel = (!debug).then_some(BuildInfo::RELEASE);
    let build = BuildInfo::handed_in(None, None, channel);
    Switches::new(
        &RunConfig::parse(&[], query, debug, false, None, true),
        &build,
    )
}

/// The page at `/rc/`, which is no debug build.
fn candidate(query: &str) -> Switches {
    let build = BuildInfo::handed_in(None, None, Some(BuildInfo::RELEASE_CANDIDATE));
    Switches::new(
        &RunConfig::parse(&[], query, false, false, None, true),
        &build,
    )
}

fn shown(switches: &Switches) -> Vec<DebugLayer> {
    LAYERS
        .into_iter()
        .filter(|layer| switches.shows(*layer))
        .collect()
}

#[test]
fn a_release_page_shows_nothing_unless_it_asks_for_the_readout() {
    assert_eq!(shown(&switches("?layers=1,2,3,5,6,7", false)), []);
    let asked = switches("?debug=1&layers=1,3,5", false);
    assert_eq!(shown(&asked), [Fields, Bodies, Readout, Routes]);
    let all = switches("?debug=1&layers=2,6,7", false);
    assert_eq!(shown(&all), [Shadows, Readout, Bars, EventWays]);
}

#[test]
fn keys_toggle_in_a_debug_build_alone_and_the_graph_off_is_emptied() {
    let mut graph = Graph::default();
    let mut release = switches("?debug=1", false);
    release.press(1, &mut graph);
    assert_eq!(shown(&release), [Readout]);
    let mut debug = switches("", true);
    assert_eq!(shown(&debug), [Readout]);
    for key in [0, 1, 6, 8] {
        debug.press(key, &mut graph);
    }
    assert_eq!(shown(&debug), [Fields, Readout, Bars]);
    graph.push(0.01, &debug);
    debug.open_the_title();
    assert_eq!(shown(&debug), [Fields]);
    debug.close_the_title();
    assert_eq!(shown(&debug), [Fields]);
    debug.show_for_the_walk();
    assert_eq!(shown(&debug), [Fields, Readout, Bars]);
    assert_eq!(graph.classes().count(), 1);
    debug.press(6, &mut graph);
    assert_eq!(graph.classes().count(), 0);
}

#[test]
fn a_screen_takes_the_readout_and_the_graph_off_and_leaves_their_switches() {
    let mut graph = Graph::default();
    let mut debug = switches("?layers=1,6", true);
    debug.hide_for_a_screen();
    assert_eq!(shown(&debug), [Fields]);
    assert!(debug.writes_the_readout());
    debug.open_the_title();
    debug.stand_ready();
    assert_eq!(shown(&debug), [Fields, Readout]);
    // Behind the title the graph's key turns its switch and shows nothing.
    debug.press(6, &mut graph);
    debug.press(6, &mut graph);
    assert_eq!(shown(&debug), [Fields, Readout]);
    debug.press(4, &mut graph);
    assert!(!debug.writes_the_readout());
    assert_eq!(shown(&debug), [Fields]);
}

#[test]
fn the_note_stands_only_where_the_readout_was_asked_for() {
    assert_eq!(switches("", true).mode_note("v1", None), None);
    let note = switches("?debug=1", false).mode_note("v1", Some((0.5, 1.2)));
    let said = "DEBUG MODE ON   v1   chargers 0.50s x1.20";
    assert_eq!(note.as_deref(), Some(said));
}

#[test]
fn a_release_page_answers_no_capture_key_and_a_debug_build_does_on_every_screen() {
    assert!(!switches("?debug=1", false).answers_the_capture_keys());
    let mut debug = switches("", true);
    debug.open_the_title();
    assert!(debug.answers_the_capture_keys());
}

#[test]
fn the_players_view_starts_without_the_readout_and_spikes_start_the_graph() {
    let flags = |flag: &str| {
        let args = [flag.to_owned()];
        Switches::new(
            &RunConfig::parse(&args, "", true, false, None, true),
            &BuildInfo::handed_in(None, None, None),
        )
    };
    assert_eq!(shown(&flags("--player-view")), []);
    assert_eq!(shown(&flags("--spikes")), [Readout, Bars]);
}

#[test]
fn once_the_title_is_gone_the_graph_answers_its_key_again() {
    let mut graph = Graph::default();
    let mut debug = switches("", true);
    debug.open_the_title();
    debug.close_the_title();
    debug.press(6, &mut graph);
    assert!(debug.shows(Bars));
}

#[test]
fn the_map_key_shows_it_and_takes_it_away_again() {
    let mut debug = switches("", true);
    let before = shown(&debug);
    assert!(!debug.shows(DebugLayer::Map));
    debug.press_the_map();
    assert!(debug.shows(DebugLayer::Map));
    debug.press_the_map();
    assert!(!debug.shows(DebugLayer::Map));
    assert_eq!(shown(&debug), before);
}

#[test]
fn a_tap_takes_the_map_away_and_the_key_brings_it_back() {
    let mut debug = switches("?layers=map", true);
    assert!(debug.shows(DebugLayer::Map));
    debug.close_the_map();
    assert!(!debug.shows(DebugLayer::Map));
    debug.close_the_map();
    assert!(!debug.shows(DebugLayer::Map));
    debug.press_the_map();
    assert!(debug.shows(DebugLayer::Map));
}

#[test]
fn in_a_menu_the_map_key_does_nothing_and_a_map_left_on_is_not_drawn_there() {
    let mut debug = switches("", true);
    debug.hide_for_a_screen();
    debug.press_the_map();
    debug.show_for_the_walk();
    assert!(!debug.shows(DebugLayer::Map));
    debug.open_the_title();
    debug.press_the_map();
    debug.close_the_title();
    debug.show_for_the_walk();
    assert!(!debug.shows(DebugLayer::Map));
    debug.press_the_map();
    debug.hide_for_a_screen();
    assert!(!debug.shows(DebugLayer::Map));
    debug.show_for_the_walk();
    assert!(debug.shows(DebugLayer::Map));
}

#[test]
fn a_release_page_has_no_map_and_keeps_no_way_whatever_it_asks() {
    for query in ["?layers=map", "?debug=1&layers=map"] {
        let mut release = switches(query, false);
        assert!(!release.shows(DebugLayer::Map), "{query}");
        release.press_the_map();
        assert!(!release.shows(DebugLayer::Map), "{query}");
        assert!(!release.keeps_her_way());
    }
    assert!(switches("", true).keeps_her_way());
}

#[test]
fn the_candidate_asked_for_its_readout_answers_every_key_and_has_the_map() {
    let mut graph = Graph::default();
    let mut asked = candidate("?debug=1");
    assert_eq!(shown(&asked), [Readout]);
    assert!(asked.answers_the_capture_keys() && asked.keeps_her_way());
    asked.press(1, &mut graph);
    asked.press(4, &mut graph);
    assert_eq!(shown(&asked), [Fields]);
    asked.press_the_map();
    assert!(asked.shows(DebugLayer::Map));
    // For a phone, which has no key.
    assert!(candidate("?debug=1&layers=map").shows(DebugLayer::Map));
}

#[test]
fn the_candidate_not_asked_is_a_players_page() {
    for query in ["", "?layers=1,map", "?debug=0&layers=map"] {
        let mut page = candidate(query);
        page.press(1, &mut Graph::default());
        page.press_the_map();
        assert_eq!(shown(&page), [], "{query}");
        assert!(!page.shows(DebugLayer::Map), "{query}");
        assert!(
            !page.answers_the_capture_keys() && !page.keeps_her_way(),
            "{query}"
        );
    }
}
