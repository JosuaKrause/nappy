//! The pictures a street can be sealed with, and which of them a day and a street are offered.

use base::Random;
use base::hash::hash_cell;
use facts::map::street_network::Segment;
use rows::event_def::Look;
use rows::{DaySpec, EventCatalogue, day_spec::SealPictures};

/// Whether a seal takes the whole street or one sidewalk on each side.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Strength {
    Hard,
    Soft,
}

/// One picture of a seal: the rows it is made of and where and from when it may stand.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Candidate {
    pub id: &'static str,
    pub strength: Strength,
    /// A hard seal's one row, or a soft pair's row for each sidewalk.
    pub def_ids: &'static [&'static str],
    /// The other order of a soft pair on a street running across, where which sidewalk gets which row varies.
    pub other_ids_across: &'static [&'static str],
    pub first_day: i64,
    pub pedestrian_streets_only: bool,
}

impl Candidate {
    const fn new(id: &'static str, strength: Strength, def_ids: &'static [&'static str]) -> Self {
        Self {
            id,
            strength,
            def_ids,
            other_ids_across: &[],
            first_day: 1,
            pedestrian_streets_only: false,
        }
    }

    const fn begins_on(mut self, day: i64) -> Self {
        self.first_day = day;
        self
    }

    const fn on_pedestrian_streets_only(mut self) -> Self {
        self.pedestrian_streets_only = true;
        self
    }

    const fn or_across(mut self, ids: &'static [&'static str]) -> Self {
        self.other_ids_across = ids;
        self
    }

    /// The rows of its sidewalks, or its one row, on `segment`: a street running across takes the other order where the
    /// street's own place says so.
    pub(crate) fn rows_on(&self, segment: &Segment) -> &'static [&'static str] {
        if self.other_ids_across.is_empty() || !segment.is_horizontal() {
            return self.def_ids;
        }
        if hash_cell(segment.tile_rect().position).abs() % 2 == 0 {
            self.def_ids
        } else {
            self.other_ids_across
        }
    }
}

pub(crate) const FALLEN_TREE_SEAL_ID: &str = "fallen_tree_seal";

/// The pictures of a day in the city, in the order a draw counts them.
const CITY: [Candidate; 13] = {
    use Strength::{Hard, Soft};
    [
        Candidate::new("barricade_seal", Hard, &["barricade"]),
        Candidate::new("construction_pair", Soft, &["construction", "construction"]),
        Candidate::new("cafe_pair", Soft, &["cafe_tables", "cafe_tables"]),
        Candidate::new("market_pair", Soft, &["market_stall", "market_stall"]),
        Candidate::new("delivery_pair", Soft, &["delivery_van", "delivery_van"]),
        Candidate::new(FALLEN_TREE_SEAL_ID, Hard, &["fallen_tree"]),
        Candidate::new("car_accident_seal", Hard, &["car_accident"]).begins_on(2),
        Candidate::new("skip_scaffolding_pair", Soft, &["scaffolding", "skip"])
            .or_across(&["skip", "skip"]),
        Candidate::new("burst_main_seal", Hard, &["burst_water_main"]),
        Candidate::new("works_fence_seal", Hard, &["works_fence"]).on_pedestrian_streets_only(),
        Candidate::new("moving_van_pair", Soft, &["moving_van", "moving_van"]),
        Candidate::new("burnt_out_car_seal", Hard, &["burnt_out_car"]),
        Candidate::new("collapsed_frontage_seal", Hard, &["collapsed_frontage"]),
    ]
};

/// The pictures of the escape: nothing of a city at work is left to stand.
const ESCAPE: [Candidate; 4] = [
    Candidate::new("finale_burnt_cars", Strength::Hard, &["burnt_out_car"]),
    Candidate::new("finale_barricade", Strength::Hard, &["barricade"]),
    Candidate::new("finale_rubble", Strength::Hard, &["collapsed_frontage"]),
    Candidate::new("finale_craters", Strength::Hard, &["impact_crater"]),
];

/// The pictures of a day in the city.
pub(crate) fn candidates() -> &'static [Candidate] {
    &CITY
}

/// The pictures the day of `spec` seals with.
pub(crate) fn pictures_for(spec: &DaySpec) -> &'static [Candidate] {
    if spec.seal_pictures() == SealPictures::Escape {
        &ESCAPE
    } else {
        candidates()
    }
}

/// The city's picture of that id, for a place that names one.
pub fn candidate_named(id: &str) -> Option<Candidate> {
    candidates()
        .iter()
        .find(|candidate| candidate.id == id)
        .copied()
}

/// Whether a soft picture: it leaves the road to whatever drives there.
pub(crate) fn leaves_the_road_free(candidate: &Candidate) -> bool {
    candidate.strength == Strength::Soft
}

/// Whether `candidate` may seal a street on `day`, by what the street is.
pub fn offers(
    rows: &EventCatalogue,
    candidate: &Candidate,
    day: i64,
    street_has_trees: bool,
    on_a_precinct: bool,
) -> bool {
    if candidate.id == FALLEN_TREE_SEAL_ID && !street_has_trees {
        return false;
    }
    if on_a_precinct && !closes_a_precinct(rows, candidate) {
        return false;
    }
    if candidate.pedestrian_streets_only && !on_a_precinct {
        return false;
    }
    is_eligible(rows, candidate, day)
}

/// Whether the picture and every row of it has begun by `day`.
fn is_eligible(rows: &EventCatalogue, candidate: &Candidate, day: i64) -> bool {
    day >= candidate.first_day
        && candidate
            .def_ids
            .iter()
            .all(|id| rows.by_id(id).is_some_and(|row| day >= row.own_first_day()))
}

/// A precinct has no road to leave open, so only a hard seal with no gaps of its own closes one.
fn closes_a_precinct(rows: &EventCatalogue, candidate: &Candidate) -> bool {
    candidate.strength == Strength::Hard
        && !candidate
            .def_ids
            .iter()
            .any(|id| rows.by_id(id).is_some_and(|row| row.is_solid_in_parts()))
}

/// Whether the picture is a house front that falls into the street.
pub(crate) fn is_a_fall(rows: &EventCatalogue, candidate: &Candidate) -> bool {
    candidate.def_ids.iter().any(|id| {
        rows.by_id(id)
            .is_some_and(|row| row.look().picture() == Look::CollapsedFrontage)
    })
}

/// Whether a front may fall in a street on `day`: only then are the houses asked where.
pub fn has_a_fall_on(rows: &EventCatalogue, day: i64) -> bool {
    candidates()
        .iter()
        .any(|candidate| is_a_fall(rows, candidate) && is_eligible(rows, candidate, day))
}

/// One of the pictures offered to a street, drawn; none where none is, and nothing is drawn then.
pub(crate) fn pick(
    rows: &EventCatalogue,
    pictures: &[Candidate],
    day: i64,
    draws: &mut Random,
    street_has_trees: bool,
    on_a_precinct: bool,
) -> Option<Candidate> {
    let eligible: Vec<Candidate> = pictures
        .iter()
        .filter(|candidate| offers(rows, candidate, day, street_has_trees, on_a_precinct))
        .copied()
        .collect();
    if eligible.is_empty() {
        return None;
    }
    let at = draws.randi_range(0, eligible.len() as i64 - 1);
    eligible.get(at as usize).copied()
}

#[cfg(test)]
mod tests;
