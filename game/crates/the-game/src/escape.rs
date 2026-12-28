//! The two sections of the last night's escape as days: the building, whose plan is the same every time, and the city she
//! has to cross, with everything of an ordinary dawn that the section's own spec leaves in it.
//!
//! **A section is a day like any other** with a spec of its own ([`DaySpec::for_section`]): what is different is asked of the
//! spec wherever a day asks it, and only what a section has in place of a dawn stands here.

use crate::dawn::{Planned, Sites};
use crate::day::{Day, WalkToBegin};
use crate::no_streets::NoStreets;
use crate::{City, Made};
use atlas_and_ground::Ground;
use base::{OrderedSet, Random, RunTrace, StreetId, Vec2};
use dawn_draws::DawnDraws;
use dawn_phases::{Bags, Given, PartsOfADay, Standing, plan_the_dawn};
use escape_building::{Building, EscapeRoute};
use facts::{
    CalmAreas, CityNow, DayEvents, DayPlan, DayStreets, DayWalk, EscapeWalk, FireStreets,
    RegionPlan, RunState,
};
use picture_tables::PlacementPictures;
use ports::{BuildsPlans, Dressing as _, Fronts as _, PlansTheEscape as _};
use rows::day_spec::Section;
use rows::{DaySpec, RunConfig, texts};
use seals::DayToSeal;
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};
use the_event_manager::Blackout;

/// The spec of one of the two sections, with its own words.
pub(crate) fn spec_of(section: Section, config: &RunConfig) -> DaySpec {
    let title = match section {
        Section::Building => texts::ESCAPE_BUILDING,
        Section::None | Section::City => texts::ESCAPE_CITY,
    };
    DaySpec::for_section(
        section as i64,
        config.escape_section_length(),
        title,
        config.escape_bag(),
    )
}

/// The section a run is in, as its save has it.
pub(crate) fn section_of(run: &RunState) -> Section {
    match run.facts().escape_section() {
        0 => Section::None,
        1 => Section::Building,
        _ => Section::City,
    }
}

/// The number the building's night is drawn by: the same for each try.
pub(crate) fn seed_of_the_building(run: &RunState) -> i64 {
    let mut draws: Random = run.day_rng(run.day(), "finale-interior");
    draws.randi()
}

/// The section in the building, she at `at` and everything of it there at once. The city takes no part in it but for its
/// rows; its power is out already.
pub(crate) fn day_in_the_building(
    city: &mut City,
    building: &Building,
    (run, config): (&RunState, &RunConfig),
    at: Vec2,
) -> Day {
    let spec = spec_of(Section::Building, config);
    city.blackout = Some(Blackout::of(city.now(), &spec, false));
    let calm = CalmAreas::of(city.now(), &[], 0, &[]);
    let plans = building.plans_of_the_building(&city.rows);
    let parts: PartsOfADay = (
        DayEvents::over(calm.clone(), Vec::new()),
        Box::new(NoStreets),
        Rc::new(NoStreets),
        Box::new(NoStreets),
    );
    let nowhere = EscapeWalk {
        streets: Vec::new(),
        tiles: OrderedSet::new(),
        street_tiles: OrderedSet::new(),
        end_tiles: OrderedSet::new(),
        starts_in: None,
        start: at,
        ends: Vec::new(),
        corridor: None,
    };
    let streets = streets_of(city.now(), nowhere);
    let planned = Planned {
        plan: DayPlan::of_the_escape(plans, calm, Vec::new()),
        parts: Some(parts),
    };
    WalkToBegin::new(spec, streets, planned, Vec::new()).put_her_down(
        city,
        run,
        config,
        (at, Vec2::UP),
    )
}

