//! What the walk does with what the street does, on the drawn town of `drawn.rs`. Her place is given: nobody moves her here
//! but the test.

use super::*;
use crate::drawn::{Town, at};
use ports::Contact;

const TICK: f64 = 0.125;

/// A walk to `targets` in `town`, as the fourth day begins, and its log.
struct Walk {
    rig: Rig,
    trace: RunTrace,
    said: Vec<String>,
}

impl Walk {
    fn new(town: &Town, targets: &[&str], her: Vec2) -> Self {
        let mut rig = Rig::new(targets.iter().map(|&word| word.to_owned()).collect());
        rig.start_day(4, &town.seen(her));
        Self {
            rig,
            trace: RunTrace::new(),
            said: Vec::new(),
        }
    }

    /// `steps` steps with her at `her`.
    fn stand(&mut self, town: &Town, her: Vec2, steps: usize) {
        for _ in 0..steps {
            self.rig.step(TICK, &town.moment(her), &mut self.trace);
        }
        let notes = self.trace.take();
        assert!(notes.iter().all(|note| note.kind == "route"));
        self.said.extend(notes.into_iter().map(|note| note.text));
    }

    /// Steps in which she goes where she is steered at a walk, until `until` says so.
    fn go(&mut self, town: &Town, her: &mut Vec2, until: impl Fn(&Self) -> bool) {
        for _ in 0..4000 {
            if until(self) {
                return;
            }
            self.stand(town, *her, 1);
            *her += self.rig.press().axis * (tuning::WALK_SPEED * TICK / 4.0);
        }
        panic!("it never came to it: {:?}", self.said);
    }

    fn last(&self) -> &str {
        self.said.last().map_or("", String::as_str)
    }

    fn axis(&self) -> Vec2 {
        self.rig.press().axis
    }
}

#[test]
fn she_is_walked_to_each_target_in_turn_and_then_it_is_done() {
    let town = Town::new();
    let mut walk = Walk::new(&town, &["spawn:square", "home"], at(4, 2));
    let mut her = at(4, 2);
    walk.stand(&town, her, 1);
    assert_eq!(
        walk.axis(),
        Vec2::ZERO,
        "the first step only finds the target"
    );
    walk.stand(&town, her, 1);
    assert_eq!(walk.axis(), Vec2::RIGHT);
    walk.go(&town, &mut her, |walk| walk.said.len() == 1);
    assert!(her.distance_to(at(9, 2)) <= planner::ARRIVE_RADIUS);
    assert!(
        walk.last().starts_with("day 4: reached 'spawn:square' at "),
        "{}",
        walk.last()
    );
    let walked = walk.last().split(", ").nth(1).expect("how far");
    let far = walked
        .strip_suffix("px walked")
        .and_then(|px| px.parse().ok());
    let far: i32 = far.expect("a whole number");
    assert!((150..=160).contains(&far), "{}", walk.last());
    walk.go(&town, &mut her, |walk| walk.rig.is_done());
    assert!(her.distance_to(town.map.home_world_position()) <= planner::ARRIVE_RADIUS);
    assert!(walk.last().starts_with("day 4: route done, "));
    assert_eq!(walk.rig.press(), Press::NONE);
    let said = walk.said.len();
    walk.stand(&town, her, 9);
    walk.rig.day_ended(DayResult::Won, &mut walk.trace);
    assert_eq!((said, walk.trace.take().len()), (walk.said.len(), 0));
}

#[test]
fn a_target_that_is_not_there_is_waited_for_two_seconds_and_left_out() {
    let mut town = Town::new();
    let mut walk = Walk::new(&town, &["mark", "home"], at(4, 2));
    walk.stand(&town, at(4, 2), 15);
    assert!(walk.said.is_empty());
    walk.stand(&town, at(4, 2), 1);
    assert_eq!(walk.said, ["day 4: 'mark' unavailable, skipping"]);
    // One that comes in time is walked to.
    let mut walk = Walk::new(&town, &["mark"], at(4, 2));
    walk.stand(&town, at(4, 2), 10);
    town.offer(1, true, at(9, 2));
    walk.stand(&town, at(4, 2), 2);
    assert_eq!((walk.axis(), walk.said.len()), (Vec2::RIGHT, 0));
    // One nothing leads to is left out at once.
    town.close(&(2..8).map(|y| Cell::new(6, y)).collect::<Vec<_>>());
    let mut walk = Walk::new(&town, &["mark"], at(4, 2));
    walk.stand(&town, at(4, 2), 1);
    assert_eq!(walk.said[0], "day 4: no path to 'mark', skipping");
    assert_eq!(walk.said[1], "day 4: route done, 0.1s (day time)");
    // And with no target at all it is done before it begins.
    assert!(Walk::new(&town, &[], at(4, 2)).rig.is_done());
}

