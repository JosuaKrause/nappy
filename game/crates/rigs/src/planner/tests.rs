use super::*;

#[test]
fn the_search_round_a_tile_takes_the_straight_ones_first() {
    let ring = ring_nearest_first(1);
    let straight = [
        Cell::new(0, -1),
        Cell::new(-1, 0),
        Cell::new(1, 0),
        Cell::new(0, 1),
    ];
    assert_eq!(ring[..4], straight);
    assert_eq!(ring.len(), 8);
    assert_eq!(ring_nearest_first(2).len(), 16);
}

#[test]
fn a_point_on_the_edge_of_a_shut_circle_is_in_it() {
    let circles = [(Vec2::new(10.0, 0.0), 5.0)];
    assert!(is_within_any(Vec2::new(15.0, 0.0), &circles));
    assert!(!is_within_any(Vec2::new(15.1, 0.0), &circles));
    assert!(!is_within_any(Vec2::ZERO, &[]));
}
