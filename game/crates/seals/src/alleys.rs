//! The mouths of the through-alleys no route reaches: a body at each end, on some alleys.

use crate::ground::SealGround;
use crate::pictures::{Candidate, Strength, pictures_for};
use base::{Cell, OrderedSet, Random, TileType};
use facts::plan::barriers::{alley_mouth_body_reach, alley_mouth_wall, sealed_draft};
use facts::{EventPlan, TutorialRoute};
use rows::sidewalk_filling::SidewalkFilling;
use rows::{BodySpec, DaySpec, EventCatalogue};

/// How often an alley no route reaches is sealed, on a day that seals not all of them.
const ALLEY_MOUTH_SEAL_CHANCE: f64 = 0.15;

pub(crate) fn seal(
    ground: SealGround<'_>,
    spec: &DaySpec,
    draws: &mut Random,
    skip: &OrderedSet<Cell>,
    tutorial: Option<&TutorialRoute>,
    doors: &[EventPlan],
) -> Vec<EventPlan> {
    let mut planned = Vec::new();
    let rows = ground.rows;
    let day = spec.day_number();
    let Some(id) = mouth_row(rows, pictures_for(spec), day) else {
        return planned;
    };
    let row = rows.by_id(id).expect("a picture's rows are rows");
    let city = ground.city;
    let map = city.map;
    let mut draft = sealed_draft(&row, true);
    let fills_as = row.body().fills_as();
    if !fills_as.is_empty() {
        draft.body = BodySpec::filling_a_sidewalk(
            fills_as,
            2.0 * alley_mouth_body_reach(map.lattice(), false),
            2.0 * alley_mouth_body_reach(map.lattice(), true),
        )
        .walked_round()
        .parked();
    }
    let mouth_row = draft.build();
    let every = spec.seals_off_every_other_street();
    let mut chance = ALLEY_MOUTH_SEAL_CHANCE;
    if spec.region_wall_stands() {
        chance *= crate::plan::GATEHOUSE_DAY_SEAL_SHARE;
    }
    let mut mouth = |lot, runs_up, at_start| {
        planned.push(alley_mouth_wall(
            map, lot, runs_up, at_start, &mouth_row, doors,
        ));
    };
    for &lot in map.alley_lots() {
        if city.tile_at(lot.position) != TileType::Alley || skip.has(&lot.position) {
            continue;
        }
        let runs_up = lot.size.x < lot.size.y;
        let walled: Vec<bool> = tutorial
            .into_iter()
            .flat_map(TutorialRoute::alley_mouths)
            .filter(|mouth| mouth.alley.position == lot.position)
            .map(|mouth| mouth.at_start)
            .collect();
        if !walled.is_empty() {
            for at_start in walled {
                mouth(lot, runs_up, at_start);
            }
            continue;
        }
        if ground.walk.reaches_the_alley(map, lot) {
            continue;
        }
        if !every && draws.randf() >= chance {
            continue;
        }
        mouth(lot, runs_up, true);
        mouth(lot, runs_up, false);
    }
    planned
}

/// The row whose body shuts an alley's mouth: the first of the day's soft rows that turns to fill it, else the widest
/// that fits.
fn mouth_row(rows: &EventCatalogue, pictures: &[Candidate], day: i64) -> Option<&'static str> {
    let any_soft = pictures
        .iter()
        .any(|candidate| candidate.strength == Strength::Soft);
    let ids: Vec<&'static str> = pictures
        .iter()
        .filter(|candidate| !any_soft || candidate.strength == Strength::Soft)
        .flat_map(|candidate| candidate.def_ids)
        .copied()
        .filter(|id| rows.by_id(id).is_some_and(|row| day >= row.own_first_day()))
        .collect();
    ids.iter()
        .copied()
        .find(|id| {
            rows.by_id(id).is_some_and(|row| {
                let fills_as = row.body().fills_as();
                !fills_as.is_empty() && SidewalkFilling::of(fills_as).turns()
            })
        })
        .or_else(|| widest_that_fits_a_mouth(rows, &ids))
}

fn widest_that_fits_a_mouth(rows: &EventCatalogue, ids: &[&'static str]) -> Option<&'static str> {
    let lattice = rows.lattice();
    let mouth = 2.0
        * base::floats::minf(
            alley_mouth_body_reach(lattice, true),
            alley_mouth_body_reach(lattice, false),
        );
    let mut best = None;
    let mut widest = 0.0;
    for &id in ids {
        let Some(row) = rows.by_id(id) else {
            continue;
        };
        if row.obstructs_within() * 2.0 > mouth {
            continue;
        }
        if row.obstructs_within() > widest {
            widest = row.obstructs_within();
            best = Some(id);
        }
    }
    best
}

#[cfg(test)]
mod tests;
