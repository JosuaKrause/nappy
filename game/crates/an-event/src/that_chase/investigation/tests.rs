use super::*;
use crate::that_chase::testing::*;
use base::VehicleFootprint;
use ports::{EventNow, EventWord, FakeCore, LiveEvent, SeenGround};
use rows::route_spec::Kind;
use rows::{BodySpec, FieldSpec, HuntSpec, NoticeSpec, RouteSpec, VehicleSpec};

/// A police car that stops for her within 150 px and lets one man out; it is heard to 200 px.
fn car() -> Rc<EventDef> {
    row_of(|d| {
        d.look = rows::LookSpec::of(rows::event_def::Look::PoliceCar);
        let ground = VehicleFootprint::of("police_car").shape(false);
        d.body = BodySpec::footprint(ground).walked_round().going_on();
        d.vehicle = Some(VehicleSpec::driving().on_the_ground_of("police_car"));
        d.route = RouteSpec::at(60.0, Kind::AlongStreet);
        d.notice = Some(NoticeSpec::at(150.0));
        d.hunting = Some(HuntSpec::letting_out(1));
        d.field = FieldSpec::of(10.0, 40.0, 200.0);
    })
}
fn van() -> Rc<EventDef> {
    row_of(|d| {
        d.notice = Some(NoticeSpec::at(150.0));
        d.hunting = Some(HuntSpec::letting_out(1));
    })
}
/// Clear of every junction of the drawn ground.
fn on_the_road() -> Vec2 {
    down(200.0)
}
/// One turn of it.
fn turn(street: &mut Street, it: &mut Investigation, core: &mut FakeCore) {
    street.around(|around| it.step(core, around, STEP));
}
fn waiting(row: &Rc<EventDef>, at: Vec2) -> (Investigation, FakeCore) {
    let mut core = FakeCore::of(row, at);
    core.is_waiting = true;
    (Investigation::of(row), core)
}

type Change = fn(&mut Street, &mut FakeCore);

#[test]
fn it_stops_only_where_every_one_of_its_conditions_holds() {
    let near = on_the_road() + Vec2::new(0.0, 149.0);
    let tries: [(&str, bool, Change); 7] = [
        ("all of them", true, |_, _| {}),
        ("out of its notice", false, |street, _| {
            street.put_her(on_the_road() + Vec2::new(0.0, 151.0));
        }),
        ("behind a wall", false, |street, _| {
            wall_across(street, 33..34);
        }),
        ("its men not whole in her view", false, |_, core| {
            core.share_in_view = 0.9;
        }),
        ("too near her, or nobody to take", false, |_, core| {
            core.may_let_men_out = false;
        }),
        ("its tail in a junction's box", false, |street, core| {
            core.place = here();
            street.put_her(down(100.0));
        }),
        ("nobody is there", false, |_, core| {
            core.place = down(-700.0);
        }),
    ];
    for (name, stops, change) in tries {
        let mut street = Street::new();
        street.put_her(near);
        let (mut it, mut core) = waiting(&car(), on_the_road());
        change(&mut street, &mut core);
        turn(&mut street, &mut it, &mut core);
        assert_eq!(!core.is_waiting, stops, "{name}");
        assert_eq!(
            (it.owed, it.says(AbilityAsk::StandsForHer)),
            (u32::from(stops), stops)
        );
        assert_eq!(it.says(AbilityAsk::RunsItsRoute), !stops, "{name}");
    }
}

#[test]
fn a_van_that_drives_nowhere_may_stand_in_a_box() {
    let mut street = Street::new();
    street.put_her(down(100.0));
    let (mut it, mut core) = waiting(&van(), here());
    turn(&mut street, &mut it, &mut core);
    assert!(!core.is_waiting);
}

