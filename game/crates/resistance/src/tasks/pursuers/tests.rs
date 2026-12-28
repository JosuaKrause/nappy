//! Who is sent after her: his badge first, then he, and what becomes of one with no start.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Siting, Stage, town};
use ports::OwnsWarnings;

/// The pursuers as an owner on the board, with the day's stream.
struct Owner<'a>(&'a mut Pursuers, &'a mut Random);

impl OwnsWarnings for Owner<'_> {
    fn comes(&mut self, warned: &Warned, id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        self.0.comes(warned, id, self.1, around)
    }
    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        self.0.search_again(&owed, self.1, around);
    }
    fn was_withdrawn(&mut self, _: &Warned, id: WarningId, around: &mut AroundHer<'_>) {
        self.0.was_withdrawn(id, around);
    }
}

fn start(at: Vec2) -> Start {
    Start {
        at,
        clear: true,
        beside: false,
        across: false,
    }
}

/// One sent after her at a front door or anywhere, with a siting that says where a start is.
fn sent(stage: &mut Stage, at_a_front_door: bool) -> (Pursuers, Bench) {
    let mut bench = Bench::where_a_way(true);
    let mut pursuers = Pursuers::default();
    let row = stage.rows.by_id("robber_giving_chase").expect("a row");
    bench.lend(stage, |lent| {
        pursuers.send(&row, at_a_front_door, "a robber", lent.chance, lent.around);
    });
    (pursuers, bench)
}

fn run(stage: &mut Stage, pursuers: &mut Pursuers, bench: &mut Bench, steps: u32) {
    for _ in 0..steps {
        bench.lend(stage, |lent| {
            let mut owner = Owner(pursuers, lent.chance);
            ports::run_the_warnings(0.1, lent.around, &mut |by, ask| {
                assert_eq!(by, WarnedBy::Resistance);
                ask(&mut owner);
            });
        });
    }
}

fn on_the_stage(answers: impl FnOnce(&mut Siting, Vec2)) -> Stage {
    let mut stage = Stage::on(town());
    let mut siting = Siting::that_allows(StartRule::ClearRun);
    answers(&mut siting, stage.her.place);
    stage.siting = Some(siting);
    stage
}

#[test]
fn his_badge_is_up_alone_for_his_warning_and_then_he_comes_where_it_pointed() {
    let mut stage = on_the_stage(|siting, her| {
        siting.start = Some(start(her + Vec2::new(0.0, 500.0)));
    });
    let (mut pursuers, mut bench) = sent(&mut stage, false);
    let badges = stage.warnings.badges();
    let at = stage.her.place + Vec2::new(0.0, 500.0);
    assert_eq!(badges.len(), 1);
    assert_eq!(badges[0].points_at, at);
    let warned_for = badges[0].seconds_left;
    let steps = (warned_for / 0.1) as u32;
    run(&mut stage, &mut pursuers, &mut bench, steps - 1);
    assert!(stage.events.spawned.is_empty(), "nothing in the street yet");
    run(&mut stage, &mut pursuers, &mut bench, 3);
    let [(_, robber)] = &stage.events.spawned[..] else {
        panic!("he comes once");
    };
    assert!(robber.was_warned && robber.row.id() == "robber_giving_chase");
    assert_eq!(robber.at, at);
    assert!(stage.warnings.badges().is_empty());
    let said = stage.said().join("\n");
    assert!(
        said.contains("task handed over: a robber sent after her from"),
        "{said}"
    );
    assert!(said.contains("500px off"), "{said}");
}

#[test]
fn with_no_start_he_is_owed_said_once_and_comes_as_she_walks_on() {
    let mut stage = on_the_stage(|_, _| {});
    let (mut pursuers, mut bench) = sent(&mut stage, false);
    assert!(stage.warnings.badges().is_empty());
    let walk_on = Vec2::new(200.0, 0.0);
    for _ in 0..2 {
        stage.her.place += walk_on;
        run(&mut stage, &mut pursuers, &mut bench, 12);
    }
    let said = stage.said();
    let owed = said
        .iter()
        .filter(|line| line.contains("has no open way at her"));
    assert_eq!(owed.count(), 1);
    let siting = stage.siting.as_mut().expect("set above");
    siting.start = Some(start(Vec2::new(300.0, 300.0)));
    stage.her.place += walk_on;
    run(&mut stage, &mut pursuers, &mut bench, 12);
    assert_eq!(
        stage.warnings.badges().len() + stage.events.spawned.len(),
        1
    );
}

