use super::*;
use base::BuildInfo;
use rows::RunConfig;

/// Switches of a debug build with the graph on.
fn shown() -> Switches {
    let mut switches = Switches::new(
        &RunConfig::parse(&[], "", true, false, None, true),
        &BuildInfo::handed_in(None, None, None),
    );
    switches.press(6, &mut Graph::default());
    switches
}

fn filled(list: &DrawList) -> Vec<(Rect, Color)> {
    list.drawn()
        .iter()
        .filter_map(|drawn| match drawn.what {
            Shape::Filled(on) => Some((on, drawn.tint)),
            _ => None,
        })
        .collect()
}

#[test]
fn a_slow_picture_is_marked_by_the_two_lines_and_keeps_its_mark() {
    let mut graph = Graph::default();
    for seconds in [0.0167, 0.0168, 0.033, 0.0334] {
        graph.push(seconds, &shown());
    }
    use PictureClass::{Costly, Lethal, Normal};
    assert_eq!(
        graph.classes().collect::<Vec<_>>(),
        [Normal, Costly, Costly, Lethal]
    );
    assert!((graph.mean() - 0.024975).abs() < 1e-9);
}

#[test]
fn it_holds_the_last_240_and_draws_the_newest_at_the_right() {
    let mut graph = Graph::default();
    graph.push(0.05, &shown());
    for _ in 0..GRAPH_PICTURES - 1 {
        graph.push(0.01, &shown());
    }
    assert_eq!(graph.classes().next(), Some(PictureClass::Lethal));
    graph.push(1.0, &shown());
    assert_eq!(graph.classes().count(), GRAPH_PICTURES);
    assert_eq!(graph.classes().next(), Some(PictureClass::Normal));
    graph.clear();
    graph.push(1.0, &shown());
    let mut list = DrawList::default();
    graph.draw(Vec2::new(10.0, 20.0), Color::WHITE, &mut list);
    let boxes = filled(&list);
    let newest = Rect::at(Vec2::new(249.0, 20.0), Vec2::new(1.0, 48.0));
    assert_eq!(boxes[1], (newest, palette::MARK_LETHAL));
    assert_eq!(
        boxes[0].0,
        Rect::at(Vec2::new(10.0, 20.0), Vec2::new(240.0, 48.0))
    );
    assert_eq!(boxes.len(), 5);
}

#[test]
fn nothing_is_recorded_while_the_graph_is_not_shown() {
    let mut graph = Graph::default();
    let mut switches = shown();
    graph.push(0.05, &switches);
    switches.open_the_title();
    graph.push(0.05, &switches);
    switches.close_the_title();
    switches.show_for_the_walk();
    switches.hide_for_a_screen();
    graph.push(0.05, &switches);
    assert_eq!(graph.classes().count(), 1);
    switches.show_for_the_walk();
    graph.push(0.01, &switches);
    assert_eq!(graph.classes().count(), 2);
}

#[test]
fn each_class_of_bar_has_its_color_and_the_two_lines_their_rates() {
    let mut graph = Graph::default();
    for seconds in [0.01, 0.02, 0.05] {
        graph.push(seconds, &shown());
    }
    let mut list = DrawList::default();
    graph.draw(Vec2::ZERO, Color::WHITE, &mut list);
    let colors: Vec<Color> = filled(&list)[1..4].iter().map(|bar| bar.1).collect();
    let faint = Color::with_alpha(1.0, 1.0, 1.0, 0.5);
    assert_eq!(colors, [faint, palette::MARK_COSTLY, palette::MARK_LETHAL]);
    let words: Vec<&str> = list
        .drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            Shape::Text { words, .. } => Some(words.as_str()),
            _ => None,
        })
        .collect();
    assert_eq!(words, ["60", "30"]);
}