#[test]
fn a_new_day_begins_with_the_first_target_again() {
    let town = Town::new();
    let mut walk = Walk::new(&town, &["mark"], at(4, 2));
    walk.stand(&town, at(4, 2), 16);
    assert!(walk.rig.is_done());
    walk.rig.start_day(5, &town.seen(at(4, 2)));
    walk.stand(&town, at(4, 2), 16);
    assert_eq!(walk.said[2], "day 5: 'mark' unavailable, skipping");
    assert_eq!(walk.said[3], "day 5: route done, 2.0s (day time)");
}

#[test]
fn a_day_that_ends_ends_the_walk_with_how_it_ended() {
    let town = Town::new();
    let ends = [
        (
            DayResult::Won,
            "day 4: day won at 0.2s (day time), still walking to 'home'",
        ),
        (
            DayResult::LostCrying,
            "day 4: day ended (LOST_CRYING) before reaching 'home', 0.2s (day time)",
        ),
        (
            DayResult::LostTimeout,
            "day 4: day ended (LOST_TIMEOUT) before reaching 'home', 0.2s (day time)",
        ),
        (
            DayResult::LostHardFail,
            "day 4: day ended (LOST_HARD_FAIL) before reaching 'home', 0.2s (day time)",
        ),
    ];
    for (result, said) in ends {
        let mut walk = Walk::new(&town, &["home"], at(4, 2));
        walk.stand(&town, at(4, 2), 2);
        assert_ne!(walk.axis(), Vec2::ZERO);
        walk.rig.day_ended(result, &mut walk.trace);
        assert_eq!(walk.trace.take()[0].text, said);
        assert!(walk.rig.is_done() && walk.rig.press() == Press::NONE);
    }
}

#[test]
fn where_the_days_clock_stands_still_the_walk_ends_with_the_days_length() {
    let mut town = Town::new();
    let her = at(4, 2);
    let mut walk = Walk::new(&town, &["calm"], her);
    town.baby_sleeps = false;
    // Her place jumps to and fro, so that no look finds her standing.
    let go_on = |walk: &mut Walk, town: &Town, steps: usize| {
        for step in 0..steps {
            walk.stand(town, at(4 + (step as i32 / 4) % 2, 2), 1);
        }
    };
    go_on(&mut walk, &town, 500);
    assert!(
        !walk.rig.is_done(),
        "the day itself ends one that has a clock"
    );
    town.is_invincible = true;
    let mut walk = Walk::new(&town, &["calm"], her);
    go_on(&mut walk, &town, 480);
    assert!(!walk.rig.is_done());
    go_on(&mut walk, &town, 1);
    assert!(walk.rig.is_done());
    let said = "day 4: the day's 60s ran out before reaching 'calm', 60.1s (day time)";
    assert_eq!(walk.last(), said);
}

// Standing still.

/// A walk east along the upper sidewalk, begun and one step on its way.
fn on_her_way(town: &Town) -> Walk {
    let mut walk = Walk::new(town, &["spawn:square"], at(4, 2));
    walk.stand(town, at(4, 2), 2);
    assert_eq!(walk.axis(), Vec2::RIGHT);
    walk
}

#[test]
fn one_who_stands_plans_anew_then_waits_then_tries_all_ways_and_is_given_up() {
    let town = Town::new();
    let her = at(4, 2);
    let mut walk = on_her_way(&town);
    // Looks every half second; the first has nothing to compare with.
    walk.stand(&town, her, 7);
    assert_eq!(
        walk.said,
        ["day 4: re-planned to 'spawn:square' (1.0s, 6 waypoints)"]
    );
    assert_eq!(walk.axis(), Vec2::RIGHT);
    walk.stand(&town, her, 4);
    assert_eq!((walk.axis(), walk.said.len()), (Vec2::ZERO, 1), "she waits");
    walk.stand(&town, her, 21);
    assert_eq!((walk.axis(), walk.said.len()), (Vec2::ZERO, 1));
    walk.stand(&town, her, 1);
    assert_eq!(walk.said.len(), 2, "after three seconds she plans on");
    walk.stand(&town, her, 4);
    let mut tried = Vec::new();
    for _ in 0..8 {
        tried.push(walk.axis());
        walk.stand(&town, her, 16);
    }
    assert_eq!(tried[..4], [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT]);
    assert!(
        tried[4..]
            .iter()
            .all(|way| way.x() != 0.0 && way.y() != 0.0)
    );
    assert_eq!((walk.axis(), walk.said.len()), (Vec2::UP, 2));
    walk.stand(&town, her, 2 * 8 * 16 - 2);
    assert_eq!(walk.said.len(), 2);
    walk.stand(&town, her, 1);
    let stuck =
        "day 4: 'spawn:square' stuck fast at (4,2) against nothing solid (the crowd), skipping";
    assert_eq!(walk.said[2], stuck);
}

