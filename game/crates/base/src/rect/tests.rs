use super::*;

const ROOM: Rect = Rect::new(0.0, 0.0, 10.0, 20.0);

#[test]
fn the_near_edges_are_in_and_the_far_ones_out() {
    assert!(ROOM.has_point(Vec2::ZERO));
    assert!(!ROOM.has_point(Vec2::new(10.0, 5.0)));
    assert!(!ROOM.has_point(Vec2::new(5.0, 20.0)));
}

#[test]
fn an_edge_in_common_touches_and_shares_no_ground() {
    let beside = Rect::new(10.0, 0.0, 5.0, 5.0);
    assert!(ROOM.touches(beside) && !ROOM.intersects(beside));
    assert_eq!(ROOM.intersection(beside), Rect::default());
    assert_eq!(ROOM.merge(beside), Rect::new(0.0, 0.0, 15.0, 20.0));
}

#[test]
fn a_rect_grows_on_the_side_it_is_told() {
    assert_eq!(ROOM.grow(1.0), Rect::new(-1.0, -1.0, 12.0, 22.0));
    assert_eq!(
        ROOM.grow_side(Edge::Top, 3.0),
        Rect::new(0.0, -3.0, 10.0, 23.0)
    );
    assert_eq!(
        ROOM.expand(Vec2::new(-4.0, 30.0)),
        Rect::new(-4.0, 0.0, 14.0, 30.0)
    );
}

#[test]
fn cells_come_row_by_row() {
    let cells: Vec<_> = CellRect::new(4, 7, 2, 2).cells().collect();
    let expected = [(4, 7), (5, 7), (4, 8), (5, 8)].map(|(x, y)| Cell::new(x, y));
    assert_eq!(cells, expected);
}

#[test]
fn the_sums_of_a_rect_of_cells_wrap() {
    let far = CellRect::new(i32::MAX, i32::MAX, 2, 2);
    let end = i32::MIN + 1;
    assert_eq!(
        (far.end(), far.grow(1).size),
        (Cell::new(end, end), Cell::new(4, 4))
    );
    assert!(!far.has_cell(far.position));
    let near = CellRect::new(i32::MIN, i32::MIN, i32::MAX, i32::MAX).grow(1);
    let most = Cell::new(i32::MAX, i32::MAX);
    assert_eq!(
        (near.position, near.size),
        (most, Cell::new(i32::MIN + 1, i32::MIN + 1))
    );
    let city = CellRect::new(0, 0, 10, 10);
    assert!(city.encloses(CellRect::new(1, 1, i32::MAX, 1)));
    let most = Cell::new(i32::MAX, i32::MIN);
    assert_eq!(most + most, Cell::new(-2, 0));
    assert_eq!(most - Cell::new(-1, 1), Cell::new(i32::MIN, i32::MAX));
    assert_eq!(-most, Cell::new(i32::MIN + 1, i32::MIN));
    assert_eq!(most * 2, Cell::new(-2, 0));
    assert_eq!(most * most, Cell::new(1, 0));
}