#[test]
fn it_stands_until_its_man_is_back_and_does_not_stop_twice() {
    let mut street = Street::new();
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let (mut it, mut core) = waiting(&car(), on_the_road());
    turn(&mut street, &mut it, &mut core);
    turn(&mut street, &mut it, &mut core);
    assert!(it.stands_for_her(), "he is not out yet");
    let man = street.others.stand(EventNow::standing(&van(), here()));
    street.around(|around| it.begin(&Begin::LettingOut(man), &mut core, None, &mut around.on));
    assert!((it.owed, it.says(AbilityAsk::MenAreOut)) == (0, true));
    turn(&mut street, &mut it, &mut core);
    assert!(it.stands_for_her() && core.begun.is_empty());
    street.others.live.get_mut(man).expect("he").phase = EventPhase::Gone;
    turn(&mut street, &mut it, &mut core);
    assert!(!it.says(AbilityAsk::MenAreOut) && it.says(AbilityAsk::RunsItsRoute));
    assert_eq!(core.begun, [Begin::StandingForHer(150.0)]);
    turn(&mut street, &mut it, &mut core);
    assert_eq!((core.begun.len(), it.owed), (1, 0));
}

#[test]
fn a_car_that_stood_is_quiet_until_it_has_left_her_and_a_van_is_not() {
    let mut street = Street::new();
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let (mut it, mut core) = waiting(&car(), on_the_road());
    assert_eq!(it.loudness(&core), None, "as it drives up");
    turn(&mut street, &mut it, &mut core);
    assert_eq!(it.loudness(&core), Some(0.0));
    it.owed = 0;
    turn(&mut street, &mut it, &mut core);
    let body = car().ground_shape().expect("a car's").reach();
    for (away, sounds) in [
        (200.0 + body - 1.0, false),
        (200.0 + body + 1.0, true),
        (50.0, true),
    ] {
        street.put_her(on_the_road() + Vec2::new(0.0, away));
        turn(&mut street, &mut it, &mut core);
        assert_eq!(it.loudness(&core).is_none(), sounds, "{away}");
    }
    let (mut it, mut core) = waiting(&van(), on_the_road());
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    turn(&mut street, &mut it, &mut core);
    assert_eq!((core.is_waiting, it.loudness(&core)), (false, None));
}

#[test]
fn what_it_owes_and_that_it_is_done_are_kept_and_it_owes_nobody_once_it_leaves() {
    let mut street = Street::new();
    street.view = SeenGround::around(on_the_road());
    let mut asked = asked(&van());
    asked.at = on_the_road();
    street.put_her(on_the_road() + Vec2::new(0.0, 60.0));
    let mut event = street.make_with(&asked, &Chasers);
    street.tell(&mut event, &EventWord::LetsOutAs(van()));
    street.step(&mut event, STEP);
    let owed = |event: &crate::Event| event.now().vehicle.as_ref().map(|van| van.officers_owed);
    assert_eq!(owed(&event), Some(1));
    let again = brought_back(&mut street, &event, &asked);
    assert_eq!((owed(&again), again.save()), (Some(1), event.save()));
    assert!(!again.now().is.waiting);
    street.tell(&mut event, &EventWord::Retire);
    assert_eq!(owed(&event), Some(0));
    let (mut it, mut core) = waiting(&car(), on_the_road());
    (it.is_done, it.has_left_her) = (true, true);
    let saved = it.save(&core).expect("its state");
    let mut again = Investigation::of(&car());
    street.around(|around| again.restore(&saved, &mut core, &mut around.on));
    assert!(again.is_done && again.has_left_her);
}

/// The man of a van that stops only where he gets out no nearer her than `gap`.
fn man(gap: f64) -> Rc<EventDef> {
    row_of(|d| {
        d.pursuit = Some(
            rows::PursuitSpec::at(150.0)
                .starting_by(rows::pursuit_spec::Start::SetsOffBesideHer)
                .standing()
                .let_out_no_nearer_than(gap),
        );
    })
}
/// The van on the road with her 100 px off, told whom it lets out; whether it has stopped for her after a step.
fn stops(street: &mut Street, man: Rc<EventDef>) -> bool {
    street.view = SeenGround::around(on_the_road());
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let mut at = asked(&van());
    at.at = on_the_road();
    let mut event = street.make_with(&at, &Chasers);
    street.tell(&mut event, &EventWord::LetsOutAs(man));
    street.step(&mut event, STEP);
    !event.now().is.waiting
}

#[test]
fn it_does_not_stop_where_its_man_would_get_out_nearer_her_than_his_row_allows() {
    assert!(stops(&mut Street::new(), man(40.0)));
    assert!(!stops(&mut Street::new(), man(140.0)));
}

