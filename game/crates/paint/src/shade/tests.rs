//! Laying shade on shade, and cutting it.

use super::*;
use base::Cell;

fn square(x: f64, y: f64, side: f64) -> Vec<Vec2> {
    corners(Rect::new(x, y, side, side))
}

fn dark(outlines: &[Vec<Vec2>]) -> Shade {
    let mut shade = Shade::default();
    for outline in outlines {
        shade.lay(outline.clone());
    }
    shade
}

fn area_of(shade: &Shade) -> f64 {
    shade.0.iter().map(|outline| size_of(outline)).sum()
}

#[test]
fn what_two_shadows_share_is_dark_once() {
    let shade = dark(&[square(0.0, 0.0, 10.0), square(5.0, 5.0, 10.0)]);
    assert_eq!(area_of(&shade), 175.0);
    assert_eq!(shade.bounds(), Rect::new(0.0, 0.0, 15.0, 15.0));
}

#[test]
fn what_is_dark_already_adds_nothing() {
    let mut shade = dark(&[square(0.0, 0.0, 10.0)]);
    let before = shade.clone();
    shade.lay(square(2.0, 2.0, 4.0));
    shade.lay_all(&before);
    assert_eq!(shade, before);
}

/// A filled outline shows no hole, so a cut in the middle leaves two pieces with a notch each.
#[test]
fn a_hole_is_cut_in_two_halves() {
    let left = dark(&[square(0.0, 0.0, 10.0)]).without(&[square(4.0, 4.0, 2.0)]);
    assert_eq!(left.0.len(), 2);
    assert_eq!(area_of(&left), 96.0);
    assert!(left.0.iter().all(|piece| !polygons::is_clockwise(piece)));
}

#[test]
fn only_what_lies_in_an_area_is_within_it() {
    let shade = dark(&[square(0.0, 0.0, 10.0), square(20.0, 0.0, 4.0)]);
    let areas = [
        Rect::new(-1.0, -1.0, 6.0, 20.0),
        Rect::new(20.0, 0.0, 4.0, 4.0),
    ];
    let inside = shade.within(&areas);
    assert_eq!(area_of(&inside), 50.0 + 16.0);
    assert!(shade.within(&[Rect::new(50.0, 50.0, 5.0, 5.0)]).is_empty());
}

/// Rounding leaves slivers where two pieces meet, and corners on each other: neither can be filled.
#[test]
fn slivers_and_doubled_corners_are_dropped() {
    assert!(dark(&[corners(Rect::new(0.0, 0.0, 10.0, 0.02))]).is_empty());
    assert!(!dark(&[corners(Rect::new(0.0, 0.0, 10.0, 0.03))]).is_empty());
    let mut doubled = square(0.0, 0.0, 10.0);
    doubled.insert(1, Vec2::new(0.005, 0.0));
    doubled.push(Vec2::new(0.0, 0.005));
    assert_eq!(dark(&[doubled]).0, [square(0.0, 0.0, 10.0)]);
}

#[test]
fn shade_that_is_moved_keeps_its_shape() {
    let shade = dark(&[square(0.0, 0.0, 10.0)]);
    assert_eq!(
        shade.moved(Vec2::new(3.0, -2.0)),
        dark(&[square(3.0, -2.0, 10.0)])
    );
    assert_eq!(Shade::default().bounds(), Rect::default());
}

#[test]
fn a_corner_tile_is_dark_on_the_side_of_the_house_to_its_north() {
    let grid = TileGrid::even();
    let half = corner_of_tile(Cell::new(1, 2), &grid);
    let full = full_tile(Cell::new(1, 2), &grid);
    assert_eq!(size_of(&half) * 2.0, size_of(&full));
    assert!(polygons::is_inside(Vec2::new(36.0, 68.0), &half));
    assert!(!polygons::is_inside(Vec2::new(60.0, 92.0), &half));
}

#[test]
fn the_triangles_fill_the_whole_shade() {
    let left = dark(&[square(0.0, 0.0, 10.0)]).without(&[square(4.0, 4.0, 2.0)]);
    let filled: f64 = left
        .triangles()
        .iter()
        .map(|corners| size_of(corners))
        .sum();
    assert_eq!(filled, 96.0);
}

#[test]
fn it_is_drawn_dark_where_it_is_told_to_be() {
    let mut list = DrawList::default();
    dark(&[square(0.0, 0.0, 10.0)]).draw(Layer::Entities, 40.0, &mut list);
    let [drawn] = list.drawn() else {
        panic!("one outline, one drawing");
    };
    assert_eq!((drawn.layer, drawn.feet), (Layer::Entities, 40.0));
    assert_eq!(drawn.tint.a, HOUSES_SHADE as f32);
    assert_eq!(drawn.what, Shape::Outline(square(0.0, 0.0, 10.0)));
}

#[test]
fn no_shade_has_no_bounds() {
    assert_eq!(Shade::default().bounds(), Rect::default());
}

#[test]
fn a_hole_leaves_pieces_that_have_none() {
    let left = dark(&[square(100.0, 0.0, 30.0)]).without(&[square(110.0, 10.0, 10.0)]);
    let middle = Vec2::new(115.0, 15.0);
    for piece in &left.0 {
        assert!(!polygons::is_clockwise(piece));
        assert!(!polygons::is_inside(middle, piece));
    }
}
