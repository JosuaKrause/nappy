//! Which tiles lie in the shade of houses, on made-up lots.

use super::{tiles_in, tiles_round};
use base::{Cell, CellRect};

fn cells(of: &[(i32, i32)]) -> Vec<Cell> {
    of.iter().map(|(x, y)| Cell::new(*x, *y)).collect()
}

fn in_order(mut of: Vec<Cell>) -> Vec<Cell> {
    of.sort_by_key(|cell| (cell.y, cell.x));
    of
}

/// The light stands to the north-east: a house two tiles wide and deep shades one tile round its west and south, and the last
/// one to the east only by half.
#[test]
fn a_house_shades_one_tile_to_its_west_and_its_south() {
    let tiles = tiles_round(&[CellRect::new(5, 5, 2, 2)]);
    assert_eq!(in_order(tiles.full), cells(&[(4, 6), (4, 7), (5, 7)]));
    assert_eq!(tiles.triangles, cells(&[(6, 7)]));
}

#[test]
fn two_houses_with_one_edge_shade_as_one() {
    let two = [CellRect::new(5, 5, 2, 2), CellRect::new(7, 5, 2, 2)];
    let (two, one) = (tiles_round(&two), tiles_round(&[CellRect::new(5, 5, 4, 2)]));
    assert_eq!(in_order(two.full), in_order(one.full));
    assert_eq!(two.triangles, one.triangles);
}

/// A house beside a square shades tiles of it, and the squares together have what the whole ground has.
#[test]
fn a_square_has_the_shade_of_the_house_beside_it() {
    let lots = [CellRect::new(5, 5, 2, 2)];
    let west = tiles_in(&lots, CellRect::new(0, 0, 5, 16));
    let east = tiles_in(&lots, CellRect::new(5, 0, 11, 16));
    assert_eq!(in_order(west.full), cells(&[(4, 6), (4, 7)]));
    assert_eq!(in_order(east.full), cells(&[(5, 7)]));
    assert_eq!(east.triangles, cells(&[(6, 7)]));
}
