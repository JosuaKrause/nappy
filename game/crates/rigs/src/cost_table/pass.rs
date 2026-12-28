//! **The pass**: what one real walk past a row lands on the meter, at `tuning::WALK_SPEED`, while the row moves as the
//! game moves it. A live [`Event`] of the row is stepped on open ground with a straight route under it, and her line is
//! parallel to that route, a fixed distance off it, going the other way. What it gives where she is, less the walking
//! decay, is summed for as long as she is within its outer radius.
//!
//! **Nothing of her is shown to the event**, so one that chases or waits for her would stand waiting for the whole pass;
//! whoever asks leaves those out ([`is_priced`]).
//!
//! **A row she walks up to and a row that comes at her are met at two points of their own lives.** One placed on the map
//! was placed at dawn, so its telegraph is long over when she reaches it: it is stepped past it first, and averaged over
//! [`PHASE_SAMPLES`] points of its pulse. One that comes at her is created just off screen with its telegraph spent, at
//! the age that has it reach her at the loud of its beat ([`EventDef::age_when_warned`]), and is measured once.
//!
//! Replaces `tests/probes/m174_pass.gd`, the simulation the old game's table prices a pass with.

use an_event::{Event, EveryAbility, compose};
use base::{GroundRule, Rect, RunTrace, StreetLattice, Vec2, offscreen, tuning};
use facts::{CityDraft, EventId, EventSave, Gates, Moves, OpenGround, TrafficSignals};
use ports::{
    AroundAnEvent, BabyNow, FakeCrowd, FakeEvents, FakeFronts, FakeGround, FakeLegs, FakeMayGoOn,
    FakePastHer, FakePlans, FakeWays, Gives, GroundAndPlans, HerNow, HerOnTheStreet, LampsNow,
    LiveEvent, SeenGround, Spawn,
};
use rows::{EventCatalogue, EventDef, PictureSizes};
use std::rc::Rc;

/// The step the rig takes, in seconds.
const STEP: f64 = 1.0 / 60.0;
/// The distances off the row's line her walk is priced at, in px: her own line, the give one lane of a sidewalk offers,
/// and toward and past the far lane. The far sidewalk's is the lattice's and stands beside these.
pub(crate) const OFFSETS: [f64; 5] = [0.0, 20.0, 40.0, 80.0, 120.0];
/// The points of a row's pulse a pass is averaged over.
const PHASE_SAMPLES: u32 = 8;
/// How far to either side of a row she starts and ends, past the widest outer radius and what both cover meanwhile.
const LEAD: f64 = 500.0;
/// How far to either side of its start the row's route goes.
const ROUTE_HALF: f64 = 4000.0;

/// Whether a pass can be priced at all: not for a row that pursues or waits for her.
pub(crate) fn is_priced(row: &EventDef) -> bool {
    !row.pursues() && !row.waits_for_her()
}

/// How far the middle of the far sidewalk lies from the middle of hers, in px, across a street running across the
/// screen, which is the street this rig walks along.
pub(crate) fn far_sidewalk_offset(lattice: &StreetLattice) -> f64 {
    let street = lattice.across();
    street.sidewalk_middle_px(street.road_end()) - street.sidewalk_middle_px(0)
}

/// Whether the pass is met the moment the row is created: one the director sites down her own line. A row it sends ahead
/// of her is not: that one is created past its telegraph at a drawn point of its beat, as free as for a row she walks up
/// to.
fn is_sited_toward_her(row: &EventDef) -> bool {
    row.comes_toward_her() && !row.is_sent_ahead()
}

/// The pass, averaged over the row's own pulse where the point she meets it at is free.
pub(crate) fn net_averaged(
    ground: &Ground,
    row: &Rc<EventDef>,
    offset: f64,
    decay: f64,
    sensitivity: f64,
) -> f64 {
    if is_sited_toward_her(row) {
        return net(ground, row, offset, decay, sensitivity, 0.0);
    }
    let beat = row.pulses_every();
    let span = if beat > 0.0 { beat } else { 1.0 };
    let mut total = 0.0;
    for i in 0..PHASE_SAMPLES {
        let delay = span * f64::from(i) / f64::from(PHASE_SAMPLES);
        total += net(ground, row, offset, decay, sensitivity, delay);
    }
    total / f64::from(PHASE_SAMPLES)
}

/// What every pass is walked on: ground with no street and no wall, and the rows of the city the table is of.
pub(crate) struct Ground<'a> {
    rows: &'a EventCatalogue,
    signals: TrafficSignals,
    sizes: Rc<PictureSizes>,
}

impl<'a> Ground<'a> {
    pub(crate) fn of(rows: &'a EventCatalogue, lattice: &StreetLattice) -> Self {
        // The lamps are asked of a map; no event of the table looks at one.
        let map = CityDraft::drawn(lattice, &["."])
            .expect("one tile of sidewalk is a map")
            .finish();
        Self {
            rows,
            signals: TrafficSignals::new(&map),
            sizes: Rc::new(PictureSizes::default()),
        }
    }
}

/// One event of a row in a world of its own, and what it is lent for a step.
struct Stage<'a> {
    on: &'a Ground<'a>,
    world: FakeGround<OpenGround>,
    ways: FakeWays,
    chase: FakeWays,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    others: FakeEvents,
    crowd: FakeCrowd,
    huts: FakeCrowd,
    fronts: FakeFronts,
    legs: FakeLegs,
    past_her: FakePastHer,
    may_go_on: FakeMayGoOn,
}

