//! The day's task in the joined day: who is asked in which part of a step, and what reaches the page.

use super::*;
use facts::EventId;
use ports::EventNow;

/// The day `query` names, with the mark of the task on offer and her at `away` from it.
fn at_the_mark(query: &str, away: Vec2) -> (Play, Vec2) {
    let mut play = play(query);
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    put(&mut play, mark + away);
    (play, mark)
}

fn told(play: &Play, wanted: impl Fn(&Told) -> bool) -> bool {
    play.told().iter().any(wanted)
}

/// Until the sixth day nobody asks anything of her; from then on a day dawns with a mark that is drawn on the ground.
#[test]
fn a_day_of_the_resistance_dawns_with_its_mark_and_no_earlier_one_does() {
    let before = play("day=5");
    assert_eq!(before.events().mark_on_offer(), None);
    let (mut play, mark) = at_the_mark("day=6", Vec2::new(60.0, 0.0));
    assert!(told(&play, |told| matches!(
        told,
        Told::ResistanceContactAvailable(_)
    )));
    walk(&mut play, Vec2::ZERO, 1);
    let list = picture(&mut play, 1.0);
    let marks = places_of(&play, &list, "props/chalk_mark");
    assert_eq!(marks.len(), 1);
    assert_eq!(marks[0].center(), mark);
}

/// In one step she touches the mark, its task stands in the street, the arrow points there and her line is under the mark.
#[test]
fn the_step_in_which_she_reads_the_mark_puts_its_task_in_the_street() {
    let (mut play, mark) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    assert_eq!(play.events().arrow_points_at(), None);
    walk(&mut play, Vec2::ZERO, 1);
    assert!(told(&play, |told| matches!(
        told,
        Told::ResistanceStepCompleted(_)
    )));
    assert_eq!(play.events().mark_on_offer(), None);
    assert_eq!(play.events().marks().read, Some(mark));
    let target = play
        .events()
        .arrow_points_at()
        .expect("the task has a place");
    assert!(target.distance_to(mark) > 100.0);
    let list = picture(&mut play, 1.0);
    let read = places_of(&play, &list, "props/chalk_mark_touched");
    assert_eq!(read.len(), 1);
}

/// What she did for the resistance is the run's from that step on, and a day lost gives it back.
#[test]
fn a_task_done_counts_in_the_run() {
    let (mut play, _) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let before = play.run().resistance().progress();
    let target = play
        .events()
        .arrow_points_at()
        .expect("the task has a place");
    put(&mut play, target + Vec2::new(0.0, 24.0));
    walk(&mut play, Vec2::ZERO, 2);
    assert_eq!(play.run().resistance().progress(), before + 1);
    assert_eq!(play.events().arrow_points_at(), None);
}

/// Behind the title nobody is there to touch a mark she would stand on.
#[test]
fn nobody_reads_a_mark_behind_the_title() {
    let mut play = behind_the_title("day=6");
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    play.put_her(mark);
    walk(&mut play, Vec2::ZERO, 3);
    assert_eq!(play.events().mark_on_offer(), Some(mark));
}

/// The events look once a step. Until they do, whoever is sent to her is sent by the picture of the step before, in which she
/// had not walked on yet.
#[test]
fn what_is_sent_before_the_events_look_goes_by_the_picture_of_the_step_before() {
    let mut play = play("day=6");
    let down = HerKeys {
        way: Vec2::DOWN,
        runs: false,
    };
    for _ in 0..30 {
        play.step(STEP, down);
    }
    let before = play.day.last_look().picture();
    assert_eq!(before, play.day.view().picture());
    for part in [StepPart::Her, StepPart::CameraPlace] {
        play.take_the_part(part, STEP, (down, None));
    }
    assert_ne!(before, play.day.view().picture());
    assert_eq!(before, play.day.last_look().picture());
    play.take_the_part(StepPart::Events, STEP, (down, None));
    assert_eq!(play.day.last_look().picture(), play.day.view().picture());
}

