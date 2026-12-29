//! The small world the tests of the core stand in: open ground or a hand-drawn map, her, and an event made from a
//! row of the test's own with the abilities the test gives it.

use super::compose::{MakesTheOthers, compose};
use super::event::Event;
use base::{CitySizes, Rect, RunTrace, StreetLattice, Vec2};
use facts::{CityDraft, EventId, Gates, Moves};
use ports::{
    Ability, AbilityKind, AroundAnEvent, EventCore, EventState, EventWord, FakeAbility, FakeCity,
    FakeCrowd, FakeEvents, FakeFronts, FakeLegs, FakeMayGoOn, FakePastHer, FakePlans, FakeWays,
    GroundAndPlans, HerNow, HerOnTheStreet, HerOrder, LampsNow, LiveEvent, SeenGround, Spawn, Told,
};
use rows::{EventCatalogue, EventDef, EventDraft, FieldSpec, PictureSizes, WarningSpec};
use std::rc::Rc;

pub(crate) const STEP: f64 = 1.0 / 60.0;

/// It goes at a speed once the event is over, and does nothing else.
pub(crate) struct Leaves;

impl Ability for Leaves {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
        Some(60.0)
    }
}

pub(crate) struct StandIns;

impl MakesTheOthers for StandIns {
    fn make(&self, kind: AbilityKind, _row: &Rc<EventDef>) -> Box<dyn Ability> {
        if kind == AbilityKind::Departure {
            return Box::new(Leaves);
        }
        Box::new(FakeAbility {
            kind,
            steps: 0,
            steps_leaving: 0,
            asked: Vec::new(),
            can_begin: false,
        })
    }
}

pub(crate) struct Street {
    pub(crate) her: HerNow,
    pub(crate) on_the_street: HerOnTheStreet,
    pub(crate) baby: ports::BabyNow,
    pub(crate) rows: EventCatalogue,
    pub(crate) ground: FakeCity,
    pub(crate) sizes: Rc<PictureSizes>,
    pub(crate) lands: Option<ports::AllThatLands>,
    pub(crate) plans: FakePlans,
    pub(crate) moves: Moves,
    pub(crate) gates: Gates,
    pub(crate) told: Vec<Told>,
    pub(crate) view: SeenGround,
    pub(crate) ways: FakeWays,
    pub(crate) chase: FakeWays,
    pub(crate) may_go_on: FakeMayGoOn,
    pub(crate) legs: FakeLegs,
    pub(crate) past_her: FakePastHer,
    pub(crate) fronts: FakeFronts,
    pub(crate) lamps: LampsNow,
    pub(crate) lights: facts::TrafficSignals,
    pub(crate) crowd: FakeCrowd,
    pub(crate) huts: FakeCrowd,
    pub(crate) orders: Vec<HerOrder>,
    pub(crate) trace: RunTrace,
    /// The other events, and what this one says to them.
    pub(crate) others: FakeEvents,
    pub(crate) to_others: Vec<(EventId, EventWord)>,
    pub(crate) placards_point_at: Option<Vec2>,
    /// Who answers what she means to a vehicle, and who lays the legs, where the test's own do it.
    pub(crate) looks: Option<Rc<dyn ports::PastHer>>,
    pub(crate) lays: Option<Rc<dyn ports::LaysLegs>>,
}

impl Street {
    pub fn new() -> Self {
        let line = ".".repeat(60);
        Self::drawn(&[line.as_str(); 60])
    }

