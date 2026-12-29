//! What a thing she has seen calls in: the burning house its engine. Of `src/events/simulation/event_spawner.gd`, and
//! `PendingWarning.on_its_route()` of `src/events/simulation/pending_warning.gd`.
//!
//! What a finished event leaves behind comes as it is done; this comes as its caller is first *seen*. It is warned of at the
//! picture's edge and made once the warning is over, on a road that leads to a stop before what burns, just out of her
//! sight.

use super::living::warned_to_come;
use base::{Vec2, tuning};
use facts::PlanId;
use facts::plan::placing::{place_on_its_road, reach_with_the_growth};
use ports::{
    AroundHer, AskedAgain, Comes, ComesBy, DaysPlans, FrontStop, Owed, OwnsWarnings, Sight,
    StartAsk, StartRule, Told, Turns, Warned, WarnedBy, WarningId, level_with_her,
    middle_of_the_fire, mover_for, roads_to_a_stop, way_down_a_road,
};
use rows::{EventDef, event_boxes};
use std::rc::Rc;

/// The plans that call something in when she sees them, and how far each has come with it.
#[derive(Clone, Debug, Default)]
pub struct Summons {
    calls: Vec<Call>,
    /// How many of the day's plans were looked at. The list only grows, so each is looked at once.
    looked_at: usize,
}

/// One plan that calls something in. It is kept by its plan and not by its event, which is another each time she comes near.
#[derive(Clone, Debug)]
struct Call {
    plan: PlanId,
    /// That she saw it was told; once, however often a road is looked for.
    is_sighted: bool,
    /// When a road is looked for again after none was open.
    again: AskedAgain,
    /// The warning of what it called, until that is withdrawn.
    called: Option<WarningId>,
}

impl Summons {
    pub fn clear(&mut self) {
        self.calls.clear();
        self.looked_at = 0;
    }

    /// Every plan whose event she sees and that has called nothing yet calls in what its row names. One that waits to be
    /// seen is seen when whoever watches it says so ([`facts::PlanToday::comes_to_pass`]), so that it never comes to pass
    /// with nothing called; of any other the place it stands at is in her picture.
    /// `turns` lays the corners a vehicle comes round.
    pub fn call_in_what_is_seen(
        &mut self,
        delta: f64,
        turns: &dyn Turns,
        around: &mut AroundHer<'_>,
    ) {
        self.look_at_new_plans(&*around.on.plans);
        for call in &mut self.calls {
            let plan = around.on.plans.plan(call.plan);
            let today = around.on.plans.today(call.plan);
            if !today.is_in_the_world() || today.is_waiting_to_be_seen() || call.called.is_some() {
                continue;
            }
            let at = today.where_it_stands_now(plan);
            if !today.has_come_to_pass() && !around.view.sees(at) {
                continue;
            }
            let caller = Rc::clone(plan.row());
            if !call.is_sighted {
                call.is_sighted = true;
                around.on.told.push(Told::EventSighted(caller.id()));
            }
            let her = around.her.place;
            if !call.again.is_due(delta, her) {
                continue;
            }
            call.called = warn_of_what_it_calls(&caller, at, turns, around);
            if call.called.is_none() {
                call.again.refuse(her);
            }
        }
    }

    fn look_at_new_plans(&mut self, plans: &dyn DaysPlans) {
        for id in plans.ids().iter().skip(self.looked_at) {
            if !plans.plan(*id).row().calls_in().is_empty() {
                self.calls.push(Call {
                    plan: *id,
                    is_sighted: false,
                    again: AskedAgain::default(),
                    called: None,
                });
            }
        }
        self.looked_at = plans.ids().len();
    }
}

/// Puts up the warning of what `caller`, standing at `at`, calls in: by the first road, of the first stop, that has a place
/// out of her sight with its way down open. `None` where no road has one. The day's own coin says which way up the street is
/// tried first.
fn warn_of_what_it_calls(
    caller: &EventDef,
    at: Vec2,
    turns: &dyn Turns,
    around: &mut AroundHer<'_>,
) -> Option<WarningId> {
    let Some(row) = around.rows.by_id(caller.calls_in()) else {
        let text = format!(
            "event '{}' summons unknown '{}' on sight",
            caller.id(),
            caller.calls_in()
        );
        around.trace.note("fault", text);
        return None;
    };
    let stream = format!("sighted:{}", caller.id());
    let today = around.run.header().day();
    let the_other_way = around.run.day_rng(today, &stream).randf() < 0.5;
    let stops = stops_before(&row, at, around);
    for stop in &stops {
        let city = around.on.ground.city()?;
        let roads = roads_to_a_stop(city, stop, the_other_way, &row.turns_on(), turns);
        for road in roads {
            let Some(place) = first_place_on(&road, &row, around) else {
                continue;
            };
            let warned = row.as_warned();
            return Some(around.warnings.put_up(Warned {
                logged_name: warned.id().to_owned(),
                row: warned,
                is_the_pelican: false,
                by: WarnedBy::Manager,
                way: ComesBy::ToAStop(road),
                place,
                her: around.her.place,
                along: None,
            }));
        }
    }
    None
}

