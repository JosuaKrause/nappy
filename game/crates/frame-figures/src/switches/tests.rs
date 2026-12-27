use super::*;
use DebugLayer::{Bodies, EventWays, Fields, Graph as Bars, Readout, Routes, Shadows};

fn switches(query: &str, debug: bool) -> Switches {
    Switches::new(&RunConfig::parse(&[], query, debug, false, None, true))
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
    graph.push(0.01);
    debug.title(true);
    assert_eq!(shown(&debug), [Fields]);
    debug.title(false);
    assert_eq!(graph.classes().count(), 1);
    debug.press(6, &mut graph);
    assert_eq!(graph.classes().count(), 0);
}

#[test]
fn the_note_stands_only_where_the_readout_was_asked_for() {
    assert_eq!(switches("", true).mode_note("v1", None), None);
    let note = switches("?debug=1", false).mode_note("v1", Some((0.5, 1.2)));
    let said = "DEBUG MODE ON   v1   chargers 0.50s x1.20";
    assert_eq!(note.as_deref(), Some(said));
}
