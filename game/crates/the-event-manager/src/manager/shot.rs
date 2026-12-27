//! The day's events as a camera that is not hers passes them: day 1's opening shot. Replaces
//! `src/events/simulation/shot_events.gd`.
//!
//! The camera looks at places she is far from, whose events are not in the world. So a figure of each stands there for the
//! shot alone. **The day is not touched by it**: a plan is only read, so she meets its event new, at its place and its
//! beginning; a figure is in no list, so nobody meets it; and what it tells is heard by nobody.
//!
//! **Nothing comes into the picture or goes in it.** A front runs [`LEAD_SECONDS`] before the camera on the same way, and a
//! figure is stood as its plan first comes within sight of the front, so it was out of sight of every place the front and
//! the camera have been. What the first picture holds stands before its first step.

use super::around::AroundTheEvents;
use super::living::Living;
use base::floats::minf;
use base::work_budgets::WORK_AHEAD_BUDGET_USEC;
use base::{Color, Rect, RunTrace, Vec2, tuning};
use facts::{CityNow, EventId, EventPlan, EventSave, PlanId, PlanToday};
use ports::{
    CameraWay, DrawnStreet, EventPhase, EventWord, GroundAndPlans, HerOrder, HutLines, LiveEvents,
    PassersBy, SendsToHer, Spawn, Told, UnitId, WalkerId,
};

/// How long before the camera the front runs, in seconds: time for the few events that come within its sight in one step
/// to be stood one a step.
const LEAD_SECONDS: f64 = 1.5;
/// How far apart the points of the way are at which its undrawn units are looked for, in px, each looked round as much
/// further than sight, so that the ground between two is covered.
const WAY_STEP: f64 = 200.0;

/// A plan the way may meet.
#[derive(Clone, Debug)]
enum OnTheWay {
    OfTheDay(PlanId),
    /// One that is on no list: worked out and not laid, or still to be sent.
    OnNoList(Box<(EventPlan, PlanToday)>),
}

/// What stands of the day for the camera of the shot.
#[derive(Debug, Default)]
pub struct ShotEvents {
    is_running: bool,
    /// The units on the way that have not drawn and whose plans are not in `plans` yet, about in the order the camera meets
    /// them.
    units: Vec<UnitId>,
    plans: Vec<OnTheWay>,
    /// Those the front has met whose figures do not stand yet, in that order.
    met: Vec<Spawn>,
    figures: Vec<EventId>,
    unheard: Unheard,
}

/// Where what a figure says, asks and notes goes; emptied after each.
#[derive(Debug, Default)]
struct Unheard {
    told: Vec<Told>,
    orders: Vec<HerOrder>,
    words: Vec<(EventId, EventWord)>,
    trace: RunTrace,
}

impl ShotEvents {
    pub fn figures(&self) -> &[EventId] {
        &self.figures
    }

    /// Begins to show the day along `way`, the points the camera travels. All that its first picture holds stands when this
    /// is through.
    pub fn begin(
        &mut self,
        way: &[Vec2],
        camera: &dyn CameraWay,
        living: &mut Living,
        will_be_sent: Vec<EventPlan>,
        around: &mut AroundTheEvents<'_>,
    ) {
        self.end(living, &mut around.on());
        self.is_running = true;
        let plans = &*around.plans;
        let may_be_met = |id: &PlanId| plans.plan(*id).is_placed() && !plans.today(*id).is_spent();
        let of_the_day = plans.ids().iter().copied().filter(may_be_met);
        self.plans.extend(of_the_day.map(OnTheWay::OfTheDay));
        self.plans.extend(will_be_sent.into_iter().map(on_no_list));
        self.units = undrawn_along(way, around);
        self.meet(camera.point_at(camera.now()), around);
        for asked in std::mem::take(&mut self.met) {
            self.stand(&asked, living, around);
        }
    }

    /// One step of the shot: the way's units are worked on, the front goes on with the camera, one plan it has met is stood,
    /// and the figures live a step. Without a shot, nothing.
    pub fn step(
        &mut self,
        delta: f64,
        living: &mut Living,
        sender: &dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        let Some(shot) = around.shot.filter(|_| self.is_running) else {
            return;
        };
        self.work_ahead(around);
        let camera = shot.point_at(shot.now());
        let front = shot.point_at(shot.now() + LEAD_SECONDS);
        self.meet(front, around);
        if !self.met.is_empty() {
            let asked = self.met.remove(0);
            self.stand(&asked, living, around);
        }
        let mut line = 0;
        while line < self.figures.len() {
            let id = self.figures[line];
            self.live_a_step(id, delta, living, sender, around);
            let has_to_go = living.now(id).is_none_or(|now| {
                now.phase == EventPhase::Gone || is_left_behind(now.place, camera, front)
            });
            if has_to_go {
                self.figures.remove(line);
                living.take_out(&mut unheard_by(&mut self.unheard.told, around), id);
            } else {
                line += 1;
            }
        }
        self.unheard.told.clear();
    }

    /// The shot is over: every figure goes, and the ground they stood on is given back.
    pub fn end(&mut self, living: &mut Living, on: &mut GroundAndPlans<'_>) {
        for id in self.figures.drain(..) {
            living.take_out(on, id);
        }
        self.units.clear();
        self.plans.clear();
        self.met.clear();
        self.is_running = false;
    }

