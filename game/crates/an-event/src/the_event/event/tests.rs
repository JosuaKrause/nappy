//! The rules of a live event, on open ground, with a stand-in for whatever chases, drives or leaves.

use super::*;
use base::{CitySizes, RunTrace, StreetLattice};
use facts::{CityDraft, Gates, Moves};
use ports::{
    FakeAbility, FakeCity, FakeCrowd, FakeEvents, FakeFronts, FakeLegs, FakeMayGoOn, FakePastHer,
    FakePlans, FakeWays, HerOnTheStreet, HerOrder, LampsNow, SeenGround,
};
use rows::EventCatalogue;

mod abilities;
mod old_game;

const STEP: f64 = 1.0 / 60.0;

/// It goes at a speed once the event is over, and does nothing else.
struct Leaves;

impl Ability for Leaves {
    fn kind(&self) -> AbilityKind {
        AbilityKind::Departure
    }
    fn step(&mut self, _core: &mut dyn EventCore, _around: &mut AroundAnEvent<'_>, _delta: f64) {}
    fn leaves_at(&self) -> Option<f64> {
        Some(60.0)
    }
}

struct StandIns;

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

struct Street {
    her: HerNow,
    on_the_street: HerOnTheStreet,
    baby: ports::BabyNow,
    rows: EventCatalogue,
    ground: FakeCity,
    sizes: Rc<PictureSizes>,
    lands: Option<ports::AllThatLands>,
    plans: FakePlans,
    moves: Moves,
    gates: Gates,
    told: Vec<Told>,
    view: SeenGround,
    ways: FakeWays,
    chase: FakeWays,
    may_go_on: FakeMayGoOn,
    legs: FakeLegs,
    past_her: FakePastHer,
    fronts: FakeFronts,
    lamps: LampsNow,
    lights: facts::TrafficSignals,
    crowd: FakeCrowd,
    huts: FakeCrowd,
    orders: Vec<HerOrder>,
    trace: RunTrace,
}

impl Street {
    fn new() -> Self {
        let line = ".".repeat(60);
        Self::drawn(&[line.as_str(); 60])
    }

    fn drawn(lines: &[&str]) -> Self {
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let map = CityDraft::drawn(&lattice, lines)
            .expect("letters it knows")
            .finish();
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
        }
    }

    /// The first row of the catalogue that `is` what the test is about.
    fn row(&self, is: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
        Rc::clone(
            self.rows
                .all()
                .iter()
                .find(|row| is(row))
                .expect("a row of this kind"),
        )
    }

    fn make(&mut self, asked: &Spawn) -> Event {
        self.make_with(asked, &StandIns)
    }
    fn make_with(&mut self, asked: &Spawn, others: &dyn MakesTheOthers) -> Event {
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

    fn around<R>(&mut self, act: impl FnOnce(&mut AroundAnEvent<'_>) -> R) -> R {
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
            others: &FakeEvents::default(),
            to_others: &mut Vec::new(),
            view: &self.view,
            ways: &self.ways,
            chase: &mut self.chase,
            may_go_on: &self.may_go_on,
            legs: &self.legs,
            turns: &self.past_her,
            past_her: &self.past_her,
            fronts: &self.fronts,
            lamps: &self.lamps,
            placards_point_at: None,
            lights: &self.lights,
            passers_by: &mut self.crowd,
            huts: &mut self.huts,
            orders: &mut self.orders,
            trace: &mut self.trace,
        })
    }

    fn step(&mut self, event: &mut Event, seconds: f64) {
        for _ in 0..(seconds / STEP).ceil() as u32 {
            event.mind_her(&self.her);
            self.around(|around| event.step(around, STEP));
        }
    }

    fn tell(&mut self, event: &mut Event, word: &EventWord) {
        let her = self.her.clone();
        self.around(|around| event.hear(word, Some(&her), &mut around.on));
    }

    fn put_her(&mut self, at: Vec2) {
        self.her = HerNow::standing(at, Vec2::new(1.0, 0.0));
    }
}

fn here() -> Vec2 {
    Vec2::new(800.0, 800.0)
}

fn asked(row: &Rc<EventDef>) -> Spawn {
    Spawn::at(row, here(), Vec2::new(0.0, 1.0))
}

