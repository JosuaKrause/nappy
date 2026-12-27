use super::*;
use crate::Event;
use crate::that_chase::testing::*;
use facts::CityNow;
use ports::{EventNow, EventWord, LiveEvent, SeenGround};
use rows::pursuit_spec::Start;
use rows::{EventDef, PursuitSpec, WarningSpec};
use std::rc::Rc;

fn take() -> TakeSpec {
    TakeSpec::a_passer_by()
}
/// He stands for half a second with his hand up and then runs at somebody.
fn taker() -> Rc<EventDef> {
    row_of(|d| {
        d.warning = WarningSpec::lasting(0.5);
        d.pursuit = Some(
            PursuitSpec::at(150.0)
                .starting_by(Start::SetsOffBesideHer)
                .standing()
                .after_a_passer_by(&take()),
        );
        d.departs_at = 60.0;
    })
}
const COAT: Color = Color {
    r: 0.25,
    g: 0.5,
    b: 0.75,
    a: 1.0,
};
/// The street with her far off to the right in her picture, and walkers at these places from him.
fn with_walkers(at: &[Vec2]) -> Street {
    let mut street = Street::new();
    street.view = SeenGround::around(here());
    street.put_her(here() + Vec2::new(150.0, 0.0));
    let walkers = at.iter().enumerate();
    street.crowd.walkers = walkers
        .map(|(number, at)| (WalkerId(number as u32), here() + *at, COAT))
        .collect();
    street
}
/// He is told in the crowd, so he looks at whom he is after before he has had a turn.
#[test]
fn he_looks_at_the_one_he_is_after_in_the_picture_he_is_put_down_in() {
    let mut street = with_walkers(&[Vec2::new(-80.0, 0.0)]);
    let mut event = made(&mut street, &taker());
    let at = down(-40.0);
    let vehicle = street.others.stand(EventNow::standing(&taker(), at));
    street.tell_in_the_crowd(&mut event, &EventWord::GotOutOf { vehicle, at });
    assert_eq!(event.now().facing, Vec2::new(-1.0, 0.0));
}
/// Out of the van whose row is called `a_row`.
fn out_of_a_van(street: &mut Street) -> Event {
    let mut event = made(street, &taker());
    let at = down(-40.0);
    let vehicle = street.others.stand(EventNow::standing(&taker(), at));
    street.tell(&mut event, &EventWord::GotOutOf { vehicle, at });
    event
}
fn lines(street: &mut Street) -> Vec<String> {
    let lines = street.trace.take().into_iter();
    lines
        .filter(|line| line.kind == "taken")
        .map(|line| line.text)
        .collect()
}

#[test]
fn he_looks_at_the_nearest_through_his_notice_and_keeps_to_them() {
    let mut street = with_walkers(&[Vec2::new(-80.0, 0.0), Vec2::new(0.0, 110.0)]);
    let mut event = out_of_a_van(&mut street);
    street.step(&mut event, 0.2);
    assert_eq!(event.now().facing, Vec2::LEFT);
    // The other is nearer now, and the first is a step on.
    street.crowd.walkers[0].1 += Vec2::new(-2.0, 2.0);
    street.crowd.walkers[1].1 = down(30.0);
    street.step(&mut event, 0.1);
    assert!(event.now().facing.x() < -0.99, "the first one stays his");
    assert_eq!(event.now().place, here());
    // Gone from the street, the other is his.
    street.crowd.walkers.remove(0);
    street.step(&mut event, 0.1);
    assert_eq!(event.now().facing, Vec2::DOWN);
}

#[test]
fn he_runs_at_them_and_the_crowd_gives_them_up_as_he_reaches_them() {
    let mut street = with_walkers(&[Vec2::new(-80.0, 0.0)]);
    let mut event = out_of_a_van(&mut street);
    street.her.run_excess = 1.0;
    street.step(&mut event, 0.5 + STEP);
    let from = event.now().place;
    street.step(&mut event, 0.2);
    let went = event.now().place.distance_to(from);
    assert!((went - take().runs_at() * 0.2).abs() < 0.1, "{went}");
    assert!(lines(&mut street).is_empty() && !event.now().is.holding_somebody);
    street.step(&mut event, 80.0 / take().runs_at());
    assert!(event.now().is.holding_somebody);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(!event.now().is.given_up, "her running changes nothing");
    let walker = here() + Vec2::new(-80.0, 0.0);
    assert_eq!(event.seen().holds, Some((walker, COAT)));
    assert!(event.now().place.distance_to(walker) <= take().contact());
    assert!(street.crowd.walkers.is_empty());
    assert_eq!(told(&street, |line| *line == Told::PasserByTaken), 1);
    let said = lines(&mut street);
    assert_eq!(said.len(), 1);
    assert!(
        said[0].starts_with("'a_row' takes a passer-by at ("),
        "{said:?}"
    );
    assert!(said[0].ends_with("px from her") && !said[0].contains('.'));
    let again = brought_back(&mut street, &event, &asked(&taker()));
    assert_eq!(again.seen().holds, Some((walker, COAT)));
    // He never came for her.
    let began = told(&street, |line| matches!(line, Told::PursuitBegan(_)));
    assert_eq!(began, 0);
}

