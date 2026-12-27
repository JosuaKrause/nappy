use super::*;
use crate::text::tests::{drawn, texts_of};

fn shown(meter: &MeterBar) -> (Vec<String>, Vec<f64>) {
    let list = drawn(|paper, list| meter.draw(Vec2::new(10.0, 20.0), 200.0, paper, list));
    let words = texts_of(&list).into_iter().map(|line| line.0).collect();
    let widths = list.iter().filter_map(|one| match &one.what {
        Shape::Filled(rect) => Some(rect.size.x()),
        _ => None,
    });
    (words, widths.collect())
}

#[test]
fn a_bar_shows_its_own_value_and_reads_a_hundred_only_when_it_is_full() {
    let mut meter = MeterBar::new("sleep", Color::BLACK, Color::WHITE, &[50.0]);
    for (value, number, filled) in [
        (-3.0, "  0", 0.0),
        (25.0, " 25", 50.0),
        (99.9, " 99", 198.0),
        (100.0, "100", 200.0),
        (140.0, "100", 200.0),
    ] {
        meter.show_value(value);
        let (words, widths) = shown(&meter);
        assert_eq!(words, ["sleep", number]);
        assert_eq!(widths[0], 200.0);
        assert!((widths[1] - filled).abs() < 1e-4, "{value}: {widths:?}");
    }
}

#[test]
fn its_marks_stand_at_their_share_of_the_width() {
    let meter = MeterBar::new("sleep", Color::BLACK, Color::WHITE, &[25.0, 75.0]);
    let list = drawn(|paper, list| meter.draw(Vec2::new(10.0, 20.0), 200.0, paper, list));
    let marks: Vec<f64> = list
        .iter()
        .filter_map(|one| match &one.what {
            Shape::Line(ends, _) if ends.len() == 2 => Some(ends[0].x()),
            _ => None,
        })
        .collect();
    assert_eq!(marks, [60.0, 160.0]);
}

#[test]
fn a_bar_has_a_line_round_it_and_its_number_ends_at_one_place_however_long() {
    let mut meter = MeterBar::new("sleep", Color::BLACK, Color::WHITE, &[]);
    for value in [7.0, 100.0] {
        meter.show_value(value);
        let list = drawn(|paper, list| meter.draw(Vec2::new(10.0, 20.0), 200.0, paper, list));
        let round = list.iter().find_map(|one| match &one.what {
            Shape::Line(corners, _) => Some(corners.clone()),
            _ => None,
        });
        let round = round.expect("a line round the bar");
        assert_eq!(round.len(), 5);
        assert_eq!(
            (round[0], round[4]),
            (Vec2::new(10.0, 35.0), Vec2::new(10.0, 35.0))
        );
        assert_eq!(round[2], Vec2::new(210.0, 51.0));
        // Every letter is 5.5 px wide: the number's right end stands 2 px in from the bar's.
        let number = &texts_of(&list)[1];
        assert_eq!(number.1 + 5.5 * number.0.chars().count() as f64, 208.0);
    }
}
