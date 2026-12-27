//! **The day's one task**: a chalk mark on offer from the dawn, or the last night's front door, and who stands guard over
//! it. From day 6 every day has one step on offer or none; a day without one is walked as if the resistance were not
//! there.
//!
//! The day's draws come from one stream of its own, so the same run offers the same mark behind the same guard on every
//! try of a day, whatever else the day draws.
//!
//! **What is on offer is one value** ([`OnOffer`]), never a step beside flags that say how far she is: the place she is
//! sent to, how near a touch counts and which step it is change together or not at all.
//!
//! Replaces `src/resistance/resistance_director.gd`, its dawn. What it does while she walks is not here yet.

mod alley;
mod guard;
mod pick;
mod way;

use base::{Cell, Random, Vec2, run_trace};
use facts::{ChalkMarks, EventId};
use ports::{AroundHer, ConfirmsAWay, StartRule, Told};
use rows::resistance_steps::{self, Step, TargetKind};
use way::Ways;

/// How far from her middle a bare place is touched, in px: a chalk mark, and what stands on no body.
const REACH: f64 = 36.0;

/// The first day a mark is guarded, and so the first with any task at all.
const FIRST_GUARDED_DAY: i64 = 6;

/// The step she is offered, whole.
#[derive(Clone, Debug)]
pub struct OnOffer {
    pub step: Step,
    /// Where it stands: the mark on its tile, the door on its front.
    pub at: Vec2,
    /// The tile she is sent to for it, which a way from home was confirmed to.
    pub ground: Cell,
    /// How near her middle has to come, in px.
    pub reach: f64,
}

/// The resistance's task of the day that is walked.
#[derive(Clone, Debug, Default)]
pub struct ResistanceTasks {
    /// The day's own stream, none before a day has begun. The guard of a mark that moves is drawn from it too.
    chance: Option<Random>,
    on_offer: Option<OnOffer>,
    /// The robber who waits by the mark.
    guard: Option<EventId>,
    ways: Ways,
    /// Where a mark may stand on the day, made as a day with a mark begins. **A day's repaint moves some of them**, so
    /// they are the day's and not the laid city's.
    marks: Option<ChalkMarks>,
}

impl ResistanceTasks {
    pub fn new() -> Self {
        Self::default()
    }

    /// Begins `day`: puts the package down, chooses the day's step by what the run did, failed and left on the days
    /// before, places it and sets its guard.
    ///
    /// The root calls this after [`crate::ResistanceHappenings::begin_day`], since both put things into the street and the
    /// order they come in is the order the day keeps them in.
    pub fn begin_day(
        &mut self,
        day: i64,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        *self = Self::default();
        let mut chance = around.run.day_rng(day, "resistance");
        // A try of a day begins without the package, the first and each one after a lost nerve.
        around.run.resistance_mut().put_down_package();
        let steps = resistance_steps::all();
        let resistance = around.run.resistance();
        let step = resistance_steps::for_day(
            day,
            resistance.completed_steps(),
            resistance.failed_steps(),
            around.run.sabotage_available(),
            &steps,
        );
        if let Some(step) = step {
            self.offer_at_dawn(day, step, &mut chance, around, confirms);
        }
        self.chance = Some(chance);
    }

    fn offer_at_dawn(
        &mut self,
        day: i64,
        step: Step,
        chance: &mut Random,
        around: &mut AroundHer<'_>,
        confirms: &mut dyn ConfirmsAWay,
    ) {
        if step.is_pickup {
            self.marks = around.on.ground.city().map(ChalkMarks::of);
        }
        let tiles = self.marks.as_ref().map_or(&[][..], ChalkMarks::tiles);
        let Some(on_offer) = place_at_dawn(&step, tiles, chance, &mut self.ways, around, confirms)
        else {
            // Nowhere to go in this city: the day has no task.
            return;
        };
        around
            .on
            .told
            .push(Told::ResistanceContactAvailable(number(&step)));
        let tile = around.on.ground.world_to_tile(on_offer.at);
        let line = format!("step {} on offer at {}", step.index, run_trace::tile(tile));
        around.trace.note("contact", line);
        if let Some(marks) = &self.marks
            && day >= FIRST_GUARDED_DAY
        {
            self.guard = guard::set_over_the_mark(marks, on_offer.at, chance, around);
        }
        if step.is_pickup {
            keep_ways_ahead(&step, around);
        }
        self.on_offer = Some(on_offer);
    }

    /// The step she is offered, `None` on a day without one.
    pub fn on_offer(&self) -> Option<&OnOffer> {
        self.on_offer.as_ref()
    }

    /// Where the day's chalk mark stands while it is on offer, for the thought about a mark she sees.
    pub fn mark_on_offer(&self) -> Option<Vec2> {
        self.on_offer
            .as_ref()
            .filter(|offer| offer.step.is_pickup)
            .map(|offer| offer.at)
    }

    /// Where the red arrow ends. **A mark has none**: it is found, and only the task it names is pointed at.
    pub fn arrow_points_at(&self) -> Option<Vec2> {
        self.on_offer
            .as_ref()
            .filter(|offer| !offer.step.is_pickup)
            .map(|offer| offer.at)
    }

    /// The robber who waits by the mark, by his number.
    pub fn guard_of_the_mark(&self) -> Option<EventId> {
        self.guard
    }
}

/// The place of what a dawn offers: a chalk mark one tile into an alley, or on the last night the station's front door,
/// reached from the sidewalk before it. No other step is offered at a dawn ([`resistance_steps::for_day`]).
fn place_at_dawn(
    step: &Step,
    marks: &[Cell],
    chance: &mut Random,
    ways: &mut Ways,
    around: &mut AroundHer<'_>,
    confirms: &mut dyn ConfirmsAWay,
) -> Option<OnOffer> {
    let city = around.on.ground.city()?;
    let lattice = city.map.lattice();
    let door_reach = base::frontage::door_reach(lattice);
    let door = city.map.power_station_door_position()
        + Vec2::UP * base::frontage::door_over_frontage(lattice);
    let (tiles, legal) = if step.is_pickup {
        (marks.to_vec(), StartRule::LegalGround)
    } else {
        debug_assert_eq!(step.target_kind(), TargetKind::StationDoor);
        (
            facts::narrow_target_tiles(step, city, None),
            StartRule::GroundEvenIfHeld,
        )
    };
    let ground = pick::pick_reachable(&tiles, legal, chance, ways, around, confirms)?;
    let (at, reach) = if step.is_pickup {
        (around.on.ground.tile_to_world(ground), REACH)
    } else {
        (door, door_reach)
    };
    Some(OnOffer {
        step: step.clone(),
        at,
        ground,
        reach,
    })
}

/// The task behind the mark is placed in the one step she touches it in. What that step will ask is worked out ahead of
/// it: where the day still lets her get to, and the way to a task that has one place alone. It changes no answer.
fn keep_ways_ahead(mark: &Step, around: &mut AroundHer<'_>) {
    around.reach.keep_flooded_ahead();
    let steps = resistance_steps::all();
    let Some(task) = resistance_steps::by_index(mark.index + 1, &steps) else {
        return;
    };
    let Some(city) = around.on.ground.city() else {
        return;
    };
    // The doors of the districts are many and are drawn from at the touch, so none is asked for here.
    if let [only] = facts::narrow_target_tiles(&task, city, None)[..] {
        around.reach.keep_a_way_to(Some(only));
    }
}

fn number(step: &Step) -> u32 {
    u32::try_from(step.index).expect("a step's number is its place in the calendar")
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
