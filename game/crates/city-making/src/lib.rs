//! A city for a seed: the streets, what every block is and becomes, the parks, the home, and what stands in the streets for good.
//!
//! Replaces `src/city/city_generator.gd` and `src/city/street_layout.gd`.
//!
//! **The order of the random draws is the city.** Everything here draws from one stream begun by the seed, but for what
//! has a stream of its own so that it moves nothing else (the main road and the precincts, a square's monument, the
//! regions, the park with the swing). A draw whose answer is thrown away is drawn all the same.
//!
//! **The street lattice is cut in two places only**: a calm zone takes the streets between its own blocks, and a dead end
//! or a large building takes one. Everything else is carved inside a block, so the grid she learns is the grid. A full
//! lattice cannot be cut in two by any single street, and these two cuts take that away, so what is left is searched for
//! ways instead, and a city that fails is given up for the next seed's ([`generate`]).
//!
//! **What is chosen is checked before it is taken and never mended afterwards.** The one thing that is built first and asked
//! about then is the power station, and it is taken down whole where the answer is no.
//!
//! What only the parts of the routes and the regions can work out is asked of [`CityChecks`]. The street trees and the lamps
//! are laid by the root, on the city this gives back.

mod arcs;
mod blocks;
mod calm_ground;
mod hard_blockers;
mod home;
mod pieces;
mod pins;
mod power_station;
mod purposes;
mod shuffle;
mod street_kinds;
mod street_layout;
mod validation;
mod zones;

pub use calm_ground::OPEN_CALM;
pub use pins::{CityPins, PinnedDeadEnd, PinnedLot, PinnedStation};
pub use purposes::BUILT_TARGETS;
pub use validation::validation_problems;

use base::hash::hash_text;
use base::{
    BlockPurpose, Cell, CellRect, OrderedMap, OrderedSet, Random, RunTrace, StreetId, StreetLattice,
};
use facts::CityDraft;
use ports::CityChecks;

/// How many seeds are tried before a city that fails a guarantee is taken as it is.
const MAX_ATTEMPTS: i64 = 64;

/// The kind of the lines in the log that say what the old game printed as an error or a warning and went on after.
pub const FAULT: &str = "fault";

/// Tiles or blocks, and streets, in the order they came.
type CellSet = OrderedSet<Cell>;
type StreetSet = OrderedSet<StreetId>;

/// What each lot starts as, by the block that anchors it, in the order it was decided, which the arcs are drawn in.
type Purposes = OrderedMap<Cell, BlockPurpose>;

/// The rects of building that the holes of each block leave, by the block that anchors the lot.
type Pieces = OrderedMap<Cell, Vec<CellRect>>;

/// The city of `seed` on `lattice`, or of the first seed after it whose city keeps every guarantee. Where none of the seeds
/// that are tried does, the last one's, and `trace` is told.
///
/// It has no street trees and no lamps yet: the root lays them and finishes it (`ports::CityChecks` says why).
pub fn generate(
    seed: i64,
    lattice: &StreetLattice,
    checks: &dyn CityChecks,
    trace: &mut RunTrace,
) -> CityDraft {
    let mut attempt = 0;
    loop {
        // A seed wraps round past the largest number, as the old game's whole numbers do.
        let city = attempt_at(seed.wrapping_add(attempt), lattice, None, checks, trace);
        let Some(why) = validation::first_problem(city.so_far(), checks) else {
            return city;
        };
        attempt += 1;
        if attempt == MAX_ATTEMPTS {
            let told =
                format!("CityGenerator: no seed near {seed} satisfied every guarantee ({why})");
            trace.note(FAULT, told);
            return city;
        }
    }
}

/// The city of `seed` with the choices an authored scene pins, whatever guarantee it breaks: the scene's builder asks
/// [`validation_problems`] itself. What could not be pinned as asked is among the city's diagnostics.
///
/// It lays no tutorial, since a scene walks none.
pub fn city_with_pins(
    seed: i64,
    lattice: &StreetLattice,
    pins: &CityPins,
    checks: &dyn CityChecks,
    trace: &mut RunTrace,
) -> CityDraft {
    attempt_at(seed, lattice, Some(pins), checks, trace)
}

fn attempt_at(
    seed: i64,
    lattice: &StreetLattice,
    pins: Option<&CityPins>,
    checks: &dyn CityChecks,
    trace: &mut RunTrace,
) -> CityDraft {
    let nothing_pinned = CityPins::default();
    let is_a_runs_city = pins.is_none();
    let pins = pins.unwrap_or(&nothing_pinned);

    let mut draws = Random::new(seed);
    let mut city = CityDraft::new(lattice, lattice.ground_rule());
    city.generated_from(seed);
    street_kinds::assign(&mut city, is_a_runs_city, pins, trace);
    street_layout::lay(&mut city);
    let mut purposes = purposes::assign(&mut city, &mut draws, pins);
    let mut pieces = blocks::build(&mut city, &purposes, &mut draws, pins);
    // Again, now that the blocks are built: a square's monument stands among the posts, on a footing that is carved only
    // with its block.
    city.index_posts();
    home::place(&mut city, &mut pieces);
    arcs::plan(&mut city, &purposes, &mut draws);
    arcs::plan_the_swing_park(&mut city);
    city.repaint();
    // After the repaint, which says where the calm is that nothing here may cut off. No later day undoes it, since a day
    // paints no street.
    hard_blockers::place(
        &mut city,
        &mut purposes,
        &mut pieces,
        &mut draws,
        pins,
        checks,
    );
    // After those, since no region grows across a street that is built over.
    assign_regions(&mut city, checks);
    for (block, cut) in pieces.iter() {
        let least = pieces::least_rows_in(city.laid(), *block);
        city.add_building_lots(&pieces::without_shallow_pieces(cut, least));
    }
    city
}

/// Which region each junction is in. The regions have a stream of their own, so they move nothing else.
fn assign_regions(city: &mut CityDraft, checks: &dyn CityChecks) {
    let mut draws = Random::new(hash_text(&format!("regions:{}", city.laid().city_seed())));
    checks.assign_regions(city, &mut draws);
}

#[cfg(test)]
mod tests;
