use super::*;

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
        graph.push(seconds);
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
    graph.push(0.05);
    for _ in 0..GRAPH_PICTURES - 1 {
        graph.push(0.01);
    }
    assert_eq!(graph.classes().next(), Some(PictureClass::Lethal));
    graph.push(1.0);
    assert_eq!(graph.classes().count(), GRAPH_PICTURES);
    assert_eq!(graph.classes().next(), Some(PictureClass::Normal));
    graph.clear();
    graph.push(1.0);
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
