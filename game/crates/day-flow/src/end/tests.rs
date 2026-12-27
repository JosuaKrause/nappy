use super::*;
use crate::day::{DayRules, Ground};
use base::{CitySizes, StreetLattice};
use ports::{
    AllThatLands, EventNow, FakeCrowd, FakeEvents, FakeEventsDay, HerNow, Landed, LaneBodyNow,
};
use rows::day_spec::DEFAULT_ESCAPE_BAG;
use rows::{DaySpec, EventCatalogue, EventDef};
use std::rc::Rc;

/// Sources that have landed what the test says.
struct Lands(Vec<(SourceId, f64)>);

impl ExcitementSources for Lands {
    fn sources(&self) -> Vec<SourceId> {
        self.0.iter().map(|line| line.0).collect()
    }
    fn sources_at(&self, _: &dyn facts::WorldMap, _: Vec2) -> Vec<(SourceId, f64)> {
        Vec::new()
    }
    fn take_what_landed(&mut self, _: SourceId, _: f64, _: &mut Vec<Told>) {}
    fn expected_impact(
        &self,
        _: SourceId,
        _: &dyn facts::WorldMap,
        _: Vec2,
        _: Option<&AllThatLands>,
    ) -> f64 {
        0.0
    }
    fn landed(&self, source: SourceId) -> Landed {
        let lately = self.0.iter().find(|line| line.0 == source);
        Landed {
            lately: lately.map_or(0.0, |line| line.1),
            ever: 0.0,
        }
    }
    fn add_what_it_will_give(
        &self,
        _: SourceId,
        _: &dyn facts::WorldMap,
        _: &HerNow,
        _: &mut [f64],
    ) {
    }
    fn will_be_lethal(&self, _: SourceId, _: &dyn facts::WorldMap, _: &HerNow) -> bool {
        false
    }
    fn row_of(&self, _: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

fn row() -> Rc<EventDef> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    rows.all()[0].clone()
}

fn event(events: &mut FakeEvents, name: &str, x: f64, points: f64) -> EventId {
    let mut now = EventNow::standing(&row(), Vec2::new(x, 0.0));
    now.logged_name = name.to_owned();
    let id = events.stand(now);
    let landed = Landed {
        lately: points,
        ever: points,
    };
    events.landed.push((id, landed));
    id
}

fn over(result: DayResult, cause: &str) -> DayOver {
    DayOver {
        result,
        cause: cause.to_owned(),
        exit: None,
    }
}

fn loss<'a>(events: &'a FakeEvents, crowd: &'a FakeCrowd, sources: &'a Lands) -> TheLoss<'a> {
    TheLoss {
        struck: None,
        events: Some(events),
        crowd: Some((crowd, sources)),
        from_herself: 0.0,
    }
}

#[test]
fn a_crying_day_goes_to_the_group_that_landed_most_and_to_its_loudest_one() {
    let mut events = FakeEvents::default();
    event(&mut events, "a_dog", 1.0, 3.0);
    let louder = event(&mut events, "a_dog", 2.0, 4.0);
    let crowd = FakeCrowd::default();
    let walker = SourceId::Crowd(CrowdId::Walker(ports::WalkerId(1)));
    let sources = Lands(vec![(walker, 6.0)]);
    let (cause, behind) = what_ended_the_day(
        &over(DayResult::LostCrying, ""),
        &loss(&events, &crowd, &sources),
    );
    assert_eq!(cause, "a-dog");
    let at = Vec2::new(2.0, 0.0);
    assert_eq!(
        behind,
        Some(Behind {
            source: SourceId::Event(louder),
            at
        })
    );

    let sources = Lands(vec![(walker, 8.0)]);
    let (cause, behind) = what_ended_the_day(
        &over(DayResult::LostCrying, ""),
        &loss(&events, &crowd, &sources),
    );
    assert_eq!((cause.as_str(), behind), ("crowd", None));
}

#[test]
fn her_own_share_and_the_traffic_name_no_one_thing() {
    let events = FakeEvents::default();
    let crowd = FakeCrowd::default();
    let car = SourceId::Crowd(CrowdId::Car(ports::CarId(1)));
    let sources = Lands(vec![(car, 1.0)]);
    let mut told = loss(&events, &crowd, &sources);
    let crying = over(DayResult::LostCrying, "");
    assert_eq!(what_ended_the_day(&crying, &told), ("traffic".into(), None));
    told.from_herself = 2.0;
    assert_eq!(what_ended_the_day(&crying, &told), ("self".into(), None));
}

#[test]
fn a_hard_fail_shows_what_struck_her_and_never_another_of_its_row() {
    let mut events = FakeEvents::default();
    event(&mut events, "a_dog", 1.0, 9.0);
    let struck = event(&mut events, "a_dog", 2.0, 0.0);
    let crowd = FakeCrowd::default();
    let sources = Lands(Vec::new());
    let mut told = loss(&events, &crowd, &sources);
    told.struck = Some((struck, "a_dog"));
    let lost = over(DayResult::LostHardFail, "a_dog");
    let (cause, behind) = what_ended_the_day(&lost, &told);
    assert_eq!(
        (cause.as_str(), behind.map(|b| b.source)),
        ("a-dog", Some(SourceId::Event(struck)))
    );
    // Gone: nothing is shown.
    let gone = EventId {
        seat: 90,
        filling: 0,
    };
    told.struck = Some((gone, "a_dog"));
    assert_eq!(what_ended_the_day(&lost, &told).1, None);
}

