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
fn a_fences_rail_is_laid_after_the_grass_under_it() {
    for fence in [tiles::FENCE, tiles::FENCE_EAST] {
        let sheet = Sheet::new([
            (tiles::GRASS, 0, Vec2::new(32.0, 32.0)),
            (fence, 0, Vec2::new(32.0, 320.0)),
        ]);
        let mut region = Region::default();
        let rect = Rect::new(0.0, 0.0, 44.0, 48.0);
        region.lay(rect, fence, 0, Vec2::ZERO, &sheet);
        let mut laid: Vec<i64> = region
            .pieces
            .iter()
            .map(|piece| sheet.what(piece.picture).0)
            .collect();
        laid.dedup();
        assert_eq!(laid, [tiles::GRASS, fence]);
    }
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

/// The widths and heights of the tiles of the region below: a street running up is wider than a block's tile across it
/// and a street running across is deeper, so each is a pattern of 32 to 48 px.
const COLUMNS: [f64; 8] = [40.0, 40.0, 44.0, 40.0, 44.0, 40.0, 40.0, 32.0];
const ROWS: [f64; 7] = [36.0, 36.0, 48.0, 48.0, 36.0, 36.0, 32.0];

/// The rectangle of tile `(x, y)` of that grid.
fn tile_at(x: usize, y: usize) -> Rect {
    let start = |sizes: &[f64], to: usize| sizes[..to].iter().sum::<f64>();
    Rect::new(start(&COLUMNS, x), start(&ROWS, y), COLUMNS[x], ROWS[y])
}

/// Six pictures of one tile each, the floors, the edges and grass.
fn a_sheet() -> Sheet {
    let square = Vec2::new(32.0, 32.0);
    Sheet::new(
        [
            tiles::SIDEWALK,
            tiles::ROAD,
            tiles::PRECINCT,
            tiles::GRASS,
            tiles::BULKHEAD,
            tiles::FENCE,
        ]
        .map(|source| (source, 0, square)),
    )
}

/// The pieces of `region` whose picture is of `source`.
fn pieces_of<'a>(region: &'a Region, sheet: &Sheet, source: i64) -> Vec<&'a Piece> {
    region
        .pieces
        .iter()
        .filter(|piece| sheet.what(piece.picture).0 == source)
        .collect()
}

/// Every kind of ground in turn, over the whole grid, each tile laid from the world's own places.
fn a_street_of_every_kind(sheet: &Sheet) -> (Region, Vec<Rect>) {
    let kinds = [
        tiles::SIDEWALK,
        tiles::SIDEWALK_KERB_E,
        tiles::ROAD,
        tiles::BULKHEAD,
        tiles::GRASS,
        tiles::ROAD_CRACKED_BROKEN_A,
        tiles::FENCE,
    ];
    let mut region = Region::default();
    let mut over_their_floor = Vec::new();
    for y in 0..ROWS.len() {
        for x in 0..COLUMNS.len() {
            let source = kinds[(x + 3 * y) % kinds.len()];
            if matches!(source, tiles::GRASS | tiles::FENCE) {
                over_their_floor.push(tile_at(x, y));
            }
            region.lay(tile_at(x, y), source, 0, Vec2::ZERO, sheet);
        }
    }
    (region, over_their_floor)
}

#[test]
fn a_tile_that_is_its_pictures_size_is_one_piece_whatever_its_kind() {
    let sheet = a_sheet();
    let mut region = Region::default();
    let rects: Vec<Rect> = [2.0, 3.0, 4.0]
        .map(|x| Rect::new(x * 32.0, 96.0, 32.0, 32.0))
        .to_vec();
    for (source, &rect) in [tiles::SIDEWALK, tiles::BULKHEAD, tiles::GRASS]
        .into_iter()
        .zip(&rects)
    {
        region.lay(rect, source, 0, Vec2::ZERO, &sheet);
    }
    let on: Vec<Rect> = region.pieces.iter().map(|piece| piece.on).collect();
    assert_eq!(on, rects);
}