impl<'a> Stage<'a> {
    fn new(on: &'a Ground<'a>) -> Self {
        Self {
            on,
            world: FakeGround {
                world: OpenGround::new(GroundRule::shipped()),
                held: Vec::new(),
                made_way: Vec::new(),
                cars_leave: Vec::new(),
                calm_again: 0,
            },
            ways: FakeWays::default(),
            chase: FakeWays::default(),
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            others: FakeEvents::default(),
            crowd: FakeCrowd::default(),
            huts: FakeCrowd::default(),
            fronts: FakeFronts::default(),
            legs: FakeLegs::default(),
            past_her: FakePastHer::default(),
            may_go_on: FakeMayGoOn::default(),
        }
    }

    /// An event of `row` that comes into the world at `at` with `route` under it.
    fn set_down(&mut self, row: &Rc<EventDef>, at: Vec2, route: Vec<Vec2>) -> Event {
        let mut asked = Spawn::at(row, at, Vec2::RIGHT);
        asked.route = route;
        let id = EventId {
            seat: 0,
            filling: 1,
        };
        let mut told = Vec::new();
        let mut on = GroundAndPlans {
            ground: &mut self.world,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut told,
        };
        let abilities = compose(row, &EveryAbility);
        Event::new(id, &asked, None, &mut on, &self.on.sizes, abilities)
    }

    /// Brings one that has just come in to `age` seconds into its life.
    fn bring_to_age(&mut self, event: &mut Event, age: f64) {
        let mut told = Vec::new();
        let mut on = GroundAndPlans {
            ground: &mut self.world,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut told,
        };
        event.restore(&EventSave::aged(age), &mut on);
    }

    fn step(&mut self, event: &mut Event) {
        let her = HerNow::standing(Vec2::ZERO, Vec2::RIGHT);
        let on_the_street = HerOnTheStreet {
            ground: her.ground,
            going: Vec2::ZERO,
            crossings: Vec::new(),
            horn_seconds: 0.0,
        };
        let (mut told, mut to_others, mut orders) = (Vec::new(), Vec::new(), Vec::new());
        let mut trace = RunTrace::new();
        let baby = BabyNow::awake();
        let view = SeenGround {
            picture: Rect::default(),
            margin: 0.0,
            covered: None,
        };
        let lamps = LampsNow::default();
        event.step(
            &mut AroundAnEvent {
                lands: None,
                her: None,
                on_the_street: &on_the_street,
                baby: &baby,
                rows: self.on.rows,
                on: GroundAndPlans {
                    ground: &mut self.world,
                    ways: &self.ways,
                    plans: &mut self.plans,
                    moves: &mut self.moves,
                    gates: &self.gates,
                    told: &mut told,
                },
                others: &self.others,
                to_others: &mut to_others,
                view: &view,
                ways: &self.ways,
                chase: &mut self.chase,
                may_go_on: &self.may_go_on,
                legs: &self.legs,
                turns: &self.past_her,
                past_her: &self.past_her,
                fronts: &self.fronts,
                lamps: &lamps,
                placards_point_at: None,
                lights: &self.on.signals,
                passers_by: &mut self.crowd,
                huts: &mut self.huts,
                orders: &mut orders,
                trace: &mut trace,
            },
            STEP,
        );
    }
}

/// One pass, `phase_delay` seconds into the row's pulse: what reaches her less what the walk takes off.
fn net(
    ground: &Ground,
    row: &Rc<EventDef>,
    offset: f64,
    decay: f64,
    sensitivity: f64,
    phase_delay: f64,
) -> f64 {
    let toward_her = is_sited_toward_her(row);
    let start = Vec2::new(-ROUTE_HALF, 0.0);
    let route = vec![start, Vec2::new(ROUTE_HALF, 0.0)];
    let mut stage = Stage::new(ground);
    let mut event = stage.set_down(row, start, route);
    if toward_her {
        stage.bring_to_age(&mut event, row.age_when_warned());
    }
    let warm = if toward_her {
        0.0
    } else {
        row.telegraphs_for() + 0.05 + phase_delay
    };
    for _ in 0..(warm / STEP).ceil() as u32 {
        stage.step(&mut event);
    }

    // She starts on the side it is heading toward and walks straight at it, off it by the lane she gives it.
    let mut heading = base::floats::signf(event.now().facing.x());
    if base::floats::is_zero_approx(heading) {
        heading = 1.0;
    }
    let lead = if toward_her {
        offscreen::min_boundary()
    } else {
        LEAD
    };
    let mut her = event.now().place + Vec2::new(heading * lead, offset);
    let velocity = Vec2::new(-heading * tuning::WALK_SPEED, 0.0);

    let (mut incoming, mut decayed) = (0.0, 0.0);
    // Long enough for her to start outside the field, cross it and leave it; for one coming at her the gap closes at
    // both paces.
    let steps = if toward_her {
        let closing = row.speed() + tuning::WALK_SPEED;
        ((lead + row.field_reach()) / closing / STEP).ceil() as u32 + 120
    } else {
        ((LEAD * 2.0 / tuning::WALK_SPEED) / STEP).ceil() as u32 + 120
    };
    for _ in 0..steps {
        stage.step(&mut event);
        her += velocity * STEP;
        if her.distance_to(event.now().place) <= row.heard_within() {
            incoming += event.gives_at(&stage.world, her, 0.0) * sensitivity * STEP;
            decayed += decay * STEP;
        }
    }
    incoming - decayed
}

#[cfg(test)]
mod tests;