#[test]
fn one_who_comes_free_plans_on_and_the_fourth_time_she_is_caught_ends_it() {
    let town = Town::new();
    let mut walk = on_her_way(&town);
    let mut x = 16.0 + 4.0 * 32.0;
    for _ in 0..3 {
        let here = Vec2::new(x, 80.0);
        // Until the maneuver holds the first way, up.
        while walk.axis() != Vec2::UP {
            walk.stand(&town, here, 1);
        }
        let said = walk.said.len();
        walk.stand(&town, here + Vec2::new(47.0, 0.0), 1);
        assert_eq!((walk.axis(), walk.said.len()), (Vec2::UP, said));
        x += 20.0;
        let free = here + Vec2::new(20.0, 44.0);
        walk.stand(&town, free, 1);
        assert_eq!(walk.said.len(), said + 1);
        assert!(walk.last().contains("re-planned"));
        assert_eq!(walk.axis(), Vec2::ZERO);
        walk.stand(&town, Vec2::new(x, 80.0), 1);
    }
    let here = Vec2::new(x, 80.0);
    while !walk.last().contains("stuck") && !walk.rig.is_done() {
        assert_ne!(walk.axis(), Vec2::UP);
        walk.stand(&town, here, 1);
    }
    assert!(walk.said.iter().any(|said| said.contains("stuck fast")));
}

fn contact(of: SolidOf, at: Vec2, normal: Vec2) -> Contact {
    Contact { of, at, normal }
}

/// The line of the walk that is given up at `her` in `town` for what she met there.
fn stuck_against(town: &Town, her: Vec2) -> (String, Vec<Vec2>) {
    let mut walk = Walk::new(town, &["spawn:square", "home"], her);
    let mut tried: Vec<Vec2> = Vec::new();
    while walk.said.iter().all(|said| !said.contains("stuck")) {
        walk.stand(town, her, 1);
        let tries = matches!(walk.rig.stall, Some(Stall::Tries { elapsed, .. }) if elapsed > 0.0);
        if tries && tried.last() != Some(&walk.axis()) {
            tried.push(walk.axis());
        }
        assert!(!walk.rig.is_done(), "{:?}", walk.said);
        if tried.len() > 30 {
            break;
        }
    }
    let said = walk.said.iter().find(|said| said.contains("stuck"));
    (said.cloned().unwrap_or_default(), tried)
}

#[test]
fn what_caught_her_is_named_and_backed_away_from() {
    let mut town = Town::new();
    let her = at(4, 2);
    // The wall above her: the point is on its edge, so a px in.
    town.met = vec![contact(SolidOf::City, Vec2::new(144.0, 64.0), Vec2::DOWN)];
    let (said, tried) = stuck_against(&town, her);
    assert!(
        said.contains("stuck fast at (4,2) against building"),
        "{said}"
    );
    assert_eq!((tried[0], tried[7]), (Vec2::DOWN, Vec2::UP));
    town.close(&[Cell::new(5, 2)]);
    town.met = vec![contact(
        SolidOf::StreetThing,
        Vec2::new(160.0, 80.0),
        Vec2::LEFT,
    )];
    let (said, tried) = stuck_against(&town, her);
    assert!(said.contains("against a closure"), "{said}");
    assert_eq!(tried[0], Vec2::LEFT);
    // An event is named by its row, and both ways off two things are gone at once.
    let cart = town.row("food_cart");
    let event = town.stand(&cart, at(5, 3));
    town.met
        .push(contact(SolidOf::Event(event), at(4, 3), Vec2::UP));
    let (said, tried) = stuck_against(&town, her);
    assert!(said.contains("against food_cart"), "{said}");
    assert!(tried[0].x() < 0.0 && tried[0].y() < 0.0, "{tried:?}");
}

