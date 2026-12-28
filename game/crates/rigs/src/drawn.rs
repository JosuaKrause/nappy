//! A drawn town for the tests of the planner and of the walk: a street with two sidewalks and a crossing, a passage to a
//! park and one to her door, and the fakes of `ports` for what stands in it.

use crate::{Moment, Offer, Seen, Spawns, Tasks};
use base::{Cell, CityExit, CitySizes, OrderedMap, StreetLattice, Vec2};
use facts::{CityDraft, CityMap, CityNow, EventId, EventPlan, PlanId, Standing, Today};
use ports::{Contact, DaysPlans as _, EventNow, FakeEvents, FakePlans};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

/// The town. Its street runs over rows 2 to 7 with the road on 4 and 5 and a crossing at column 20.
pub const TOWN: [&str; 14] = [
    "########################################",
    "########################################",
    "........................................",
    "........................................",
    "====================xx==================",
    "====================xx==================",
    "........................................",
    "........................................",
    "####..##########################..######",
    "####..##########################..######",
    ",,,,,,,,########################..######",
    ",,,,,,,,########################..######",
    ",,,,,,,,########################HH######",
    "########################################",
];

/// The middle of a tile.
pub fn at(x: i32, y: i32) -> Vec2 {
    Vec2::new(f64::from(x) * 32.0 + 16.0, f64::from(y) * 32.0 + 16.0)
}

#[derive(Clone)]
pub struct Town {
    pub map: CityMap,
    pub today: Today,
    pub rows: EventCatalogue,
    pub events: FakeEvents,
    pub plans: FakePlans,
    pub tasks: Option<Tasks>,
    pub exits: OrderedMap<CityExit, Vec2>,
    pub met: Vec<Contact>,
    pub is_detained: bool,
    pub baby_sleeps: bool,
    pub is_invincible: bool,
}

/// A `spawn:` name is known when it is `square`.
struct OnTheSquare;

impl Spawns for OnTheSquare {
    fn start_of(&self, name: &str) -> Vec2 {
        if name == "square" {
            at(9, 2)
        } else {
            Vec2::INF
        }
    }
}

impl Town {
    pub fn new() -> Self {
        Self::of(&TOWN, |_| ())
    }

    /// A town of `rows` with what `lay` lays in it beside the tiles.
    pub fn of(rows: &[&str], lay: impl FnOnce(&mut CityDraft)) -> Self {
        // Streets of two tiles of sidewalk, two of road and two of sidewalk, every tile 32 px.
        let sizes =
            ["streets-up", "streets-across"].map(|which| (which.to_owned(), "64,64".to_owned()));
        let lattice = StreetLattice::new(&CitySizes::read(&sizes.into_iter().collect()), None);
        let mut draft = CityDraft::drawn(&lattice, rows).expect("letters it knows");
        lay(&mut draft);
        let map = draft.finish();
        Self {
            today: Today::new(&map),
            map,
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &Rc::new(lattice)),
            events: FakeEvents::default(),
            plans: FakePlans::default(),
            tasks: Some(Tasks::default()),
            exits: OrderedMap::new(),
            met: Vec::new(),
            is_detained: false,
            baby_sleeps: false,
            is_invincible: false,
        }
    }

    pub fn seen(&self, her: Vec2) -> Seen<'_> {
        Seen {
            city: CityNow {
                map: &self.map,
                today: &self.today,
            },
            events: &self.events,
            plans: &self.plans,
            her,
            tasks: self.tasks.as_ref(),
            exits: &self.exits,
            spawns: &OnTheSquare,
            post_radius: 5.0,
        }
    }

    /// The day is a minute long.
    pub fn moment(&self, her: Vec2) -> Moment<'_> {
        Moment {
            seen: self.seen(her),
            is_detained: self.is_detained,
            met: &self.met,
            baby_sleeps: self.baby_sleeps,
            day_length: 60.0,
            is_invincible: self.is_invincible,
        }
    }

    pub fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// Lays a plan of the row `id`, changed by `change`, that is not in the world.
    pub fn lay(&mut self, id: &str, at: Vec2, change: impl FnOnce(&mut EventPlan)) -> PlanId {
        let mut plan = EventPlan::new(&self.row(id), at, &[]);
        plan.face(Vec2::RIGHT);
        change(&mut plan);
        self.plans.add(plan)
    }

    /// The live event of a plan, where the plan stands.
    pub fn put_in_the_world(&mut self, plan: PlanId, at: Vec2) -> EventId {
        let row = Rc::clone(self.plans.plan(plan).row());
        let facing = self.plans.plan(plan).faces();
        let today = self.plans.today_mut(plan);
        today.enter_the_world(Standing { at, facing });
        self.stand(&row, at)
    }

    /// A live event of `row`, solid where its row has a body.
    pub fn stand(&mut self, row: &Rc<EventDef>, at: Vec2) -> EventId {
        let mut now = EventNow::standing(row, at);
        now.facing = Vec2::RIGHT;
        now.solid = row.ground_shape().map(|shape| (shape, Vec2::RIGHT));
        let stance = facts::BodyStance::of(&self.seen(at).city, row, at, now.facing);
        let id = self.events.stand(now);
        self.events.stances.push((id, stance));
        id
    }

    pub fn change(&mut self, id: EventId, change: impl FnOnce(&mut EventNow)) {
        change(self.events.live.get_mut(id).expect("a live event"));
    }

    /// Offers the task `index`, or the mark before it, with its contact at `contact`.
    pub fn offer(&mut self, index: i64, is_pickup: bool, contact: Vec2) {
        self.tasks = Some(Tasks {
            offer: Some(Offer {
                index,
                is_pickup,
                is_one_place: true,
                event: String::new(),
            }),
            contact,
            completed: Vec::new(),
        });
    }

    /// Shuts tiles as a closure does.
    pub fn close(&mut self, tiles: &[Cell]) {
        let closed = tiles.iter().copied().collect();
        self.today.shut_as_recorded(closed, base::OrderedSet::new());
    }
}