/// The package lies in the stroller with the baby, which quiets half as fast on the same ground from then on.
#[test]
fn the_baby_quiets_half_as_fast_with_the_package_in_the_stroller() {
    let quiets = |carries: bool| {
        let mut play = play("day=7");
        if carries {
            play.run.resistance_mut().pick_up_package();
        }
        walk(&mut play, Vec2::DOWN, 10);
        play.day().baby().now().decay
    };
    assert!(quiets(false) > 0.0);
    assert_eq!(
        quiets(true),
        quiets(false) * GroundForTheBaby::QUIETS_WITH_THE_PACKAGE
    );
}

/// The guard's mark breathes by how long it has been on offer, which the day's steps count up.
#[test]
fn a_mark_on_offer_ages_with_the_days_steps() {
    let mut play = play("day=6");
    walk(&mut play, Vec2::ZERO, 30);
    let pulsed = play.events().marks().pulsed;
    assert!((pulsed - 30.0 * STEP).abs() < 1e-9, "{pulsed}");
}

/// A protest's placards point where the red arrow ends.
#[test]
fn a_protest_points_its_placards_at_the_task() {
    let (mut play, _) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let target = play.events().arrow_points_at();
    let beside = play.day().her().now().place + Vec2::new(200.0, 0.0);
    let protest = whole_days::comes(&mut play, "protest", beside);
    walk(&mut play, Vec2::ZERO, 1);
    let seen = play.events().living().seen(protest).expect("it is there");
    assert_eq!(seen.placards_point_at, target);
}