#[test]
fn one_that_went_in_the_step_it_ended_the_day_in_is_not_shown() {
    let mut events = FakeEvents::default();
    let still_there = event(&mut events, "a_dog", 1.0, 1.0);
    let gone = event(&mut events, "a_dog", 2.0, 9.0);
    events.live.get_mut(gone).expect("it stands").phase = EventPhase::Gone;
    let crowd = FakeCrowd::default();
    let sources = Lands(Vec::new());
    let mut told = loss(&events, &crowd, &sources);
    let (cause, behind) = what_ended_the_day(&over(DayResult::LostCrying, ""), &told);
    assert_eq!(cause, "a-dog", "what it did still counts");
    assert_eq!(behind.map(|b| b.source), Some(SourceId::Event(still_there)));
    told.struck = Some((gone, "a_dog"));
    let caught = over(DayResult::LostHardFail, "a_dog");
    assert_eq!(what_ended_the_day(&caught, &told).1, None);
}

#[test]
fn a_car_strike_shows_the_car_and_a_won_day_and_dusk_have_no_cause() {
    let events = FakeEvents::default();
    let id = ports::CarId(4);
    let mut crowd = FakeCrowd::default();
    crowd.bodies.push(LaneBodyNow::standing(
        CrowdId::Car(id),
        Vec2::new(7.0, 8.0),
        Vec2::DOWN,
    ));
    crowd.struck = Some(id);
    let sources = Lands(Vec::new());
    let told = loss(&events, &crowd, &sources);
    let lost = over(DayResult::LostHardFail, "car_strike");
    let (cause, behind) = what_ended_the_day(&lost, &told);
    let at = Vec2::new(7.0, 8.0);
    assert_eq!(cause, "car");
    assert_eq!(
        behind,
        Some(Behind {
            source: SourceId::Crowd(CrowdId::Car(id)),
            at
        })
    );
    for quiet in [DayResult::Won, DayResult::LostTimeout] {
        assert_eq!(
            what_ended_the_day(&over(quiet, ""), &told),
            (String::new(), None)
        );
    }
}

struct Settled {
    end: DayEnd,
    events: FakeEventsDay,
    news: Vec<RunNews>,
    told: Vec<Told>,
}

fn day_over(number: i64, lost: bool) -> Day {
    let spec = DaySpec::for_day(number, 100.0);
    let ground = Ground {
        home: None,
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let mut day = Day::new(spec, rules, Vec2::ZERO, ground);
    day.engage(&mut Vec::new());
    if lost {
        day.tick(30.0, Vec2::ZERO, ground, &mut Vec::new());
        let (mut run, mut trace) = (RunState::new(), RunTrace::new());
        let told = Told::BabyStateChanged(base::BabyState::Crying);
        day.hear(&told, Vec2::ZERO, ground, &mut run, &mut trace);
    } else {
        day.tick(30.0, Vec2::ZERO, ground, &mut Vec::new());
        let spec = DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG);
        day = Day::new(spec, rules, Vec2::ZERO, ground);
        day.engage(&mut Vec::new());
        day.reach_the_exit();
    }
    day
}

fn settle(day: &Day, run: &mut RunState) -> Settled {
    let (mut events, mut news, mut told) = (FakeEventsDay::default(), Vec::new(), Vec::new());
    let end = finish_day(
        day,
        ("crowd", None),
        Vec2::new(3.0, 4.0),
        true,
        run,
        &mut events,
        &mut news,
        &mut told,
        &mut RunTrace::new(),
    )
    .expect("the day is over");
    Settled {
        end,
        events,
        news,
        told,
    }
}

#[test]
fn a_lost_day_is_told_shown_and_costs_a_nerve() {
    let mut run = RunState::new();
    let nerves = run.header().nerves();
    let settled = settle(&day_over(1, true), &mut run);
    assert_eq!(settled.end.loss_reason(), texts::crying_reason("crowd"));
    assert_eq!(settled.end.lasted_seconds(), 30.0);
    assert!(settled.end.shows_its_cause() && !settled.end.has_a_cause_in_view());
    assert_eq!(settled.events.charges_ended, 1);
    assert_eq!(settled.events.lit_from, []);
    assert_eq!(
        settled.told,
        [Told::DayEnded {
            day: 1,
            result: DayResult::LostCrying,
            cause: "crowd".into(),
            elapsed: 30.0
        }]
    );
    assert_eq!(settled.news[0], RunNews::NervesChanged(nerves - 1));
    assert_eq!(run.day(), 1, "the same day again");
}

#[test]
fn a_section_ends_without_the_calendar() {
    let mut run = RunState::new();
    let settled = settle(&day_over(1, false), &mut run);
    assert!(settled.end.ends_a_section() && !settled.end.shows_its_cause());
    assert_eq!((run.day(), settled.news), (1, Vec::new()));
    assert_eq!(settled.events.lit_from, [], "no fire is lit in the escape");
}

#[test]
fn nothing_is_settled_of_a_day_that_runs() {
    let ground = Ground {
        home: None,
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let day = Day::new(DaySpec::for_day(1, 10.0), rules, Vec2::ZERO, ground);
    let mut events = FakeEventsDay::default();
    let end = finish_day(
        &day,
        ("", None),
        Vec2::ZERO,
        true,
        &mut RunState::new(),
        &mut events,
        &mut Vec::new(),
        &mut Vec::new(),
        &mut RunTrace::new(),
    );
    assert_eq!((end, events.charges_ended), (None, 0));
}
