//! An event's car on a map of nothing but streets, stepped by hand and told where she is and what she wants as the
//! events' manager tells it: the real way past her, the real wish, the game's own way round a corner and its lanes.
//! What a car asks of the rest of the day, its crowd, its fronts and its plans, is the fakes of `ports`.

use crate::rig::{Mother, on_a_street, sizes};
use an_event::{EveryAbility, Kit, WayOn};
use base::{Cell, RunTrace, Vec2, VehicleTouch};
use crowd::Arcs;
use facts::{
    CityMap, CityNow, CrowdLanes, EventId, Gates, Mover, Moves, ThroughRoads, TrafficSignals,
};
use finding_the_way::{ChaseWay, Navigator, WayPastHer};
use ports::{
    AroundAnEvent, BabyNow, CrosswalkWish, EventPhase, FakeCity, FakeCrowd, FakeEvents, FakeFronts,
    FakeMayGoOn, FakePlans, GroundAndPlans, HerNow, HerOnTheStreet, LampsNow, LiveEvent,
    MakesEvents as _, SeenGround, Spawn, Told, TurnAsk, Turns as _,
};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

/// How far past the end of the paint, along the street, the curb still belongs to the crosswalk
/// (`ports::CrosswalkWish`).
const CURB_PAST_THE_PAINT: f64 = 12.0;

/// The old suites' tick for an event's car.
pub const STEP: f64 = 1.0 / 60.0;

/// The street an event's car is on, with her on it.
pub struct Road {
    ground: FakeCity,
    rows: EventCatalogue,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    chase: ChaseWay,
    may_go_on: FakeMayGoOn,
    legs: WayOn,
    turns: Rc<Arcs>,
    fronts: FakeFronts,
    lights: TrafficSignals,
    crowd: FakeCrowd,
    huts: FakeCrowd,
    others: FakeEvents,
    to_others: Vec<(EventId, ports::EventWord)>,
    orders: Vec<ports::HerOrder>,
    trace: RunTrace,
    mother: Mother,
    her: HerNow,
    wish: CrosswalkWish,
    /// Whether the baby is awake, which a man who gets out of a car goes by.
    baby_is_awake: bool,
}

impl Road {
    /// **With no lights**: the old suites' cars are handed none, and the crowd's lights are another suite's.
    pub fn new(map: &CityMap) -> Self {
        let lattice = Rc::new(map.lattice().clone());
        let ground = FakeCity::new(map.clone());
        let turns = Rc::new(Arcs::new(&lattice));
        let now = CityNow {
            map: &ground.map,
            today: &ground.today,
        };
        let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
        let legs = WayOn::new(roads, Rc::new(Navigator), turns.clone());
        let mut lights = TrafficSignals::new(map);
        lights.use_power(false);
        Self {
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            chase: ChaseWay::new(),
            may_go_on: FakeMayGoOn::default(),
            legs,
            turns,
            fronts: FakeFronts::default(),
            lights,
            crowd: FakeCrowd::default(),
            huts: FakeCrowd::default(),
            others: FakeEvents::default(),
            to_others: Vec::new(),
            orders: Vec::new(),
            trace: RunTrace::new(),
            mother: Mother::at(Vec2::ZERO, Vec2::DOWN),
            her: HerNow::standing(Vec2::ZERO, Vec2::DOWN),
            wish: CrosswalkWish::default(),
            baby_is_awake: true,
            ground,
        }
    }

