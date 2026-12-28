//! A scene of the escape's city: the escape's own ways through it, the seals the last night draws along them, and where an
//! event the file names may stand on them, with the rows the walk's bag stands. Replaces the escape's branch of
//! `_event_plans()` and `_finale_placement()` of `src/dev/scene_recipe_runtime.gd`.

use super::Asked;
use base::{OrderedSet, Random, Vec2};
use dawn_phases::street_ground;
use escape_building::{Chain, EscapeRoute};
use facts::{CityMap, CityNow, DayWalk, EventPlan, Today, WorldMap};
use ports::{BuildAsk, BuildsPlans, GroundForRows, MakesTheRules, RulesAsk};
use rows::EventDef;
use seals::DayToSeal;
use std::rc::Rc;
use street_judge::{PlanBuilder, StreetRules};

/// Each of the ways has to be one that can be walked from end to end.
fn refuse_broken(chains: &[Chain], errors: &mut Vec<String>) {
    for _ in chains.iter().filter(|chain| !chain.is_whole) {
        errors.push("escape route construction could not complete its ordinary chains".to_owned());
    }
}

/// The ways through the city, as the escape plans them.
pub(super) struct Escape {
    route: EscapeRoute,
}

impl Escape {
    /// Plans the ways on `today`, refuses a city they cannot be laid through, and writes there what the seals of the
    /// walk leave: the sidewalks they take and the pits they empty. No street is written down as held, and what the
    /// seals place stands in no scene.
    pub(super) fn through(
        asked: &Asked<'_>,
        whole: &CityMap,
        today: &mut Today,
        errors: &mut Vec<String>,
    ) -> Self {
        let route = EscapeRoute::through(CityNow { map: whole, today });
        refuse_broken(route.chains(), errors);
        let walk = DayWalk::Escape(Box::new(route.walk().clone()));
        let nothing = OrderedSet::new();
        let no_alleys = OrderedSet::new();
        let day = DayToSeal {
            spec: asked.day.spec,
            walk: &walk,
            skip_streets: &nothing,
            skip_alleys: &no_alleys,
            tutorial: None,
            doors: &[],
            wall: &[],
            windows: None,
            house_doors: None,
            fires: None,
            holds_streets: false,
        };
        let mut draws = asked.day.run.day_rng(-1, "finale");
        seals::plan_day(day, asked.with.rows, whole, today, &mut draws, None);
        Self { route }
    }

    /// The row of the walk's bag that answers for `row`, at the middle of a tile of one of the streets the ways go along,
    /// clear of where she starts and with room among what stands. `None` where it may not stand there.
    #[allow(clippy::too_many_arguments)] // What the placement reads, each made once for the whole scene.
    pub(super) fn places(
        &self,
        asked: &Asked<'_>,
        now: CityNow<'_>,
        (ground, makes): (&dyn GroundForRows, &StreetRules),
        row: &EventDef,
        (at, starts_at): (Vec2, Vec2),
        seed: i64,
        already: &[EventPlan],
    ) -> Option<EventPlan> {
        let rows = asked.day.spec.walk_bag_rows(asked.with.rows);
        let row = Rc::clone(rows.get(&row.id())?);
        let tile = now.world_to_tile(at);
        if !now.tile_to_world(tile).is_equal_approx(at) {
            return None;
        }
        let network = now.map.street_network();
        let is_offered = self.route.walk().streets.iter().any(|street| {
            network.by_key(*street).is_some_and(|segment| {
                street_ground(now, ground, segment, &row, starts_at).contains(&tile)
            })
        });
        if !is_offered {
            return None;
        }
        let ask = BuildAsk {
            row,
            tile,
            within: base::CellRect::default(),
            passes_todays_bodies: false,
        };
        let plan = PlanBuilder.build(now, &ask, &mut Random::new(seed))?;
        let among: Vec<&EventPlan> = already.iter().collect();
        let room =
            makes
                .room(now, &RulesAsk::default())
                .room(now, &plan, plan.role(), tile, &among);
        (room.room != f64::NEG_INFINITY).then_some(plan)
    }
}

#[cfg(test)]
mod tests;
