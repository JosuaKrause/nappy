use super::*;

#[test]
fn a_way_is_told_clockwise_from_up_the_screen() {
    assert_eq!(compass(Vec2::new(0.0, -1.0)), "0°");
    assert_eq!(compass(Vec2::new(1.0, 0.0)), "90°");
    assert_eq!(compass(Vec2::new(-1.0, 0.0)), "270°");
    assert_eq!(compass(Vec2::new(0.001, 0.001)), "nowhere");
    assert_eq!(purpose(BlockPurpose::QuietSquare), "quiet_square");
    assert_eq!(tile_type(TileType::Road), "road");
    assert_eq!(tile(Cell::new(3, -9)), "(3,-9)");
}

#[test]
fn the_lines_are_taken_once() {
    let mut trace = RunTrace::new();
    trace.note("kind", "first".to_string());
    assert_eq!(trace.take().len(), 1);
    assert!(trace.take().is_empty());
}

#[test]
fn the_lines_a_shorter_log_does_not_hold_are_told_by_their_kind_and_words() {
    for (kind, text) in [
        ("frame", "60 fps"),
        ("spike", "40.0ms"),
        ("texture", "atlas page 'ui' loaded"),
        ("turn", "doubled back 46°"),
        ("path", "onto the corridor at (1,2), after 1.0s off it"),
        ("path", "off the corridor at (1,2), after 1.0s on it"),
        ("path", "away from the corridor at (1,2), after 1.0s on it"),
        (
            "plan",
            "regions: 0 boundary, 0 wall, 0 door, calm by region: [1]",
        ),
        ("plan", "hint shows left: turn_back 3"),
        ("cue", "thought bubble: use_zebra obsolete after 0.83 s"),
        ("cue", "thought bubble: head_home seen (show 1)"),
        (
            "cue",
            "thought bubble: use_zebra replaced after 0.07 s, its show given back",
        ),
        (
            "cue",
            "thought bubble: use_zebra taken down after 0.83 s, its show given back",
        ),
        (
            "cue",
            "thought bubble: head_home withheld after 0.50 s, not counted",
        ),
    ] {
        assert!(is_left_out_of_the_log(kind, text), "{kind} {text}");
    }
}

#[test]
fn every_other_line_stays() {
    for (kind, text) in [
        ("path", "switched routes at (8,5), branch [1] -> [2]"),
        ("path", "76% of her street time on the corridor (1.6s on)"),
        ("plan", "closed: crane h(3,6)"),
        ("plan", "calm: 2 forest"),
        ("plan", "events: cat_dash x3"),
        ("plan", "day 1's tutorial: moving_van at (80,109)"),
        ("cue", "thought bubble: use_zebra (show 1)"),
        ("cue", "thought bubble: head_home (counted once seen)"),
        (
            "cue",
            "thought bubble: walk_wide/dog_walker (show 1), case cross",
        ),
        (
            "cue",
            "the mark over her head: now for 0.5s (taken down after )",
        ),
        ("cue", "edge badge gone: a dog after 0.3s, now 30px away"),
        ("nerve", "normal mode: the last nerve goes back"),
        ("start", "doorstep (8,3), facing 180°"),
        ("calm", "entered park (1,2), sleep 3"),
    ] {
        assert!(!is_left_out_of_the_log(kind, text), "{kind} {text}");
    }
}
