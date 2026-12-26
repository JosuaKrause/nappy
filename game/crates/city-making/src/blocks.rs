//! What is cut into each block: parks, courts with their archways, plazas, alleys, and the monument of a square.

use crate::calm_ground::OPEN_CALM;
use crate::home::home_block;
use crate::pieces::{COURTYARD_SIZE_TILES, rows_beside_a_court, subtract};
use crate::{CityPins, Pieces, Purposes};
use base::hash::hash_text;
use base::{BlockPurpose, Cell, CellRect, CitySizes, Random, TileType, tuning};
use facts::{BlockLayout, CityDraft, CityMap, Monument, ParkLayout};

/// How many tiles a side the plaza of a commercial block has.
const SQUARE_SIZE_TILES: i32 = 4;

/// How many tiles a side the footing of a statue or a fountain has.
const MONUMENT_FOOTING_TILES: i32 = 2;

/// The least an archway may be wide, in px: her body, and 2 px on each side to push the pram through.
const LEAST_ARCHWAY_PX: f64 = 2.0 * tuning::PLAYER_BODY_RADIUS + 4.0;

/// How likely an alley runs through a block. A commercial block has a plaza already, and an alley through a court would
/// open the one piece of calm that is hidden.
fn alley_chance(purpose: BlockPurpose) -> f64 {
    match purpose {
        BlockPurpose::Residential => 0.25,
        BlockPurpose::Industrial => 0.5,
        BlockPurpose::Commercial
        | BlockPurpose::Civic
        | BlockPurpose::Courtyard
        | BlockPurpose::Park
        | BlockPurpose::Forest
        | BlockPurpose::QuietSquare
        | BlockPurpose::BigBuilding
        | BlockPurpose::Requisitioned
        | BlockPurpose::BoardedUp
        | BlockPurpose::BurntOut => 0.0,
    }
}

/// Carves every lot, by row, and gives back the rects of building it leaves. Each hole is recorded as well as painted, since
/// a later day paints it anew and draws nothing.
pub(crate) fn build(
    city: &mut CityDraft,
    purposes: &Purposes,
    draws: &mut Random,
    pins: &CityPins,
) -> Pieces {
    let mut pieces = Pieces::new();
    for block in CellRect::at(Cell::ZERO, tuning::CITY_BLOCKS).cells() {
        let Some(purpose) = purposes.get(&block) else {
            continue;
        };
        // The last pin of a block is the one that counts.
        let pin = pins.layouts.iter().rfind(|(pinned, _)| *pinned == block);
        let cut = match pin {
            Some((_, seed)) => build_one(city, block, *purpose, &mut Random::new(*seed)),
            None => build_one(city, block, *purpose, draws),
        };
        pieces.insert(block, cut);
    }
    pieces
}

/// Carves the lot anchored at `block`: all of it, with the streets between its blocks where it has several, so that a zone
/// is a big park and no special case.
fn build_one(
    city: &mut CityDraft,
    block: Cell,
    purpose: BlockPurpose,
    draws: &mut Random,
) -> Vec<CellRect> {
    let lot = city.laid().lot_rect(block);
    if OPEN_CALM.contains(&purpose) {
        open_up(city, block, purpose, lot, draws);
        return Vec::new();
    }
    city.fill_rect(lot, TileType::Building);
    let mut layout = BlockLayout::new();
    let mut pieces = vec![lot];
    if purpose == BlockPurpose::Courtyard {
        let one_block = lot.size.x <= city.laid().lattice().block_size().x;
        let (court, archways) = draw_a_court(city.laid(), lot, one_block, draws);
        layout.carve_open_ground(court);
        city.fill_rect(court, TileType::Courtyard);
        city.add_courtyard(court);
        pieces = subtract(&pieces, court);
        for archway in archways {
            layout.carve_passage(archway);
            city.fill_rect(archway, TileType::Alley);
            pieces = subtract(&pieces, archway);
        }
    }
    if purpose == BlockPurpose::Commercial {
        let plaza = draw_a_corner(lot, SQUARE_SIZE_TILES, draws);
        layout.carve_square(plaza);
        city.fill_rect(plaza, TileType::Square);
        city.add_square(plaza);
        pieces = subtract(&pieces, plaza);
    }
    // Nothing dangerous comes near her home, so no alley runs through its block. The draw is made all the same: without it
    // every block after hers would be another one.
    let wants_an_alley = draws.randf() < alley_chance(purpose);
    if wants_an_alley && block != home_block() {
        let alley = draw_an_alley(lot, city.laid().least_building_rows(), draws);
        layout.carve_alley(alley);
        city.fill_rect(alley, TileType::Alley);
        city.add_alley(alley);
        pieces = subtract(&pieces, alley);
    }
    city.carve_block(block, layout);
    pieces
}

