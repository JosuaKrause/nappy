//! Where the main road and the precincts are, decided before a tile is laid.

use crate::{CityPins, FAULT, home::home_block};
use base::hash::hash_text;
use base::{CellRect, Random, RunTrace, StreetLattice, tuning};
use facts::{CityDraft, CityMap, CrowdLanes, PrecinctSpan, TutorialGround};

/// How many corridors the main road keeps clear of either edge of the city: both halves have to be worth being in, and with
/// two the whole traffic of the main road runs through junctions that have nowhere to spread to.
const CLEAR_OF_THE_EDGE: i64 = 3;

/// How often a place for the inland precinct is drawn before the city goes without.
const INLAND_ATTEMPTS: usize = 24;

/// Lays the main road, the ground of the tutorial and the two precincts.
///
/// They are drawn from a stream of their own, so that they move nothing else a seed decides. The tutorial's ground comes
/// after the main road and before all else, so that whatever is placed for good can keep off it.
pub(crate) fn assign(
    city: &mut CityDraft,
    lays_the_tutorial: bool,
    pins: &CityPins,
    trace: &mut RunTrace,
) {
    let seed = city.laid().city_seed();
    let mut draws = Random::new(hash_text(&format!("street:{seed}")));
    let corridors = CrowdLanes::corridor_count(tuning::CITY_BLOCKS.x.into());
    let drawn = draws.randi_range(CLEAR_OF_THE_EDGE, corridors - 1 - CLEAR_OF_THE_EDGE);
    city.lay_main_road(pins.main_road.unwrap_or(drawn));
    if lays_the_tutorial {
        let map = city.laid();
        let ground =
            TutorialGround::for_city(map.main_road_corridor(), seed, home_block(), map.lattice());
        city.lay_tutorial(ground);
    }
    place_the_precincts(city, &mut draws, trace);
    if let Some(precincts) = &pins.precincts {
        city.clear_precincts();
        for span in precincts {
            city.add_precinct(*span);
        }
    }
    city.index_posts();
}

/// The two precincts: one at the shore, which is the southern edge street with buildings on one side only, and one inland
/// on either axis. Each is a stretch of a few blocks, which makes it a place and not a kind of street.
///
/// Neither lies across the main road, where its paving would make a dead end for the cars; one may end there, since that
/// junction keeps the main road's carriageway.
fn place_the_precincts(city: &mut CityDraft, draws: &mut Random, trace: &mut RunTrace) {
    city.clear_precincts();
    let length = tuning::PRECINCT_BLOCKS;
    let blocks = tuning::CITY_BLOCKS;
    let main_road = city.laid().main_road_corridor();
    let span_from = |runs_up: bool, corridor: i64, from_block: i64| PrecinctSpan {
        runs_up,
        corridor,
        from_block,
        to_block: from_block + length - 1,
    };

    let shore = CrowdLanes::corridor_count(blocks.y.into()) - 1;
    let mut along = draws.randi_range(0, i64::from(blocks.x) - length);
    // One that lies across the main road is moved to the nearer side of it and not drawn again, so that the draws of the
    // inland one are what they were.
    if span_from(false, shore, along).lies_across(main_road) {
        let before = main_road - length;
        along = if along - before < main_road - along {
            before
        } else {
            main_road
        };
    }
    city.add_precinct(span_from(false, shore, along));

    // Never the main road and never beside it, since a car that turns off it needs the next street to be one; and never an
    // edge of the city.
    for _ in 0..INLAND_ATTEMPTS {
        let runs_up = draws.randf() < 0.5;
        let (beside, over) = if runs_up {
            (blocks.x, blocks.y)
        } else {
            (blocks.y, blocks.x)
        };
        let corridor = draws.randi_range(1, CrowdLanes::corridor_count(beside.into()) - 2);
        if runs_up && (corridor - main_road).abs() <= 1 {
            continue;
        }
        let from_block = draws.randi_range(0, i64::from(over) - length);
        let span = span_from(runs_up, corridor, from_block);
        if span.lies_across(main_road) || paves_the_tutorial(city.laid(), span) {
            continue;
        }
        city.add_precinct(span);
        return;
    }
    let told = format!(
        "no inland precinct span found in {INLAND_ATTEMPTS} attempts for seed {}; city has one precinct",
        city.laid().city_seed()
    );
    trace.note(FAULT, told);
}

/// Whether the paving of `span`, with its reach into the crossing at each end, touches ground the tutorial keeps: its row
/// of posts would stand in the way of the lessons all run.
fn paves_the_tutorial(map: &CityMap, span: PrecinctSpan) -> bool {
    let Some(ground) = map.tutorial_ground() else {
        return false;
    };
    let crossing = map.lattice().box_size();
    let paving = precinct_rect(span, map.lattice());
    let reach = if span.runs_up {
        paving.grow_individual(0, crossing.y, 0, crossing.y)
    } else {
        paving.grow_individual(crossing.x, 0, crossing.x, 0)
    };
    ground
        .paving_kept_off()
        .into_iter()
        .any(|kept| kept.intersects(reach))
}

/// The tiles a precinct owns: the whole width of its street along the blocks it covers, without what it paves of the
/// crossings at its ends.
pub(crate) fn precinct_rect(span: PrecinctSpan, lattice: &StreetLattice) -> CellRect {
    let street = lattice.streets(span.runs_up);
    let crossing = lattice.cross_streets(span.runs_up);
    let first = crossing.end_of(span.from_block) as i32;
    let long = crossing.start_of(span.to_block + 1) as i32 - first;
    let (band, wide) = (street.start_of(span.corridor) as i32, street.width() as i32);
    if span.runs_up {
        CellRect::new(band, first, wide, long)
    } else {
        CellRect::new(first, band, long, wide)
    }
}

/// Whether any of the tiles `footprint` is a precinct's own paving, which nothing that takes ground for itself may cover: a
/// large building's mass and the streets a zone takes. It is asked before the footprint is taken.
pub(crate) fn touches_a_precinct(map: &CityMap, footprint: CellRect) -> bool {
    map.precinct_stretches()
        .iter()
        .any(|span| precinct_rect(*span, map.lattice()).intersects(footprint))
}

#[cfg(test)]
mod tests;
