//! What is seen of a walk, watch by watch, on the small drawn city: each line as it is written, and each case of the
//! old `tests/test_telemetry_observer.gd` that is this part's.

use crate::BadgeSeen;
use crate::testing::{Rig, Routes, Walking, at};
use base::{BabyState, Cell, CityExit, DayResult, StreetId, Vec2};
use facts::{ClosureKind, EventId, EventPlan, RoadClosure};
use ports::{Alert, DaysPlans, EventNow, EventPhase, Told};

/// An event of the first row for which `wanted` holds, standing at `place` and heard `heard` px off.
fn stands(rig: &mut Rig, wanted: fn(&rows::EventDef) -> bool, place: Vec2, heard: f64) -> EventId {
    let row = rig.rows.all().iter().find(|row| wanted(row));
    let mut event = EventNow::standing(&row.expect("a row").clone(), place);
    event.reach.heard = heard;
    rig.events.stand(event)
}

fn any(_: &rows::EventDef) -> bool {
    true
}

/// The row's name as the log writes it.
fn name(rig: &Rig, id: EventId) -> String {
    rig.events
        .live
        .get(id)
        .expect("it stands")
        .logged_name
        .clone()
}

fn event(rig: &mut Rig, id: EventId) -> &mut EventNow {
    rig.events.live.get_mut(id).expect("it stands")
}

const METERS: &str = "exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 0";

#[test]
fn the_figures_of_a_line_are_the_meters_and_the_nearest_thing_that_is_still_there() {
    let mut walk = Walking::new();
    walk.rig.gives(4.0, 1.5);
    walk.rig.baby.excitement = 37.4;
    walk.rig.baby.incoming = 6.25;
    walk.rig.baby.sleepiness = 61.6;
    let here = walk.rig.her.place;
    // The nearest comes last in the list, and one nearer still is gone.
    let far = stands(&mut walk.rig, any, here + Vec2::new(300.0, 0.0), 0.0);
    let near = stands(&mut walk.rig, any, here + Vec2::new(80.0, 0.0), 500.0);
    let gone = stands(&mut walk.rig, any, here + Vec2::new(8.0, 0.0), 500.0);
    event(&mut walk.rig, gone).phase = EventPhase::Gone;
    event(&mut walk.rig, far).logged_name = "far".into();
    event(&mut walk.rig, near).logged_name = "near by".into();
    walk.end(DayResult::LostCrying, "", "She cried.");
    assert_eq!(
        walk.words("lost"),
        [
            "lost_crying after 0.0s — She cried. | exc 37, in 6.2/s (crowd 4.0, events 1.5), sleep 62 | near: near by 80px"
        ]
    );
}

#[test]
fn a_walk_starts_with_where_she_stands_and_faces() {
    let mut walk = Walking::new();
    walk.rig.her.facing = Vec2::new(1.0, 0.0);
    let now = walk.rig.now();
    let streets = walk.rig.streets();
    let lent = walk.rig.walk(&now, &streets);
    walk.observer.start(&mut walk.book, &lent, false);
    assert_eq!(walk.words("start"), ["doorstep (8,3), facing 90°"]);
}

#[test]
fn a_section_of_the_escape_says_that_it_was_entered_or_restarted_on_a_clock_back_at_nought() {
    let mut walk = Walking::new();
    walk.rig.section = "the building";
    walk.book.set_clock(42.0);
    for (restarted, how) in [(false, "entered"), (true, "restarted")] {
        let now = walk.rig.now();
        let streets = walk.rig.streets();
        let lent = walk.rig.walk(&now, &streets);
        walk.observer.start(&mut walk.book, &lent, restarted);
        let lines = walk.book.take_lines();
        assert_eq!(
            lines,
            [format!(
                "   0.0  start    {how} the building at (8,3), facing 180°"
            )]
        );
    }
}

#[test]
fn nothing_is_written_while_no_run_is_open_and_no_watch_runs_while_the_day_stands() {
    let mut walk = Walking::new();
    walk.rig.day.is_running = false;
    walk.rig.baby.excitement = 90.0;
    walk.step(0.1);
    assert!(walk.said().is_empty());
    walk.rig.day.is_running = true;
    walk.book.end_run();
    walk.step_told(0.1, &[Told::CityWentQuiet]);
    assert!(walk.said().is_empty());
}

#[test]
fn a_line_is_stamped_with_the_days_clock() {
    let mut walk = Walking::new();
    walk.step_told(12.5, &[]);
    walk.step_told(0.1, &[Told::CityWentQuiet]);
    let lines = walk.book.take_lines();
    assert_eq!(
        lines,
        ["  12.5  quiet    the blackout came; every city-wide source is off"]
    );
}