#[test]
fn with_nobody_in_his_reach_he_goes_back_alone_as_his_second_is_over() {
    let far = Vec2::new(-take().grabs_within() - 1.0, 0.0);
    let mut street = with_walkers(&[far]);
    let mut event = out_of_a_van(&mut street);
    street.step(&mut event, 0.4);
    assert!(event.now().phase < EventPhase::Leaving);
    street.step(&mut event, 0.2);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().is.given_up && event.seen().holds.is_none());
    let said = lines(&mut street);
    assert_eq!(said.len(), 1);
    assert!(said[0].starts_with("'a_row' takes nobody at ("));
    assert!(said[0].ends_with(": no passer-by in reach"), "{said:?}");
}

#[test]
fn one_he_does_not_reach_in_time_gets_away_also_over_a_stay_out_of_the_world() {
    let mut street = with_walkers(&[Vec2::new(-60.0, 0.0)]);
    let mut event = out_of_a_van(&mut street);
    let half = take().gives_up_after() * 0.5;
    let runs = |street: &mut Street, event: &mut Event, seconds: f64| {
        for _ in 0..(seconds / STEP) as u32 {
            street.crowd.walkers[0].1 = event.now().place - Vec2::new(60.0, 0.0);
            street.step(event, STEP);
        }
    };
    runs(&mut street, &mut event, 0.5 + half);
    let mut event = brought_back(&mut street, &event, &asked(&taker()));
    runs(&mut street, &mut event, half - 0.1);
    assert!(event.now().phase < EventPhase::Leaving);
    runs(&mut street, &mut event, 0.2);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    let said = lines(&mut street);
    assert!(said[0].starts_with("'a_row'"), "the van's name is kept");
    assert!(said[0].ends_with(": none reached in time"), "{said:?}");
}

#[test]
fn he_lets_go_of_one_who_gets_out_of_his_reach() {
    let reach = take().grabs_within();
    let mut street = with_walkers(&[Vec2::new(10.0 - reach, 0.0), Vec2::new(0.0, 200.0)]);
    street.view = SeenGround::around(here());
    street.view.picture = base::Rect::at(here() - Vec2::new(400.0, 400.0), Vec2::new(800.0, 800.0));
    let mut event = out_of_a_van(&mut street);
    street.crowd.walkers[0].1 = here() + Vec2::new(-(reach - 5.0), 0.0);
    street.crowd.walkers[1].1 = down(reach - 1.0);
    street.step(&mut event, STEP);
    assert_eq!(event.now().facing, Vec2::LEFT);
    // A step on he is out of reach, and the other one is in it.
    street.crowd.walkers[0].1 = here() + Vec2::new(-(reach + 5.0), 0.0);
    street.step(&mut event, STEP);
    assert_eq!(event.now().facing, Vec2::DOWN);
}

#[test]
fn he_keeps_facing_the_one_he_runs_at_and_stops_on_them() {
    let mut street = with_walkers(&[Vec2::new(-200.0, 0.0)]);
    let mut event = out_of_a_van(&mut street);
    street.step(&mut event, 0.5 + STEP);
    street.crowd.walkers[0].1 = event.now().place + Vec2::new(0.0, 100.0);
    // Farther than the walker goes in a step, so the nearest is picked again: it is the same one.
    street.step(&mut event, STEP);
    assert_eq!(event.now().facing, Vec2::DOWN);
    // One long step takes him up to them and no farther.
    let at = event.now().place + Vec2::new(0.0, 40.0);
    street.crowd.walkers[0].1 = at;
    event.mind_her(&street.her);
    street.around(|around| event.step(around, 0.5));
    assert_eq!(event.now().place, at);
}

