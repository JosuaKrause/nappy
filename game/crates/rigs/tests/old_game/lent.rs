//! What the old rig was lent, as far as the lines of a recording have told it (`game/recordings/rigs/book.gd`).

use crate::rows_of::{at, list, made, row, whole};
use base::{
    Cell, CityExit, CitySizes, Json, OrderedMap, RunTrace, StreetLattice, UnshortenedGround, Vec2,
};
use facts::{
    BodyOwner, BodyStance, CityMap, CityNow, CityState, DawnWishes, EventId, EventPlan, GateId,
    PlanId, Standing, Today,
};
use ports::{Contact, DaysPlans, EventNow, EventPhase, FakeEvents, FakePlans, SolidOf};
use rigs::{Moment, Offer, Seen, Spawns, Tasks};
use rows::{EventCatalogue, EventDef};
use std::{collections::BTreeMap, rc::Rc};

pub fn bits(text: &str) -> f64 {
    f64::from_bits(u64::from_str_radix(text, 16).expect("a number's bits"))
}

pub fn place(text: &str) -> Vec2 {
    let part = |from: usize| {
        let digits = text.get(from..from + 8).expect("a place's bits");
        f32::from_bits(u32::from_str_radix(digits, 16).expect("a number's bits"))
    };
    Vec2 {
        x: part(0),
        y: part(8),
    }
}

pub fn cells(text: &str) -> Vec<Cell> {
    let numbers: Vec<i32> = text
        .split_whitespace()
        .map(|part| part.parse().expect("a tile's number"))
        .collect();
    numbers
        .chunks(2)
        .map(|pair| Cell::new(pair[0], pair[1]))
        .collect()
}

fn cell(value: &Json) -> Cell {
    let parts = list(value);
    Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32)
}

fn number(text: &str) -> u32 {
    text.parse().expect("a thing's number")
}

/// No walk asks where a `spawn:` word starts.
struct NoSpawns;

impl Spawns for NoSpawns {
    fn start_of(&self, _name: &str) -> Vec2 {
        Vec2::INF
    }
}

pub struct Lent {
    words: Vec<String>,
    day: i64,
    map: CityMap,
    today: Today,
    rows: EventCatalogue,
    plans: FakePlans,
    events: FakeEvents,
    /// By the recording's number: each plan, each event that is live, and each event's row.
    plan_of: BTreeMap<u32, PlanId>,
    event_of: BTreeMap<u32, EventId>,
    row_of: BTreeMap<u32, Rc<EventDef>>,
    tasks: Tasks,
    exits: OrderedMap<CityExit, Vec2>,
    met: Vec<Contact>,
    post_radius: f64,
    day_length: f64,
    is_invincible: bool,
}

impl Lent {
    /// The day of a recording, from its first two lines.
    pub fn begin(walk: &[&str], ground: &str) -> Self {
        let lattice = StreetLattice::new(&CitySizes::read(&OrderedMap::new()), None);
        let file = Json::parse(&crate::city(walk[0])).expect("a city's file");
        let map = CityMap::of_a_file(at(&file, "value"), &lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{} {}", why.at, why.why));
        let day = walk[1].parse().expect("a day");
        let said = Json::parse(ground).expect("the ground");
        let mut state = CityState::new();
        state.restore(at(&said, "state"));
        state.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        // A fence of an act that is over stands no longer and keeps another from being chosen.
        let fenced = at(&said, "fenced");
        let (fence, act) = match fenced {
            Json::Null => ((Cell::ZERO, -1), 1),
            fence => {
                let act = whole(at(&said, "fenced_act"));
                ((cell(fence), act), act)
            }
        };
        let wishes = DawnWishes {
            spent_calm: Vec::new(),
            fenced: Some(fence),
            act,
            day,
        };
        let mut today = Today::new(&map);
        today.repaint(&map, &state, &wishes, &mut RunTrace::new());
        let calm: Vec<Cell> = list(at(&said, "calm")).iter().map(cell).collect();
        assert_eq!(today.calm_blocks_now(), calm, "the calm blocks");
        let city = CityNow {
            map: &map,
            today: &today,
        };
        let mut types = map.laid_tiles().to_vec();
        for change in list(at(&said, "changed")).iter().map(cell) {
            types[change.x as usize] = change.y as u8;
        }
        assert!(city.tile_types() == types, "the ground's types");
        Self {
            words: walk[2].split(',').map(str::to_owned).collect(),
            day,
            rows: EventCatalogue::new(
                &EventCatalogue::shipped_charger_timing(),
                &Rc::new(map.lattice().clone()),
            ),
            map,
            today,
            plans: FakePlans::default(),
            events: FakeEvents::default(),
            plan_of: BTreeMap::new(),
            event_of: BTreeMap::new(),
            row_of: BTreeMap::new(),
            tasks: Tasks::default(),
            exits: OrderedMap::new(),
            met: Vec::new(),
            post_radius: bits(walk[3]),
            day_length: 0.0,
            is_invincible: false,
        }
    }

    /// The words of `--route`.
    pub fn words(&self) -> &[String] {
        &self.words
    }

    pub fn day(&self) -> i64 {
        self.day
    }

    /// How her keys are turned to the screen.
    pub fn travel(&self) -> &UnshortenedGround {
        self.map.ground_rule().travel()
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
            tasks: Some(&self.tasks),
            exits: &self.exits,
            spawns: &NoSpawns,
            post_radius: self.post_radius,
        }
    }

