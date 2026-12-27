//! The parts of a step and who is asked in each, what ends with a day, and who is behind its loss.

use super::super::PlannedBy;
use super::{EAST, Street, dressed};
use base::Vec2;
use facts::{EventPlan, WorldMap};
use ports::{
    ComesBy, DaysPlans, EventsAtHand, ExcitementSources, InLine, LiveEvents, SourceId, Told,
    Warned, WarnedBy,
};
use rows::DaySpec;

fn begin(street: &mut Street, planned: PlannedBy) {
    let mut sender = std::mem::take(&mut street.sender);
    let day = DaySpec::for_day(1, base::tuning::day_length(1));
    street.with(|manager, around| manager.begin_day(&day, planned, &mut sender, around));
    street.sender = sender;
}

#[test]
fn a_step_asks_the_sender_part_by_part_in_the_days_order() {
    let asked = |sends_on_her_way: bool, she_is_here: bool| {
        let mut street = Street::new(dressed::nothing);
        street.sends_on_her_way = sends_on_her_way;
        street.she_is_here = she_is_here;
        street.step(0.1);
        street.sender.calls
    };
    let all = [
        "draw",
        "site",
        "place",
        "encounters",
        "sets off",
        "officers",
    ];
    assert_eq!(asked(true, true), all);
    let under_a_scene = ["draw", "encounters", "sets off", "officers"];
    assert_eq!(asked(false, true), under_a_scene);
    assert!(asked(true, false).is_empty());
}

#[test]
fn a_warning_is_answered_by_whoever_put_it_up() {
    let mut street = Street::new(dressed::nothing);
    for by in [WarnedBy::Sender, WarnedBy::Resistance] {
        let warned = Warned {
            row: street.row("loose_dog").as_warned_first(),
            logged_name: "loose_dog".to_owned(),
            is_the_pelican: false,
            by,
            way: ComesBy::ItsOwners(0),
            place: Vec2::new(900.0, 48.0),
            her: street.her.place,
            along: None,
        };
        street.manager.at_hand().1.put_up(warned);
    }
    // Far longer than any warning runs.
    street.step(30.0);
    assert_eq!(street.sender.warnings_due.len(), 1);
    assert_eq!(street.resistance.warnings_due.len(), 1);
}

/// The place in a hut's line that one who left the world held is given back as the next step begins, not before.
#[test]
fn a_place_in_a_huts_line_is_given_back_at_the_next_step() {
    let mut street = Street::new(dressed::waits_at_a_hut);
    let id = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let line = (facts::GateId(3), InLine::Event(id));
    street.huts.lines = vec![line];
    street.tell(id, ports::EventWord::TakeAway);
    street.step(0.1);
    assert_eq!(street.huts.lines, [line]);
    street.step(0.1);
    assert!(street.huts.lines.is_empty());
}

/// Behind the title the masts go on speaking and what is over still leaves.
#[test]
fn behind_the_title_the_broadcast_runs_on_and_what_is_over_leaves() {
    let mut street = Street::new(dressed::nothing);
    let row = street.rows.mast().expect("a row of the catalogue");
    let mut plan = EventPlan::as_it_stands(&row, Vec2::new(200.0, 48.0), EAST);
    plan.stand_as_a_mast("mast");
    let mast = street.plans.add(plan);
    let gone = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.tell(gone, ports::EventWord::TakeAway);
    street.she_is_here = false;
    street.step(2.0);
    assert!(street.manager.living().now(gone).is_none());
    street.she_is_here = true;
    street.step(1.0);
    let id = street.manager.living().of_plan(mast).expect("it is near");
    // Three seconds of the day, and the step it takes then.
    assert_eq!(street.manager.living().now(id).expect("it lives").age, 4.0);
}

/// The escape and a scene are planned whole, so what comes again there comes by its own clock from the start.
#[test]
fn what_comes_again_is_found_as_a_walk_planned_whole_begins() {
    for (planned, comes) in [
        (PlannedBy::Dawn, false),
        (PlannedBy::TheEscape, true),
        (PlannedBy::AScene, true),
    ] {
        let mut street = Street::new(dressed::nothing);
        let at = Vec2::new(2000.0, 48.0);
        let mut plan = EventPlan::as_it_stands(&street.row("dog_walker"), at, EAST);
        plan.come_again_every(10.0);
        plan.come_first_in(5.0);
        let plan = street.plans.add(plan);
        begin(&mut street, planned);
        street.her_at(Vec2::new(1900.0, 48.0));
        street.step(0.1);
        // One that no clock was found for stands there as any other plan of its place does.
        assert_eq!(
            street.manager.living().of_plan(plan).is_none(),
            comes,
            "{planned:?}"
        );
    }
}

/// The pelican's bag goes on where the run left it: the same rider after a lost day or a save taken up again.
#[test]
fn the_pelicans_bag_is_taken_up_where_the_run_left_it() {
    let which = |drawn_before: i64| {
        let mut street = Street::new(dressed::nothing);
        for _ in 0..drawn_before {
            street.run.pelican_mut().count_a_draw();
        }
        begin(&mut street, PlannedBy::Dawn);
        let row = street.row("cyclist");
        (0..500)
            .find(|_| {
                street.with(|manager, around| {
                    let living = manager.living_mut();
                    ports::EventsAtHand::rolls_a_pelican(living, &mut around.on(), &row)
                })
            })
            .expect("one of 400 is his")
    };
    let first = which(0);
    assert!(first > 0, "the run's seed puts him later than the first");
    assert_eq!(which(first), 0);
}