/// The section in the city: its blocks as the last day left them, no route, closure or wall of a region, nobody out, and the
/// seals and the events of the escape's own bag round the two ways.
///
/// **The order is a day's** ([`crate::day::DayInTheMaking::begin`]), without what the spec leaves out. The seals come before
/// the events, both on the one row of draws.
pub(crate) fn day_in_the_city(
    city: &mut City,
    run: &mut RunState,
    config: &RunConfig,
    made: &Made,
    trace: &mut RunTrace,
) -> Day {
    let mut spec = spec_of(Section::City, config);
    let day = run.day();
    let arcs = run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(city.map.plans_by_block(), day, trace);
    let arcs = run.attempt_spend().block_arcs();
    city.today.repaint_for_the_escape(&city.map, arcs, trace);
    city.ground = Ground::new(city.now());
    city.houses.begin_the_day(&city.map, run, day);
    let now = CityNow {
        map: &city.map,
        today: &city.today,
    };
    city.things.dress(now, arcs, &made.sizes, &made.pictures);
    city.today.close_streets(&city.map, &[], &[]);
    city.things
        .close_streets(&city.map, &[], &[], &[], &made.pictures);
    city.blackout = Some(Blackout::of(city.now(), &spec, false));
    city.paper_the_walls(&spec, None, run, trace);
    city.dressing.begin_the_day(&mut city.today);
    city.today.clear_day_obstructions();
    city.today.clear_day_soft_seals();
    city.today.clear_day_holds();

    let route = EscapeRoute::through(city.now());
    let streets = streets_of(city.now(), route.walk().clone());
    let (skip_streets, skip_alleys) = (OrderedSet::<StreetId>::new(), OrderedSet::new());
    let mut falls = city.houses.falls(CityNow {
        map: &city.map,
        today: &city.today,
    });
    let asked = DayToSeal {
        spec: &spec,
        walk: streets.walk(),
        skip_streets: &skip_streets,
        skip_alleys: &skip_alleys,
        tutorial: None,
        doors: &[],
        wall: &[],
        windows: None,
        house_doors: None,
        fires: None,
        holds_streets: false,
    };
    let mut draws = run.day_rng(day, spec.events_stream());
    let seed = draws.seed();
    let sealed = seals::plan_day(
        asked,
        &city.rows,
        &city.map,
        &mut city.today,
        &mut draws,
        Some(&mut falls),
    );
    let posters = city.papered.tiles();
    let sites = Sites {
        masts: &[],
        posters: &posters,
    };
    let (plan, parts) = place_what_happens(
        (city, &spec, streets.walk(), day),
        sealed,
        (seed, sites),
        made,
        trace,
    );
    city.show_the_fallen(&falls, run, trace);
    trace.note(
        "plan",
        format!("finale: {}", route.summary(plan.plans().len())),
    );
    let (lengthwise, across) = (city.map.lattice().up(), city.map.lattice().across());
    spec.use_exits(
        &EscapeRoute::thresholds(&city.map),
        lengthwise.road_px(),
        across.frontage_tile_px(),
    );
    let at = EscapeRoute::side_door(&city.map);
    let planned = Planned {
        plan,
        parts: Some(parts),
    };
    WalkToBegin::new(spec, streets, planned, Vec::new()).put_her_down(
        city,
        run,
        config,
        (at, Vec2::UP),
    )
}

/// A walk that shuts no street and divides no region.
fn streets_of(city: CityNow<'_>, walk: EscapeWalk) -> DayStreets {
    DayStreets::new(
        city,
        DayWalk::Escape(Box::new(walk)),
        None,
        RegionPlan::default(),
        Vec::new(),
        FireStreets::default(),
    )
}

/// The events on what the seals leave of the city, in one go: she is behind the black of the building's exit, or has not
/// set out. **It knows nothing of the run**: no scar, no spent one-shot, no heat, since every row in it is at its full heat.
fn place_what_happens(
    (city, spec, walk, day): (&City, &DaySpec, &DayWalk, i64),
    sealed: Vec<facts::EventPlan>,
    (seed, sites): (i64, Sites<'_>),
    made: &Made,
    trace: &mut RunTrace,
) -> (DayPlan, PartsOfADay) {
    let calm = CalmAreas::of(city.now(), &[], 0, &[]);
    let standing = Standing::of(sealed.clone(), Vec::new());
    let rules = StreetRules::new(Rc::new(PlacementPictures::new(Rc::clone(&made.sizes))))
        .with_poster_walls(sites.posters);
    let builds: Rc<dyn BuildsPlans> = Rc::new(PlanBuilder);
    let day = u32::try_from(day).unwrap_or(0);
    let dawned = plan_the_dawn(&Given {
        city: city.now(),
        spec,
        seed,
        rows: &city.rows,
        walk,
        tutorial: None,
        calm: &calm,
        spent_one_shots: &[],
        scars: &[],
        heat: 0,
        doors: &[],
        fires: None,
        standing: &standing,
        mast_sites: sites.masts,
        sack_piles: &city.dressing.alley_piles(city.now(), day),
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
    let mut plans = sealed;
    for seal in &mut plans {
        seal.stand_as_a_seal();
    }
    plans.extend_from_slice(parts.0.placements());
    (DayPlan::of_the_escape(plans, calm, Vec::new()), parts)
}

#[cfg(test)]
mod tests;
