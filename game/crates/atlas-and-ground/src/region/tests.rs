//! The rules of `region.rs`, on tiles that are not 32 px, since on tiles of 32 px a region that laid its tiles without
//! asking would look the same.

use super::*;
use crate::fakes::Sheet;
use rows::ground_tiles as tiles;

#[test]
fn an_edge_lies_on_its_line_with_its_floor_beside_it() {
    let square = Vec2::new(32.0, 32.0);
    let sheet = Sheet::new([(tiles::PRECINCT, 0, square), (tiles::BULKHEAD, 0, square)]);
    let mut region = Region::default();
    let rect = Rect::new(0.0, 0.0, 44.0, 48.0);
    region.lay(rect, tiles::BULKHEAD, 0, Vec2::ZERO, &sheet);
    let (wall, floor): (Vec<&Piece>, Vec<&Piece>) = region
        .pieces
        .iter()
        .partition(|piece| sheet.what(piece.picture).0 == tiles::BULKHEAD);
    assert!(wall.iter().all(|piece| piece.on.end().y == 48.0));
    assert_eq!(
        wall.iter().map(|piece| piece.on.area()).sum::<f64>(),
        44.0 * 32.0
    );
    assert_eq!(
        floor.iter().map(|piece| piece.on.area()).sum::<f64>(),
        44.0 * 16.0
    );
    assert!(
        region
            .pieces
            .iter()
            .all(|piece| piece.part.size == piece.on.size)
    );
}

#[test]
fn a_tile_of_grass_is_one_whole_picture_on_its_middle_over_the_plain_grass() {
    let square = Vec2::new(32.0, 32.0);
    let sheet = Sheet::new([(tiles::GRASS, 0, square), (tiles::GRASS, 3, square)]);
    let mut region = Region::default();
    let rect = Rect::new(40.0, 36.0, 44.0, 48.0);
    region.lay(rect, tiles::GRASS, 3, Vec2::ZERO, &sheet);
    let last = region.pieces.last().expect("it is laid");
    assert_eq!(sheet.what(last.picture), (tiles::GRASS, 3));
    assert_eq!(last.on, Rect::new(46.0, 44.0, 32.0, 32.0));
    assert!(region.pieces.len() > 1);
}
