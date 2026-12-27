//! A line of our list in the words of the old game's calls.

use super::*;
use paint::{FakePictures, PictureId, Turn};

fn pictures() -> FakePictures {
    FakePictures(vec![("props/tree".to_owned(), Vec2::new(20.0, 30.0))])
}

fn said(what: Shape) -> Line {
    line_of(&Drawn::new(Layer::Entities, 0.0, what), &pictures())
}

#[test]
fn a_picture_keeps_its_name_its_turn_and_the_part_that_is_laid() {
    let on = Rect::new(5.0, 6.0, 20.0, 30.0);
    let turn = Turn {
        angle: 0.5,
        is_mirrored: true,
    };
    let picture = PictureId(0);
    let whole = said(Shape::Picture { picture, on, turn });
    assert_eq!(
        (whole.picture.as_str(), whole.at),
        ("props/tree", on.position)
    );
    assert_eq!((whole.size, whole.part), (on.size, Rect::default()));
    assert!(whole.is_mirrored && whole.turned == 0.5);
    let part = Rect::new(1.0, 2.0, 3.0, 4.0);
    assert_eq!(said(Shape::Part { picture, part, on }).part, part);
}

#[test]
fn a_shape_that_is_no_picture_is_said_by_the_box_round_it() {
    let corners = vec![
        Vec2::new(4.0, 1.0),
        Vec2::new(-2.0, 3.0),
        Vec2::new(0.0, 9.0),
    ];
    let outline = said(Shape::Outline(corners.clone()));
    assert_eq!(outline.picture, "outline");
    assert_eq!(
        (outline.at, outline.size),
        (Vec2::new(-2.0, 1.0), Vec2::new(6.0, 8.0))
    );
    assert_eq!(said(Shape::Line(corners, 2.0)).picture, "line");
}

#[test]
fn a_picture_that_fades_is_as_strong_as_at_its_strongest() {
    let faded = said(Shape::Faded {
        picture: PictureId(0),
        whole: Rect::new(10.0, 10.0, 20.0, 30.0),
        corners: vec![
            (Vec2::new(12.0, 13.0), 0.25),
            (Vec2::new(20.0, 13.0), 0.75),
            (Vec2::new(20.0, 30.0), 0.0),
        ],
    });
    assert_eq!(faded.strength, 0.75);
    assert_eq!(faded.part, Rect::new(2.0, 3.0, 8.0, 17.0));
}

#[test]
fn a_tint_is_a_number_with_red_the_lowest() {
    let tint = Color {
        r: 1.0,
        g: 0.0,
        b: 0.5,
        a: 1.0,
    };
    assert_eq!(number_of(tint, 1.0), 0xff80_00ff);
    assert_eq!(number_of(tint, 0.0) >> 24, 0);
}

#[test]
fn the_still_ground_is_left_out() {
    let on = Shape::Filled(Rect::new(0.0, 0.0, 1.0, 1.0));
    assert!(!is_said(&Drawn::new(Layer::Ground, 0.0, on.clone())));
    assert!(is_said(&Drawn::new(Layer::Shadows, 0.0, on)));
}