/// Makes the whole lot calm ground: a park with a playground, a forest, or a square with a monument. Swings in a forest
/// would make it a park, and a square with them is not quiet.
fn open_up(
    city: &mut CityDraft,
    block: Cell,
    purpose: BlockPurpose,
    lot: CellRect,
    draws: &mut Random,
) {
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(lot);
    city.fill_rect(lot, CityMap::open_tile_for(purpose));
    city.carve_block(block, layout.clone());
    if purpose == BlockPurpose::Park {
        // The park itself says where its playground lies, beside a path. The two numbers are drawn all the same, so that
        // every block after this one is what it would be without the paths.
        draw_inside(lot, ParkLayout::SMALL, draws);
        let park = city.laid().park_layout(block);
        let playground = park.expect("the lot was just opened up").playground();
        layout.carve_playground(playground);
        city.fill_rect(playground, TileType::Playground);
        city.carve_block(block, layout);
    } else if purpose == BlockPurpose::QuietSquare
        && let Some((footing, monument)) = draw_the_monument(city.laid(), block, lot)
    {
        layout.carve_monument(footing, monument);
        city.carve_block(block, layout);
    }
}

// Courts and archways.

/// The court of a courtyard lot and the ways into it. The first archway's side is drawn; the others follow from it and
/// draw nothing, so that a city with one archway is the same city with two.
fn draw_a_court(
    map: &CityMap,
    lot: CellRect,
    one_block: bool,
    draws: &mut Random,
) -> (CellRect, Vec<CellRect>) {
    // An apartment complex is a mass of four blocks, in which the court of one block would be a light well.
    let size = if one_block {
        Cell::ONE * COURTYARD_SIZE_TILES as i32
    } else {
        map.lattice().block_size() + Cell::ONE * 2
    };
    let court = court_rect(lot, size, one_block, map.least_building_rows(), draws);
    let first = draws.randi_range(0, 3);
    let sizes = map.lattice().sizes();
    let archways = archway_sides(first, sizes.archways())
        .into_iter()
        .map(|side| archway_rect(lot, court, side, archway_tiles(sizes, side < 2)))
        .collect();
    (court, archways)
}

/// A court of `size` tiles, moved until it leaves the rows of building that `rows_beside_a_court()` says to its north and to
/// its south: those two are the cuts no other piece can take over, since each spans the lot. In an apartment complex it lies
/// a multiple of half of `least` from the north edge as well.
fn court_rect(
    lot: CellRect,
    size: Cell,
    one_block: bool,
    least: i64,
    draws: &mut Random,
) -> CellRect {
    let drawn = draw_inside(lot, size, draws);
    let keeps = rows_beside_a_court(least, lot.size.y.into(), size.y.into()) as i32;
    let first = lot.position.y + keeps;
    let last = first.max(lot.end().y - size.y - keeps);
    let mut y = drawn.position.y.max(first).min(last);
    if !one_block {
        y -= (y - lot.position.y) % (least as i32 / 2).max(1);
    }
    CellRect::at(Cell::new(drawn.position.x, y.max(first)), size)
}

/// The sides a court has its archways on: `first`, and for two the side across from it. 0 is north, 1 south, 2 west and
/// 3 east. The side across always has room, since the court keeps as many rows there.
fn archway_sides(first: i64, count: i64) -> Vec<i64> {
    let mut sides = vec![first];
    if count >= 2 {
        sides.push(first ^ 1);
    }
    sides
}

/// The way from the middle of a side of `court` to the edge of `lot`, `wide` tiles wide. Without one a court is a sealed
/// hole.
fn archway_rect(lot: CellRect, court: CellRect, side: i64, wide: i32) -> CellRect {
    let middle = court.center() - Cell::ONE * (wide - 1);
    let (from, end) = (lot.position, lot.end());
    let (court_from, court_end) = (court.position, court.end());
    match side {
        0 => CellRect::new(middle.x, from.y, wide, court_from.y - from.y),
        1 => CellRect::new(middle.x, court_end.y, wide, end.y - court_end.y),
        2 => CellRect::new(from.x, middle.y, court_from.x - from.x, wide),
        _ => CellRect::new(court_end.x, middle.y, end.x - court_end.x, wide),
    }
}

/// How many tiles wide an archway is that runs up the screen, or across it: one, and two where one is too narrow for the
/// pram.
fn archway_tiles(sizes: &CitySizes, runs_up: bool) -> i32 {
    let tile = if runs_up {
        sizes.tile().x
    } else {
        sizes.tile().y
    };
    if f64::from(tile) >= LEAST_ARCHWAY_PX {
        1
    } else {
        2
    }
}