#[test]
fn she_is_said_to_be_asleep_woken_and_where() {
    let mut walk = Walking::new();
    walk.rig.baby.sleepiness = 40.0;
    walk.step_told(3.0, &[Told::ReturnBegan]);
    let awake = Told::BabyStateChanged(BabyState::Awake);
    walk.step_told(0.1, std::slice::from_ref(&awake));
    walk.rig.section = "the city";
    walk.step_told(0.1, &[awake, Told::BabyStateChanged(BabyState::Asleep)]);
    let said = walk.said();
    let meters = "exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 40";
    assert_eq!(
        said,
        [
            ("asleep".into(), format!("asleep after 0.0s, {meters}")),
            (
                "woke".into(),
                "woken on the way home, sleep back to 40 | near: nothing live".into()
            ),
            (
                "woke".into(),
                "woken in the city, sleep back to 40 | near: nothing live".into()
            ),
        ]
    );
}

#[test]
fn a_bump_says_where_and_what_the_crowd_gave_her_as_it_was_told() {
    let mut walk = Walking::new();
    walk.rig.gives(5.0, 2.0);
    walk.step_told(0.1, &[Told::CrowdBumped(at(4, 4), Some(9.25))]);
    // What is told stands under the clock of the step before.
    walk.step(2.0);
    walk.step_told(0.1, &[Told::CrowdBumped(at(5, 4), None)]);
    assert_eq!(
        walk.words("crowd"),
        [
            "walked into somebody at (4,4) | exc 0, in 0.0/s (crowd 9.2, events 2.0), sleep 0",
            // Told with no figure, the line says what the crowd gives her as it is written.
            "walked into somebody at (5,4) | exc 0, in 0.0/s (crowd 5.0, events 2.0), sleep 0",
        ]
    );
}

#[test]
fn bumps_close_together_are_one_line_and_the_next_says_how_many_went_unwritten() {
    let mut walk = Walking::new();
    let bump = Told::CrowdBumped(at(4, 4), Some(0.0));
    walk.step_told(0.1, std::slice::from_ref(&bump));
    for _ in 0..3 {
        walk.step_told(0.4, std::slice::from_ref(&bump));
    }
    walk.step_told(0.4, std::slice::from_ref(&bump));
    walk.step_told(2.0, std::slice::from_ref(&bump));
    let lines = walk.words("crowd");
    assert_eq!(lines.len(), 2, "{lines:?}");
    assert!(lines[1].starts_with("walked into somebody at (4,4) (+4 in the last 1.7s)"));
    // None went unwritten since that line.
    walk.step(2.0);
    walk.step_told(0.1, std::slice::from_ref(&bump));
    assert!(walk.words("crowd")[0].starts_with("walked into somebody at (4,4) |"));
}

#[test]
fn every_horn_is_a_line_with_the_crowds_figure() {
    let mut walk = Walking::new();
    let horn = Told::CarNearMiss(at(2, 4), 3.0);
    walk.step_told(0.1, &[horn.clone(), horn]);
    let line = "a car sounded its horn at her in the road at (2,4) | exc 0, in 0.0/s (crowd 3.0, events 0.0), sleep 0";
    assert_eq!(walk.words("crowd"), [line, line]);
}

#[test]
fn a_cars_loss_says_what_the_crowd_gave_as_it_struck_and_no_later_loss_does() {
    let mut walk = Walking::new();
    walk.rig.gives(1.0, 0.0);
    walk.step_told(0.1, &[Told::CarStruck(22.5)]);
    walk.end(DayResult::LostHardFail, "car", "It never slowed down.");
    assert!(walk.words("lost")[0].contains("(crowd 22.5, events 0.0)"));
    // A strike that ended no day, under --invincible.
    walk.step_told(0.1, &[Told::CarStruck(22.5)]);
    walk.step(0.1);
    walk.end(DayResult::LostCrying, "", "She cried.");
    assert!(walk.words("lost")[0].contains("(crowd 1.0, events 0.0)"));
}

#[test]
fn a_loss_says_how_long_it_took_what_it_was_to_and_what_was_near_and_asks_for_a_picture() {
    let mut walk = Walking::new();
    walk.rig.section = "the building";
    let near = stands(&mut walk.rig, any, at(8, 4), 0.0);
    walk.step(12.5);
    walk.said();
    walk.end(DayResult::LostHardFail, "robber", "It went wrong.");
    let name = name(&walk.rig, near);
    assert_eq!(
        walk.words("lost"),
        [format!(
            "lost_hard_fail in the building after 12.5s to robber — It went wrong. | {METERS} | near: {name} {}px (out of range)",
            crate::session::whole(at(8, 4).distance_to(at(8, 3)))
        )]
    );
    assert_eq!(walk.page.pictures, ["lost-lost_hard_fail-attempt1"]);
}

#[test]
fn a_won_day_says_what_was_to_spare_and_a_way_out_of_the_escape_by_which_way() {
    let mut walk = Walking::new();
    walk.step(40.0);
    walk.said();
    walk.end(DayResult::Won, "", "");
    assert_eq!(walk.words("home"), ["WON, 140.0s to spare"]);
    walk.rig.section = "the city";
    walk.end(DayResult::Won, "", "");
    assert_eq!(
        walk.words("home"),
        [format!("out of the city, 140.0s to spare | {METERS}")]
    );
    walk.rig.day.exit_taken = Some(CityExit::Tunnel);
    walk.end(DayResult::Won, "", "");
    assert_eq!(
        walk.words("home"),
        [format!("escaped by the tunnel, 140.0s to spare | {METERS}")]
    );
    assert!(walk.page.pictures.is_empty());
}