#[test]
fn at_a_front_door_he_comes_from_across_the_street_and_nothing_is_drawn_for_it() {
    for (at_a_front_door, across) in [(true, true), (false, false)] {
        let mut stage = on_the_stage(|siting, her| {
            siting.start = Some(start(her + Vec2::new(0.0, -500.0)));
            siting.across = her + Vec2::new(0.0, 400.0);
        });
        let (_, bench) = sent(&mut stage, at_a_front_door);
        let below = if across { 400.0 } else { -500.0 };
        let at = stage.her.place + Vec2::new(0.0, below);
        assert_eq!(stage.warnings.badges()[0].points_at, at);
        let drew = bench.chance.state() != Random::new(7).state();
        assert_eq!(drew, !across);
    }
}

#[test]
fn the_start_his_badge_pointed_at_is_asked_again_by_each_of_four_rules() {
    let at_the_start = |her: Vec2| her + Vec2::new(0.0, 500.0);
    let mut stage = on_the_stage(|siting, her| {
        siting.start = Some(start(at_the_start(her)));
        siting.by_the_view = true;
    });
    let (mut pursuers, mut bench) = sent(&mut stage, false);
    stage
        .siting
        .as_ref()
        .expect("set")
        .asked
        .borrow_mut()
        .clear();
    let steps = (stage.warnings.badges()[0].seconds_left / 0.1) as u32;
    run(&mut stage, &mut pursuers, &mut bench, steps + 2);
    let siting = stage.siting.as_ref().expect("set");
    let mut rules: Vec<StartRule> = Vec::new();
    for (asked, _, place) in siting.asked.borrow().iter() {
        if *place == at_the_start(stage.her.place) {
            rules.extend(asked);
        }
    }
    // Each is asked, and a no to it means another start is looked for.
    for rule in [
        StartRule::OutOfSight,
        StartRule::LegalGround,
        StartRule::OffTheView,
        StartRule::ClearOfTheBoundary,
    ] {
        assert!(rules.contains(&rule), "{rule:?} of {rules:?}");
    }
}

/// The bearings of one look for a start, and what he is drawn in.
fn looked_for(at_a_front_door: bool) -> (Stage, Pursuers, Bench, Vec<Vec<Vec2>>) {
    let mut stage = on_the_stage(|siting, her| {
        siting.start = Some(start(her + Vec2::new(0.0, 500.0)));
    });
    let (pursuers, bench) = sent(&mut stage, at_a_front_door);
    let looked = stage
        .siting
        .as_ref()
        .expect("set")
        .looked_along
        .borrow()
        .clone();
    (stage, pursuers, bench, looked)
}

#[test]
fn he_is_looked_for_above_and_below_her_first_and_along_her_street_last() {
    let (stage, _, _, looked) = looked_for(false);
    let [along] = &looked[..] else {
        panic!("one look: {looked:?}");
    };
    assert_eq!(along.len(), 2 + DRAWS + 2);
    let upright = |bearing: &Vec2| bearing.x().abs() < 1e-6;
    assert!(upright(&along[0]) && upright(&along[1]));
    assert!(
        (along[0].y() + along[1].y()).abs() < 1e-6,
        "one up and one down"
    );
    // The drawn ones lie within a sixth of a half turn of upright, on both sides.
    let drawn = &along[2..2 + DRAWS];
    assert!(
        drawn
            .iter()
            .all(|bearing| bearing.x().abs() <= angles::sin(CONE) + 1e-6)
    );
    assert!(
        drawn.iter().any(|bearing| bearing.y() > 0.0)
            && drawn.iter().any(|bearing| bearing.y() < 0.0)
    );
    assert!(drawn.iter().any(|bearing| bearing.x().abs() > 0.1));
    let last = &along[2 + DRAWS..];
    assert_eq!(last[0], last[1] * -1.0);
    assert_eq!(last[0].y(), 0.0);
    let asked = stage.siting.as_ref().expect("set").looked_for.borrow();
    let row = stage.rows.by_id("robber_giving_chase").expect("a row");
    let drawing = rows::event_boxes::arriving_footprint_of(&stage.sizes, &row);
    assert!(drawing.size.x() > 0.0);
    assert_eq!(
        asked[0].drawing, drawing,
        "all he draws is out of her sight"
    );
}