#[test]
fn the_plan_after_a_stall_goes_round_what_caught_her_until_the_next_target() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    // It stands beside the way and does not shut the tile she walks.
    let event = town.stand(&cart, at(6, 2) + Vec2::new(0.0, -20.0));
    let goes_by = |walk: &Walk| {
        walk.rig
            .ways()
            .iter()
            .any(|way| way.distance_to(at(6, 2)) < 16.0)
    };
    let mut walk = Walk::new(&town, &["spawn:square"], at(5, 2));
    town.met = vec![contact(SolidOf::Event(event), at(6, 2), Vec2::LEFT)];
    walk.stand(&town, at(5, 2), 1);
    walk.rig.leg.avoid = CellSet::default();
    walk.stand(&town, at(5, 2), 9);
    assert_eq!(walk.said.len(), 1);
    assert!(!goes_by(&walk), "{:?}", walk.rig.ways());
    assert!(walk.rig.leg.avoid.has(&Cell::new(6, 2)));
    walk.rig
        .set_out(at(9, 2), &town.seen(at(5, 2)), &mut walk.trace);
    assert!(walk.rig.leg.avoid.is_empty());
}

// The way ahead.

#[test]
fn a_way_that_shuts_ahead_is_planned_anew_and_what_the_plan_chose_to_cross_is_not() {
    let her = |step: usize| at(4, 2) + Vec2::new(step as f64 * 3.0, 0.0);
    type Shuts = fn(&mut Town);
    let shuts: [(&str, Shuts); 5] = [
        ("closed", |town| town.close(&[Cell::new(7, 2)])),
        ("obstructed", |town| {
            let owner = facts::BodyOwner::Garbage(1);
            town.today.obstruct_tiles(owner, &[Cell::new(7, 2)], false);
        }),
        ("a killer's", |town| {
            let robber = town.row("alley_robbery");
            town.stand(&robber, at(7, 2));
        }),
        ("a body's", |town| {
            let cart = town.row("food_cart");
            town.stand(&cart, at(7, 2));
        }),
        ("a door's", |town| {
            town.lay("checkpoint_hut", at(7, 4), |plan| plan.face(Vec2::RIGHT));
        }),
    ];
    for (what, shut) in shuts {
        let mut town = Town::new();
        let mut walk = on_her_way(&town);
        shut(&mut town);
        for step in 1..8 {
            walk.stand(&town, her(step), 1);
        }
        assert_eq!(walk.said.len(), 1, "{what}: {:?}", walk.said);
        assert!(walk.last().contains("re-planned"), "{}", walk.last());
        // The way that was found anew is no reason to look again.
        for step in 8..20 {
            walk.stand(&town, her(step), 1);
        }
        assert_eq!(walk.said.len(), 1, "{what}: {:?}", walk.said);
    }
    // With nothing left but the shut ground the target is left out.
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    town.close(&(2..8).map(|y| Cell::new(7, y)).collect::<Vec<_>>());
    for step in 1..8 {
        walk.stand(&town, her(step), 1);
    }
    assert_eq!(
        walk.said[0],
        "day 4: 'spawn:square' no longer reachable from (4,2), skipping"
    );
    assert!(walk.rig.is_done());
}

#[test]
fn a_mark_that_moves_is_followed_and_one_that_is_touched_is_reached() {
    let mut town = Town::new();
    let her = |step: usize| at(4, 2) + Vec2::new(step as f64 * 3.0, 0.0);
    town.offer(1, true, at(12, 2));
    let mut walk = Walk::new(&town, &["mark", "home"], her(0));
    walk.stand(&town, her(0), 2);
    // Within a tile it has not moved.
    town.offer(1, true, at(12, 3));
    for step in 1..8 {
        walk.stand(&town, her(step), 1);
    }
    assert!(walk.said.is_empty(), "{:?}", walk.said);
    town.offer(1, true, at(14, 3));
    for step in 8..13 {
        walk.stand(&town, her(step), 1);
    }
    assert_eq!(walk.said[0], "day 4: 'mark' moved to (14,3), re-planning");
    assert_eq!(walk.said.len(), 2);
    assert_eq!(walk.rig.ways().last(), Some(&at(14, 3)));
    let tasks = town.tasks.as_mut().expect("the day's tasks");
    tasks.completed = vec![2];
    walk.stand(&town, her(13), 1);
    assert_eq!(walk.said.len(), 2);
    town.tasks
        .as_mut()
        .expect("the day's tasks")
        .completed
        .push(1);
    walk.stand(&town, her(14), 1);
    assert!(
        walk.last().starts_with("day 4: reached 'mark'"),
        "{}",
        walk.last()
    );
}