#[test]
fn nobody_shoves_her_while_a_door_holds_her() {
    let mut street = Street::new(dressed::pushes_and_ends_nothing);
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.her_at(Vec2::new(270.0, 50.0));
    street.step(0.1);
    street.orders.clear();
    street.step(0.1);
    assert!(street.orders.is_empty(), "{:?}", street.orders);
}

#[test]
fn a_catch_ends_the_charge_and_a_pelican_that_struck_is_told() {
    let mut street = Street::new(dressed::a_pelican_that_strikes);
    let id = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    assert!(street.told.contains(&Told::PursuitCaught("dog_walker")));
    assert!(
        street
            .told
            .contains(&Told::PelicanStruckHer(id, "dog_walker"))
    );
}

#[test]
fn a_day_that_ends_cuts_every_charge_short_and_leaves_nothing_behind() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let plan = street.lay("dog_walker", Vec2::new(200.0, 48.0));
    street.camera = Some(super::CameraAt {
        from: Vec2::new(48.0, 48.0),
        pace: 0.0,
        now: 0.0,
    });
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    let row = street.row("loose_dog").as_warned_first();
    let warned = Warned {
        row,
        logged_name: "loose_dog".to_owned(),
        is_the_pelican: false,
        by: WarnedBy::Sender,
        way: ComesBy::ItsOwners(0),
        place: Vec2::new(900.0, 48.0),
        her: street.her.place,
        along: None,
    };
    street.manager.at_hand().1.put_up(warned);
    street.told.clear();
    street.with(|manager, around| manager.clear(&mut around.on()));
    assert!(street.told.contains(&Told::PursuitCutShort("dog_walker")));
    assert!(LiveEvents::ids(street.manager.living()).is_empty());
    assert_eq!(street.manager.living().of_plan(plan), None);
    assert!(street.manager.warnings().badges().is_empty());
    assert_eq!(street.manager.struck_by(), None);
}

/// A figure of the opening shot is in no list, and still goes with the day, its ground with it.
#[test]
fn a_day_that_ends_takes_the_opening_shots_figures_with_it() {
    let mut street = Street::new(dressed::a_body_that_stands);
    street.lay("market_stall", Vec2::new(2000.0, 48.0));
    let camera = super::CameraAt {
        from: Vec2::new(1900.0, 48.0),
        pace: 0.0,
        now: 0.0,
    };
    let sender = std::mem::take(&mut street.sender);
    street.with(|manager, around| {
        let way = [camera.from, camera.from + EAST * 100.0];
        manager.show_along(&way, &camera, &sender, around);
    });
    assert!(!street.manager.figures_of_the_shot().is_empty());
    assert!(!street.ground.obstructed_tiles().is_empty());
    street.with(|manager, around| manager.clear(&mut around.on()));
    assert!(street.manager.figures_of_the_shot().is_empty());
    assert!(street.ground.obstructed_tiles().is_empty());
}

/// Of those the day's loss could name, the one that put the most on her meter, and never one that has gone.
#[test]
fn behind_a_crying_day_stands_the_one_that_gave_the_most() {
    let mut street = Street::new(dressed::nothing);
    let spawned: Vec<_> = (0..3)
        .map(|n| street.spawn("loose_dog", Vec2::new(200.0 + 100.0 * f64::from(n), 48.0)))
        .collect();
    let mut told = Vec::new();
    for (id, points) in spawned.iter().zip([20.0, 40.0, 5.0]) {
        let living = street.manager.living_mut();
        living.take_what_landed(SourceId::Event(*id), points, &mut told);
    }
    let behind = |street: &Street| street.manager.behind_the_loss("loose-dog");
    assert_eq!(behind(&street), Some(spawned[1]));
    street.tell(spawned[1], ports::EventWord::TakeAway);
    assert_eq!(behind(&street), Some(spawned[0]));
    assert_eq!(street.manager.behind_the_loss("dog-walker"), None);
}

#[test]
fn the_one_who_struck_her_is_behind_the_loss_only_while_it_stands() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let id = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    assert_eq!(street.manager.behind_the_loss("dog-walker"), Some(id));
    street.tell(id, ports::EventWord::TakeAway);
    assert_eq!(street.manager.behind_the_loss("dog-walker"), None);
}

#[test]
fn a_pelican_she_has_not_seen_is_told_of_as_it_comes_into_the_picture() {
    let mut street = Street::new(dressed::draws_a_square);
    let row = street.row("cyclist");
    let asked = ports::Spawn {
        is_the_pelican: true,
        ..ports::Spawn::at(&row, Vec2::new(900.0, 48.0), EAST)
    };
    let id = street.spawn_row(&asked);
    street.step(0.1);
    let sighted = Told::PelicanSighted(id, "cyclist");
    assert!(!street.told.contains(&sighted), "out of the picture");
    street.view.picture = street.view.picture.grow(700.0);
    street.step(0.1);
    street.step(0.1);
    let times = street.told.iter().filter(|told| **told == sighted).count();
    assert_eq!(times, 1);
}

/// The next day's doors know nothing of where she last stood, so where she is set down crosses no line.
#[test]
fn a_day_that_ends_forgets_where_the_doors_last_saw_her() {
    let mut street = Street::new(dressed::a_boom_and_a_hut);
    street.her_at(Vec2::new(290.0, 48.0));
    street.step(0.1);
    street.with(|manager, around| manager.clear(&mut around.on()));
    street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.spawn("dog_walker", Vec2::new(300.0, 112.0));
    street.told.clear();
    street.her_at(Vec2::new(310.0, 48.0));
    street.step(0.1);
    // Far longer than a crossing's warning.
    street.step(30.0);
    let crossed = |told: &Told| matches!(told, Told::DoorCrossed { .. });
    assert!(!street.told.iter().any(crossed));
}