#[test]
fn a_start_that_is_none_any_more_is_looked_for_on_his_badges_bearing_first() {
    let (mut stage, mut pursuers, mut bench, _) = looked_for(false);
    let at = stage.her.place + Vec2::new(0.0, 500.0);
    let siting = stage.siting.as_mut().expect("set");
    siting.by_the_view = true;
    siting.refused = vec![(StartRule::OutOfSight, at)];
    siting.looked_along.borrow_mut().clear();
    let seconds = stage.warnings.badges()[0].seconds_left;
    run(
        &mut stage,
        &mut pursuers,
        &mut bench,
        (seconds / 0.1) as u32 + 2,
    );
    let looked = stage
        .siting
        .as_ref()
        .expect("set")
        .looked_along
        .borrow()
        .clone();
    assert_eq!(looked, [vec![Vec2::DOWN]]);
    assert_eq!(stage.events.spawned.len(), 1);
}

/// The pursuers as an owner that keeps what each badge of theirs holds as it comes.
struct Keeper<'a>(Owner<'a>, Vec<Warned>);

impl OwnsWarnings for Keeper<'_> {
    fn comes(&mut self, warned: &Warned, id: WarningId, around: &mut AroundHer<'_>) -> Comes {
        self.1.push(warned.clone());
        self.0.comes(warned, id, around)
    }
    fn search_again(&mut self, owed: Owed, around: &mut AroundHer<'_>) {
        self.0.search_again(owed, around);
    }
    fn was_withdrawn(&mut self, warned: &Warned, id: WarningId, around: &mut AroundHer<'_>) {
        self.0.was_withdrawn(warned, id, around);
    }
}

#[test]
fn his_badge_holds_where_she_stood_and_he_comes_from_there_facing_as_he_stands() {
    let mut stage = on_the_stage(|siting, her| {
        siting.start = Some(start(her + Vec2::new(0.0, 500.0)));
    });
    let her = stage.her.place;
    let at = her + Vec2::new(0.0, 500.0);
    let (mut pursuers, mut bench) = sent(&mut stage, false);
    let mut held = Vec::new();
    for _ in 0..100 {
        bench.lend(&mut stage, |lent| {
            let mut keeper = Keeper(Owner(&mut pursuers, lent.chance), Vec::new());
            ports::run_the_warnings(0.1, lent.around, &mut |_, ask| ask(&mut keeper));
            held.append(&mut keeper.1);
        });
    }
    let warned = held.first().expect("his badge ran out");
    assert_eq!(warned.her, her);
    assert_eq!(warned.place, at);
    assert_eq!(warned.logged_name, "robber_giving_chase");
    assert!(!warned.is_the_pelican, "a robber is never the pelican");
    let [(_, spawn)] = &stage.events.spawned[..] else {
        panic!("he comes once");
    };
    assert_eq!(spawn.route, [at]);
    let city = facts::CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    assert_eq!(
        spawn.facing,
        facts::unplanned_heading(&city, &spawn.row, at)
    );
}

/// Two with no start are each looked for again, and neither a step sooner than her walk gives a reason.
#[test]
fn each_of_two_owed_comes_and_one_refused_is_not_asked_for_while_she_stands() {
    let mut stage = on_the_stage(|_, _| {});
    let (mut pursuers, mut bench) = sent(&mut stage, false);
    let row = stage.rows.by_id("robber_giving_chase").expect("a row");
    bench.lend(&mut stage, |lent| {
        pursuers.send(&row, false, "a robber", lent.chance, lent.around);
    });
    let looked = |stage: &Stage| {
        let siting = stage.siting.as_ref().expect("set");
        siting.looked_for.borrow().len()
    };
    run(&mut stage, &mut pursuers, &mut bench, 30);
    let after_a_while = looked(&stage);
    run(&mut stage, &mut pursuers, &mut bench, 30);
    assert_eq!(looked(&stage), after_a_while, "she has not moved");
    stage.said();
    stage.her.place += Vec2::new(0.0, 2000.0);
    run(&mut stage, &mut pursuers, &mut bench, 30);
    assert!(
        looked(&stage) > after_a_while,
        "asked again as she walks on"
    );
    assert!(stage.said().is_empty(), "and said once alone");
    let at = stage.her.place + Vec2::new(0.0, 2000.0);
    stage.siting.as_mut().expect("set").start = Some(start(at + Vec2::new(0.0, 500.0)));
    stage.her.place = at;
    run(&mut stage, &mut pursuers, &mut bench, 200);
    assert_eq!(stage.events.spawned.len(), 2);
}