    pub fn moment(&self, her: Vec2, is_detained: bool, baby_sleeps: bool) -> Moment<'_> {
        Moment {
            seen: self.seen(her),
            is_detained,
            met: &self.met,
            baby_sleeps,
            day_length: self.day_length,
            is_invincible: self.is_invincible,
        }
    }

    pub fn event(&self, number: u32) -> EventId {
        self.event_of[&number]
    }

    /// Takes in one line; `false` for one that lends nothing.
    pub fn take(&mut self, kind: &str, said: &[&str]) -> bool {
        match kind {
            "shut" => self.shut(said),
            "calm" => {
                let mut state = CityState::new();
                state.restore(&Json::parse(said[0]).expect("the blocks"));
                self.today.recompute_calm(&self.map, &state);
                assert_eq!(
                    self.today.calm_blocks_now(),
                    cells(said[1]),
                    "the calm blocks"
                );
            }
            "bodies" => {
                self.today.clear_day_obstructions();
                let owner = BodyOwner::Garbage(0);
                self.today.obstruct_tiles(owner, &cells(said[0]), false);
            }
            "plan" => self.lay(said),
            "plans" => {
                let order: Vec<PlanId> = said[0]
                    .split_whitespace()
                    .map(|id| self.plan_of[&number(id)])
                    .collect();
                assert_eq!(self.plans.ids(), order, "plans are only ever added");
            }
            "today" => self.came_of_a_plan(said),
            "row" => self.name_a_row(said),
            "event" => self.stand(said),
            "events" => self.keep(said[0]),
            "touch" => {
                self.met = said[0]
                    .split_terminator(';')
                    .map(|it| self.contact(it))
                    .collect()
            }
            "tasks" => {
                self.tasks = Tasks {
                    offer: offer(said[0]),
                    contact: place(said[1]),
                    completed: said[2]
                        .split_whitespace()
                        .map(|index| index.parse().expect("a task's number"))
                        .collect(),
                };
            }
            "clock" => (self.day_length, self.is_invincible) = (bits(said[0]), said[1] == "1"),
            _ => return false,
        }
        true
    }

    fn shut(&mut self, said: &[&str]) {
        self.today.shut_as_recorded(
            cells(said[0]).into_iter().collect(),
            cells(said[1]).into_iter().collect(),
        );
        self.today.clear_day_soft_seals();
        for tile in cells(said[2]) {
            self.today.seal_soft_tile(tile);
        }
    }

    fn lay(&mut self, said: &[&str]) {
        let row = match said[1].split(' ').collect::<Vec<_>>()[..] {
            [id, heard, shuts] => made(&self.rows, self.day, id, bits(heard), bits(shuts)),
            _ => row(&self.rows, self.map.lattice(), self.day, said[1]),
        };
        let mut plan = EventPlan::new(&row, place(said[2]), &[]);
        plan.face(place(said[3]));
        if said[4] == "1" {
            plan.stand_as_a_door();
        }
        if said[5] == "1" {
            plan.stand_as_the_boom_of(GateId(0));
        }
        if said[6] == "1" {
            plan.stand_in_the_wall();
        }
        match self.plan_of.get(&number(said[0])) {
            Some(&id) => self.plans.stand_where(id, &plan),
            None => {
                self.plan_of.insert(number(said[0]), self.plans.add(plan));
            }
        }
    }

    fn came_of_a_plan(&mut self, said: &[&str]) {
        let today = self.plans.today_mut(self.plan_of[&number(said[0])]);
        if said[1] == "1" {
            today.enter_the_world(Standing {
                at: place(said[4]),
                facing: place(said[5]),
            });
        } else {
            let saved = today.saved().clone();
            today.leave_the_world(saved);
        }
        if said[2] == "1" {
            today.spend();
        }
        if said[3] == "1" {
            today.its_event_ended();
        }
    }

    fn name_a_row(&mut self, said: &[&str]) {
        let row = match said[1] {
            "of" => Rc::clone(self.plans.plan(self.plan_of[&number(said[2])]).row()),
            "as" => row(&self.rows, self.map.lattice(), self.day, said[2])
                .on_the_street_at(place(said[3])),
            // A body put down as the catalogue has it is as long as the longest it may be.
            "wide" => row(&self.rows, self.map.lattice(), self.day, said[2]),
            _ => made(&self.rows, self.day, said[2], bits(said[3]), bits(said[4])),
        };
        self.row_of.insert(number(said[0]), row);
    }

    fn stand(&mut self, said: &[&str]) {
        let number = number(said[0]);
        let row = &self.row_of[&number];
        let mut now = EventNow::standing(row, place(said[2]));
        now.phase = match said[1] {
            "7" => EventPhase::Gone,
            "6" => EventPhase::Leaving,
            _ => EventPhase::Running,
        };
        now.facing = place(said[3]);
        now.solid = (said[4] == "1")
            .then(|| row.ground_shape().map(|shape| (shape, Vec2::ZERO)))
            .flatten();
        assert_eq!(now.solid.is_some(), said[4] == "1", "{} is solid", row.id());
        now.is.warning_by_his_hand_alone = said[5] == "1";
        now.is.given_up = said[6] == "1";
        now.is.after_a_passer_by = row.is_after_a_passer_by();
        let stance = stance(row, said[7], &self.map);
        let id = if let Some(&id) = self.event_of.get(&number) {
            now.id = id;
            *self.events.live.get_mut(id).expect("a live event") = now;
            id
        } else {
            let id = self.events.stand(now);
            self.event_of.insert(number, id);
            id
        };
        self.events.stances.retain(|line| line.0 != id);
        self.events
            .stances
            .extend(stance.map(|stance| (id, stance)));
    }

    /// Those not in `order` have left the world.
    fn keep(&mut self, order: &str) {
        let order: Vec<u32> = order.split_whitespace().map(number).collect();
        let gone: Vec<u32> = self
            .event_of
            .keys()
            .filter(|number| !order.contains(number))
            .copied()
            .collect();
        for number in gone {
            let id = self.event_of.remove(&number).expect("it was live");
            self.events.live.take(id);
            self.events.stances.retain(|line| line.0 != id);
        }
        let stand: Vec<EventId> = order.iter().map(|number| self.event_of[number]).collect();
        assert_eq!(self.events.live.ids(), stand, "in the order they came");
    }

    fn contact(&self, said: &str) -> Contact {
        let words: Vec<&str> = said.split(' ').collect();
        Contact {
            of: match words[0] {
                "-" => SolidOf::City,
                event => SolidOf::Event(self.event(number(event))),
            },
            at: place(words[1]),
            normal: place(words[2]),
        }
    }
}

fn offer(said: &str) -> Option<Offer> {
    let words: Vec<&str> = said.split(' ').collect();
    let [index, is_pickup, is_one_place, event] = words[..] else {
        return None;
    };
    Some(Offer {
        index: index.parse().expect("a task's number"),
        is_pickup: is_pickup == "1",
        is_one_place: is_one_place == "1",
        event: event.to_owned(),
    })
}

fn stance(row: &Rc<EventDef>, said: &str, map: &CityMap) -> Option<BodyStance> {
    let words: Vec<&str> = said.split(' ').collect();
    let [center, vertical, side_on, facing] = words[..] else {
        return None;
    };
    Some(BodyStance::new(
        row,
        place(center),
        vertical == "1",
        side_on == "1",
        place(facing),
        Some(map.grid()),
        Some(map.lattice()),
    ))
}
