//! What a dawn stands in the streets: first what shuts them (walls, doors, the streets kept for an engine, closures),
//! then the seals, then the day's events in their phases.
//!
//! Replaces the order of `City._close_streets()` and, with the manager's own part of a dawn, `DayPlanner._plan_a_day()`. **The order is behavior**: each planner
//! reads what those before it wrote on the ground of today, and each draws from a stream of the day's own.

use base::{Cell, OrderedSet, RunTrace, StreetId, Vec2};
use closures_and_regions::{DayToPlan, plan_closures, plan_fire_streets, plan_walls_and_doors};
use dawn_draws::DawnDraws;
use dawn_phases::{Bags, Given, PartsOfADay, Standing, plan_the_dawn};
use facts::plan::placing::MastSite;
use facts::{
    CityMap, CityNow, DayPlan, DayStreets, EventPlan, FallPlaces, FireStreets, RegionPlan,
    RoadClosure, RouteTree, RunState, Today,
};
use picture_tables::PlacementPictures;
use ports::{BuildsPlans, Dressing, Fronts};
use rows::{DaySpec, EventCatalogue, PictureSizes};
use seals::{DayToSeal, has_a_fall_on, named_mouth_notes};
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};
use the_event_manager::{before_the_rows, hold_the_streets};

/// What shuts streets before anything is sealed.
#[derive(Clone)]
pub(crate) struct Shut {
    pub region: RegionPlan,
    pub fires: FireStreets,
    pub closures: Vec<RoadClosure>,
}

/// The walls and doors of the regions, the streets an engine needs, and the closures, each left clear of those before.
pub(crate) fn shut_the_streets(
    (map, today): (&CityMap, &mut Today),
    (rows, spec): (&EventCatalogue, &DaySpec),
    tree: &RouteTree,
    fronts: &dyn Fronts,
    run: &RunState,
    trace: &mut RunTrace,
) -> Shut {
    let day = DayToPlan { spec, tree };
    let mut draws = run.day_rng(spec.day_number(), "closures");
    let now = CityNow { map, today };
    let region = plan_walls_and_doors(day, rows, now, Some(fronts.house_doors()));
    let fires = plan_fire_streets(day, rows, now, &region);
    let closures = plan_closures(day, map, today, &region, &fires, &mut draws, trace);
    Shut {
        region,
        fires,
        closures,
    }
}

/// Holds the streets that are shut, seals what lies off the day's routes and lets walls fall into some of it.
pub(crate) fn seal_the_streets(
    (map, today): (&CityMap, &mut Today),
    (rows, spec): (&EventCatalogue, &DaySpec),
    streets: &DayStreets,
    fronts: &dyn Fronts,
    run: &RunState,
    trace: &mut RunTrace,
) -> (Vec<EventPlan>, FallPlaces) {
    let (day, region) = (spec.day_number(), streets.region_plan());
    hold_the_streets(today, map, spec, streets.closures(), region);
    let shut = region.wall_segments().iter().chain(region.door_segments());
    let mut skip_streets = OrderedSet::<StreetId>::new();
    for street in shut {
        skip_streets.insert(street.key());
    }
    let mut skip_alleys = OrderedSet::<Cell>::new();
    for alley in region.walled_alleys() {
        skip_alleys.insert(alley.position);
    }
    let mut falls = if has_a_fall_on(rows, day) {
        fronts.falls(CityNow { map, today })
    } else {
        FallPlaces::default()
    };
    let asked = DayToSeal {
        spec,
        walk: streets.walk(),
        skip_streets: &skip_streets,
        skip_alleys: &skip_alleys,
        tutorial: streets.tutorial(),
        doors: region.door_plans(),
        wall: region.wall_plans(),
        windows: Some(fronts.upper_windows()),
        house_doors: Some(fronts.house_doors()),
        fires: Some(streets.fires()),
        holds_streets: true,
    };
    let mut draws = run.day_rng(day, "seals");
    let sealed = seals::plan_day(asked, rows, map, today, &mut draws, Some(&mut falls));
    for note in named_mouth_notes(map, &sealed, streets.tutorial(), day) {
        trace.note("plan", note);
    }
    (sealed, falls)
}

/// The day's list as dawn leaves it, and what the walk goes on with: the places, the rows' ground and the draw of the
/// units she has yet to come near.
pub struct Planned {
    pub(crate) plan: DayPlan,
    /// `None` once the live events have taken them.
    pub(crate) parts: Option<PartsOfADay>,
}

impl Planned {
    pub fn plan(&self) -> &DayPlan {
        &self.plan
    }
}

/// What of the city beside its ground the rows are placed by.
#[derive(Clone, Copy)]
pub(crate) struct Sites<'a> {
    /// The run's loudspeaker masts.
    pub masts: &'a [MastSite],
    /// The tiles before a wall where a poster may hang today, in front of which a crew stands.
    pub posters: &'a [Cell],
}

/// The day's events, among the seals and the region wall that stand already.
pub(crate) fn plan_the_events(
    city: CityNow<'_>,
    (rows, spec): (&EventCatalogue, &DaySpec),
    streets: &DayStreets,
    sealed: Vec<EventPlan>,
    (dressing, sites, sizes): (&dyn Dressing, Sites<'_>, &Rc<PictureSizes>),
    run: &RunState,
    trace: &mut RunTrace,
) -> Planned {
    let (day, region) = (spec.day_number(), streets.region_plan());
    let standing = Standing::of(sealed.clone(), region.wall_plans().to_vec());
    let before = before_the_rows(city, run, day, rows, sealed, region);
    let mut rules = StreetRules::new(Rc::new(PlacementPictures::new(Rc::clone(sizes))))
        .with_poster_walls(sites.posters);
    if let Some(mast) = rows.mast() {
        let named = |site: &MastSite| (site.id.clone(), site.foot);
        let masts: Vec<(String, Vec2)> = sites.masts.iter().map(named).collect();
        rules = rules.with_masts(&mast, &masts);
    }
    let builds: Rc<dyn BuildsPlans> = Rc::new(PlanBuilder);
    let spend = run.attempt_spend();
    let dawned = plan_the_dawn(&Given {
        city,
        spec,
        seed: run.day_rng(day, spec.events_stream()).seed(),
        rows,
        walk: streets.walk(),
        tutorial: streets.tutorial(),
        calm: &before.calm,
        spent_one_shots: if spec.spends_the_one_shots() {
            spend.consumed_one_shots()
        } else {
            &[]
        },
        scars: spend.scars(),
        heat: run.resistance().progress(),
        doors: &before.doors,
        fires: Some(streets.fires()),
        standing: &standing,
        mast_sites: sites.masts,
        sack_piles: &dressing.alley_piles(city, day as u32),
        is_traced: true,
        makes_rules: &rules,
        makes_the_draw: &DawnDraws,
        makes_bags: &Bags,
        builds: &builds,
    });
    for note in dawned.notes() {
        trace.note(note.kind, note.text.clone());
    }
    let parts = dawned.into_parts();
    let plan = before.with_the_rows(&parts.0, region);
    Planned {
        plan,
        parts: Some(parts),
    }
}

#[cfg(test)]
mod tests;