#[test]
fn a_region_of_uneven_tiles_has_no_gap_and_lays_no_floor_twice() {
    let sheet = a_sheet();
    let (region, over_their_floor) = a_street_of_every_kind(&sheet);
    let (wide, deep) = (
        COLUMNS.iter().sum::<f64>() as usize,
        ROWS.iter().sum::<f64>() as usize,
    );
    let mut covered = vec![0u32; wide * deep];
    for piece in &region.pieces {
        let (from, to) = (piece.on.position, piece.on.end());
        assert!(from.x >= 0.0 && from.y >= 0.0 && to.x() <= wide as f64 && to.y() <= deep as f64);
        for y in from.y() as usize..to.y() as usize {
            for x in from.x() as usize..to.x() as usize {
                covered[y * wide + x] += 1;
            }
        }
    }
    assert!(over_their_floor.len() > 1);
    for y in 0..deep {
        for x in 0..wide {
            let count = covered[y * wide + x];
            // A tile of grass and a fence lie over their floor, so under one a px is covered twice.
            let place = Vec2::new(x as f64, y as f64);
            let most = if over_their_floor.iter().any(|tile| tile.has_point(place)) {
                2
            } else {
                1
            };
            assert!((1..=most).contains(&count), "({x}, {y}): {count}");
        }
    }
}

#[test]
fn the_pieces_are_unscaled_and_a_floor_runs_on_over_a_tiles_line() {
    let sheet = a_sheet();
    let mut region = Region::default();
    for x in 0..COLUMNS.len() {
        region.lay(tile_at(x, 2), tiles::SIDEWALK, 0, Vec2::ZERO, &sheet);
    }
    assert!(!region.pieces.is_empty());
    for piece in &region.pieces {
        assert_eq!(piece.part.size, piece.on.size, "{piece:?}");
        // A part is drawn from where the world's own 32 px repeat would have it, never from past the picture's edge.
        assert_eq!(
            f64::from(piece.part.position.x),
            piece.on.position.x() % 32.0
        );
        assert!(
            Rect::new(0.0, 0.0, 32.0, 32.0).encloses(piece.part),
            "{piece:?}"
        );
    }
}

#[test]
fn a_fence_stands_on_the_west_side_of_its_tile_with_the_grass_beside_it() {
    let sheet = a_sheet();
    let mut region = Region::default();
    let tile = tile_at(4, 3);
    region.lay(tile, tiles::FENCE, 0, Vec2::ZERO, &sheet);
    let fence = pieces_of(&region, &sheet, tiles::FENCE);
    assert!(!fence.is_empty());
    assert!(
        fence
            .iter()
            .all(|piece| piece.on.position.x == tile.position.x)
    );
    assert!(!pieces_of(&region, &sheet, tiles::GRASS).is_empty());
}

#[test]
fn what_lies_over_a_tile_is_drawn_after_its_floor_from_its_own_place_in_its_picture() {
    let sheet = a_sheet();
    let mut region = Region::default();
    region.lay(tile_at(1, 1), tiles::SIDEWALK, 0, Vec2::ZERO, &sheet);
    let on = Rect::new(50.0, 40.0, 10.0, 8.0);
    region.put(tiles::ROAD, on, Vec2::new(44.0, 40.0), &sheet);
    let last = region.pieces.last().expect("it is laid");
    assert_eq!(sheet.what(last.picture).0, tiles::ROAD);
    assert_eq!(last.on, on);
    assert_eq!(last.part.position, Vec2::new(6.0, 0.0));
}

#[test]
fn past_the_origin_a_floors_picture_counts_from_the_repeat_before_it() {
    let sheet = a_sheet();
    let mut region = Region::default();
    region.lay(
        Rect::new(-8.0, -1.0, 8.0, 1.0),
        tiles::SIDEWALK,
        0,
        Vec2::ZERO,
        &sheet,
    );
    let parts: Vec<Rect> = region.pieces.iter().map(|piece| piece.part).collect();
    assert_eq!(parts, [Rect::new(24.0, 31.0, 8.0, 1.0)]);
}

/// The floor of one picture of 64 px, and the floor under the sea wall.
fn large_floors() -> Sheet {
    let square = Vec2::new(64.0, 64.0);
    let strip = Vec2::new(32.0, 32.0);
    Sheet::new([
        (tiles::SIDEWALK, 0, square),
        (tiles::PRECINCT, 0, square),
        (tiles::BULKHEAD, 0, strip),
        (tiles::GRASS, 0, strip),
        (tiles::FENCE, 0, strip),
    ])
}