/// What is said on an undisturbed way of `steps` steps, with a killer who takes his stand at `at` once she is on it.
fn said_by_a_killer(at_: Vec2, steps: usize) -> Vec<String> {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    let robber = town.row("alley_robbery");
    town.stand(&robber, at_);
    for step in 1..steps {
        walk.stand(&town, at(4, 2) + Vec2::new(step as f64 * 3.0, 0.0), 1);
    }
    walk.said
}

#[test]
fn a_killer_over_the_place_she_is_at_or_over_the_target_alone_is_no_reason_to_plan_again() {
    // His 40 px reach where she stands and the first place ahead, and in the second case the target alone.
    assert!(said_by_a_killer(at(4, 1) + Vec2::new(16.0, 0.0), 24).is_empty());
    assert!(said_by_a_killer(at(9, 2) + Vec2::new(0.0, -36.0), 30).is_empty());
    // Over a place between them he is one.
    assert!(!said_by_a_killer(at(7, 2), 8).is_empty());
}

#[test]
fn a_task_that_is_done_ends_no_walk_to_calm_ground() {
    let mut town = Town::new();
    town.offer(1, true, at(30, 2));
    let mut walk = Walk::new(&town, &["calm"], at(4, 7));
    walk.stand(&town, at(4, 7), 2);
    town.tasks.as_mut().expect("the day's tasks").completed = vec![1];
    walk.stand(&town, at(4, 7), 1);
    assert!(walk.said.is_empty(), "{:?}", walk.said);
}

// Doors.

#[test]
fn of_two_doors_as_near_as_each_other_the_first_counts_the_hold() {
    let mut town = Town::new();
    let hut = town.row("checkpoint_hut");
    town.stand(&hut, at(6, 2));
    town.stand(&hut, at(10, 2));
    let mut walk = Walk::new(&town, &["home"], at(8, 2));
    walk.stand(&town, at(8, 2), 2);
    for _ in 0..3 {
        town.is_detained = true;
        walk.stand(&town, at(8, 2), 1);
        town.is_detained = false;
        walk.stand(&town, at(8, 2), 1);
    }
    let said = "against the door at (6,2), holding her 3 times";
    assert!(
        walk.said.iter().any(|line| line.contains(said)),
        "{:?}",
        walk.said
    );
}

#[test]
fn a_hold_is_no_stall_and_the_way_on_is_planned_from_where_the_door_puts_her() {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    town.is_detained = true;
    walk.stand(&town, at(5, 2), 60);
    assert!(walk.said.is_empty(), "{:?}", walk.said);
    assert_eq!(walk.axis(), Vec2::ZERO);
    town.is_detained = false;
    walk.stand(&town, at(5, 2), 1);
    assert_eq!(walk.said.len(), 1, "let go of, she plans");
    walk.stand(&town, at(8, 2), 1);
    assert_eq!(walk.said.len(), 2, "put on its far side, again");
    assert_eq!(walk.axis(), Vec2::RIGHT);
    assert_eq!(walk.rig.ways(), [at(9, 2)]);
    walk.stand(&town, at(8, 2) + Vec2::new(4.0, 0.0), 1);
    assert_eq!(walk.said.len(), 2);
}

#[test]
fn a_door_that_takes_her_while_she_tries_to_come_free_is_a_crossing_too() {
    let mut town = Town::new();
    let her = at(4, 2);
    let mut walk = on_her_way(&town);
    walk.stand(&town, her, 12);
    assert_eq!(walk.axis(), Vec2::ZERO, "she waits");
    town.is_detained = true;
    walk.stand(&town, her, 30);
    town.is_detained = false;
    let said = walk.said.len();
    walk.stand(&town, at(7, 2), 1);
    assert_eq!((walk.said.len(), walk.axis()), (said + 1, Vec2::RIGHT));
}

