use super::{Cut, MOST_KNOWN, line};
use base::Vec2;

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}
fn drawn(points: &[Vec2], width: f64) -> Vec<[Vec2; 3]> {
    let mut triangles = Vec::new();
    line(points, width, |triangle| triangles.push(triangle));
    triangles
}

#[test]
fn a_line_is_as_wide_as_it_is_told() {
    assert_eq!(
        drawn(&[at(0.0, 0.0), at(10.0, 0.0)], 4.0),
        [
            [at(0.0, -2.0), at(10.0, -2.0), at(0.0, 2.0)],
            [at(10.0, -2.0), at(0.0, 2.0), at(10.0, 2.0)],
        ]
    );
}

#[test]
fn a_corner_is_pointed_and_no_longer_than_three_halves_of_the_width() {
    let right = drawn(&[at(0.0, 0.0), at(10.0, 0.0), at(10.0, 10.0)], 2.0);
    assert!(right[0][1].is_equal_approx(at(11.0, -1.0)), "{right:?}");
    let sharp = drawn(&[at(0.0, 0.0), at(100.0, 0.0), at(0.0, 5.0)], 2.0);
    let reach = sharp[0][1].distance_to(at(100.0, 0.0));
    assert!((reach - 3.0).abs() < 1e-5, "{reach}");
}

#[test]
fn a_line_that_comes_back_is_closed() {
    let square = [
        at(0.0, 0.0),
        at(10.0, 0.0),
        at(10.0, 10.0),
        at(0.0, 10.0),
        at(0.0, 0.0),
    ];
    let triangles = drawn(&square, 2.0);
    assert_eq!(triangles.len(), 8);
    assert!(triangles[0][0].is_equal_approx(at(-1.0, -1.0)));
    assert!(triangles[7][2].is_equal_approx(at(1.0, 1.0)));
}

#[test]
fn points_that_stand_on_each_other_are_no_corner() {
    let once = drawn(&[at(0.0, 0.0), at(10.0, 0.0)], 2.0);
    let twice = drawn(&[at(0.0, 0.0), at(0.0, 0.0), at(10.0, 0.0)], 2.0);
    assert_eq!(twice[2..], once[..]);
    assert!(drawn(&[at(1.0, 1.0), at(1.0, 1.0)], 2.0).is_empty());
    assert!(drawn(&[at(1.0, 1.0)], 2.0).is_empty());
    assert!(drawn(&[], 2.0).is_empty());
}

fn size(cut: &mut Cut, outline: &[Vec2]) -> f64 {
    let mut size = 0.0;
    cut.triangles(outline, |[a, b, c]| {
        size += (b - a).cross(c - a).abs() / 2.0
    });
    size
}

#[test]
fn an_outline_is_filled_however_it_is_bent_and_cut_once() {
    let mut cut = Cut::default();
    let bent = [
        at(0.0, 0.0),
        at(10.0, 0.0),
        at(10.0, 10.0),
        at(5.0, 5.0),
        at(0.0, 10.0),
    ];
    let square = [at(0.0, 0.0), at(10.0, 0.0), at(10.0, 10.0), at(0.0, 10.0)];
    for _ in 0..2 {
        assert_eq!(size(&mut cut, &bent), 75.0);
        assert_eq!(size(&mut cut, &square), 100.0);
        assert_eq!(size(&mut cut, &square[..3]), 50.0);
    }
    assert_eq!(cut.known.len(), 2, "a triangle needs no cutting");
}

#[test]
fn what_is_known_does_not_grow_for_ever() {
    let mut cut = Cut::default();
    for step in 0..=MOST_KNOWN {
        let left = step as f64;
        let outline = [
            at(left, 0.0),
            at(left + 1.0, 0.0),
            at(left + 1.0, 1.0),
            at(left, 1.0),
        ];
        assert_eq!(size(&mut cut, &outline), 1.0);
    }
    assert_eq!(cut.known.len(), 1);
}
