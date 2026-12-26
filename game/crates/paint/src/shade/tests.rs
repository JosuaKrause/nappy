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

#[test]
fn a_shadow_laid_round_others_adds_only_the_ground_round_them() {
    let shade = dark(&[
        Rect::new(0.0, 0.0, 20.0, 20.0),
        Rect::new(10.0, 10.0, 20.0, 20.0),
        Rect::new(2.0, 2.0, 5.0, 5.0),
        Rect::new(-10.0, -10.0, 50.0, 50.0),
    ]);
    assert!(
        (covered(&shade) - 2500.0).abs() < 1.0,
        "{}",
        covered(&shade)
    );
    for spot in [Vec2::new(15.3, 13.1), Vec2::new(-5.3, 30.1)] {
        let over = shade
            .0
            .iter()
            .filter(|piece| polygons::is_inside(spot, piece));
        assert_eq!(over.count(), 1, "{spot:?}");
    }
}

#[test]
fn what_lies_on_a_surface_and_what_lies_off_it_are_the_whole_shadow() {
    let at = Vec2::new;
    let mut slanted = Shade::default();
    slanted.lay(vec![
        at(0.0, 0.0),
        at(40.0, 0.0),
        at(10.0, 30.0),
        at(-30.0, 30.0),
    ]);
    let surface = [
        Rect::new(0.0, -10.0, 20.0, 25.0),
        Rect::new(20.0, -10.0, 50.0, 25.0),
    ];
    let on = slanted.within(&surface);
    let off = slanted.without(&surface.map(corners));
    assert!(!on.is_empty() && !off.is_empty());
    assert!((covered(&on) + covered(&off) - covered(&slanted)).abs() < 1.0);
    let shaded = |shade: &Shade, spot| shade.0.iter().any(|piece| polygons::is_inside(spot, piece));
    let (above, below) = (at(8.2, 12.1), at(8.2, 18.1));
    assert!(shaded(&on, above) && !shaded(&off, above));
    assert!(!shaded(&on, below) && shaded(&off, below));
}

#[test]
fn two_holes_are_both_left_out_and_a_moved_shadow_is_moved_whole() {
    let holes = [
        corners(Rect::new(10.0, 10.0, 8.0, 8.0)),
        corners(Rect::new(30.0, 22.0, 8.0, 8.0)),
    ];
    let ring = dark(&[Rect::new(0.0, 0.0, 50.0, 40.0)]).without(&holes);
    assert!((covered(&ring) - (2000.0 - 128.0)).abs() < 1.0);
    for hole in [Vec2::new(13.1, 14.7), Vec2::new(33.1, 27.7)] {
        assert!(!ring.0.iter().any(|piece| polygons::is_inside(hole, piece)));
    }
    let there = ring.moved(Vec2::new(0.0, 64.0));
    assert_eq!(there.bounds(), Rect::new(0.0, 64.0, 50.0, 40.0));
    assert_eq!(ring.bounds(), Rect::new(0.0, 0.0, 50.0, 40.0));
}

#[test]
fn corners_in_one_line_shade_nothing_and_what_is_laid_later_counts() {
    let mut shade = Shade::default();
    shade.lay(vec![Vec2::ZERO, Vec2::new(10.0, 0.0), Vec2::new(20.0, 0.0)]);
    assert!(shade.is_empty());
    for left in [0.0, 20.0] {
        shade.lay(corners(Rect::new(left, 0.0, 10.0, 10.0)));
    }
    assert_eq!(covered(&shade), 200.0);
}

#[test]
fn a_piece_of_a_quarter_px_is_the_least_that_is_kept() {
    let kept = |wide| !dark(&[Rect::new(0.0, 0.0, wide, 0.5)]).is_empty();
    assert!(kept(0.6) && !kept(0.4));
}