    pub fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.ground.map,
            today: &self.ground.today,
        }
    }

    pub fn row(&self, id: &str) -> Rc<EventDef> {
        self.rows.by_id(id).expect("a row of the catalogue")
    }

    /// She stands at `place`, turned to `faces`, going at `going`.
    pub fn put_her(&mut self, place: Vec2, faces: Vec2, going: Vec2) {
        let now = CityNow {
            map: &self.ground.map,
            today: &self.ground.today,
        };
        self.mother.put(now, place, faces, going);
        self.her = self.mother.now().clone();
    }

    /// She stands at `place` with no stroller: what the old suites' cars are told of her where they are handed no place
    /// of a stroller.
    pub fn put_her_without_her_stroller(&mut self, place: Vec2) {
        self.her = HerNow::standing(place, Vec2::DOWN);
    }

    /// The wish follows her for `seconds` as though she went at `going`, while the cars are told she stands: how the old
    /// suites ask of a wish to cross alone.
    pub fn wish_follows_her_going(&mut self, seconds: f64, going: Vec2) {
        let now = CityNow {
            map: &self.ground.map,
            today: &self.ground.today,
        };
        let goes = HerNow {
            velocity: going,
            ..self.her.clone()
        };
        self.wish.follow(seconds, &goes, &now, &self.lights);
    }

    /// The lights burn and go on from where they are: `seconds` of them, as the crowd's keeper moves them.
    pub fn lights(&mut self) -> &mut TrafficSignals {
        self.lights.use_power(true);
        &mut self.lights
    }

    /// The way a car of `row` on `from`, going `heading`, takes over `junction` to leave it going `out`: straight to
    /// the box's far edge, or round its corner and on to the edge of the box on that side.
    pub fn way_through(
        &self,
        row: &EventDef,
        junction: Cell,
        from: Vec2,
        heading: Vec2,
        out: Vec2,
    ) -> Vec<Vec2> {
        let lattice = self.ground.map.lattice();
        let out_runs_up = out.y() != 0.0;
        let crossing = lattice.cross_streets(out_runs_up);
        let box_index = i64::from(if out_runs_up { junction.y } else { junction.x });
        let edge = if out.x() + out.y() > 0.0 {
            crossing.end_px(box_index)
        } else {
            crossing.start_px(box_index)
        };
        let mut path = vec![from];
        if out != heading {
            path.extend(self.turn(row, junction, from, heading, out));
        }
        let last = path[path.len() - 1];
        let at_the_edge = on_a_street(
            out_runs_up,
            if out_runs_up { last.x() } else { last.y() },
            edge,
        );
        if (at_the_edge - last).dot(out) > 0.0 {
            path.push(at_the_edge);
        }
        path
    }

    /// Whether she, where she is, is level with a crosswalk over a street that runs up the screen or across it, by what
    /// her wish says are her crosswalks.
    pub fn is_level_with_a_crosswalk(&self, runs_up: bool) -> bool {
        let at = self.her().place;
        self.on_the_street().crossings.iter().any(|crossing| {
            let off = crossing.nearest_to(at) - at;
            let along = if runs_up { off.y() } else { off.x() };
            crossing.road_runs_up == runs_up && along.abs() <= CURB_PAST_THE_PAINT
        })
    }

    /// The wish follows her for `seconds`, as the crowd's keeper has it follow her.
    pub fn wish_follows(&mut self, seconds: f64) {
        let now = CityNow {
            map: &self.ground.map,
            today: &self.ground.today,
        };
        self.wish.follow(seconds, &self.her, &now, &self.lights);
    }

    pub fn wake_the_baby(&mut self, is_awake: bool) {
        self.baby_is_awake = is_awake;
    }

    /// What she is to a vehicle now, by her wish.
    pub fn on_the_street(&self) -> HerOnTheStreet {
        self.wish.her_on_the_street(&self.her, &self.city())
    }

    pub fn her(&self) -> &HerNow {
        &self.her
    }

    /// A car of `row` made at the start of `path`, facing along it.
    pub fn car(&mut self, row: &Rc<EventDef>, path: &[Vec2]) -> Car {
        let spawn = Spawn {
            route: path.to_vec(),
            ..Spawn::at(row, path[0], (path[1] - path[0]).normalized())
        };
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &Navigator,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        };
        let id = EventId {
            seat: 0,
            filling: 1,
        };
        let kit = Kit::new(sizes(), Box::new(EveryAbility));
        Car {
            event: kit.make(id, &spawn, Some(&self.her), &mut on),
            touch: VehicleTouch::new(&row.vehicle_ground().expect("a row that drives")),
        }
    }

    /// One step of the car.
    pub fn step(&mut self, car: &mut Car) {
        let her = &self.her;
        let now = CityNow {
            map: &self.ground.map,
            today: &self.ground.today,
        };
        let on_the_street = self.wish.her_on_the_street(her, &now);
        let view = SeenGround::around(her.place);
        let baby = if self.baby_is_awake {
            BabyNow::awake()
        } else {
            BabyNow {
                state: base::BabyState::Asleep,
                ..BabyNow::awake()
            }
        };
        car.event.mind_her(her);
        let mut around = AroundAnEvent {
            lands: None,
            her: Some(her),
            on_the_street: &on_the_street,
            baby: &baby,
            rows: &self.rows,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &Navigator,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            others: &self.others,
            to_others: &mut self.to_others,
            view: &view,
            ways: &Navigator,
            chase: &mut self.chase,
            may_go_on: &self.may_go_on,
            legs: &self.legs,
            turns: &*self.turns,
            past_her: &WayPastHer,
            fronts: &self.fronts,
            lamps: &LampsNow::default(),
            placards_point_at: None,
            lights: &self.lights,
            passers_by: &mut self.crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        };
        car.event.step(&mut around, STEP);
    }

    /// Whether the car's strike reaches her where she is.
    pub fn strikes(&self, car: &Car) -> bool {
        car.event
            .ends_her_day_at(&self.ground, &Navigator, &self.her)
    }

    /// Whether the car warns her: it drives at her, a horn away.
    pub fn warns(&self, car: &Car) -> bool {
        car.event.closes_on(&self.ground, &self.her)
    }

    /// The places of a turn a car of `row` takes at `junction` from `from`, going `heading`, to leave it going `out`:
    /// where it begins, the arc and where it lands.
    pub fn turn(
        &self,
        row: &EventDef,
        junction: Cell,
        from: Vec2,
        heading: Vec2,
        out: Vec2,
    ) -> Vec<Vec2> {
        let asked = TurnAsk {
            vehicle: row.turns_on(),
            at: from,
            heading,
            junction,
            out: Cell::new(out.x() as i32, out.y() as i32),
        };
        let turn = self.turns.turn_into_an_arm(&asked).expect("room to turn");
        let long = self.turns.places_of_a_long_turn(&turn);
        if !long.is_empty() {
            return long;
        }
        let pieces = 4;
        let mut path = vec![turn.entry];
        for i in 1..pieces {
            let covered = turn.length * f64::from(i) / f64::from(pieces);
            path.push(self.turns.along(&turn, covered).0);
        }
        path.push(turn.exit);
        path
    }
}

/// An event's car and the ground it covers.
pub struct Car {
    event: Box<dyn LiveEvent>,
    touch: VehicleTouch,
}

impl Car {
    pub fn place(&self) -> Vec2 {
        self.event.now().place
    }

    pub fn facing(&self) -> Vec2 {
        self.event.now().facing
    }

    /// It is over: gone, or on its way out.
    pub fn is_over(&self) -> bool {
        self.event.now().phase >= EventPhase::Leaving
    }

    pub fn touch(&self) -> &VehicleTouch {
        &self.touch
    }
}

/// The line of the lane a car going `direction` drives in on street `corridor` of the streets that run up the screen
/// (`vertical`) or across it.
pub fn lane_line(map: &CityMap, vertical: bool, corridor: i64, direction: f64) -> f64 {
    let street = map.lattice().streets(vertical);
    CrowdLanes::lane_center(street, corridor, CrowdLanes::road_lane(street, direction))
}