#[test]
fn the_third_hold_of_one_door_ends_the_way_and_another_door_counts_for_itself() {
    let mut town = Town::new();
    let hut = town.row("checkpoint_hut");
    let mother = town.row("busker");
    town.stand(&hut, at(6, 2));
    town.stand(&hut, at(20, 2));
    town.stand(&mother, at(5, 2));
    let mut walk = Walk::new(&town, &["home"], at(4, 2));
    walk.stand(&town, at(4, 2), 2);
    let hold = |walk: &mut Walk, town: &mut Town, x: i32| {
        town.is_detained = true;
        walk.stand(town, at(x, 2), 4);
        town.is_detained = false;
        walk.stand(town, at(x, 2), 1);
    };
    for x in [5, 7, 19, 21] {
        hold(&mut walk, &mut town, x);
    }
    assert!(
        walk.said.iter().all(|said| !said.contains("stuck")),
        "{:?}",
        walk.said
    );
    town.is_detained = true;
    walk.stand(&town, at(7, 2), 1);
    let said = "day 4: 'home' stuck fast at (7,2) against the door at (6,2), holding her 3 times, skipping";
    assert!(walk.said.iter().any(|line| line == said), "{:?}", walk.said);
}

// The calm.

#[test]
fn on_calm_ground_she_paces_until_the_baby_sleeps() {
    let mut town = Town::new();
    let mut her = at(4, 9);
    let mut walk = Walk::new(&town, &["calm", "home"], her);
    walk.go(&town, &mut her, |walk| walk.said.len() == 1);
    let middle = at(4, 10);
    assert!(walk.last().starts_with("day 4: reached 'calm'"));
    let (mut least, mut most) = (0.0_f64, 0.0_f64);
    for _ in 0..200 {
        walk.stand(&town, her, 1);
        her += walk.axis() * 2.0;
        least = least.min(her.x() - middle.x());
        most = most.max(her.x() - middle.x());
    }
    assert!(
        (-12.0..-6.0).contains(&least) && (6.0..12.0).contains(&most),
        "{least} {most}"
    );
    assert_eq!(walk.said.len(), 1);
    town.baby_sleeps = true;
    walk.stand(&town, her, 1);
    assert!(walk.last().starts_with("day 4: baby settled at 'calm', "));
    assert_eq!(walk.axis(), Vec2::ZERO);
    walk.stand(&town, her, 2);
    assert_ne!(walk.axis(), Vec2::ZERO, "and on, home");
}

#[test]
fn where_the_calm_ground_goes_she_looks_again() {
    let mut town = Town::new();
    let mut her = at(4, 9);
    let mut walk = Walk::new(&town, &["calm"], her);
    walk.go(&town, &mut her, |walk| walk.said.len() == 1);
    let built = Town::of(
        &crate::drawn::TOWN
            .map(|row| row.replace(',', "."))
            .each_ref()
            .map(String::as_str),
        |_| (),
    );
    (town.map, town.today) = (built.map, built.today);
    walk.stand(&town, her, 1);
    assert!(
        walk.last()
            .starts_with("day 4: the calm ground at (4,10) is gone, looking again, ")
    );
    walk.stand(&town, her, 16);
    assert_eq!(walk.said[2], "day 4: 'calm' unavailable, skipping");
}

// The raised hand.

#[test]
fn she_runs_from_a_raised_hand_until_he_has_given_up_and_then_plans_on() {
    type Ends = fn(&mut EventNow);
    let ends: [(&str, Ends); 4] = [
        ("gives up", |now| now.is.given_up = true),
        ("leaves", |now| now.phase = EventPhase::Leaving),
        ("is gone", |now| now.phase = EventPhase::Gone),
        ("is far off", |now| {
            now.place = Vec2::new(144.0 + 480.0, 80.0)
        }),
    ];
    for (what, end) in ends {
        let mut town = Town::new();
        let mut walk = on_her_way(&town);
        let man = town.row("robber_giving_chase");
        let man = town.stand(&man, at(7, 2));
        walk.stand(&town, at(4, 2), 1);
        assert_eq!(walk.axis(), Vec2::RIGHT, "he has not raised it");
        town.change(man, |now| now.is.warning_by_his_hand_alone = true);
        walk.stand(&town, at(4, 2), 1);
        assert_eq!(
            walk.said,
            ["day 4: runs from the raised hand at (7,2) (0.5s)"]
        );
        assert_eq!(
            walk.rig.press(),
            Press {
                axis: Vec2::LEFT,
                runs: true
            }
        );
        // His hand is down and he comes: she runs on.
        town.change(man, |now| now.is.warning_by_his_hand_alone = false);
        walk.stand(&town, at(4, 2), 20);
        assert!(walk.rig.press().runs && walk.said.len() == 1);
        town.change(man, end);
        walk.stand(&town, at(4, 2), 1);
        assert_eq!(walk.said.len(), 2, "{what}: {:?}", walk.said);
        // On from here in the same step, at a walk.
        assert!(
            !walk.rig.press().runs && walk.axis() != Vec2::ZERO,
            "{what}"
        );
    }
}