    /// Works the way's undrawn units out in their order, as long as a step has time for it. None is drawn by that: each is
    /// drawn at its own turn and is then ready.
    fn work_ahead(&self, around: &mut AroundTheEvents<'_>) {
        let Some(city) = around.ground.city() else {
            return;
        };
        let clock = around.clock;
        let mut began = None;
        let mut spent =
            || clock.now() - *began.get_or_insert_with(|| clock.now()) >= WORK_AHEAD_BUDGET_USEC;
        for unit in &self.units {
            let street = DrawnStreet {
                city,
                plans: &*around.plans,
                book: &*around.book,
            };
            if !around.draw.work_towards(*unit, street, &mut spent) {
                return;
            }
        }
    }

    /// Takes what comes within sight of the front out of what the way may still meet, each to be stood. The plans of a unit
    /// there join first; one that is not worked out by now is worked out at once.
    fn meet(&mut self, front: Vec2, around: &mut AroundTheEvents<'_>) {
        if let Some(city) = around.ground.city() {
            self.take_in_the_units_at(front, city, around.plans, around.book, around.draw);
        }
        let plans = &*around.plans;
        let met = &mut self.met;
        self.plans.retain(|one| {
            let (plan, today) = match one {
                OnTheWay::OfTheDay(id) => (plans.plan(*id), plans.today(*id)),
                OnTheWay::OnNoList(both) => (&both.0, &both.1),
            };
            let distance = today.streaming_distance_from(plan, front);
            if distance > plan.row().out_of_sight_beyond() {
                return true;
            }
            // One that is in the world already is the day's own, round her door.
            if !today.is_in_the_world() {
                met.push(Spawn::of_plan(plan));
            }
            false
        });
    }

    fn take_in_the_units_at(
        &mut self,
        front: Vec2,
        city: CityNow<'_>,
        plans: &dyn ports::DaysPlans,
        book: &dyn ports::PlaceBook,
        draw: &mut dyn ports::DawnsDraw,
    ) {
        let taken_in = &mut self.plans;
        self.units.retain(|unit| {
            if draw.distance_from(*unit, front) > tuning::OUT_OF_SIGHT {
                return true;
            }
            let street = DrawnStreet { city, plans, book };
            draw.work_towards(*unit, street, &mut || false);
            let rows = draw.rows_worked_out(*unit).into_iter();
            let placed = rows.filter(|plan| plan.is_placed()).cloned();
            taken_in.extend(placed.map(on_no_list));
            false
        });
    }

    /// Stands a figure where the day puts it, past its telegraph, as she finds a thing she has walked up to.
    fn stand(&mut self, asked: &Spawn, living: &mut Living, around: &mut AroundTheEvents<'_>) {
        let save = EventSave::aged(asked.row.telegraphs_for());
        let mut on = unheard_by(&mut self.unheard.told, around);
        let id = living.create_for_show(&mut on, asked, &save);
        self.figures.push(id);
        self.unheard.told.clear();
    }

    fn live_a_step(
        &mut self,
        id: EventId,
        delta: f64,
        living: &mut Living,
        sender: &dyn SendsToHer,
        around: &mut AroundTheEvents<'_>,
    ) {
        let Unheard {
            told,
            orders,
            words,
            trace,
        } = &mut self.unheard;
        living.lend(id, |event, chase, others| {
            let mut lent = around.an_event(sender, chase, others, words);
            lent.her = None;
            lent.on.told = told;
            lent.orders = orders;
            lent.trace = trace;
            let mut nobody = NobodyPasses;
            lent.passers_by = &mut nobody;
            event.step(&mut lent, delta);
        });
        orders.clear();
        words.clear();
        trace.take();
    }
}

fn on_no_list(plan: EventPlan) -> OnTheWay {
    let today = PlanToday::of(&plan);
    OnTheWay::OnNoList(Box::new((plan, today)))
}

fn unheard_by<'a>(
    told: &'a mut Vec<Told>,
    around: &'a mut AroundTheEvents<'_>,
) -> GroundAndPlans<'a> {
    let mut on = around.on();
    on.told = told;
    on
}

/// Whether the camera and the front have both left it as far behind as she leaves an event before it goes: one just stood
/// is near the front and may be that far ahead of the camera.
fn is_left_behind(at: Vec2, camera: Vec2, front: Vec2) -> bool {
    minf(at.distance_to(camera), at.distance_to(front))
        > tuning::EVENT_STREAM_RADIUS + tuning::EVENT_STREAM_HYSTERESIS
}

/// The day's units in sight of `way` that have not drawn, in the order the way meets them.
fn undrawn_along(way: &[Vec2], around: &AroundTheEvents<'_>) -> Vec<UnitId> {
    let mut found = Vec::new();
    for leg in way.windows(2) {
        let steps = ((leg[0].distance_to(leg[1]) / WAY_STEP).ceil() as i64).max(1);
        for step in 0..=steps {
            let point = leg[0].lerp(leg[1], step as f64 / steps as f64);
            for unit in around
                .draw
                .undrawn_within(point, tuning::OUT_OF_SIGHT + WAY_STEP)
            {
                if !found.contains(&unit) {
                    found.push(unit);
                }
            }
        }
    }
    found
}

/// The street of a shot has nobody on it for a van's man to take.
struct NobodyPasses;

impl PassersBy for NobodyPasses {
    fn walker_near(&self, _: CityNow<'_>, _: Vec2, _: f64, _: Rect) -> Option<(WalkerId, Vec2)> {
        None
    }
    fn walker_still_near(&self, _: CityNow<'_>, _: Vec2, _: f64) -> Option<(WalkerId, Vec2)> {
        None
    }
    fn give_up_the_walker(
        &mut self,
        _: CityNow<'_>,
        _: WalkerId,
        _: &mut dyn HutLines,
    ) -> Option<(Vec2, Color)> {
        None
    }
}