#[test]
fn a_van_whose_man_takes_a_passer_by_waits_for_one_in_his_reach() {
    let taker = row_of(|d| {
        d.pursuit = Some(
            rows::PursuitSpec::at(150.0)
                .starting_by(rows::pursuit_spec::Start::SetsOffBesideHer)
                .standing()
                .after_a_passer_by(&rows::TakeSpec::a_passer_by()),
        );
    });
    assert!(!stops(&mut Street::new(), taker.clone()));
    let mut street = Street::new();
    let coat = base::Color {
        r: 0.0,
        g: 0.0,
        b: 0.0,
        a: 1.0,
    };
    let walker = (
        ports::WalkerId(1),
        on_the_road() + Vec2::new(-60.0, 0.0),
        coat,
    );
    street.crowd.walkers = vec![walker];
    assert!(stops(&mut street, taker));
}

#[test]
fn nobody_is_out_before_he_is_put_down_and_one_walking_back_is_out_still() {
    let mut street = Street::new();
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let (mut it, mut core) = waiting(&car(), on_the_road());
    turn(&mut street, &mut it, &mut core);
    assert!(it.stands_for_her() && !it.says(AbilityAsk::MenAreOut));
    let man = street.others.stand(EventNow::standing(&van(), here()));
    street.around(|around| it.begin(&Begin::LettingOut(man), &mut core, None, &mut around.on));
    street.others.live.get_mut(man).expect("he").phase = EventPhase::Leaving;
    turn(&mut street, &mut it, &mut core);
    assert!(it.says(AbilityAsk::MenAreOut) && core.begun.is_empty());
    // Whom it has let out is what its vehicle shows.
    let mut now = EventNow::standing(&car(), on_the_road());
    now.vehicle = Some(ports::VehicleNow {
        has_parked: true,
        officers_owed: 7,
        lets_out: None,
        officers: Vec::new(),
        doors: Vec::new(),
    });
    let mut seen = ports::EventSeen::of(&now);
    it.shows(&mut now, &mut seen);
    let vehicle = now.vehicle.expect("it is one");
    assert_eq!((vehicle.officers_owed, vehicle.officers), (0, vec![man]));
}

/// The men a vehicle shows it has still to put down.
fn owes(it: &Investigation) -> u32 {
    let mut now = EventNow::standing(&van(), on_the_road());
    now.vehicle = Some(ports::VehicleNow {
        has_parked: true,
        officers_owed: 7,
        lets_out: None,
        officers: Vec::new(),
        doors: Vec::new(),
    });
    let mut seen = ports::EventSeen::of(&now);
    it.shows(&mut now, &mut seen);
    now.vehicle.expect("it is one").officers_owed
}

#[test]
fn it_owes_every_man_its_row_lets_out_and_is_not_done_before_each_is_back() {
    let two = row_of(|d| {
        d.notice = Some(NoticeSpec::at(150.0));
        d.hunting = Some(HuntSpec::letting_out(2));
    });
    let mut street = Street::new();
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let (mut it, mut core) = waiting(&two, on_the_road());
    turn(&mut street, &mut it, &mut core);
    assert_eq!(owes(&it), 2);
    let men = [1, 0].map(|left| {
        let man = street.others.stand(EventNow::standing(&van(), here()));
        street.around(|around| it.begin(&Begin::LettingOut(man), &mut core, None, &mut around.on));
        turn(&mut street, &mut it, &mut core);
        assert_eq!(owes(&it), left);
        man
    });
    for (man, is_done) in men.into_iter().zip([false, true]) {
        street.others.live.get_mut(man).expect("he").phase = EventPhase::Gone;
        turn(&mut street, &mut it, &mut core);
        assert_eq!(!core.begun.is_empty(), is_done);
    }
}

#[test]
fn a_car_brought_back_stands_for_her_before_its_first_turn() {
    let mut street = Street::new();
    street.put_her(on_the_road() + Vec2::new(0.0, 100.0));
    let (mut it, mut core) = waiting(&car(), on_the_road());
    turn(&mut street, &mut it, &mut core);
    let saved = it.save(&core).expect("its state");
    let mut again = Investigation::of(&car());
    street.around(|around| again.restore(&saved, &mut core, &mut around.on));
    assert!(again.says(AbilityAsk::StandsForHer) && !again.says(AbilityAsk::RunsItsRoute));
}