#[test]
fn sleep_stops_and_goes_on_filling_at_the_excitement_the_baby_is_calm_below() {
    let mut walk = Walking::new();
    walk.rig.baby.excitement = base::tuning::EXCITEMENT_CALM_THRESHOLD;
    walk.steps(3);
    walk.rig.baby.excitement -= 1.0;
    walk.steps(3);
    let kinds: Vec<String> = walk.said().into_iter().map(|(kind, _)| kind).collect();
    let spans: Vec<&String> = kinds.iter().filter(|kind| *kind != "idle").collect();
    assert_eq!(spans, ["freeze", "thaw"]);
    // Asleep, nothing is frozen.
    walk.rig.baby.excitement = 99.0;
    walk.rig.baby.is_asleep = true;
    walk.step(0.1);
    assert!(walk.words("freeze").is_empty());
}

#[test]
fn a_run_long_enough_is_written_as_it_ends_with_what_was_nearest_as_it_began() {
    let mut walk = Walking::new();
    walk.rig.her.velocity = Vec2::new(0.0, 100.0);
    walk.rig.baby.excitement = 10.0;
    walk.rig.her.run_excess = 1.0;
    walk.steps(5);
    walk.rig.baby.excitement = 30.0;
    walk.rig.her.run_excess = 0.0;
    walk.step(0.1);
    assert_eq!(
        walk.words("run"),
        ["ran 0.5s, exc 10 -> 30, nearest when it started: nothing live"]
    );
    walk.rig.her.run_excess = 1.0;
    walk.steps(2);
    walk.rig.her.run_excess = 0.0;
    walk.step(0.1);
    assert!(walk.words("run").is_empty(), "too short to be one");
}

#[test]
fn standing_long_enough_is_written_as_she_moves_on() {
    let mut walk = Walking::new();
    walk.rig.baby.sleepiness = 10.0;
    walk.steps(21);
    walk.rig.baby.sleepiness = 4.0;
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.step(0.1);
    assert_eq!(
        walk.words("idle"),
        ["stood still 2.1s on sidewalk, exc 0 -> 0, sleep 10 -> 4"]
    );
    walk.rig.her.velocity = Vec2::new(0.0, 0.0);
    walk.steps(19);
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.step(0.1);
    assert!(walk.words("idle").is_empty(), "shorter than two seconds");
}

/// The keys held one way while she stays where she is.
fn pressing() -> Walking {
    let mut walk = Walking::new();
    walk.rig.her.steering = Vec2::new(1.0, 0.0);
    walk
}

#[test]
fn a_stuck_player_is_written_once_a_while() {
    let mut walk = pressing();
    // Steps of a quarter of a second, which a clock holds exactly.
    let steps = |walk: &mut Walking, count: u32| (0..count).for_each(|_| walk.step(0.25));
    steps(&mut walk, 4);
    assert!(walk.words("blocked").is_empty(), "not a second yet");
    steps(&mut walk, 1);
    assert_eq!(
        walk.words("blocked"),
        ["pressed 90° for 1.0s at (8,3) without moving"]
    );
    steps(&mut walk, 11);
    assert!(walk.words("blocked").is_empty(), "told lately");
    steps(&mut walk, 1);
    assert_eq!(
        walk.words("blocked"),
        ["pressed 90° for 4.0s at (8,3) without moving"]
    );
}

#[test]
fn a_few_px_of_give_is_still_blocked_and_more_is_getting_on() {
    for (give, lines) in [(5.0, 1), (7.0, 0)] {
        let mut walk = pressing();
        walk.steps(6);
        walk.rig.her.place += Vec2::new(give, 0.0);
        walk.steps(6);
        assert_eq!(walk.words("blocked").len(), lines, "{give}px");
    }
}

#[test]
fn a_creep_below_the_pace_the_baby_takes_for_standing_is_standing() {
    let mut walk = Walking::new();
    walk.rig.her.velocity = Vec2::new(base::tuning::IDLE_SPEED_THRESHOLD - 1.0, 0.0);
    walk.steps(25);
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.step(0.1);
    assert_eq!(walk.words("idle").len(), 1);
}

#[test]
fn nobody_who_walks_stands_without_input_or_is_held_is_written_as_blocked() {
    let mut walk = pressing();
    for _ in 0..30 {
        walk.rig.her.place += Vec2::new(7.0, 0.0);
        walk.step(0.1);
    }
    assert!(walk.words("blocked").is_empty(), "she gets on");
    let mut walk = Walking::new();
    walk.steps(30);
    assert!(walk.words("blocked").is_empty(), "no key is held");
    let mut walk = pressing();
    walk.rig.her.hold.detained_for = 1.0;
    walk.steps(30);
    assert!(walk.words("blocked").is_empty(), "a capture holds her");
}

/// Walks one way, then the other, both long enough to count.
fn turns_back(walk: &mut Walking) {
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.steps(12);
    walk.rig.her.velocity = Vec2::new(-100.0, 0.0);
    walk.steps(5);
}

