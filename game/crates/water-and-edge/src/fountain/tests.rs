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

/// The water is drawn while the view reaches into its picture from any side, and not while the view only touches it.
#[test]
fn the_water_is_left_out_only_when_none_of_it_can_be_seen() {
    let foot = Vec2::new(300.0, 200.0);
    let ground = park_things::ground(&park_things::water("fountain", 0));
    let (x, y) = (foot.x() - ground.x(), foot.y() - ground.y());
    let (right, bottom) = (x + 50.0, y + 40.0);
    let sides = [
        (
            Rect::new(x - 10.0, y, 10.0, 40.0),
            Rect::new(x - 10.0, y, 10.5, 40.0),
        ),
        (
            Rect::new(right, y, 10.0, 40.0),
            Rect::new(right - 0.5, y, 10.5, 40.0),
        ),
        (
            Rect::new(x, y - 10.0, 50.0, 10.0),
            Rect::new(x, y - 10.0, 50.0, 10.5),
        ),
        (
            Rect::new(x, bottom, 50.0, 10.0),
            Rect::new(x, bottom - 0.5, 50.0, 10.5),
        ),
    ];
    for (out, into) in sides {
        assert!(drawn(0.0, foot, out).is_empty(), "{out:?}");
        assert_eq!(drawn(0.0, foot, into).len(), 1, "{into:?}");
    }
}

#[test]
fn a_picture_the_table_has_not_is_left_out() {
    let none = FakePictures(Vec::new());
    let mut list = DrawList::default();
    FountainWater::new("fountain", &none).draw(&Vec2::default(), 1.0, &none, &mut list);
    assert!(list.drawn().is_empty());
}
