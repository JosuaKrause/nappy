use super::*;
use crate::Vec2;

#[test]
fn a_tile_off_the_map_is_in_the_square_before_the_first() {
    assert_eq!(key_for(Cell::new(7, 8)), Cell::new(0, 1));
    assert_eq!(key_for(Cell::new(-1, -8)), Cell::new(-1, -1));
    let square = bounds(Cell::new(1, -1), &TileGrid::even());
    assert_eq!(
        square,
        Rect::at(Vec2::new(256.0, -256.0), Vec2::new(256.0, 256.0))
    );
}