fn parts_of(region: &Region, sheet: &Sheet, source: i64) -> Vec<(Rect, Rect)> {
    region
        .pieces
        .iter()
        .filter(|piece| sheet.what(piece.picture).0 == source)
        .map(|piece| (piece.part, piece.on))
        .collect()
}

#[test]
fn a_floor_repeats_from_the_place_it_is_laid_from_also_where_the_tile_is_the_pictures_size() {
    let sheet = large_floors();
    let mut region = Region::default();
    let rect = Rect::new(0.0, 0.0, 64.0, 64.0);
    region.lay(rect, tiles::SIDEWALK, 0, Vec2::new(32.0, 0.0), &sheet);
    assert_eq!(
        parts_of(&region, &sheet, tiles::SIDEWALK),
        [
            (
                Rect::new(32.0, 0.0, 32.0, 64.0),
                Rect::new(0.0, 0.0, 32.0, 64.0)
            ),
            (
                Rect::new(0.0, 0.0, 32.0, 64.0),
                Rect::new(32.0, 0.0, 32.0, 64.0)
            ),
        ]
    );
}

/// The floor beside the sea wall repeats by its place in the world, not by the tile's.
#[test]
fn the_floor_beside_an_edge_counts_from_the_citys_corner() {
    let sheet = large_floors();
    let mut region = Region::default();
    let rect = Rect::new(96.0, 100.0, 32.0, 48.0);
    region.lay(rect, tiles::BULKHEAD, 0, Vec2::ZERO, &sheet);
    assert_eq!(
        parts_of(&region, &sheet, tiles::PRECINCT),
        [(
            Rect::new(32.0, 36.0, 32.0, 16.0),
            Rect::new(96.0, 100.0, 32.0, 16.0)
        )]
    );
    assert_eq!(
        parts_of(&region, &sheet, tiles::BULKHEAD),
        [(
            Rect::new(0.0, 0.0, 32.0, 32.0),
            Rect::new(96.0, 116.0, 32.0, 32.0)
        )]
    );
}

#[test]
fn a_fence_has_its_grass_once_under_the_whole_of_its_tile() {
    let sheet = large_floors();
    let mut region = Region::default();
    let rect = Rect::new(0.0, 0.0, 44.0, 32.0);
    region.lay(rect, tiles::FENCE, 0, Vec2::ZERO, &sheet);
    let under: f64 = parts_of(&region, &sheet, tiles::GRASS)
        .iter()
        .map(|(_, on)| on.area())
        .sum();
    assert_eq!(under, rect.area());
    assert_eq!(
        parts_of(&region, &sheet, tiles::FENCE),
        [(
            Rect::new(0.0, 0.0, 32.0, 32.0),
            Rect::new(0.0, 0.0, 32.0, 32.0)
        )]
    );
}

/// A tile of grass lies on the middle of its tile and is cut to it: a tile 28 px deep shows the grass without its two
/// outer rows.
#[test]
fn a_tile_of_grass_is_cut_to_a_tile_smaller_than_itself() {
    let sheet = large_floors();
    let mut region = Region::default();
    let rect = Rect::new(200.0, 100.0, 40.0, 28.0);
    region.lay(rect, tiles::GRASS, 0, Vec2::ZERO, &sheet);
    let grass = parts_of(&region, &sheet, tiles::GRASS);
    assert_eq!(
        grass.last(),
        Some(&(
            Rect::new(0.0, 2.0, 32.0, 28.0),
            Rect::new(204.0, 100.0, 32.0, 28.0)
        ))
    );
}

#[test]
fn a_number_with_no_row_is_laid_as_nothing_and_asked_of_the_table_for_the_log() {
    let sheet = large_floors();
    let mut region = Region::default();
    region.lay(Rect::new(0.0, 0.0, 32.0, 32.0), 999, 3, Vec2::ZERO, &sheet);
    assert!(region.pieces.is_empty());
    assert_eq!(*sheet.asked.borrow(), [(999, 3)]);
}
