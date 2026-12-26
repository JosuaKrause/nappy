use super::*;

#[test]
fn a_way_is_told_clockwise_from_up_the_screen() {
    assert_eq!(compass(Vec2::new(0.0, -1.0)), "0°");
    assert_eq!(compass(Vec2::new(1.0, 0.0)), "90°");
    assert_eq!(compass(Vec2::new(-1.0, 0.0)), "270°");
    assert_eq!(compass(Vec2::new(0.001, 0.001)), "nowhere");
    assert_eq!(purpose(BlockPurpose::QuietSquare), "quiet_square");
    assert_eq!(tile_type(TileType::Road), "road");
    assert_eq!(tile(Cell::new(3, -9)), "(3,-9)");
}

#[test]
fn the_lines_are_taken_once() {
    let mut trace = RunTrace::new();
    trace.note("kind", "first".to_string());
    assert_eq!(trace.take().len(), 1);
    assert!(trace.take().is_empty());
}