/// A row with a warning of its own that waits for nobody, moves nowhere and holds nobody.
fn is_plain(row: &EventDef) -> bool {
    row.telegraphs_for() > 0.0
        && !row.waits_for_her()
        && !row.moves()
        && !row.pursues()
        && !row.is_a_flock()
        && !row.warning().begins_when_she_sees_it()
        && row.peak() > 0.0
        && row.leaves_behind().is_empty()
}

#[test]
fn a_warning_runs_its_time_and_the_start_is_told_once() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    assert_eq!(event.now().phase, EventPhase::Telegraphing);
    assert_eq!(
        street.told,
        [Told::EventTelegraphed(event.now().id, row.id())]
    );
    street.step(&mut event, row.telegraphs_for() - 2.0 * STEP);
    assert!(event.now().is.telegraphing && street.told.len() == 1);
    street.step(&mut event, 4.0 * STEP);
    assert_eq!(event.now().phase, EventPhase::Running);
    assert_eq!(
        street.told[1..],
        [Told::EventActivated(event.now().id, row.id())]
    );
}

#[test]
fn what_is_over_is_silent_and_leaves_once() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && !row.is_ambient());
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 1.0);
    let at = event.now().place;
    assert!(event.gives_at(&street.ground, at, 0.0) > 0.0);
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    assert_eq!(event.gives_at(&street.ground, at, 1.0), 0.0);
    assert!(event.seen().caret.is_none() && !event.is_reckoned_ahead());
    street.tell(&mut event, &EventWord::TakeAway);
    assert_eq!(event.now().phase, EventPhase::Gone);
}

#[test]
fn a_silenced_mast_stands_and_gives_nothing_and_an_outranked_barrier_neither() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    event.be_outranked(true);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    event.be_outranked(false);
    assert!(event.gives_at(&street.ground, at, 0.0) > 0.0);
    street.tell(&mut event, &EventWord::Silence);
    assert!(event.now().phase < EventPhase::Leaving && event.now().is.silenced);
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
}

#[test]
fn what_waits_notices_her_within_its_radius_alone_and_its_clock_starts_there() {
    let mut street = Street::new();
    let row = street.row(|row| {
        row.waits_for_her() && !row.pursues() && !row.investigates() && !row.is_a_flock()
    });
    let within = row.notice_within();
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(within + 2.0, 0.0));
    street.step(&mut event, 3.0);
    assert!(event.now().is.waiting && !event.now().is.telegraphing);
    street.put_her(at + Vec2::new(within - 2.0, 0.0));
    street.step(&mut event, STEP);
    assert!(!event.now().is.waiting && event.now().facing == Vec2::new(1.0, 0.0));
    let saved = event.save();
    assert_eq!(saved.noticed_at(), event.now().age);
}

#[test]
fn it_comes_back_as_old_as_it_was_and_begins_nothing_again() {
    let mut street = Street::new();
    let row = street.row(is_plain);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, row.telegraphs_for() + 0.5);
    let saved = event.save();
    let mut again = street.make(&asked(&row));
    street.around(|around| again.restore(&saved, &mut around.on));
    assert_eq!(again.now().phase, EventPhase::Running);
    assert_eq!(again.now().age, event.now().age);
}

#[test]
fn a_talk_holds_everything_else_costs_only_a_waking_baby_and_is_had_once() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_her() && !row.detains_again());
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(200.0, 0.0));
    street.step(&mut event, 1.0);
    street.tell(&mut event, &EventWord::StartTheChat);
    assert!(event.now().guard.expect("it holds her").is_chatting);
    assert_eq!(
        event.gives_at(&street.ground, at, 0.0),
        tuning::CHAT_EXCITEMENT / row.detains_for()
    );
    street.her.baby_is_awake = false;
    event.mind_her(&street.her.clone());
    assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
    street.step(&mut event, row.detains_for() + STEP);
    let guard = event.now().guard.expect("it holds her");
    assert!(!guard.is_chatting && guard.has_chatted);
    assert!(event.now().phase >= EventPhase::Leaving);
}