    pub fn drawn(lines: &[&str]) -> Self {
        Self::drawn_and(lines, |_| {})
    }
    /// The same, with what else the test writes on the map.
    pub fn drawn_and(lines: &[&str], write: impl FnOnce(&mut CityDraft)) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let mut draft = CityDraft::drawn(&lattice, lines).expect("letters it knows");
        write(&mut draft);
        let map = draft.finish();
        let her = HerNow::standing(Vec2::new(1700.0, 1700.0), Vec2::new(1.0, 0.0));
        Self {
            on_the_street: HerOnTheStreet {
                ground: her.ground,
                going: Vec2::default(),
                crossings: Vec::new(),
                horn_seconds: 0.0,
            },
            her,
            lights: facts::TrafficSignals::new(&map),
            baby: ports::BabyNow::awake(),
            rows: EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice),
            ground: FakeCity::new(map),
            sizes: Rc::new(PictureSizes::default()),
            lands: None,
            plans: FakePlans::default(),
            moves: Moves::default(),
            gates: Gates::default(),
            told: Vec::new(),
            view: SeenGround {
                picture: Rect::default(),
                margin: 0.0,
                covered: None,
            },
            ways: FakeWays::default(),
            chase: FakeWays::default(),
            may_go_on: FakeMayGoOn::default(),
            legs: FakeLegs::default(),
            past_her: FakePastHer::default(),
            fronts: FakeFronts::default(),
            lamps: LampsNow::default(),
            crowd: FakeCrowd::default(),
            huts: FakeCrowd::default(),
            orders: Vec::new(),
            trace: RunTrace::new(),
            others: FakeEvents::default(),
            to_others: Vec::new(),
            placards_point_at: None,
            looks: None,
            lays: None,
        }
    }

    /// The first row of the catalogue that `is` what the test is about.
    pub fn row(&self, is: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
        Rc::clone(
            self.rows
                .all()
                .iter()
                .find(|row| is(row))
                .expect("a row of this kind"),
        )
    }

    pub fn make(&mut self, asked: &Spawn) -> Event {
        self.make_with(asked, &StandIns)
    }
    pub fn make_with(&mut self, asked: &Spawn, others: &dyn MakesTheOthers) -> Event {
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        };
        let id = EventId {
            seat: 0,
            filling: 1,
        };
        Event::new(
            id,
            asked,
            Some(&self.her),
            &mut on,
            &self.sizes,
            compose(&asked.row, others),
        )
    }

    pub fn around<R>(&mut self, act: impl FnOnce(&mut AroundAnEvent<'_>) -> R) -> R {
        act(&mut AroundAnEvent {
            lands: self.lands.as_ref(),
            her: Some(&self.her),
            on_the_street: &self.on_the_street,
            baby: &self.baby,
            rows: &self.rows,
            on: GroundAndPlans {
                ground: &mut self.ground,
                ways: &self.ways,
                plans: &mut self.plans,
                moves: &mut self.moves,
                gates: &self.gates,
                told: &mut self.told,
            },
            others: &self.others,
            to_others: &mut self.to_others,
            view: &self.view,
            ways: &self.ways,
            chase: &mut self.chase,
            may_go_on: &self.may_go_on,
            legs: self.lays.as_deref().unwrap_or(&self.legs),
            turns: &self.past_her,
            past_her: self.looks.as_deref().unwrap_or(&self.past_her),
            fronts: &self.fronts,
            lamps: &self.lamps,
            placards_point_at: self.placards_point_at.as_ref(),
            lights: &self.lights,
            passers_by: &mut self.crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        })
    }

    pub fn step(&mut self, event: &mut Event, seconds: f64) {
        for _ in 0..(seconds / STEP).ceil() as u32 {
            event.mind_her(&self.her);
            self.around(|around| event.step(around, STEP));
        }
    }

    pub fn tell(&mut self, event: &mut Event, word: &EventWord) {
        let her = self.her.clone();
        self.around(|around| event.hear(word, Some(&her), &mut around.on));
    }

    pub fn put_her(&mut self, at: Vec2) {
        self.her = HerNow::standing(at, Vec2::new(1.0, 0.0));
    }

    /// The same word lent the crowd and her picture.
    pub fn tell_in_the_crowd(&mut self, event: &mut Event, word: &EventWord) {
        let her = self.her.clone();
        let crowd = ports::CrowdAtHand {
            passers_by: &self.crowd,
            picture: ports::InView::picture(&self.view),
        };
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        };
        event.hear_in_the_crowd(word, Some(&her), &crowd, &mut on);
    }
}

