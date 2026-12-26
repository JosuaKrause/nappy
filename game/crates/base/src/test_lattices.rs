//! **The street lattices the tests stand their ground on**: the game's own, ones counted in tiles, and ones whose
//! two directions differ, since an answer taken from the wrong direction is right on a lattice whose directions are
//! alike and wrong on these. A helper of the tests, not a suite. Replaces `tests/lattices.gd`.

use crate::{Cell, CitySizes, OrderedMap, StreetLattice, StreetSizes, tuning};

/// The lattice the game lays its cities out on.
pub fn game() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// The streets and blocks of a run started on other sizes, `asked` in the words of the flags.
pub fn asked_for(asked: &[(&str, &str)]) -> StreetLattice {
    let asked: OrderedMap<String, String> = asked
        .iter()
        .map(|(setting, said)| ((*setting).to_owned(), (*said).to_owned()))
        .collect();
    StreetLattice::new(&CitySizes::read(&asked), None)
}

/// Square blocks and streets counted in tiles: a block's side, one sidewalk, the road of a street running across the
/// screen and of one running up it, and then the px of a sidewalk and a road of each, `0` where its tiles are 32 px.
/// A building has as many rows as the block holds twice with an alley between, the game's at the most.
#[expect(
    clippy::too_many_arguments,
    reason = "a lattice is these eight numbers, and a test reads them in this order"
)]
fn of(
    block: i64,
    sidewalk: i64,
    road_across: i64,
    road_up: i64,
    sidewalk_px_across: i64,
    road_px_across: i64,
    sidewalk_px_up: i64,
    road_px_up: i64,
) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let rows = game
        .house_rows()
        .min((block - tuning::ALLEY_WIDTH_TILES) / 4 * 2);
    let street = |road: i64, sidewalk_px: i64, road_px: i64| {
        let px = |asked: i64, tiles: i64| if asked != 0 { asked } else { tiles * 32 };
        StreetSizes::new(px(sidewalk_px, sidewalk), px(road_px, road), sidewalk, road)
    };
    let sizes = CitySizes::new(
        Cell::ONE * block as i32,
        Cell::ONE * 32,
        &street(road_up, sidewalk_px_up, road_px_up),
        &street(road_across, sidewalk_px_across, road_px_across),
        rows,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

/// Streets seven tiles wide up the screen and six across it, on blocks of `block` tiles with sidewalks of
/// `sidewalk`: the road is what is left between them.
pub fn seven_up_six_across(block: i64, sidewalk: i64) -> StreetLattice {
    of(
        block,
        sidewalk,
        6 - 2 * sidewalk,
        7 - 2 * sidewalk,
        0,
        0,
        0,
        0,
    )
}

/// Every tile 32 px a side, so a sidewalk and a road of two tiles are 64 px each, on blocks of eight tiles.
pub fn square_tiles() -> StreetLattice {
    of(8, 2, 2, 2, 0, 0, 0, 0)
}

/// **The widths the player chose by eye** (inbox #2425 and #2427 in speckled-marmot; inbox #2434 in bouncy-llama):
/// sidewalks of 80 px and a road of 128 running up the screen, 72 and 96 across it, on blocks of ten tiles. Their
/// tiles across are 40 40, 44 40 44, 40 40 and 36 36, 48 48, 36 36, so a reader that takes a tile across a street
/// for 32 px is wrong here.
pub fn the_players_streets() -> StreetLattice {
    of(10, 2, 2, 3, 72, 96, 80, 128)
}
