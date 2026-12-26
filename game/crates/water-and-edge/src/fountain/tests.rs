use super::{FountainWater, frame_at};
use base::{Rect, Vec2};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, PictureNow, Pictures, Shape};
use rows::park_things;

fn pictures() -> FakePictures {
    FakePictures(
        (0..6)
            .map(|frame| {
                let name = park_things::water("fountain", frame);
                (name, Vec2::new(50.0, 40.0))
            })
            .collect(),
    )
}

fn drawn(seconds: f64, foot: Vec2, view: Rect) -> Vec<Drawn> {
    let pictures = pictures();
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        seconds,
        ..PictureNow::default()
    });
    FountainWater::new("fountain", &pictures).draw(&foot, 1.0, &pictures, &mut list);
    list.drawn().to_vec()
}

const EVERYWHERE: Rect = Rect::new(-1000.0, -1000.0, 2000.0, 2000.0);

/// Each picture stands 0.11 s, and after the sixth the first comes again.
#[test]
fn the_pictures_go_round() {
    let shown: Vec<usize> = [
        0.0,
        0.1,
        0.12,
        0.23,
        0.34,
        0.45,
        0.56,
        0.65,
        0.67,
        0.78,
        6.6 + 0.12,
    ]
    .map(frame_at)
    .to_vec();
    assert_eq!(shown, [0, 0, 1, 2, 3, 4, 5, 5, 0, 1, 1]);
}

#[test]
fn a_clock_below_zero_shows_the_first() {
    assert_eq!(frame_at(-1.0), 0);
}

#[test]
fn the_water_lies_on_the_stone_at_its_ground_point_and_sorts_with_it() {
    let foot = Vec2::new(300.0, 200.0);
    let list = drawn(0.12, foot, EVERYWHERE);
    let [one] = list.as_slice() else {
        panic!("one picture: {list:?}");
    };
    let pictures = pictures();
    let name = park_things::water("fountain", 1);
    let ground = park_things::ground(&name);
    let picture = pictures.find(&name).expect("in the table");
    assert_eq!(one.layer, Layer::Entities);
    assert_eq!(one.feet, 200.0);
    assert_eq!(
        one.what,
        Shape::picture(picture, Rect::at(foot - ground, Vec2::new(50.0, 40.0)))
    );
}

#[test]
fn far_from_the_view_nothing_is_drawn() {
    let away = Rect::new(2000.0, 2000.0, 100.0, 100.0);
    assert!(drawn(0.0, Vec2::new(0.0, 0.0), away).is_empty());
}

#[test]
fn a_picture_the_table_has_not_is_left_out() {
    let none = FakePictures(Vec::new());
    let mut list = DrawList::default();
    FountainWater::new("fountain", &none).draw(&Vec2::default(), 1.0, &none, &mut list);
    assert!(list.drawn().is_empty());
}