#[test]
fn doubling_back_is_written_once_it_holds_and_only_after_a_way_was_held() {
    let mut walk = Walking::new();
    turns_back(&mut walk);
    assert_eq!(walk.words("turn"), ["doubled back 270°"]);
    let mut walk = Walking::new();
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.steps(5);
    walk.rig.her.velocity = Vec2::new(-100.0, 0.0);
    walk.steps(5);
    assert!(walk.words("turn").is_empty(), "no way was held long enough");
}

/// Walks the given way for so many steps of a tenth of a second.
fn goes(walk: &mut Walking, (x, y): (f64, f64), steps: u32) {
    walk.rig.her.velocity = Vec2::new(x, y);
    walk.steps(steps);
}

#[test]
fn a_bend_is_no_doubling_back_and_her_way_is_followed_round_it() {
    let mut walk = Walking::new();
    goes(&mut walk, (100.0, 0.0), 12);
    goes(&mut walk, (0.0, 100.0), 30);
    // A second bend the same way round: back the way she first came, and no turn, since her way was followed.
    goes(&mut walk, (-100.0, 0.0), 8);
    assert!(walk.words("turn").is_empty());
}

#[test]
fn a_moment_the_other_way_is_no_turn_and_such_moments_do_not_add_up() {
    let mut walk = Walking::new();
    goes(&mut walk, (100.0, 0.0), 15);
    for _ in 0..4 {
        goes(&mut walk, (-100.0, 0.0), 2);
        goes(&mut walk, (100.0, 0.0), 3);
    }
    assert!(walk.words("turn").is_empty());
}

#[test]
fn after_a_turn_the_new_way_has_to_be_held_before_the_next_one_counts() {
    let mut walk = Walking::new();
    goes(&mut walk, (100.0, 0.0), 15);
    goes(&mut walk, (-100.0, 0.0), 6);
    goes(&mut walk, (100.0, 0.0), 8);
    assert_eq!(walk.words("turn"), ["doubled back 270°"]);
}

#[test]
fn a_turn_counts_in_the_time_of_its_steps() {
    let mut walk = Walking::new();
    walk.rig.her.velocity = Vec2::new(100.0, 0.0);
    walk.step(0.1);
    walk.step(1.0);
    walk.rig.her.velocity = Vec2::new(-100.0, 0.0);
    walk.step(0.4);
    assert_eq!(
        walk.words("turn").len(),
        1,
        "one long step is as good as many short"
    );
}

#[test]
fn a_barrier_is_seen_once_and_a_turn_soon_after_says_so() {
    let mut rig = Rig::new();
    let key = StreetId {
        junction: Cell::new(1, 0),
        runs_up: true,
    };
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    let mouth = closure.mouth_centers(&rig.map)[0];
    rig.closures = vec![closure.clone()];
    rig.her.place = mouth + Vec2::new(0.0, 150.0);
    let mut walk = Walking::on(rig);
    walk.steps(2);
    let lines = walk.words("closure");
    assert_eq!(lines.len(), 1, "{lines:?}");
    let word = RoadClosure::display_name(ClosureKind::Roadworks).to_ascii_lowercase();
    assert!(lines[0].starts_with(&format!(
        "saw the {word} on {} from (",
        closure.street_words()
    )));
    turns_back(&mut walk);
    let turn = walk.words("turn");
    assert!(
        turn[0].ends_with(&format!("after seeing the {word}")),
        "{turn:?}"
    );
    walk.steps(70);
    turns_back(&mut walk);
    let turns = walk.words("turn");
    assert!(!turns.is_empty());
    assert!(
        turns.iter().all(|turn| !turn.contains("seeing")),
        "{turns:?}"
    );
}