/// Where the row may stop for what stands at `at`: before the middle of what burns of the front behind it, or before `at`
/// itself with no front there.
fn stops_before(row: &EventDef, at: Vec2, around: &AroundHer<'_>) -> Vec<FrontStop> {
    let Some(city) = around.on.ground.city() else {
        return Vec::new();
    };
    let front = around.fronts.front_behind(at, f64::INFINITY);
    let parts = front.map(|front| around.fronts.parts(&front));
    let burning = parts
        .and_then(|parts| {
            let middle = middle_of_the_fire(&parts, around.sizes)?;
            Some(Vec2::new(parts.foot.x() + middle, at.y()))
        })
        .unwrap_or(at);
    around
        .ground
        .stops_for(city, at, row.heard_within(), burning)
}

/// Where its warning points as it goes up: the first place on `road` out of her sight, the way down to the stop open from
/// there, and from as far beyond as her view can come while the warning is up. `None` where the way is shut or the road
/// too short for that: every place further up would come down by the same ground.
fn first_place_on(road: &[Vec2], row: &EventDef, around: &AroundHer<'_>) -> Option<Vec2> {
    let up = up_the_road(road, row, around)?;
    let beyond = up + reach_with_the_growth(row) + tuning::TILE_SIZE as f64;
    if beyond > length_of(road) {
        return None;
    }
    let world = &*around.on.ground;
    let mover = mover_for(row);
    let is_open = way_down_a_road(road, beyond)
        .windows(2)
        .all(|leg| around.ways.is_open_way(world, leg[0], leg[1], mover));
    is_open.then(|| place_up(road, up))
}

/// How far up `road` from its stop the row comes in now: level with her or further up, never nearer than a tile, at the
/// first place out of her sight. `None` where the road has none.
fn up_the_road(road: &[Vec2], row: &EventDef, around: &AroundHer<'_>) -> Option<f64> {
    let her = around.her.place;
    let asked = StartAsk {
        her,
        drawing: event_boxes::arriving_footprint_of(around.sizes, row),
        mover: Some(mover_for(row)),
        in_sight: true,
    };
    place_on_its_road(
        level_with_her(road, her),
        length_of(road),
        &mut |up: f64| {
            let sight = Sight {
                world: &*around.on.ground,
                view: around.view,
            };
            let rules = [StartRule::OutOfSight];
            around
                .starts
                .allows(sight, &rules, &asked, place_up(road, up))
        },
    )
}

fn place_up(road: &[Vec2], up: f64) -> Vec2 {
    way_down_a_road(road, up)[0]
}

fn length_of(road: &[Vec2]) -> f64 {
    road.windows(2)
        .fold(0.0, |sum, leg| sum + leg[0].distance_to(leg[1]))
}

impl OwnsWarnings for Summons {
    /// It is made on the road its warning pointed up, whatever has shut there since: a warning that ended with nobody coming
    /// would be a lie.
    fn comes(&mut self, warned: &Warned, _: WarningId, around: &mut AroundHer<'_>) -> Comes {
        let ComesBy::ToAStop(road) = &warned.way else {
            return Comes::Never;
        };
        let Some(up) = up_the_road(road, &warned.row, around) else {
            return Comes::NotYet;
        };
        let way = way_down_a_road(road, level_with_her(road, place_up(road, up)));
        let asked = warned_to_come(&warned.row, way, &*around.on.ground);
        Comes::Came(vec![around.events.spawn(&mut around.on, &asked)])
    }

    /// It owes nothing: a caller that found no road is asked again as she sees it.
    fn search_again(&mut self, _: Owed, _: &mut AroundHer<'_>) {}

    /// The plan it was called by may call again.
    fn was_withdrawn(&mut self, _: &Warned, id: WarningId, _: &mut AroundHer<'_>) {
        for call in &mut self.calls {
            if call.called == Some(id) {
                call.called = None;
            }
        }
    }
}