pub(crate) fn here() -> Vec2 {
    Vec2::new(800.0, 800.0)
}

pub(crate) fn asked(row: &Rc<EventDef>) -> Spawn {
    Spawn::at(row, here(), Vec2::new(0.0, 1.0))
}

/// A row of the test's own: it warns for two seconds, stands, and is heard at 10 a second within 40 px and out to 150.
pub(crate) fn row_of(set: impl FnOnce(&mut EventDraft)) -> Rc<EventDef> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let mut draft = EventDraft::new("a_row", &lattice);
    draft.warning = WarningSpec::lasting(2.0);
    draft.field = FieldSpec::of(10.0, 40.0, 150.0);
    set(&mut draft);
    draft.build()
}

/// Another ability of the kind it is named by, which answers what the test sets and nothing else.
#[derive(Clone, Default)]
pub(crate) struct Answers {
    pub kind: Option<AbilityKind>,
    pub warning_over: Option<bool>,
    pub says: Vec<ports::AbilityAsk>,
    pub loudness: Option<f64>,
    pub adds: f64,
    pub strikes: Option<bool>,
    pub leaves_at: Option<f64>,
}

impl Ability for Answers {
    fn kind(&self) -> AbilityKind {
        self.kind.unwrap_or(AbilityKind::Officer)
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn is_its_warning_over(&self) -> Option<bool> {
        self.warning_over
    }
    fn says(&self, ask: ports::AbilityAsk) -> bool {
        self.says.contains(&ask)
    }
    fn loudness(&self, _core: &dyn EventState) -> Option<f64> {
        self.loudness
    }
    fn adds_at(&self, _core: &dyn EventState, _at: Vec2) -> f64 {
        self.adds
    }
    fn strikes(
        &self,
        _core: &dyn EventState,
        _world: &dyn facts::WorldMap,
        _her: &HerNow,
    ) -> Option<bool> {
        self.strikes
    }
    fn leaves_at(&self, _core: &dyn EventState) -> Option<f64> {
        self.leaves_at
    }
}

impl Street {
    /// An event of this row with these abilities alone, facing down the screen.
    pub fn with(&mut self, row: &Rc<EventDef>, abilities: Vec<Box<dyn Ability>>) -> Event {
        self.spawned(&asked(row), abilities)
    }
    pub fn spawned(&mut self, asked: &Spawn, abilities: Vec<Box<dyn Ability>>) -> Event {
        let mut on = GroundAndPlans {
            ground: &mut self.ground,
            ways: &self.ways,
            plans: &mut self.plans,
            moves: &mut self.moves,
            gates: &self.gates,
            told: &mut self.told,
        };
        let id = EventId {
            seat: 0,
            filling: 1,
        };
        Event::new(id, asked, Some(&self.her), &mut on, &self.sizes, abilities)
    }
}

/// Does what the test says at its turn in each step, as the chasing or driving part would.
pub(crate) struct Does<F>(AbilityKind, F);

impl<F: FnMut(&mut dyn EventCore, &mut AroundAnEvent<'_>)> Ability for Does<F> {
    fn kind(&self) -> AbilityKind {
        self.0
    }
    fn step(&mut self, core: &mut dyn EventCore, around: &mut AroundAnEvent<'_>, _delta: f64) {
        (self.1)(core, around);
    }
}

pub(crate) fn does(
    act: impl FnMut(&mut dyn EventCore, &mut AroundAnEvent<'_>) + 'static,
) -> Box<dyn Ability> {
    Box::new(Does(AbilityKind::Officer, act))
}

/// One solid disc of 12 px.
pub(crate) fn disc() -> rows::BodySpec {
    rows::BodySpec::solid(base::GroundShape::point(12.0))
}
