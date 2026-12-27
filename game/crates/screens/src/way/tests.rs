use super::*;
use crate::text::tests::{drawn, texts_of};

const CAMERA: Camera = Camera {
    middle: Vec2::new(1000.0, 800.0),
    zoom: 2.0,
};

/// The word under the arrow to `target`, where the word stands and where the chevron's point is.
fn arrow(target: Vec2) -> Option<(String, f64, f64, Vec2)> {
    let her = HerNow::standing(Vec2::new(1000.0, 800.0), Vec2::new(1.0, 0.0));
    let arrow = HomeArrow::new(palette::HOME_ARROW, "home");
    let shown = drawn(|paper, list| arrow.draw(target, Some(&her), CAMERA, paper, list));
    let tip = shown.iter().find_map(|one| match &one.what {
        Shape::Outline(points) => Some(points[0]),
        _ => None,
    })?;
    let line = texts_of(&shown).into_iter().next()?;
    let middle = line.1 + line.3 * 0.25 * line.0.chars().count() as f64;
    Some((line.0, middle, line.2, tip))
}

#[test]
fn an_arrow_stands_on_its_target_in_the_picture_and_at_the_edge_with_the_metres_off_it() {
    let (word, x, _, tip) = arrow(Vec2::new(1100.0, 800.0)).expect("an arrow");
    assert_eq!(word, "home");
    assert_eq!(tip, Vec2::new(840.0 + 15.0, 360.0));
    assert!((x - 840.0).abs() < 1e-3);
    for (target, at) in [
        (Vec2::new(9000.0, 800.0), Vec2::new(1184.0 + 15.0, 360.0)),
        (Vec2::new(-9000.0, 800.0), Vec2::new(96.0 - 15.0, 360.0)),
        (Vec2::new(1000.0, 9000.0), Vec2::new(640.0, 624.0 + 15.0)),
        (Vec2::new(1000.0, -9000.0), Vec2::new(640.0, 96.0 - 15.0)),
    ] {
        let (word, .., tip) = arrow(target).expect("an arrow");
        assert!(tip.distance_to(at) < 1e-3, "{tip:?} {at:?}");
        assert_eq!(word, metres(target.distance_to(CAMERA.middle)));
    }
    assert_eq!(arrow(CAMERA.middle), None, "on the thing itself");
}

#[test]
fn a_tile_is_a_metre_and_a_half() {
    assert_eq!(
        metres(64.0 * 10.0),
        texts::DISTANCE_METRES.replacen("%d", "30", 1)
    );
    assert_eq!(metres(32.0), texts::DISTANCE_METRES.replacen("%d", "2", 1));
}

/// The chevron has its dark line round it, so that it is read over any ground.
#[test]
fn an_arrow_has_a_dark_line_round_its_chevron() {
    let arrow = HomeArrow::new(palette::HOME_ARROW, "home");
    let shown = drawn(|paper, list| {
        arrow.draw(Vec2::new(1100.0, 800.0), None, CAMERA, paper, list);
    });
    let chevron = shown.iter().find_map(|one| match &one.what {
        Shape::Outline(points) => Some(points.clone()),
        _ => None,
    });
    let mut round = chevron.expect("a chevron");
    round.push(round[0]);
    let dark = shown.iter().any(|one| {
        one.tint == palette::OUTLINE
            && matches!(&one.what, Shape::Line(points, _) if *points == round)
    });
    assert!(dark);
}
