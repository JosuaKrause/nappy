use super::{Shade, corners, size_of};
use base::{Rect, Vec2, polygons};

fn dark(areas: &[Rect]) -> Shade {
    let mut shade = Shade::default();
    for area in areas {
        shade.lay(corners(*area));
    }
    shade
}
fn covered(shade: &Shade) -> f64 {
    shade.0.iter().map(|piece| size_of(piece)).sum()
}

#[test]
fn what_two_houses_shade_is_dark_once() {
    let shade = dark(&[
        Rect::new(0.0, 0.0, 10.0, 10.0),
        Rect::new(5.0, 0.0, 10.0, 10.0),
    ]);
    assert_eq!(covered(&shade), 150.0);
    assert_eq!(shade.bounds(), Rect::new(0.0, 0.0, 15.0, 10.0));
}

#[test]
fn a_hole_leaves_pieces_that_have_none() {
    let left = dark(&[Rect::new(100.0, 0.0, 30.0, 30.0)])
        .without(&[corners(Rect::new(110.0, 10.0, 10.0, 10.0))]);
    assert_eq!(covered(&left), 800.0);
    for beside in [Vec2::new(105.0, 15.0), Vec2::new(125.0, 15.0)] {
        let over = left
            .0
            .iter()
            .filter(|piece| polygons::is_inside(beside, piece));
        assert_eq!(over.count(), 1);
    }
    let middle = Vec2::new(115.0, 15.0);
    for piece in &left.0 {
        assert!(!polygons::is_clockwise(piece));
        assert!(!polygons::is_inside(middle, piece));
    }
}

#[test]
fn a_sliver_is_not_kept_and_nothing_has_no_bounds() {
    let shade = dark(&[Rect::new(0.0, 0.0, 100.0, 0.002)]);
    assert!(shade.is_empty());
    assert_eq!(shade.bounds(), Rect::default());
}

#[test]
fn only_what_lies_in_the_areas_is_left() {
    let shade = dark(&[Rect::new(0.0, 0.0, 30.0, 10.0)]).within(&[
        Rect::new(-5.0, 0.0, 10.0, 10.0),
        Rect::new(20.0, 5.0, 10.0, 10.0),
    ]);
    assert_eq!(covered(&shade), 100.0);
}