#[test]
fn a_man_after_a_passer_by_is_not_run_from() {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    let man = town.row("robber_giving_chase");
    let man = town.stand(&man, at(7, 2));
    town.change(man, |now| {
        now.is.warning_by_his_hand_alone = true;
        now.is.after_a_passer_by = true;
    });
    walk.stand(&town, at(4, 2), 1);
    assert!(walk.said.is_empty() && !walk.rig.press().runs);
}

#[test]
fn she_runs_along_her_street_and_off_a_street_the_way_that_is_farther() {
    let man = at(10, 10);
    let runs = |x, y, along| heading_away_from(man, at(x, y), along);
    // However far across the street he stands.
    assert_eq!(runs(11, 20, Cell::RIGHT), Vec2::RIGHT);
    assert_eq!(runs(9, 20, Cell::RIGHT), Vec2::LEFT);
    assert_eq!(runs(20, 9, Cell::DOWN), Vec2::UP);
    assert_eq!(runs(20, 11, Cell::DOWN), Vec2::DOWN);
    assert_eq!(runs(10, 10, Cell::DOWN), Vec2::DOWN);
    assert_eq!(runs(13, 12, Cell::ZERO), Vec2::RIGHT);
    assert_eq!(runs(7, 12, Cell::ZERO), Vec2::LEFT);
    assert_eq!(runs(11, 7, Cell::ZERO), Vec2::UP);
    assert_eq!(runs(12, 12, Cell::ZERO), Vec2::RIGHT);
}

#[test]
fn a_door_that_takes_her_in_the_middle_of_it_ends_the_trying() {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    while walk.axis() != Vec2::UP {
        walk.stand(&town, at(4, 2), 1);
    }
    town.is_detained = true;
    walk.stand(&town, at(4, 2), 1);
    assert_eq!(walk.axis(), Vec2::ZERO);
    walk.stand(&town, at(4, 2), 400);
    assert_eq!(walk.axis(), Vec2::ZERO);
    assert!(walk.said.iter().all(|said| !said.contains("stuck")));
}

#[test]
fn after_a_hold_the_looks_for_standing_still_begin_anew() {
    let mut town = Town::new();
    let her = at(4, 2);
    let mut walk = on_her_way(&town);
    walk.stand(&town, her, 4);
    town.is_detained = true;
    walk.stand(&town, her, 8);
    town.is_detained = false;
    // One plan as she is let go of, and the first look has nothing to compare with.
    walk.stand(&town, her, 4);
    assert_eq!(walk.said.len(), 1, "{:?}", walk.said);
    walk.stand(&town, her, 4);
    assert_eq!(walk.said.len(), 2);
    assert_eq!(
        walk.axis(),
        Vec2::RIGHT,
        "the first stall plans, it does not wait"
    );
}

#[test]
fn put_down_beside_a_door_she_does_not_walk_back_through_it() {
    let mut town = Town::new();
    town.lay("checkpoint_hut", at(11, 2), |plan| plan.face(Vec2::RIGHT));
    let mut walk = Walk::new(&town, &["spawn:square"], at(16, 2));
    walk.stand(&town, at(16, 2), 2);
    let goes_through = |walk: &Walk| walk.rig.ways().contains(&at(11, 2));
    town.is_detained = true;
    walk.stand(&town, at(13, 2), 2);
    town.is_detained = false;
    walk.stand(&town, at(13, 2), 1);
    assert!(!goes_through(&walk), "{:?}", walk.rig.ways());
}