// Plazas and alleys.

/// A rect of `size` tiles inside `lot`, not at its edge: two draws, the place across and then the one down.
fn draw_inside(lot: CellRect, size: Cell, draws: &mut Random) -> CellRect {
    let span = lot.size - size - Cell::ONE * 2;
    let x = draws.randi_range(1, span.x.max(1).into());
    let y = draws.randi_range(1, span.y.max(1).into());
    CellRect::at(lot.position + Cell::new(x as i32, y as i32), size)
}

/// A square of `size` tiles in one of the lot's corners, so that it is open to the streets on two sides.
fn draw_a_corner(lot: CellRect, size: i32, draws: &mut Random) -> CellRect {
    let is_east = draws.randf() < 0.5;
    let is_south = draws.randf() < 0.5;
    let x = if is_east {
        lot.end().x - size
    } else {
        lot.position.x
    };
    let y = if is_south {
        lot.end().y - size
    } else {
        lot.position.y
    };
    CellRect::new(x, y, size, size)
}

/// An alley through the whole lot, up or across, with two tiles of building at the least on each side of it, and `least` rows
/// where it runs across.
///
/// Its place is even: a route's cells are two tiles each, counted from the block's edge, and an alley over two of them would
/// be two connections wide.
fn draw_an_alley(lot: CellRect, least: i64, draws: &mut Random) -> CellRect {
    let wide = tuning::ALLEY_WIDTH_TILES;
    let (across, down) = (i64::from(lot.size.x), i64::from(lot.size.y));
    let offset = draw_even(2, (across - wide - 2).max(2), draws);
    let (from, wide_tiles) = (lot.position, wide as i32);
    if draws.randf() < 0.5 {
        return CellRect::new(from.x + offset as i32, from.y, wide_tiles, lot.size.y);
    }
    let mut row = offset.max(least).min((down - wide - least).max(least));
    row -= row % (least / 2).max(1);
    CellRect::new(from.x, from.y + row as i32, lot.size.x, wide_tiles)
}

/// An even number from `low` to `high`, both drawn in to an even one first. Where that leaves one number nothing is drawn.
fn draw_even(low: i64, high: i64, draws: &mut Random) -> i64 {
    let low = low + low % 2;
    let high = high - high % 2;
    if high <= low {
        return low;
    }
    low + draws.randi_range(0, (high - low) / 2) * 2
}

// Monuments.

/// The footing in the middle of the quiet square on `lot`, and whether a statue or a fountain stands on it. On a side of odd
/// length it stands half a tile before the middle.
///
/// Drawn from a stream of its own, so that it moves nothing else. None is raised that would cut the square in two or shut a
/// way in: no route runs over a square, so that is all it can take from a day.
fn draw_the_monument(map: &CityMap, block: Cell, lot: CellRect) -> Option<(CellRect, Monument)> {
    let side = Cell::ONE * MONUMENT_FOOTING_TILES;
    let footing = CellRect::at(lot.position + (lot.size - side) / 2, side);
    if !stays_crossable(map, lot, footing) {
        return None;
    }
    let seed = map.city_seed();
    let mut draws = Random::new(hash_text(&format!(
        "monument:{seed}:{}:{}",
        block.x, block.y
    )));
    let monument = if draws.randf() < 0.5 {
        Monument::Fountain
    } else {
        Monument::Statue
    };
    Some((footing, monument))
}

/// Whether `footing` keeps clear of the lot's edge, where every way in arrives, and leaves the rest of what can be walked
/// there in one piece.
fn stays_crossable(map: &CityMap, lot: CellRect, footing: CellRect) -> bool {
    if !lot.grow(-1).encloses(footing) {
        return false;
    }
    let mut open: Vec<bool> = lot
        .cells()
        .map(|tile| !footing.has_cell(tile) && map.is_walkable(tile))
        .collect();
    let to_reach = open.iter().filter(|is_open| **is_open).count();
    let Some(start) = open.iter().position(|is_open| *is_open) else {
        return false;
    };
    let wide = lot.size.x as usize;
    open[start] = false;
    let mut queue = vec![start];
    let mut head = 0;
    while let Some(&at) = queue.get(head) {
        head += 1;
        let x = at % wide;
        let beside = [
            (x > 0).then(|| at - 1),
            (x + 1 < wide).then_some(at + 1),
            at.checked_sub(wide),
            Some(at + wide),
        ];
        for next in beside.into_iter().flatten() {
            if open.get(next) == Some(&true) {
                open[next] = false;
                queue.push(next);
            }
        }
    }
    queue.len() == to_reach
}

#[cfg(test)]
mod tests;