/// The neighbor of day 10 walks home along sidewalks and crossings where such a walk is long enough, and over a road only
/// where none is.
#[test]
fn the_neighbor_walks_home_without_a_step_on_a_road() {
    let (mut play, _) = at_the_mark("day=10&tasks=4&invincible=1", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let living = play.events().living();
    let neighbor = play.city().rows.neighbor_heading_home().id();
    let rider = living.ids().iter().copied().find(|&id| {
        let row = living.now(id).map(|event| event.row.id());
        row.as_ref() == Some(&neighbor)
    });
    let rider = rider.expect("the neighbor is out");
    let mut walked = 0;
    for _ in 0..1800 {
        walk(&mut play, Vec2::ZERO, 1);
        let Some(neighbor) = play.events().living().now(rider) else {
            break;
        };
        let tile = play.city().now().tile_type_at_world(neighbor.place);
        assert_ne!(tile, base::TileType::Road, "after {walked} steps");
        walked += 1;
    }
    assert!(walked > 600, "he was followed for {walked} steps");
}

/// A way to a task that is checked over ground not drawn yet draws it, and a crew so drawn for her walk is laid on it like
/// the dawn's own: on this day it is the first of them she meets.
#[test]
fn a_crew_drawn_on_the_way_to_a_task_is_laid_on_her_walk() {
    let mut play = play("day=13&tasks=7&invincible=1");
    let waits = |plan: &facts::EventPlan| !plan.is_placed() && plan.is_handed_to_her_walk();
    let plans = play.events().plans().plans();
    let first = plans.iter().position(waits).expect("a crew waits for her");
    for way in WAYS_ROUND.into_iter().flat_map(|way| [way; 300]).take(1800) {
        walk(&mut play, way, 1);
    }
    assert!(play.events().plans().plans()[first].is_placed());
}

const WAYS_ROUND: [Vec2; 6] = [
    Vec2::DOWN,
    Vec2::LEFT,
    Vec2::UP,
    Vec2::RIGHT,
    Vec2::DOWN,
    Vec2::LEFT,
];

/// Day 9's task with the mark read, and the door it names: the middle of its boom.
fn at_the_district_door() -> (Play, Vec2) {
    let (mut play, _) = at_the_mark("day=9&tasks=3&invincible=1", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 2);
    let hut = play.events().arrow_points_at().expect("the task is a door");
    let doors = play.day.streets.region_plan().door_plans();
    let boom = doors
        .iter()
        .filter(|plan| plan.is_a_boom())
        .map(facts::EventPlan::placed_at)
        .find(|at| at.distance_to(hut) < 200.0)
        .expect("a boom beside its hut");
    play.take_lines();
    (play, boom)
}

/// Walks her east from the west of the door until she is well through, and answers what the log says of the day since and
/// how far the run had come once the step was through that told of the crossing. `booms_up` as long as a car would hold
/// them up.
fn through_the_door(play: &mut Play, from: Vec2, booms_up: bool) -> (Vec<String>, Option<i64>) {
    put(play, from);
    let mut at_the_crossing = None;
    for _ in 0..150 {
        if booms_up {
            play.people.raise_the_booms();
        }
        let is_through = play.day().her().now().place.x() > from.x() + 70.0;
        walk(play, if is_through { Vec2::ZERO } else { Vec2::RIGHT }, 1);
        if told(play, |told| matches!(told, Told::DoorCrossed { .. })) {
            at_the_crossing = Some(play.run().resistance().progress());
        }
    }
    (play.take_lines(), at_the_crossing)
}

fn says(lines: &[String], what: &str) -> bool {
    lines.iter().any(|line| line.contains(what))
}

/// Looked into by the guard and let out on the far side, she has done the task, and somebody is sent after her.
#[test]
fn a_door_crossed_by_its_hut_does_the_task_of_the_ninth_day() {
    let (mut play, boom) = at_the_district_door();
    let before = play.run().resistance().progress();
    let hut = play.events().arrow_points_at().expect("the task is a door");
    assert!(hut.y() < boom.y(), "the hut she is sent to is north of it");
    let (lines, at_the_crossing) = through_the_door(&mut play, hut - Vec2::new(50.0, 0.0), false);
    assert_eq!(at_the_crossing, Some(before + 1), "in that very step");
    assert!(
        says(&lines, "let through after the inspection"),
        "{lines:#?}"
    );
    assert!(says(&lines, "task handed over"), "{lines:#?}");
}

/// Under the raised boom the task is done too, and only the door's own guard comes.
#[test]
fn a_door_crossed_under_its_boom_does_the_task_and_sends_nobody_else() {
    let (mut play, boom) = at_the_district_door();
    let before = play.run().resistance().progress();
    let (lines, at_the_crossing) = through_the_door(&mut play, boom - Vec2::new(32.0, 0.0), true);
    assert_eq!(at_the_crossing, Some(before + 1), "in that very step");
    assert!(says(&lines, "under the boom, not inspected"), "{lines:#?}");
    assert!(says(&lines, "nobody else is sent"), "{lines:#?}");
    assert!(!says(&lines, "task handed over"), "{lines:#?}");
}

/// The next day behind the evening's screen, or the same one again.
fn goes_on(play: &mut Play) {
    while play.dawn_behind_the_evening() {}
    play.go_on_from(play.flow().mode().number());
}

/// What was done for the resistance on a day that is lost was done for nothing: the mark waits again as it did that morning.
#[test]
fn a_nerve_lost_at_a_task_takes_the_days_work_with_it() {
    let (mut play, _) = at_the_mark("day=6", Vec2::new(20.0, 0.0));
    let (before, nerves) = (
        play.run().resistance().progress(),
        play.run().header().nerves(),
    );
    walk(&mut play, Vec2::ZERO, 1);
    assert!(play.events().arrow_points_at().is_some());
    let place = play.day().her().now().place;
    let robber = whole_days::comes(&mut play, "alley_robbery", place);
    for _ in 0..600 {
        if play.end().is_some() {
            break;
        }
        let at = play.events().living().now(robber).map(|now| now.place);
        put(&mut play, at.unwrap_or(place));
        walk(&mut play, Vec2::ZERO, 1);
    }
    assert!(play.evening().expect("he catches her").tells_of_a_loss);
    goes_on(&mut play);
    let header = play.run().header();
    assert_eq!((header.day(), header.nerves()), (6, nerves - 1));
    assert_eq!(play.run().resistance().progress(), before);
    assert!(play.events().mark_on_offer().is_some());
    assert_eq!(play.events().arrow_points_at(), None);
    assert_eq!(play.events().marks().read, None);
}

/// The neighbor is home, and taken, before she has warned them: the task is missed, nothing points at it any more, and the day
/// goes on and can be won. The next day has a mark all the same.
#[test]
fn a_task_missed_costs_the_task_and_not_the_day() {
    let (mut play, _) = at_the_mark("day=10&tasks=4&invincible=1", Vec2::new(20.0, 0.0));
    walk(&mut play, Vec2::ZERO, 1);
    let read = play.run().resistance().progress();
    assert!(play.events().arrow_points_at().is_some());
    let mut steps = 0;
    while !told(&play, |told| matches!(told, Told::ResistanceStepFailed(_))) {
        walk(&mut play, Vec2::ZERO, 1);
        steps += 1;
        assert!(steps < 6000, "they never come home");
    }
    assert_eq!(play.events().arrow_points_at(), None);
    assert_eq!(play.run().resistance().progress(), read);
    assert!(play.end().is_none());
    win(&mut play);
    goes_on(&mut play);
    assert_eq!(play.run().day(), 11);
    assert!(play.events().mark_on_offer().is_some());
}

/// Every rider that is out within half a minute of the day `query` asks for, and how many of them are the pelican.
fn riders(query: &str) -> [usize; 2] {
    let mut play = play(query);
    let mut met = std::collections::BTreeMap::new();
    for _ in 0..900 {
        walk(&mut play, Vec2::DOWN, 1);
        let living = play.events().living();
        for id in living.ids() {
            let now = living.now(*id).expect("it lives");
            if now.row.id() == "cyclist" {
                met.insert(format!("{id:?}"), now.is.drawn_as_the_pelican);
            }
        }
    }
    [met.len(), met.values().filter(|is| **is).count()]
}

/// `?force=` sends its row again and again whatever the day has, and an unknown name is said in the log. `?pelican=1` draws every
/// rider as the pelican, whatever the bag gives.
#[test]
fn a_row_the_address_forces_comes_and_an_unknown_one_is_named() {
    let [plain, _] = riders("day=5&invincible=1");
    let [forced, pelicans] = riders("day=5&force=cyclist,5&invincible=1");
    assert!(forced > plain + 1, "{forced} of {plain}");
    assert!(pelicans < forced);
    let [all, pelicans] = riders("day=5&force=cyclist,5&pelican=1&invincible=1");
    assert_eq!((all, pelicans), (forced, forced));
    let mut play = play("day=5&force=nobody");
    let lines = play.take_lines();
    let said = "--force names no event";
    assert!(lines.iter().any(|line| line.contains(said)));
}

fn there(play: &Play, id: EventId) -> &EventNow {
    play.events().living().now(id).expect("he is there")
}

/// She walks in to the mark of day 6, stands on it for so many steps and goes back out, at a run once its robber charges.
/// Whether he had noticed her on the mark, whether he charged, and how near he came.
fn reads_the_mark_and_goes_back(stands: u32) -> (bool, bool, f64) {
    // The alley goes down the screen from the street above the mark.
    let (mut play, mark) = at_the_mark("day=6&invincible=1", Vec2::new(0.0, -100.0));
    let living = play.events().living();
    let is_robber = |id: &EventId| {
        let event = living.now(*id);
        event.is_some_and(|event| event.row.id() == "alley_robbery")
    };
    let robber = living.ids().iter().copied().find(is_robber);
    let robber = robber.expect("the mark has its robber");
    assert!(there(&play, robber).is.waiting);
    let her = |play: &Play| play.day().her().now().place;
    while her(&play).y() < mark.y() {
        walk(&mut play, Vec2::DOWN, 1);
    }
    walk(&mut play, Vec2::ZERO, stands);
    assert_eq!(play.events().mark_on_offer(), None, "she read it");
    let is_woken = !there(&play, robber).is.waiting;
    let (mut charged, mut nearest) = (false, f64::INFINITY);
    for _ in 0..50 {
        let him = there(&play, robber);
        charged |= him.is.chasing;
        nearest = nearest.min(him.place.distance_to(her(&play)));
        let way = Vec2::UP;
        play.step(STEP, HerKeys { way, runs: charged });
    }
    (is_woken, charged, nearest)
}

/// Whoever walks in to a mark has its robber coming, and gets away from him by the way she came: at a walk where she goes
/// back at once, at a run where she stood about. The mark, its robber, what she sees of him and how he comes are four
/// parts' answers.
#[test]
fn whoever_reads_a_mark_wakes_its_robber_and_gets_away_by_going_back() {
    let robber_catches_at = play("day=6").city().rows.mark_guard().core_within();
    for (stands, charges) in [(0, false), (30, true)] {
        let (is_woken, charged, nearest) = reads_the_mark_and_goes_back(stands);
        assert!(is_woken, "{stands}");
        assert_eq!(charged, charges, "{stands}");
        assert!(nearest > 2.0 * robber_catches_at, "{stands}: {nearest}");
    }
}