#[test]
fn each_target_has_its_own_holds_of_a_door() {
    let mut town = Town::new();
    let hut = town.row("checkpoint_hut");
    town.stand(&hut, at(6, 2));
    let mut walk = Walk::new(&town, &["spawn:square", "home"], at(4, 2));
    walk.stand(&town, at(4, 2), 2);
    let twice = |walk: &mut Walk, town: &mut Town| {
        for x in [5, 7] {
            town.is_detained = true;
            walk.stand(town, at(x, 2), 1);
            town.is_detained = false;
            walk.stand(town, at(x, 2), 1);
        }
    };
    twice(&mut walk, &mut town);
    walk.stand(&town, at(9, 2), 4);
    assert!(
        walk.said
            .iter()
            .any(|said| said.contains("reached 'spawn:square'"))
    );
    twice(&mut walk, &mut town);
    assert!(
        walk.said.iter().all(|said| !said.contains("stuck")),
        "{:?}",
        walk.said
    );
}

#[test]
fn ground_covered_in_between_makes_the_next_stall_a_first_one() {
    let town = Town::new();
    let mut walk = on_her_way(&town);
    walk.stand(&town, at(4, 2), 6);
    assert_eq!(walk.said.len(), 1);
    walk.stand(&town, at(4, 2) + Vec2::new(12.0, 0.0), 3);
    assert_eq!((walk.said.len(), walk.axis()), (1, Vec2::RIGHT));
    walk.stand(&town, at(4, 2) + Vec2::new(12.0, 0.0), 4);
    assert_eq!(walk.said.len(), 2);
    assert_ne!(walk.axis(), Vec2::ZERO, "she plans and does not wait");
}

#[test]
fn one_pushed_on_while_she_waited_and_standing_there_tries_all_ways() {
    let town = Town::new();
    let mut walk = on_her_way(&town);
    walk.stand(&town, at(4, 2), 10);
    assert_eq!(walk.axis(), Vec2::ZERO, "she waits");
    let pushed = at(4, 2) + Vec2::new(20.0, 0.0);
    while walk.said.len() < 2 {
        walk.stand(&town, pushed, 1);
    }
    walk.stand(&town, pushed, 5);
    assert_eq!(walk.axis(), Vec2::UP);
}

#[test]
fn a_clearance_the_plan_goes_through_is_no_reason_to_plan_again() {
    let mut town = Town::new();
    let cart = town.row("food_cart");
    town.stand(&cart, at(12, 2) + Vec2::new(0.0, 16.0));
    town.close(&(4..8).map(|y| Cell::new(12, y)).collect::<Vec<_>>());
    let mut walk = Walk::new(&town, &["home"], at(4, 2));
    for step in 0..40 {
        walk.stand(&town, at(4, 2) + Vec2::new(f64::from(step) * 3.0, 0.0), 1);
    }
    assert!(!walk.rig.planner.crossed().is_empty());
    assert!(walk.said.is_empty(), "{:?}", walk.said);
}

#[test]
fn the_rounds_of_the_eight_ways_are_counted_anew_once_she_is_free() {
    let town = Town::new();
    let mut walk = on_her_way(&town);
    for x in [0.0, 60.0] {
        let here = at(4, 2) + Vec2::new(x, 0.0);
        while walk.axis() != Vec2::UP {
            walk.stand(&town, here, 1);
        }
        walk.stand(&town, here, 2 * 8 * 16);
        assert!(
            walk.said.iter().all(|said| !said.contains("stuck")),
            "{:?}",
            walk.said
        );
        walk.stand(&town, here + Vec2::new(60.0, 0.0), 1);
        assert_eq!(walk.axis(), Vec2::ZERO);
    }
}

#[test]
fn a_man_who_is_gone_is_not_run_from() {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    let man = town.row("robber_giving_chase");
    let man = town.stand(&man, at(7, 2));
    town.change(man, |now| {
        now.is.warning_by_his_hand_alone = true;
        now.phase = EventPhase::Gone;
    });
    walk.stand(&town, at(4, 2), 1);
    assert!(walk.said.is_empty(), "{:?}", walk.said);
}

#[test]
fn a_new_day_begins_with_nobody_to_run_from() {
    let mut town = Town::new();
    let mut walk = on_her_way(&town);
    let row = town.row("robber_giving_chase");
    let man = town.stand(&row, at(7, 2));
    town.change(man, |now| now.is.warning_by_his_hand_alone = true);
    walk.stand(&town, at(4, 2), 1);
    assert!(walk.rig.press().runs);
    // The next day's events may take the numbers of the last one's.
    town.change(man, |now| now.is.warning_by_his_hand_alone = false);
    walk.rig.start_day(5, &town.seen(at(4, 2)));
    walk.stand(&town, at(4, 2), 2);
    assert!(!walk.rig.press().runs && walk.axis() != Vec2::ZERO);
}
