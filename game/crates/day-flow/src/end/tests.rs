use super::*;
use crate::day::{DayRules, Ground};
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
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

fn settle(day: &mut Day, run: &mut RunState) -> Settled {
    settle_behind(day, None, run)
}

fn settle_behind(day: &mut Day, behind: Option<Behind>, run: &mut RunState) -> Settled {
    let (mut events, mut news, mut told) = (FakeEventsDay::default(), Vec::new(), Vec::new());
    let end = finish_day(
        day,
        ("crowd", behind),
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
    let settled = settle(&mut day_over(1, true), &mut run);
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
    let settled = settle(&mut day_over(1, false), &mut run);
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
    let mut day = Day::new(DaySpec::for_day(1, 10.0), rules, Vec2::ZERO, ground);
    let mut events = FakeEventsDay::default();
    let end = finish_day(
        &mut day,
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

/// Day `number` won by carrying her home asleep, on a street with her door at (10, 10).
fn day_won_home(number: i64) -> Day {
    let lines: Vec<String> = (0..30)
        .map(|y| {
            (0..30)
                .map(|x| if (x, y) == (10, 10) { 'H' } else { '.' })
                .collect()
        })
        .collect();
    let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let map = CityDraft::drawn(&lattice, &lines)
        .expect("letters it knows")
        .finish();
    let today = facts::Today::new(&map);
    let ground = Ground {
        home: Some(facts::CityNow {
            map: &map,
            today: &today,
        }),
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let home = map.grid().middle_of(base::Cell::new(10, 10));
    let mut day = Day::new(DaySpec::for_day(number, 100.0), rules, Vec2::ZERO, ground);
    day.engage(&mut Vec::new());
    let (mut run, mut trace) = (RunState::new(), RunTrace::new());
    day.hear(&Told::ReturnBegan, home, ground, &mut run, &mut trace);
    assert_eq!(day.over().map(|over| over.result), Some(DayResult::Won));
    day
}

fn final_run(tasks_done: bool) -> RunState {
    let mut run = RunState::new();
    run.header_mut().set_day(base::tuning::RUN_LENGTH_DAYS);
    if tasks_done {
        run.resistance_mut()
            .set_progress(base::tuning::RESISTANCE_GOAL);
        run.resistance_mut().record_the_sabotage();
    }
    run
}

#[test]
fn a_won_day_lights_what_she_never_met_and_moves_the_calendar_on() {
    let mut run = RunState::new();
    let settled = settle(&mut day_won_home(1), &mut run);
    assert_eq!(settled.events.lit_from, [Vec2::new(3.0, 4.0)]);
    assert_eq!(settled.events.charges_ended, 1);
    assert!(!settled.end.shows_its_cause());
    assert!(!settled.end.ends_a_section() && !settled.end.ends_the_run());
    assert_eq!(run.day(), 2);
}

#[test]
fn the_last_night_with_every_task_done_hands_over_and_keeps_the_calendar() {
    let mut run = final_run(true);
    assert!(hands_over_to_the_escape(DayResult::Won, &run, true));
    let settled = settle(&mut day_won_home(base::tuning::RUN_LENGTH_DAYS), &mut run);
    assert!(settled.end.continues_into_the_escape() && !settled.end.ends_the_run());
    assert_eq!(
        run.day(),
        base::tuning::RUN_LENGTH_DAYS,
        "the save keeps the run"
    );
    // A lost night, an authored scene and a run without the tasks hand nothing over.
    let run = final_run(true);
    assert!(!hands_over_to_the_escape(DayResult::LostCrying, &run, true));
    assert!(!hands_over_to_the_escape(DayResult::Won, &run, false));
    assert!(!hands_over_to_the_escape(
        DayResult::Won,
        &final_run(false),
        true
    ));
    let mut early = final_run(true);
    early
        .header_mut()
        .set_day(base::tuning::RUN_LENGTH_DAYS - 1);
    assert!(!hands_over_to_the_escape(DayResult::Won, &early, true));
    let mut run = final_run(false);
    let settled = settle(&mut day_won_home(base::tuning::RUN_LENGTH_DAYS), &mut run);
    assert!(settled.end.ends_the_run() && !settled.end.continues_into_the_escape());
}

#[test]
fn the_last_nerve_ends_the_run_or_sends_it_back() {
    let mut run = RunState::new();
    let nerves = run.header().nerves();
    for _ in 1..nerves {
        let settled = settle(&mut day_over(1, true), &mut run);
        assert!(!settled.end.ends_the_run() && !settled.end.sends_the_run_back());
    }
    let goes_back = run.a_loss_goes_back_to_the_checkpoint();
    let settled = settle(&mut day_over(1, true), &mut run);
    assert_eq!(settled.end.sends_the_run_back(), goes_back);
    assert_eq!(settled.end.ends_the_run(), !goes_back);
}

#[test]
fn dusk_costs_a_nerve_and_names_no_cause() {
    let ground = Ground {
        home: None,
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let mut day = Day::new(DaySpec::for_day(1, 10.0), rules, Vec2::ZERO, ground);
    day.engage(&mut Vec::new());
    day.tick(11.0, Vec2::ZERO, ground, &mut Vec::new());
    let over = day.over().expect("dusk").clone();
    let nothing = TheLoss {
        struck: None,
        events: None,
        crowd: None,
        from_herself: 3.0,
    };
    let (cause, behind) = what_ended_the_day(&over, &nothing);
    assert_eq!((cause.as_str(), behind), ("", None));
    let mut run = RunState::new();
    let nerves = run.header().nerves();
    let settled = settle(&mut day, &mut run);
    assert_eq!(settled.end.loss_reason(), texts::DAY_LOST_DUSK);
    assert_eq!(settled.news[0], RunNews::NervesChanged(nerves - 1));
    assert_eq!(settled.end.lasted_seconds(), 10.0);
}

#[test]
fn a_section_won_at_a_way_out_carries_the_way() {
    let ground = Ground {
        home: None,
        route: None,
    };
    let rules = DayRules {
        is_invincible: false,
        daylight: 1.0,
    };
    let mut spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut exits = base::OrderedMap::new();
    exits.insert(base::CityExit::Tunnel, Vec2::new(5.0, 5.0));
    spec.use_exits(&exits, 100.0, 32.0);
    let mut day = Day::new(spec, rules, Vec2::ZERO, ground);
    day.engage(&mut Vec::new());
    day.tick(1.0, Vec2::new(5.0, 5.0), ground, &mut Vec::new());
    let settled = settle(&mut day, &mut RunState::new());
    assert_eq!(settled.end.exit_taken(), base::CityExit::Tunnel as i64);
}

/// Each cause of loss: with its event standing, with it out of the picture, with it gone in that step, and where the
/// walk has no events or no such car at all.
#[test]
fn what_is_shown_behind_each_cause_of_loss() {
    let far = 9000.0;
    for x in [1.0, far] {
        let mut events = FakeEvents::default();
        let dog = event(&mut events, "a_dog", x, 5.0);
        let crowd = FakeCrowd::default();
        let sources = Lands(Vec::new());
        let mut told = loss(&events, &crowd, &sources);
        let shown = Some(Behind {
            source: SourceId::Event(dog),
            at: Vec2::new(x, 0.0),
        });
        // Out of the picture it is still what did it: the view leans toward its place.
        let (cause, behind) = what_ended_the_day(&over(DayResult::LostCrying, ""), &told);
        assert_eq!((cause.as_str(), behind), ("a-dog", shown));
        told.struck = Some((dog, "a_dog"));
        let lost = over(DayResult::LostHardFail, "a_dog");
        let (cause, behind) = what_ended_the_day(&lost, &told);
        assert_eq!((cause.as_str(), behind), ("a-dog", shown));
        events.live.get_mut(dog).expect("it stands").phase = EventPhase::Gone;
        let mut told = loss(&events, &crowd, &sources);
        assert_eq!(
            what_ended_the_day(&over(DayResult::LostCrying, ""), &told),
            ("a-dog".into(), None)
        );
        told.struck = Some((dog, "a_dog"));
        assert_eq!(what_ended_the_day(&lost, &told).1, None);
    }
    // The building has no crowd, and a world with no events shows none; a car that has left the street is not shown.
    let crowd = FakeCrowd {
        struck: Some(ports::CarId(3)),
        ..FakeCrowd::default()
    };
    let sources = Lands(Vec::new());
    let events = FakeEvents::default();
    let car = over(DayResult::LostHardFail, "car_strike");
    let told = loss(&events, &crowd, &sources);
    assert_eq!(what_ended_the_day(&car, &told), ("car".into(), None));
    let nothing = TheLoss {
        struck: Some((
            EventId {
                seat: 0,
                filling: 0,
            },
            "a_dog",
        )),
        events: None,
        crowd: None,
        from_herself: 0.0,
    };
    assert_eq!(what_ended_the_day(&car, &nothing), ("car".into(), None));
    let lost = over(DayResult::LostHardFail, "a_dog");
    assert_eq!(what_ended_the_day(&lost, &nothing), ("a-dog".into(), None));
}

#[test]
fn what_is_behind_a_loss_stands_on_its_end_and_a_car_is_named() {
    let at = Vec2::new(40.0, 50.0);
    let car = ports::CarId(2);
    for (source, body) in [
        (
            SourceId::Crowd(CrowdId::Car(car)),
            Some(CauseBody::Car(car.0)),
        ),
        (SourceId::Crowd(CrowdId::Walker(ports::WalkerId(1))), None),
    ] {
        let behind = Some(Behind { source, at });
        let end = settle_behind(&mut day_over(1, true), behind, &mut RunState::new()).end;
        assert!(end.has_a_cause_in_view());
        assert_eq!((end.cause_stands_at(), end.cause_body()), (at, body));
    }
}

#[test]
fn the_won_last_night_gives_a_nerve_back() {
    let mut run = RunState::new();
    settle(&mut day_over(1, true), &mut run);
    let after_a_loss = run.header().nerves();
    run.header_mut().set_day(base::tuning::RUN_LENGTH_DAYS);
    run.resistance_mut()
        .set_progress(base::tuning::RESISTANCE_GOAL);
    run.resistance_mut().record_the_sabotage();
    let settled = settle(&mut day_won_home(base::tuning::RUN_LENGTH_DAYS), &mut run);
    assert!(settled.end.continues_into_the_escape());
    assert_eq!(run.header().nerves(), after_a_loss + 1);
}

#[test]
fn a_won_day_never_sends_the_run_back() {
    let mut run = RunState::new();
    for _ in 1..run.header().nerves() {
        settle(&mut day_over(1, true), &mut run);
    }
    assert!(run.a_loss_goes_back_to_the_checkpoint());
    let settled = settle(&mut day_won_home(run.day()), &mut run);
    assert!(!settled.end.sends_the_run_back());
}

#[test]
fn a_crying_day_shows_an_event_of_the_name_that_is_its_cause() {
    let mut events = FakeEvents::default();
    let first = event(&mut events, "a_dog", 1.0, 3.0);
    event(&mut events, "a_dog", 2.0, 3.0);
    event(&mut events, "a_bus", 3.0, 4.0);
    let crowd = FakeCrowd::default();
    let sources = Lands(Vec::new());
    let told = loss(&events, &crowd, &sources);
    let (cause, behind) = what_ended_the_day(&over(DayResult::LostCrying, ""), &told);
    // Two dogs together outweigh the bus, and of equal dogs the first stands.
    assert_eq!(cause, "a-dog");
    assert_eq!(behind.map(|b| b.source), Some(SourceId::Event(first)));
}

#[test]
fn what_landed_nothing_is_no_cause() {
    let mut events = FakeEvents::default();
    event(&mut events, "a_dog", 1.0, 0.0);
    let crowd = FakeCrowd::default();
    let sources = Lands(Vec::new());
    let crying = over(DayResult::LostCrying, "");
    let quiet = what_ended_the_day(&crying, &loss(&events, &crowd, &sources));
    let empty = FakeEvents::default();
    let nothing = what_ended_the_day(&crying, &loss(&empty, &crowd, &sources));
    assert_eq!(quiet, nothing);
}

#[test]
fn a_day_is_finished_once() {
    let mut run = RunState::new();
    let nerves = run.header().nerves();
    let mut day = day_over(1, true);
    settle(&mut day, &mut run);
    let (mut events, mut news, mut told) = (FakeEventsDay::default(), Vec::new(), Vec::new());
    let again = finish_day(
        &mut day,
        ("crowd", None),
        Vec2::ZERO,
        true,
        &mut run,
        &mut events,
        &mut news,
        &mut told,
        &mut RunTrace::new(),
    );
    assert_eq!((again, events.charges_ended), (None, 0));
    assert_eq!((news, told), (Vec::new(), Vec::new()));
    assert_eq!(run.header().nerves(), nerves - 1);
    let mut run = RunState::new();
    let mut day = day_won_home(1);
    settle(&mut day, &mut run);
    assert!(day.settle().is_none());
    assert_eq!(run.day(), 2);
}

/// The cyclist whom the run draws as the pelican is named by what she saw, not by its row.
#[test]
fn a_day_lost_to_the_pelican_names_the_pelican() {
    let mut events = FakeEvents::default();
    let bird = event(&mut events, "pelican", 1.0, 0.0);
    let crowd = FakeCrowd::default();
    let sources = Lands(Vec::new());
    let mut told = loss(&events, &crowd, &sources);
    told.struck = Some((bird, "pelican"));
    let (cause, behind) = what_ended_the_day(&over(DayResult::LostHardFail, "cyclist"), &told);
    assert_eq!(cause, "pelican");
    assert_eq!(
        behind.map(|behind| behind.source),
        Some(SourceId::Event(bird))
    );
}