#[test]
fn a_barrier_out_of_sight_is_not_written() {
    let mut rig = Rig::new();
    let key = StreetId {
        junction: Cell::new(1, 0),
        runs_up: true,
    };
    let street = *rig.map.street_network().by_key(key).expect("a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, street);
    let mouths = closure.mouth_centers(&rig.map);
    let lower =
        mouths.iter().copied().fold(
            mouths[0],
            |low, mouth| {
                if mouth.y() > low.y() { mouth } else { low }
            },
        );
    // Just past the sight of the nearer barrier, along the street.
    rig.her.place = lower + Vec2::new(0.0, 200.5);
    rig.closures = vec![closure];
    let mut walk = Walking::on(rig);
    walk.step(0.1);
    assert!(walk.words("closure").is_empty());
    walk.rig.her.place = lower + Vec2::new(0.0, 199.5);
    walk.step(0.1);
    assert_eq!(walk.words("closure").len(), 1);
}

#[test]
fn the_chalk_mark_is_walked_past_once_within_its_sight() {
    let mut walk = Walking::new();
    walk.rig.contact = Some(walk.rig.her.place + Vec2::new(130.5, 0.0));
    walk.step(0.1);
    assert!(walk.words("contact").is_empty());
    walk.rig.contact = Some(walk.rig.her.place + Vec2::new(130.0, 0.0));
    walk.steps(3);
    let lines = walk.words("contact");
    assert_eq!(lines.len(), 1);
    assert!(lines[0].starts_with("walked within 130px of the chalk mark at ("));
}

#[test]
fn the_trail_is_a_point_a_tile_of_ground_however_often_it_is_looked_at_and_says_where_she_ran() {
    let mut walk = Walking::new();
    walk.steps(20);
    assert_eq!(walk.observer.sights.trail().len(), 1);
    let tile = f64::from(base::tuning::TILE_SIZE as i32);
    walk.rig.her.place += Vec2::new(tile - 1.0, 0.0);
    walk.step(0.1);
    assert_eq!(walk.observer.sights.trail().len(), 1);
    walk.rig.her.place += Vec2::new(1.0, 0.0);
    walk.rig.her.run_excess = 0.5;
    walk.step(0.1);
    let trail = walk.observer.sights.trail();
    assert_eq!((trail.len(), trail[0].1, trail[1].1), (2, false, true));
    assert_eq!(trail[1].0, walk.rig.her.place);
}

#[test]
fn a_day_begun_again_starts_a_new_trail() {
    let mut walk = Walking::new();
    walk.step(0.1);
    assert_eq!(walk.observer.sights.trail().len(), 1);
    let now = walk.rig.now();
    let streets = walk.rig.streets();
    let lent = walk.rig.walk(&now, &streets);
    walk.observer.start(&mut walk.book, &lent, true);
    assert!(walk.observer.sights.trail().is_empty());
}

#[test]
fn met_means_that_its_field_reaches_her_and_one_met_stays_met() {
    let mut walk = Walking::new();
    let def = walk.rig.rows.all()[0].clone();
    let place = walk.rig.her.place + Vec2::new(100.0, 0.0);
    let plan = walk.rig.plans.add(EventPlan::new(&def, place, &[]));
    let id = stands(&mut walk.rig, any, place, 99.0);
    walk.rig.events.of_plans = vec![(plan, id)];
    walk.step(0.1);
    assert!(
        walk.observer.sights.met().is_empty(),
        "in the world and not met"
    );
    event(&mut walk.rig, id).reach.heard = 100.0;
    walk.step(0.1);
    assert!(walk.observer.sights.met().has(&plan));
    walk.rig.events.live.take(id);
    walk.step(0.1);
    assert!(walk.observer.sights.met().has(&plan));
}

#[test]
fn a_plan_that_has_no_place_is_never_met() {
    let mut walk = Walking::new();
    let def = walk.rig.rows.all()[0].clone();
    let plan = walk.rig.plans.add(EventPlan::new(&def, Vec2::INF, &[]));
    let place = walk.rig.her.place;
    let id = stands(&mut walk.rig, any, place, 99.0);
    walk.rig.events.of_plans = vec![(plan, id)];
    walk.step(0.1);
    assert!(walk.observer.sights.met().is_empty());
}

#[test]
fn what_is_near_is_written_as_its_field_reaches_her_and_again_as_she_comes_much_closer() {
    let mut walk = Walking::new();
    let here = walk.rig.her.place;
    let id = stands(&mut walk.rig, any, here + Vec2::new(200.0, 0.0), 500.0);
    let name = name(&walk.rig, id);
    walk.step(0.1);
    event(&mut walk.rig, id).place = here + Vec2::new(111.0, 0.0);
    walk.step(0.1);
    assert_eq!(walk.words("near").len(), 1, "not much closer yet");
    event(&mut walk.rig, id).place = here + Vec2::new(110.0, 0.0);
    event(&mut walk.rig, id).is.telegraphing = true;
    walk.step(0.1);
    let tile = walk.rig.now();
    let tile = base::run_trace::tile(facts::WorldMap::world_to_tile(
        &tile,
        here + Vec2::new(110.0, 0.0),
    ));
    assert_eq!(
        walk.words("near"),
        [format!("{name} (telegraph) at {tile}, 110px, {METERS}")]
    );
    // Below the floor there is nothing left to say.
    event(&mut walk.rig, id).place = here + Vec2::new(26.0, 0.0);
    walk.step(0.1);
    event(&mut walk.rig, id).place = here + Vec2::new(5.0, 0.0);
    walk.step(0.1);
    assert_eq!(walk.words("near").len(), 1);
    // Gone out of reach and come back, it is written anew.
    event(&mut walk.rig, id).reach.heard = 1.0;
    walk.step(0.1);
    event(&mut walk.rig, id).reach.heard = 500.0;
    walk.step(0.1);
    assert_eq!(walk.words("near").len(), 1);
}

#[test]
fn a_pelican_is_written_as_it_comes_into_view_and_as_it_strikes() {
    let mut walk = Walking::new();
    let here = walk.rig.her.place;
    let id = stands(&mut walk.rig, any, here + Vec2::new(64.0, 0.0), 0.0);
    let name = name(&walk.rig, id);
    walk.step_told(
        0.1,
        &[
            Told::PelicanSighted(id, "x"),
            Told::PelicanStruckHer(id, "x"),
        ],
    );
    let lines = walk.words("near");
    assert!(
        lines[0].starts_with(&format!("{name} on screen at (")),
        "{lines:?}"
    );
    assert!(lines[0].ends_with(&format!("64px, {METERS}")), "{lines:?}");
    assert!(
        lines[1].starts_with(&format!("{name} struck her at (")),
        "{lines:?}"
    );
}

#[test]
fn a_chase_is_a_line_as_it_begins_with_its_picture_and_one_as_it_ends() {
    let mut walk = Walking::new();
    let here = walk.rig.her.place;
    let id = stands(&mut walk.rig, any, here + Vec2::new(90.0, 0.0), 0.0);
    let row = event(&mut walk.rig, id).row.id();
    event(&mut walk.rig, id).is.pursuing = true;
    walk.step(0.1);
    event(&mut walk.rig, id).place = here + Vec2::new(40.0, 0.0);
    walk.rig.her.run_excess = 1.0;
    walk.step(0.3);
    walk.step(0.2);
    walk.rig.her.run_excess = 0.0;
    event(&mut walk.rig, id).place = here + Vec2::new(60.0, 0.0);
    event(&mut walk.rig, id).is.given_up = true;
    event(&mut walk.rig, id).phase = EventPhase::Leaving;
    walk.steps(3);
    let lines = walk.words("chase");
    assert!(lines[0].starts_with(&format!("{row} came for her at (")));
    assert_eq!(
        lines[1..],
        [format!(
            "{row} gave up after 0.6s — closest 40px, she ran 0.5s of it | {METERS}"
        )]
    );
    assert_eq!(walk.page.pictures, [format!("chase-{row}-attempt1")]);
    // Written as it gave up, and not again as it goes.
    walk.rig.events.live.take(id);
    walk.step(0.1);
    assert!(walk.words("chase").is_empty());
}

#[test]
fn a_chase_that_stops_her_or_just_goes_says_so() {
    for (stops, how) in [
        (true, "reached her and stopped her"),
        (false, "stopped chasing"),
    ] {
        let mut walk = Walking::new();
        let id = stands(&mut walk.rig, any, at(9, 4), 0.0);
        event(&mut walk.rig, id).is.pursuing = true;
        event(&mut walk.rig, id).is.stopping_her = stops;
        walk.step(0.1);
        walk.rig.events.live.take(id);
        walk.step(0.1);
        let lines = walk.words("chase");
        assert!(lines[1].contains(how), "{lines:?}");
    }
}

#[test]
fn a_man_out_for_a_passer_by_and_one_who_waits_are_no_chase() {
    let mut walk = Walking::new();
    let errand = stands(&mut walk.rig, any, at(9, 4), 0.0);
    event(&mut walk.rig, errand).is.pursuing = true;
    event(&mut walk.rig, errand).is.after_a_passer_by = true;
    let waits = stands(&mut walk.rig, any, at(9, 5), 0.0);
    event(&mut walk.rig, waits).is.pursuing = true;
    event(&mut walk.rig, waits).is.waiting = true;
    walk.steps(3);
    assert!(walk.words("chase").is_empty());
}

#[test]
fn a_warning_by_how_near_she_is_says_how_it_ended() {
    for (ending, how) in [
        ("charge", "ended in its charge"),
        ("waits", "ended, she was out of its radius"),
        ("gone", "ended without a charge"),
    ] {
        let mut walk = Walking::new();
        let here = walk.rig.her.place;
        let id = stands(&mut walk.rig, any, here + Vec2::new(90.0, 0.0), 0.0);
        let row = event(&mut walk.rig, id).row.id();
        let is = &mut event(&mut walk.rig, id).is;
        (is.pursuing, is.warning_by_radius, is.telegraphing) = (true, true, true);
        walk.step(0.1);
        event(&mut walk.rig, id).place = here + Vec2::new(70.0, 0.0);
        walk.step(0.1);
        event(&mut walk.rig, id).place = here + Vec2::new(80.0, 0.0);
        walk.step(0.1);
        match ending {
            "charge" => event(&mut walk.rig, id).is.telegraphing = false,
            "waits" => event(&mut walk.rig, id).is.waiting = true,
            _ => {
                walk.rig.events.live.take(id);
            }
        }
        walk.step(0.1);
        let lines = walk.words("chase");
        assert!(lines[0].starts_with(&format!("{row} warned her at (")));
        assert_eq!(
            lines[1],
            format!("{row}'s warning {how} after 0.3s — closest 70px | {METERS}")
        );
    }
}

#[test]
fn the_mark_over_her_head_is_written_as_it_goes_with_what_raised_it_and_its_time_on_the_road() {
    let mut walk = Walking::new();
    walk.rig.her.place = at(2, 6);
    walk.rig.her.velocity = Vec2::new(0.0, 100.0);
    walk.rig.her.alert = Alert::Now;
    walk.step(0.1);
    walk.step(0.2);
    walk.rig.her.place = at(1, 6);
    walk.steps(2);
    walk.rig.her.alert = Alert::None;
    walk.step(0.1);
    assert_eq!(
        walk.words("cue"),
        [
            "the mark over her head: now for 0.5s (0.2s of it on the road) | a car, and she is in the road"
        ]
    );
    assert_eq!(walk.page.pictures, ["mark-now-attempt1"]);
    walk.rig.her.alert = Alert::Soon;
    walk.step(0.1);
    walk.rig.her.alert = Alert::None;
    walk.step(0.1);
    let cue = walk.words("cue");
    assert!(
        cue[0].starts_with("the mark over her head: soon"),
        "{cue:?}"
    );
    assert!(cue[0].ends_with("| nothing in reach"), "{cue:?}");
    assert_eq!(walk.page.pictures.len(), 1, "a mark to come is no picture");
}

#[test]
fn the_mark_is_named_for_the_car_that_closes_on_her_or_the_deadly_thing_that_reaches_her() {
    let mut walk = Walking::new();
    let here = walk.rig.her.place;
    let quiet = stands(
        &mut walk.rig,
        |row| row.drives(),
        here + Vec2::new(32.0, 0.0),
        500.0,
    );
    event(&mut walk.rig, quiet).is.ending_the_day = true;
    let deadly = stands(
        &mut walk.rig,
        |row| !row.drives(),
        here + Vec2::new(64.0, 0.0),
        500.0,
    );
    event(&mut walk.rig, deadly).is.ending_the_day = true;
    let named = |walk: &mut Walking| {
        walk.rig.her.alert = Alert::Now;
        walk.step(0.1);
        walk.rig.her.alert = Alert::None;
        walk.step(0.1);
        walk.words("cue")[0].clone()
    };
    // A deadly thing whose field does not reach her raised nothing.
    event(&mut walk.rig, deadly).reach.heard = 1.0;
    assert!(named(&mut walk).ends_with("| nothing in reach"));
    event(&mut walk.rig, deadly).reach.heard = 500.0;
    // A car that does not come at her raised nothing, whatever it reaches.
    let deadly_name = name(&walk.rig, deadly);
    assert!(named(&mut walk).ends_with(&format!("| {deadly_name} 64px")));
    event(&mut walk.rig, quiet).is.driving = true;
    let car_name = name(&walk.rig, quiet);
    assert!(named(&mut walk).ends_with(&format!("| {car_name} 32px")));
}

#[test]
fn a_badge_is_written_as_it_goes_up_and_as_it_comes_down() {
    let mut walk = Walking::new();
    let here = walk.rig.her.place;
    let id = stands(&mut walk.rig, any, here + Vec2::new(300.0, 0.0), 0.0);
    let logged_name = name(&walk.rig, id);
    walk.rig.badges = vec![BadgeSeen {
        logged_name: logged_name.clone(),
        distance: 299.6,
        approach: 40.4,
    }];
    walk.steps(3);
    walk.rig.badges.clear();
    walk.step(0.1);
    assert_eq!(
        walk.words("cue"),
        [
            format!("edge badge: {logged_name} at 300px, closing 40px/s"),
            format!("edge badge gone: {logged_name} after 0.3s, now 300px away"),
        ]
    );
    // Of two of one name, the nearer says how far off it now is.
    let farther = stands(&mut walk.rig, any, here + Vec2::new(500.0, 0.0), 0.0);
    event(&mut walk.rig, farther).logged_name = logged_name.clone();
    walk.rig.badges = vec![BadgeSeen {
        logged_name: logged_name.clone(),
        distance: 1.0,
        approach: 0.0,
    }];
    walk.step(0.1);
    walk.rig.badges.clear();
    walk.step(0.1);
    assert!(walk.words("cue")[1].ends_with("now 300px away"));
    walk.rig.badges = vec![BadgeSeen {
        logged_name: "nobody".into(),
        distance: 1.0,
        approach: 0.0,
    }];
    walk.step(0.1);
    walk.rig.badges.clear();
    walk.step(0.1);
    assert!(walk.words("cue")[1].ends_with("no longer in the world"));
}

#[test]
fn stepping_into_the_road_says_at_what_and_a_long_stretch_how_long() {
    for (from, place) in [((2, 6), "mid-block"), ((2, 3), "at a zebra")] {
        let mut walk = Walking::new();
        walk.rig.her.place = at(from.0, from.1);
        walk.step(0.1);
        assert_eq!(
            walk.words("cross"),
            [format!(
                "stepped into the road at ({},{}), {place}",
                from.0, from.1
            )]
        );
    }
    let mut walk = Walking::new();
    walk.rig.her.place = at(2, 6);
    walk.steps(30);
    walk.rig.her.place = at(4, 6);
    walk.step(0.1);
    assert_eq!(
        walk.words("road"),
        ["3.0s on the road (3.0s of it carriageway), (2,6) -> (4,6)"]
    );
    walk.rig.her.place = at(2, 6);
    walk.steps(5);
    walk.rig.her.place = at(4, 6);
    walk.step(0.1);
    assert!(
        walk.words("road").is_empty(),
        "no longer than crossing takes"
    );
}

#[test]
fn a_stretch_on_the_road_that_the_day_ends_in_is_written_too() {
    let mut walk = Walking::new();
    walk.rig.her.place = at(2, 6);
    walk.steps(40);
    walk.said();
    walk.end(DayResult::LostTimeout, "", "Too long.");
    let kinds: Vec<String> = walk.said().into_iter().map(|(kind, _)| kind).collect();
    assert_eq!(kinds, ["road", "lost"]);
}

#[test]
fn calm_ground_is_written_as_she_comes_to_it_and_as_she_leaves() {
    let mut walk = Walking::new();
    walk.rig.baby.sleepiness = 12.0;
    walk.rig.her.place = at(11, 2);
    walk.step(0.1);
    walk.rig.her.place = at(8, 4);
    walk.step(0.1);
    let said = walk.said();
    let of = |kind: &str| {
        let lines = said.iter().filter(|(is, _)| is == kind);
        lines.map(|(_, text)| text.clone()).collect::<Vec<_>>()
    };
    let (came, went) = (of("calm"), of("left"));
    assert_eq!((came.len(), went.len()), (1, 1), "{said:?}");
    assert!(came[0].starts_with("entered ") && came[0].ends_with("sleep 12"));
    assert!(went[0].starts_with("left ") && went[0].ends_with("sleep 12"));
}

#[test]
fn the_routes_left_and_come_back_to_are_written_and_summed_up_at_the_days_end() {
    let mut rig = Rig::new();
    rig.routes = Some(Routes {
        corridor: vec![Cell::new(8, 3), Cell::new(8, 5)],
        branches: vec![1],
        cells: Vec::new(),
    });
    let mut walk = Walking::on(rig);
    walk.steps(10);
    walk.rig.her.place = at(8, 4);
    walk.steps(5);
    walk.rig.her.place = at(8, 5);
    walk.steps(5);
    // Onto a strand that shares no branch with the one she was on.
    walk.rig.routes.as_mut().expect("routes").branches = vec![2, 3];
    walk.steps(1);
    walk.rig.routes.as_mut().expect("routes").branches = vec![3];
    walk.steps(1);
    walk.end(DayResult::Won, "", "");
    assert_eq!(
        walk.words("path"),
        [
            "off the corridor at (8,4), after 1.1s on it",
            "onto the corridor at (8,5), after 0.5s off it",
            "switched routes at (8,5), branch [1] -> [2, 3]",
            "76% of her street time on the corridor (1.6s on, 0.5s off, 0.0s off the streets)",
        ]
    );
}

#[test]
fn the_building_has_no_street_watches() {
    let mut walk = Walking::new();
    walk.rig.routes = Some(Routes::default());
    let now = walk.rig.now();
    let streets = walk.rig.streets();
    let lent = crate::Walk {
        city: None,
        streets: None,
        routes: None,
        ..walk.rig.walk(&now, &streets)
    };
    walk.observer
        .step(&mut walk.book, &lent, &[], 0.1, &mut walk.page);
    assert!(walk.observer.sights.trail().is_empty());
    assert!(walk.said().is_empty());
}

#[test]
fn one_who_warns_by_no_radius_comes_for_her_at_once() {
    let mut walk = Walking::new();
    let id = stands(&mut walk.rig, any, at(9, 4), 0.0);
    let is = &mut event(&mut walk.rig, id).is;
    (is.pursuing, is.telegraphing) = (true, true);
    walk.step(0.1);
    assert!(walk.words("chase")[0].contains("came for her"));
}

#[test]
fn a_stretch_over_a_crossing_is_on_the_road_and_no_carriageway() {
    let mut walk = Walking::new();
    walk.rig.her.place = at(2, 3);
    walk.steps(10);
    walk.rig.her.place = at(2, 4);
    walk.step(0.2);
    walk.steps(19);
    walk.rig.her.place = at(4, 4);
    walk.step(0.1);
    assert_eq!(
        walk.words("road"),
        ["3.1s on the road (2.1s of it carriageway), (2,3) -> (4,4)"]
    );
}

#[test]
fn a_crossing_of_the_main_road_has_lights() {
    let lattice = crate::testing::lattice();
    let mut draft = facts::CityDraft::drawn(&lattice, &crate::testing::ROWS).expect("a drawn city");
    draft.lay_main_road(0);
    let mut rig = Rig::new();
    rig.map = draft.finish();
    let mut walk = Walking::on(rig);
    walk.rig.her.place = at(2, 3);
    walk.step(0.1);
    assert_eq!(
        walk.words("cross"),
        ["stepped into the road at (2,3), at a signalled crossing"]
    );
}

#[test]
fn calm_ground_is_away_from_the_routes_whatever_they_run_over() {
    let mut rig = Rig::new();
    rig.routes = Some(Routes {
        corridor: vec![Cell::new(8, 3), Cell::new(11, 2)],
        branches: vec![1],
        cells: Vec::new(),
    });
    let mut walk = Walking::on(rig);
    walk.steps(10);
    walk.rig.her.place = at(11, 2);
    walk.steps(20);
    walk.end(DayResult::Won, "", "");
    let lines = walk.words("path");
    assert_eq!(
        lines,
        [
            "away from the corridor at (11,2), after 1.1s on it",
            "100% of her street time on the corridor (1.0s on, 0.0s off, 1.9s off the streets)",
        ]
    );
}