#[test]
fn whom_she_walks_into_is_moved_off_startled_once_and_pushes_her_the_other_way() {
    let mut street = Street::new();
    let row = street
        .row(|row| row.is_bumped_into() && !row.detains_her() && row.look().trails_behind() == 0.0);
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    street.put_her(at + Vec2::new(-6.0, 0.0));
    street.step(&mut event, STEP);
    let before = event.now().place;
    let push = street.around(|around| event.meet_her(around));
    assert!(push.x() < 0.0 && event.now().place.x() > before.x());
    assert!(event.now().place.distance_to(at) <= tuning::BUMP_STEP_ASIDE);
    let bumps = |told: &[Told]| {
        told.iter()
            .filter(|line| matches!(line, Told::CrowdBumped(_)))
            .count()
    };
    assert_eq!(bumps(&street.told), 1);
    street.around(|around| event.meet_her(around));
    assert_eq!(bumps(&street.told), 1);
    street.put_her(at + Vec2::new(-200.0, 0.0));
    assert_eq!(street.around(|around| event.meet_her(around)), Vec2::ZERO);
}

#[test]
fn the_body_of_what_turns_on_waits_for_the_end_of_its_notice_and_for_her_to_be_out_of_it() {
    let mut street = Street::new();
    let row = street.row(|row| row.body().solid_from() == rows::body_spec::SolidWhen::OnceItStarts);
    let mut event = street.make(&asked(&row));
    street.put_her(event.now().place);
    street.step(&mut event, 0.5);
    let runs_after = row.telegraphs_for() + 1.0;
    street.step(&mut event, runs_after);
    assert!(event.now().is.past_its_warning && event.now().solid.is_none());
    street.put_her(
        event.now().place + Vec2::new(row.solid_reach() + tuning::PLAYER_BODY_RADIUS + 1.0, 0.0),
    );
    street.step(&mut event, STEP);
    assert!(event.now().solid.is_some());
}

#[test]
fn what_landed_counts_for_the_window_and_for_good() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && row.lasts_for() == 0.0);
    let mut event = street.make(&asked(&row));
    street.step(&mut event, 1.0);
    event.take_what_landed(3.0);
    street.step(&mut event, 1.0);
    event.take_what_landed(4.0);
    assert_eq!(
        event.landed(),
        Landed {
            lately: 7.0,
            ever: 7.0
        }
    );
    street.step(&mut event, ports::LANDED_WINDOW - 0.5);
    assert_eq!(
        event.landed(),
        Landed {
            lately: 4.0,
            ever: 7.0
        }
    );
}

#[test]
fn what_ends_the_day_does_so_within_its_reach_and_never_while_it_warns() {
    let mut street = Street::new();
    let row = street.row(|row| {
        row.ends_the_day()
            && !row.pursues()
            && !row.drives()
            && !row.waits_for_her()
            && row.telegraphs_for() > 0.0
    });
    let mut event = street.make(&asked(&row));
    let at = event.now().place;
    let ends = |street: &Street, event: &Event, px: f64| {
        let her = HerNow::standing(event.now().place + Vec2::new(px, 0.0), Vec2::new(1.0, 0.0));
        event.ends_her_day_at(&street.ground, &street.ways, &her)
    };
    assert!(!ends(&street, &event, 0.0));
    street.step(&mut event, row.telegraphs_for() + STEP);
    assert_eq!(event.now().place, at, "nothing here walks it");
    assert!(
        ends(&street, &event, row.lethal_reach() - 0.5)
            && !ends(&street, &event, row.lethal_reach() + 0.5)
    );
}

#[test]
fn a_caret_is_worked_out_for_what_her_picture_may_show_alone() {
    let mut street = Street::new();
    let row = street.row(|row| is_plain(row) && row.ends_the_day() && !row.moves());
    street.put_her(here());
    let mut event = street.make(&asked(&row));
    street.view = SeenGround::around(here());
    street.step(&mut event, STEP);
    assert!(event.seen().caret.is_some(), "she stands in it");
    street.view = SeenGround::around(here() + Vec2::new(2000.0, 0.0));
    street.step(&mut event, STEP);
    assert!(event.seen().caret.is_none(), "her camera is elsewhere");
}

#[test]
fn a_huts_door_stands_open_for_the_time_a_guard_needs() {
    let mut street = Street::new();
    let row = street.row(|row| row.detains_again() && !row.is_a_boom());
    let mut event = street.make(&asked(&row));
    assert!(!event.seen().is_its_door_open);
    street.tell(&mut event, &EventWord::LetAGuardOut);
    assert!(event.seen().is_its_door_open);
    street.step(&mut event, rows::barrier_kit::DOOR_OPEN_SECONDS - 0.1);
    assert!(event.seen().is_its_door_open);
    street.step(&mut event, 0.2);
    assert!(!event.seen().is_its_door_open);
}
