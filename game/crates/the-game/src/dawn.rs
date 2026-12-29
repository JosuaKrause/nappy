//! What a dawn stands in the streets: first what shuts them (walls, doors, the streets kept for an engine, closures),
//! then the seals, then the day's events in their phases.
//!
//! Replaces the order of `City._close_streets()` and, with the manager's own part of a dawn, `DayPlanner._plan_a_day()`. **The order is behavior**: each planner
//! reads what those before it wrote on the ground of today, and each draws from a stream of the day's own.

use base::{Cell, OrderedSet, RunTrace, StreetId, Vec2};
use closures_and_regions::{DayToPlan, plan_closures, plan_fire_streets, plan_walls_and_doors};
use dawn_draws::DawnDraws;
use dawn_phases::{Bags, Dawn, Dawning, Given, PartsOfADay, Standing};
use facts::plan::placing::MastSite;
use facts::{
    CalmAreas, CityMap, CityNow, DayPlan, DayStreets, EventPlan, FallPlaces, FireStreets,
    RegionPlan, RoadClosure, RouteTree, RunState, Today,
};
use picture_tables::PlacementPictures;
use ports::{BuildsPlans, Dressing, Fronts};
use rows::day_spec::Section;
use rows::{DaySpec, EventCatalogue, PictureSizes};
use seals::{DayToSeal, has_a_fall_on, named_mouth_notes};
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};
use the_event_manager::{BeforeTheRows, before_the_rows, hold_the_streets};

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
    if !fires.is_empty() {
        trace.note("plan", fires.summary_words());
    }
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

/// The events of a day under way to being placed, a phase of the dawn or one roadblock at a time, so that no picture waits
/// for all of them. Everything they are placed by stands from the beginning; the city is asked anew for each piece, and
/// nothing may change it in between.
pub(crate) struct EventsToPlace {
    before: BeforeTheRows,
    /// Whether what the run has done has a say: the marks it left, how far it is with the resistance, the parks it has used up.
    /// **The last night knows nothing of it**: each of its rows is at its full heat, and each try is the same.
    knows_the_run: bool,
    standing: Standing,
    rules: StreetRules,
    builds: Rc<dyn BuildsPlans>,
    masts: Vec<MastSite>,
    sack_piles: Vec<Cell>,
    /// `None` until the first piece.
    dawn: Option<Dawn>,
}

/// What of a day its events are placed by, the same for each piece.
#[derive(Clone, Copy)]
pub(crate) struct PlacedBy<'a> {
    pub city: CityNow<'a>,
    pub rows: &'a EventCatalogue,
    pub spec: &'a DaySpec,
    pub streets: &'a DayStreets,
    pub run: &'a RunState,
}

impl EventsToPlace {
    pub fn begin(
        by: PlacedBy<'_>,
        sealed: Vec<EventPlan>,
        (dressing, sites, sizes): (&dyn Dressing, Sites<'_>, &Rc<PictureSizes>),
    ) -> Self {
        // The run's day: a section of the escape has a number of its own, which is none of the calendar's.
        let (day, region) = (by.run.day(), by.streets.region_plan());
        let knows_the_run = by.spec.section_kind() == Section::None;
        let standing = Standing::of(sealed.clone(), region.wall_plans().to_vec());
        let before = if knows_the_run {
            before_the_rows(by.city, by.run, day, by.rows, sealed, region)
        } else {
            BeforeTheRows {
                standing: sealed,
                doors: Vec::new(),
                calm: CalmAreas::of(by.city, &[], 0, &[]),
                roadblock: None,
            }
        };
        let mut rules = StreetRules::new(Rc::new(PlacementPictures::new(Rc::clone(sizes))))
            .with_poster_walls(sites.posters);
        if let Some(mast) = by.rows.mast() {
            let named = |site: &MastSite| (site.id.clone(), site.foot);
            let masts: Vec<(String, Vec2)> = sites.masts.iter().map(named).collect();
            rules = rules.with_masts(&mast, &masts);
        }
        Self {
            before,
            knows_the_run,
            standing,
            rules,
            builds: Rc::new(PlanBuilder),
            masts: sites.masts.to_vec(),
            sack_piles: dressing.alley_piles(by.city, day as u32),
            dawn: None,
        }
    }

    /// One piece more. Answers whether another is to come.
    pub fn go_on(&mut self, by: PlacedBy<'_>) -> bool {
        let PlacedBy {
            city,
            rows,
            spec,
            streets,
            run,
        } = by;
        let spend = run.attempt_spend();
        let given = Given {
            city,
            spec,
            seed: run.day_rng(run.day(), spec.events_stream()).seed(),
            rows,
            walk: streets.walk(),
            tutorial: streets.tutorial(),
            calm: &self.before.calm,
            spent_one_shots: if spec.spends_the_one_shots() {
                spend.consumed_one_shots()
            } else {
                &[]
            },
            scars: if self.knows_the_run {
                spend.scars()
            } else {
                &[]
            },
            heat: if self.knows_the_run {
                run.resistance().progress()
            } else {
                0
            },
            doors: &self.before.doors,
            fires: Some(streets.fires()),
            standing: &self.standing,
            mast_sites: &self.masts,
            sack_piles: &self.sack_piles,
            is_traced: true,
            makes_rules: &self.rules,
            makes_the_draw: &DawnDraws,
            makes_bags: &Bags,
            builds: &self.builds,
        };
        let dawn = match self.dawn.take() {
            None => Dawning::begin(&given).go_on(&given),
            Some(Dawn::GoingOn(dawning)) => dawning.go_on(&given),
            Some(whole) => whole,
        };
        let is_to_come = matches!(dawn, Dawn::GoingOn(_));
        self.dawn = Some(dawn);
        is_to_come
    }

    /// The day's plan, once no piece is to come.
    pub fn done(self, region: &RegionPlan, trace: &mut RunTrace) -> Planned {
        let Some(Dawn::Whole(dawned)) = self.dawn else {
            unreachable!("a day is done once no piece of it is to come");
        };
        for note in dawned.notes() {
            trace.note(note.kind, note.text.clone());
        }
        let parts = dawned.into_parts();
        let plan = if self.knows_the_run {
            self.before.with_the_rows(&parts.0, region)
        } else {
            let mut plans = self.before.standing;
            plans.iter_mut().for_each(EventPlan::stand_as_a_seal);
            plans.extend_from_slice(parts.0.placements());
            DayPlan::of_the_escape(plans, self.before.calm, Vec::new())
        };
        Planned {
            plan,
            parts: Some(parts),
        }
    }
}

#[cfg(test)]
mod tests;