/// A crowd that shows him somebody and will not give them up: they went in somewhere in the same step.
struct Gone;

impl ports::PassersBy for Gone {
    fn walker_near(
        &self,
        _city: CityNow<'_>,
        at: Vec2,
        _reach: f64,
        _inside: base::Rect,
    ) -> Option<(WalkerId, Vec2)> {
        Some((WalkerId(0), at + Vec2::new(-10.0, 0.0)))
    }
    fn walker_still_near(
        &self,
        _city: CityNow<'_>,
        _at: Vec2,
        _reach: f64,
    ) -> Option<(WalkerId, Vec2)> {
        None
    }
    fn give_up_the_walker(
        &mut self,
        _city: CityNow<'_>,
        _walker: WalkerId,
        _huts: &mut dyn ports::HutLines,
    ) -> Option<(Vec2, Color)> {
        None
    }
}

#[test]
fn where_the_crowd_gives_nobody_up_he_goes_back_with_nobody() {
    let mut street = with_walkers(&[]);
    let mut event = out_of_a_van(&mut street);
    for _ in 0..40 {
        event.mind_her(&street.her);
        street.around(|around| {
            around.passers_by = Box::leak(Box::new(Gone));
            event.step(around, STEP);
        });
    }
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.now().is.given_up && !event.now().is.holding_somebody);
    assert_eq!(told(&street, |line| *line == Told::PasserByTaken), 0);
    let said = lines(&mut street);
    assert!(said[0].ends_with(": none reached in time"), "{said:?}");
}

#[test]
fn how_far_he_had_got_with_them_is_kept_while_he_is_out_of_the_world() {
    let mut street = with_walkers(&[Vec2::new(-200.0, 0.0)]);
    let mut event = out_of_a_van(&mut street);
    street.step(&mut event, 0.8);
    let mut again = brought_back(&mut street, &event, &asked(&taker()));
    street.crowd.walkers.clear();
    street.step(&mut again, 0.1);
    // He was running at somebody: not the line of one who never found anybody.
    let said = lines(&mut street);
    assert!(said[0].ends_with(": none reached in time"), "{said:?}");
}

#[test]
fn one_who_is_on_his_way_back_takes_nobody() {
    let mut street = with_walkers(&[Vec2::new(-10.0, 0.0)]);
    let mut core = ports::FakeCore::of(&taker(), here());
    core.phase = EventPhase::Leaving;
    let mut grab = Grab::default();
    street.around(|around| grab.step(&mut core, around, STEP));
    assert_eq!(street.crowd.walkers.len(), 1);
    assert!(core.ended.is_empty() && grab.stage == Stage::Waiting);
}

/// Whom he runs at is still his out of her picture, though another stands nearer in it.
#[test]
fn the_one_he_runs_at_stays_his_out_of_her_view() {
    let mut street = with_walkers(&[Vec2::new(-150.0, 0.0)]);
    let mut event = out_of_a_van(&mut street);
    street.step(&mut event, 0.5 + STEP);
    // Her picture holds him and not the one he runs at; another walker stands in it, nearer him.
    street.view.picture = base::Rect::at(here() - Vec2::new(40.0, 100.0), Vec2::new(200.0, 200.0));
    let other = event.now().place + Vec2::new(0.0, 40.0);
    street.crowd.walkers.push((WalkerId(7), other, COAT));
    street.step(&mut event, 1.5);
    assert!(event.now().is.holding_somebody);
    assert_eq!(
        event.seen().holds,
        Some((here() + Vec2::new(-150.0, 0.0), COAT))
    );
}

#[test]
fn one_out_of_her_picture_is_nobody_he_goes_for() {
    let mut street = with_walkers(&[Vec2::new(-80.0, 0.0)]);
    street.view.picture = base::Rect::at(here() - Vec2::new(40.0, 100.0), Vec2::new(200.0, 200.0));
    let mut event = out_of_a_van(&mut street);
    let as_put_down = event.now().facing;
    street.step(&mut event, 0.4);
    // With nobody to look at he goes on looking the way he was put down: out from the van.
    assert_eq!((event.now().facing, as_put_down), (Vec2::DOWN, Vec2::DOWN));
    street.step(&mut event, 0.2);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    assert!(event.seen().holds.is_none() && street.crowd.walkers.len() == 1);
}
