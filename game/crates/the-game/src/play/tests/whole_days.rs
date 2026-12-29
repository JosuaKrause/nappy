//! A day with its live events: what each part's own suite cannot hold, since the root alone asks it. **That the events are
//! stepped once, in their place, and that everything they answer reaches whoever it is for**; and that the next day begins
//! with what the run keeps of this one and with nothing else.

use super::*;
use facts::{EventPlan, ShutGround, WorldMap};
use ports::{CrowdId, Spawn};

/// The rows an event of a test is made of: one that stands in the way, and one that is loud.
const STALL: &str = "market_stall";
const LOUD: &str = "leaf_blower";

/// What `call` does among all the others.
pub(crate) fn among<T>(
    play: &mut Play,
    call: impl FnOnce(&mut Events, &mut AmongTheOthers<'_>) -> T,
) -> T {
    let mut answer = None;
    play.with_the_events(|events, among| answer = Some(call(events, among)));
    answer.expect("the day has its events")
}

/// It comes with its warning over.
pub(crate) fn comes(play: &mut Play, row: &str, at: Vec2) -> facts::EventId {
    let row = play.city().rows.by_id(row).expect("a row of the table");
    let asked = Spawn {
        was_warned: true,
        ..Spawn::at(&row, at, Vec2::DOWN)
    };
    among(play, |events, among| events.spawn(&asked, among))
}

/// A gatehouse in her way to the right, whose guard looks into the stroller before he lets her out on its far side.
pub(crate) fn stand_a_gatehouse_before_her(play: &mut Play) {
    let hut = play.city().rows.by_id("checkpoint_hut");
    let at = place(play) + Vec2::new(120.0, 0.0);
    let asked = Spawn::at(&hut.expect("a row of the table"), at, Vec2::RIGHT);
    among(play, |events, among| events.spawn(&asked, among));
}

fn age(play: &Play, id: facts::EventId) -> f64 {
    let living = play.events().living();
    living.now(id).expect("it is there").age
}

fn place(play: &Play) -> Vec2 {
    play.day().her().now().place
}

/// Another dawn of the run in the same city, once `between` has happened to the run.
pub(crate) fn dawns_again(play: &mut Play, between: impl FnOnce(&mut RunState)) {
    between(&mut play.run);
    let of_the_city = (&mut play.city, &mut play.people);
    let mut told = Vec::new();
    let days = (&mut play.run, &mut play.trace, &mut told);
    let made_of = (&play.config, &*play.made);
    (play.day, play.events) = dawn_whole(
        of_the_city,
        made_of,
        days,
        None,
        (&play.clock, Opens::OnHerWalk),
    );
    play.day.flow.engage(&mut Vec::new());
    play.lands = None;
}

/// Twice in a step, or not at all, and everything that is timed goes wrong: warnings, routes, the way out.
#[test]
fn an_event_is_as_old_as_the_steps_it_was_there() {
    let mut play = play("day=6");
    let at = place(&play) + Vec2::new(200.0, 0.0);
    let id = comes(&mut play, STALL, at);
    let before = age(&play, id);
    walk(&mut play, Vec2::ZERO, 10);
    let older = age(&play, id) - before;
    assert!((older - 10.0 * STEP).abs() < 1e-9, "{older} s in ten steps");
}

/// From the twelfth day on some heaps are large, and those stop her.
#[test]
fn a_large_heap_stops_her() {
    let mut play = play("day=12");
    let laid = play.city().dressing.laid().iter();
    let mut heaps = laid.filter(|(what, _)| *what == "illustrated/garbage/heap_large_up");
    let heap = heaps.next().expect("one lies along a wall that runs up").1;
    play.put_her(heap - Vec2::new(0.0, 60.0));
    walk(&mut play, Vec2::DOWN, 35);
    let past = place(&play).y() - heap.y();
    assert!(past < 0.0, "she went {past} px past the middle of it");
}

/// She is stopped by what an event stands on, as by a wall.
#[test]
fn what_an_event_stands_on_stops_her() {
    let went = |stands: bool| {
        let mut play = play("day=6");
        let begins = play.city().map.doorstep_world_position();
        play.put_her(begins);
        if stands {
            comes(&mut play, STALL, begins + Vec2::new(80.0, 0.0));
        }
        walk(&mut play, Vec2::RIGHT, 60);
        place(&play).x() - begins.x()
    };
    let (free, stopped) = (went(false), went(true));
    assert!(free > 100.0, "the sidewalk is free: {free}");
    assert!(stopped < 80.0, "she went {stopped} px through it");
}

/// What an event gives lands on the baby, the crowd's share left out: both days have the same crowd.
#[test]
fn the_baby_hears_an_event_beside_her() {
    let landed = |loud: bool| {
        let mut play = play("day=6");
        let beside = place(&play) + Vec2::new(40.0, 0.0);
        if loud {
            comes(&mut play, LOUD, beside);
        }
        walk(&mut play, Vec2::ZERO, 1);
        play.day().baby().now().incoming
    };
    let (still, loud) = (landed(false), landed(true));
    assert!(loud > still + 1.0, "{still} and {loud}");
}

/// The order of the parts holds where the day is over as well: in the step in which it ends at dusk nobody moves any more,
/// neither she nor who is out nor an event.
#[test]
fn nothing_moves_in_the_step_that_ends_the_day() {
    let mut play = play("day=6&daylight=0.0003");
    let id = play.events().living().ids()[0];
    let stands = |play: &Play| {
        let bodies = format!("{:?}", play.people().crowd().bodies());
        (place(play), bodies, age(play, id).to_bits())
    };
    let mut before = stands(&play);
    for _ in 0..30 {
        walk(&mut play, Vec2::RIGHT, 1);
        if play.end().is_some() {
            assert!(stands(&play) == before, "somebody went on");
            return;
        }
        let now = stands(&play);
        assert!(now != before, "the day still runs");
        before = now;
    }
    panic!("the day is not over");
}

/// What the day's end closes is told in the step that ends it: an encounter that did something to her and was never seen.
#[test]
fn the_end_of_the_day_closes_what_is_still_open() {
    let mut play = play("day=6&daylight=0.05");
    // Behind the edge of the picture, and loud enough to put a tenth of a meter on the baby from there.
    let at = place(&play) + Vec2::new(0.0, 275.0);
    let shots = comes(&mut play, "firefight", at);
    let shots = play.events().living().now(shots);
    let shots = shots.expect("it is there").logged_name.clone();
    let mut told = Vec::new();
    while play.end().is_none() {
        walk(&mut play, Vec2::ZERO, 1);
        told.push(play.told().to_vec());
    }
    let unseen = Told::EncounterInfluenced {
        day: 6,
        name: shots,
        seen: false,
    };
    let last = told.pop().expect("it ran");
    assert!(last.contains(&unseen), "{last:?}");
    assert!(!told.concat().contains(&unseen));
}

/// The old game's manager owes her the way home as the baby falls asleep, and once a day.
#[test]
fn the_way_home_is_owed_its_patrols_once() {
    let mut play = play("day=8");
    let owed = |play: &Play| play.events().owed();
    let before = owed(&play);
    for (nth, more) in [2, 2].into_iter().enumerate() {
        play.day.baby.set_meters(tuning::METER_MAX, 0.0);
        let mut told = Vec::new();
        play.day.baby.fall_asleep(&mut told);
        assert!(told.contains(&Told::ReturnBegan), "{told:?}");
        among(&mut play, |events, among| events.owe_the_return(among));
        assert_eq!(owed(&play), before + more, "asleep {nth} times before");
    }
}

/// A day tried from its way home owes it as well.
#[test]
fn a_day_begun_with_a_full_sleep_is_on_its_way_home() {
    // Not at her door, where the day would be won at once.
    let owed = |asked: &str| {
        let play = play(&format!("day=8&at=700,1000{asked}"));
        (play.day().phase(), play.events().owed())
    };
    let (walking, before) = owed("");
    assert_eq!(walking, base::DayPhase::Walking);
    assert_eq!(
        owed("&meters=100,0"),
        (base::DayPhase::Returning, before + 2)
    );
    assert_eq!(owed("&meters=99,0"), (walking, before));
}

/// The city goes dark as she is far from the station she sabotaged, for as long as that day lasts. The day begun again finds
/// the sabotage undone, and the lights go on.
#[test]
fn a_day_begun_again_after_the_blackout_has_light() {
    let mut play = play("day=14");
    let is_lit = |play: &Play| (play.city().signals.is_powered(), play.city().has_power());
    walk(&mut play, Vec2::ZERO, 1);
    assert_eq!(is_lit(&play), (true, true));
    play.run.resistance_mut().record_the_sabotage();
    walk(&mut play, Vec2::ZERO, 1);
    assert_eq!(is_lit(&play), (false, false));
    let spec = play.day.spec.clone();
    dawns_again(&mut play, |run| {
        let (trace, news) = (&mut RunTrace::new(), &mut Vec::new());
        run.finish_day(base::DayResult::LostTimeout, Some(&spec), news, trace);
    });
    assert!(!play.run.resistance().sabotage_went_through());
    walk(&mut play, Vec2::ZERO, 1);
    assert_eq!(is_lit(&play), (true, true));
}

/// The log says what left it and where: from there on the city hangs on what happened in it.
#[test]
fn a_mark_an_event_leaves_is_a_line_of_the_log() {
    let mut play = play("day=6");
    let at = Vec2::new(320.0, 480.0);
    play.take_lines();
    play.with_the_events(|_, among| among.told.push(Told::ScarLeft(BURNT, at)));
    walk(&mut play, Vec2::ZERO, 1);
    let lines = play.take_lines();
    assert!(
        lines
            .iter()
            .any(|line| line.ends_with("burnt_shell left at (8,13) by burning_building")),
        "{lines:?}"
    );
}

/// The dawns to come are planned by it.
#[test]
fn what_an_event_leaves_behind_is_kept_in_the_run() {
    let mut play = play("day=6");
    let at = Vec2::new(320.0, 480.0);
    let drawn = play.run.pelican().draws();
    let scars = play.run.attempt_spend().scars().len();
    play.with_the_events(|_, among| {
        among.told.extend([
            Told::ScarLeft("burnt", at),
            Told::OneShotSpent("lane_crater"),
            Told::PelicanDrawn,
        ]);
    });
    assert_eq!(play.run.attempt_spend().scars().len(), scars + 1);
    let spent = play.run.attempt_spend().consumed_one_shots();
    assert!(spent.iter().any(|row| row == "lane_crater"));
    assert_eq!(play.run.pelican().draws(), drawn + 1);
}

/// A fire burns a block down, and what it was is gone from the next morning on, if its arc waited for one. What is left
/// behind by anything else changes no block.
#[test]
fn what_burns_changes_its_block_if_the_block_waited_for_a_fire() {
    let mut play = play("day=13");
    let plans = play.city().map.plans_by_block().clone();
    let is_now = |play: &Play, block: Cell| {
        let arcs = play.run.attempt_spend().block_arcs();
        let next = arcs.next_purpose(&plans, block);
        (arcs.purpose_of(&plans, block), next)
    };
    let [mut burnt, mut stayed] = [0; 2];
    for (&block, plan) in plans.iter() {
        let (before, next) = is_now(&play, block);
        let waits_for_a_fire = plan
            .steps_in_order()
            .iter()
            .any(|step| Some(step.becomes()) == next && step.needs() == base::BlockCause::Fire);
        let map = &play.city().map;
        let at = map.grid().rect_of(map.lot_rect(block)).center();
        let mut leaves = |mark: &'static str| {
            play.with_the_events(|_, among| among.told.push(Told::ScarLeft(mark, at)));
            is_now(&play, block).0
        };
        assert_eq!(leaves("barricade"), before);
        let after = leaves("burnt_shell");
        if waits_for_a_fire {
            assert_eq!(Some(after), next);
            burnt += 1;
        } else {
            assert_eq!(after, before);
            stayed += 1;
        }
    }
    assert!(burnt > 0 && stayed > 0, "{burnt} {stayed}");
}

/// A second day of a run is the day it is in a fresh city: no event, no body and no owed thing of the first is left.
#[test]
fn a_second_day_starts_clean() {
    let mut play = play("day=5");
    walk(&mut play, Vec2::RIGHT, 60);
    let at = place(&play) + Vec2::new(0.0, 60.0);
    comes(&mut play, STALL, at);
    walk(&mut play, Vec2::ZERO, 1);
    dawns_again(&mut play, |run| run.header_mut().set_day(6));
    // What the run remembers of the first is in both.
    let fresh = play_of(play.run.clone(), "");
    let events = |play: &Play| {
        let events = play.events();
        let living = events.living();
        let live = living.ids().iter().map(|id| living.now(*id));
        let live = live.map(|now| now.map(|now| (now.row.id().to_owned(), now.place, now.age)));
        let plans = events.plans().plans().iter();
        let plans = plans.map(|plan| (plan.row().id().to_owned(), plan.placed_at()));
        let (live, plans): (Vec<_>, Vec<_>) = (live.collect(), plans.collect());
        (live, plans, events.owed())
    };
    assert_eq!(events(&play), events(&fresh));
    let bodies = |play: &Play| format!("{:?}", play.people().crowd().bodies());
    assert!(bodies(&play) == bodies(&fresh), "others are out");
}

pub(crate) fn is_out(play: &Play, row: &str) -> usize {
    let living = play.events().living();
    let rows = living.ids().iter().filter_map(|id| living.now(*id));
    rows.filter(|now| now.row.id() == row).count()
}

/// He is out as she comes to her door, on every morning before the raid and on none from it on.
#[test]
fn her_neighbor_leaves_for_work_until_the_raid() {
    for (day, there) in [(1, 1), (2, 1), (9, 1), (10, 0), (11, 0)] {
        let play = play(&format!("day={day}"));
        assert_eq!(is_out(&play, "neighbor"), there, "day {day}");
    }
}

/// What the happenings have the fronts do as a day begins is done before its first picture: the neighbor is gone, and his
/// window is boarded up.
#[test]
fn the_window_of_the_neighbor_is_boarded_as_the_day_begins() {
    let boards = |day: i64| {
        let mut play = play(&format!("day={day}"));
        let notes = play.take_lines();
        notes.iter().any(|note| note.contains("window is boarded"))
    };
    assert!(!boards(10) && boards(11));
}

/// What the happenings wait for on her way comes with her steps, and what they warn of comes once its warning is over: the
/// column of the last days, down the main road.
#[test]
fn the_column_comes_as_she_walks_by_the_main_road() {
    let mut play = play("day=13&invincible");
    let map = &play.city().map;
    let (streets, corridor) = (map.lattice().up(), map.main_road_corridor());
    let beside = streets.middle_px(corridor) - streets.road_px() * 0.5 - 24.0;
    let at = Vec2::new(beside, play.city().now().world_size().y() * 0.5);
    put(&mut play, at);
    let mut warned = false;
    for turn in 0..80 {
        let way = if turn % 2 == 0 { Vec2::UP } else { Vec2::DOWN };
        walk(&mut play, way, 30);
        let notes = play.take_lines();
        warned |= notes.iter().any(|note| note.contains("a column of"));
        if is_out(&play, "military_convoy") > 0 {
            assert!(warned, "it comes with its warning");
            return;
        }
    }
    panic!("no truck came, warned of: {warned}");
}

/// A day lost to its crying is hers alone: she stands below the middle, clear of the sentence over her.
#[test]
fn whoever_is_shown_alone_at_the_end_stands_below_the_words() {
    let mut play = play("day=6");
    walk(&mut play, Vec2::ZERO, 1);
    play.day.baby.set_meters(0.0, tuning::METER_MAX);
    while !play.is_the_evening_due() {
        walk(&mut play, Vec2::ZERO, 1);
    }
    let off = place(&play) - play.view(1.0).center;
    assert!(off.y() > 20.0 && off.x().abs() < 1.0, "{off:?}");
}

/// Someone after her at the day's end is no pursuit she got away from.
#[test]
fn a_charge_that_runs_at_the_days_end_is_cut_short() {
    let mut play = play("day=6&daylight=0.01");
    let at = place(&play) + Vec2::new(120.0, 0.0);
    comes(&mut play, "charging_dog", at);
    let mut last = Vec::new();
    while play.end().is_none() {
        walk(&mut play, Vec2::ZERO, 1);
        last = play.told().to_vec();
    }
    let is_cut = |told: &Told| matches!(told, Told::PursuitCutShort(_));
    assert!(last.iter().any(is_cut), "{last:?} {:?}", play.end());
}

/// The parts that only carry out what was said before it still run in the step the day ends in: an order to her is one.
#[test]
fn what_was_ordered_is_carried_out_in_the_step_that_ends_the_day() {
    let mut play = play("day=6&daylight=0.00001");
    let shove = ports::HerOrder::Shove(Vec2::RIGHT);
    play.orders.push(shove.clone());
    walk(&mut play, Vec2::ZERO, 1);
    assert!(play.end().is_some());
    assert!(play.carried_out().contains(&shove));
}

/// As above, asked where the baby falls asleep: in the middle of a step.
#[test]
fn the_step_in_which_the_baby_falls_asleep_owes_the_way_home() {
    let mut play = play("day=8");
    // On the sidewalk before her door, where no car comes.
    let sidewalk = play.city().map.doorstep_world_position();
    play.put_her(sidewalk);
    play.day.baby.set_meters(tuning::METER_MAX - 0.001, 0.0);
    let owed = |play: &Play| play.events().owed();
    for _ in 0..90 {
        let before = owed(&play);
        walk(&mut play, Vec2::RIGHT, 1);
        if play.told().contains(&Told::ReturnBegan) {
            assert_eq!(play.day().phase(), base::DayPhase::Returning);
            assert_eq!(owed(&play), before + 2);
            return;
        }
    }
    panic!("the baby is still awake");
}

/// She tears a sheet down by pushing against its wall, and one tear of a few brings somebody after her in the same step.
#[test]
fn a_sheet_she_tears_brings_somebody_after_her() {
    let mut play = play("day=6");
    let (mut tears, mut sent) = (0, 0);
    for tile in play.city().papered.tiles() {
        if play.run().posters().sheet_at(tile).is_none() {
            continue;
        }
        let before_it = play.city().map.grid().middle_of(tile);
        play.put_her(before_it);
        for _ in 0..90 {
            walk(&mut play, Vec2::UP, 1);
            let told = |what: &Told| play.told().contains(what);
            sent += usize::from(told(&Told::PosterPursuitSent));
            if told(&Told::PosterTorn) {
                tears += 1;
                break;
            }
        }
        if sent > 0 {
            break;
        }
    }
    assert!((1..12).contains(&tears), "{tears} sheets torn");
    assert_eq!(play.run().posters().tears_made(), tears);
    assert_eq!(sent, 1);
}

/// She slept in a park in the third act, so the next day shuts and fences it. That is written on the run, or a later dawn
/// of the act fences another.
#[test]
fn the_fence_of_an_act_stays_where_it_was_put() {
    let mut play = play("day=8");
    let park = play.city().today.calm_blocks_now()[0];
    dawns_again(&mut play, |run| {
        run.settled_mut().remember(8, park);
        run.header_mut().set_day(9);
    });
    assert_eq!(play.city().today.fenced_park_block(), Some(park));
    assert_eq!(play.run().facts().fenced_park(), park);
    dawns_again(&mut play, |run| run.header_mut().set_day(10));
    assert_eq!(play.city().today.fenced_park_block(), Some(park));
}

/// The words of the address that change the run and not the city.
#[test]
fn a_run_is_as_far_as_the_address_says() {
    let run = |query| run_of(4242, &words::run_config(query));
    let said = |run: &RunState| {
        let header = run.header();
        (
            run.resistance().progress(),
            header.nerves(),
            run.in_hard_mode(),
        )
    };
    let fresh = said(&run(""));
    assert!(fresh.0 == 0 && fresh.1 > 2 && !fresh.2, "{fresh:?}");
    let asked = said(&run("day=9&tasks=4&nerves=2"));
    assert_eq!(asked, (4, 2, false));
    assert!(said(&run("hard")).2);
}

fn lays(play: &mut Play, row: &str, at: Vec2) {
    let row = play.city().rows.by_id(row).expect("a row of the table");
    let plan = EventPlan::new(&row, at, &[]);
    among(play, |events, among| events.lay(plan, among));
}

/// A wreck laid on a lane out of her sight takes the car there off it, in the same step.
#[test]
fn a_car_leaves_the_ground_a_body_is_laid_on() {
    let mut play = play("day=6");
    walk(&mut play, Vec2::ZERO, 5);
    let view = play.crowd_view();
    let cars = |play: &Play| -> Vec<Vec2> {
        let bodies = play.people().crowd().bodies();
        let cars = bodies.iter();
        let cars = cars.filter(|body| matches!(body.id, CrowdId::Car(_)));
        cars.map(|body| body.place).collect()
    };
    let car = cars(&play)
        .into_iter()
        .find(|at| !view.square.grow(200.0).has_point(*at))
        .expect("one drives where she does not see it");
    lays(&mut play, "burnt_out_car", car);
    walk(&mut play, Vec2::ZERO, 1);
    let near = cars(&play).into_iter().map(|at| at.distance_to(car));
    let nearest = near.fold(f64::INFINITY, f64::min);
    assert!(
        nearest > 40.0,
        "a car is {nearest} px from the wreck's middle"
    );
}

/// A heap that gave way to a body is not drawn any more, in the same step.
#[test]
fn a_heap_that_gave_way_is_not_drawn() {
    let mut play = play("day=13");
    walk(&mut play, Vec2::ZERO, 1);
    let view = play.crowd_view().shown.grow(-30.0);
    let laid = play.city().dressing.laid().iter();
    let mut heaps = laid.filter(|(what, at)| !what.contains("litter") && view.has_point(*at));
    let heap = heaps.next().expect("one lies in the picture").1;
    let drawn = |play: &mut Play| {
        let list = picture(play, 1.0);
        let heaps = ["heap", "sack"]
            .map(|what| places_of(play, &list, &format!("illustrated/garbage/{what}")));
        let lies = |on: &&Rect| on.grow(2.0).has_point(heap);
        heaps.concat().iter().filter(lies).count()
    };
    let before = drawn(&mut play);
    assert!(before > 0);
    lays(&mut play, "burnt_out_car", heap);
    let mut laid = play.city().dressing.laid().iter();
    assert!(laid.all(|(_, at)| *at != heap), "it gave way");
    walk(&mut play, Vec2::ZERO, 1);
    assert!(drawn(&mut play) < before, "it is drawn still");
}

/// No heap of a morning lies on what a plan of the dawn stands on.
#[test]
fn no_heap_lies_under_a_body_of_the_dawn() {
    let play = play("day=13");
    let plans = play.events().plans().plans();
    let grounds: Vec<_> = plans
        .iter()
        .filter(|plan| plan.is_placed() && plan.stands_as_a_fixed_body())
        .map(|plan| (plan.row().id().to_owned(), plan.body_ground().clone()))
        .collect();
    assert!(grounds.len() > 5);
    let laid = play.city().dressing.laid().iter();
    let heaps: Vec<_> = laid.filter(|(what, _)| !what.contains("litter")).collect();
    assert!(heaps.len() > 20, "{}", heaps.len());
    for (what, at) in heaps {
        for (row, ground) in &grounds {
            let under = ShutGround::rect(Rect::at(*at, Vec2::ZERO).grow(4.0));
            assert!(!ground.overlaps(&under), "{what} at {at:?} lies in {row}");
        }
    }
}

/// Nothing is laid before a door of the day while she walks, or it would stand at a hut.
#[test]
fn what_is_laid_while_she_walks_keeps_the_doors_clear() {
    let mut play = play("day=9");
    let row = play.city().rows.by_id(LOUD).expect("a row of the table");
    let doors = play.day().planned().plan().doors().to_vec();
    assert!(!doors.is_empty(), "the day has its huts");
    let Play { city, events, .. } = &mut play;
    let mut offered = 0;
    for door in &doors {
        let before = city.map.grid().tile_at(*door);
        for tile in base::CellRect::new(before.x - 9, before.y - 9, 19, 19).cells() {
            let Some(plan) = events.offered_on(city.now(), &row, tile) else {
                continue;
            };
            offered += 1;
            assert!(
                ports::is_clear_of_the_doors(
                    plan.body_at(),
                    plan.walks(),
                    &doors,
                    row.field_reach()
                ),
                "it is offered at {:?}, {} px from a door at {door:?}",
                plan.body_at(),
                plan.body_at().distance_to(*door)
            );
        }
    }
    assert!(offered > 0, "farther off there is room");
}

/// Whatever is asked for a leg, the rule of the day aside.
struct LetsAnyOn;

impl ports::MayGoOn for LetsAnyOn {
    fn may_take(
        &self,
        _: ports::WhatStands<'_>,
        _: ports::GoesOnBy,
        _: &Rc<rows::EventDef>,
        _: &[Vec2],
    ) -> bool {
        true
    }
}

/// A car that goes on is led by the roads as they are once the dawn's bodies are down, or it turns into a sealed street.
#[test]
fn a_car_that_goes_on_is_led_round_what_the_dawn_stood() {
    let play = play("day=6");
    let now = play.city().now();
    let roads = facts::ThroughRoads::over(now, facts::Mover::vehicle(0.0));
    let row = play.city().rows.by_id("police_patrol");
    let row = row.expect("a row of the table");
    let events = play.events();
    let lattice = play.city().map.lattice();
    let [up, across] = [true, false].map(|runs_up| lattice.streets(runs_up));
    let middle = |street: &base::StreetSection, at: i32| {
        street.start_px(i64::from(at)) + street.width_px() * 0.5
    };
    let mut led = 0;
    for junction in base::CellRect::new(1, 1, 8, 8).cells() {
        let center = Vec2::new(middle(up, junction.x), middle(across, junction.y));
        for way in [Cell::UP, Cell::LEFT, Cell::RIGHT, Cell::DOWN] {
            let heading = Vec2::new(f64::from(way.x), f64::from(way.y));
            let asked = ports::LegAsk {
                row: Rc::clone(&row),
                rule: ports::GoesOnBy::AnyWay,
                at: center - heading * 200.0,
                heading,
                her: Vec2::new(f64::INFINITY, f64::INFINITY),
            };
            let on = ports::WhatStands {
                world: &now,
                plans: events.plans(),
            };
            let leg = ports::LaysLegs::next_leg(events.legs(), on, &LetsAnyOn, &asked);
            let Some(end) = leg.last().map(|end| *end - center) else {
                continue;
            };
            if end.length() < 100.0 {
                continue;
            }
            let out = if end.x().abs() > end.y().abs() {
                Cell::new(end.x().signum() as i32, 0)
            } else {
                Cell::new(0, end.y().signum() as i32)
            };
            led += 1;
            assert!(
                roads.goes_on(junction, out),
                "from {junction:?} {way:?} it is led {out:?}: {leg:?}"
            );
        }
    }
    assert!(led > 30, "{led} legs");
}

/// The power goes while she is far from the station, whenever she sabotaged it: not under her nose.
#[test]
fn the_city_goes_dark_once_she_is_far_from_the_station() {
    let mut play = play("day=14");
    let map = &play.city().map;
    let lot = map.lattice().blocks_rect(map.power_station_blocks());
    let station = play.city().now().tile_rect_to_world(lot);
    let beside = Vec2::new(station.center().x(), station.end().y() + 20.0);
    play.put_her(beside);
    play.run.resistance_mut().record_the_sabotage();
    walk(&mut play, Vec2::ZERO, 1);
    assert!(play.city().has_power(), "she still stands beside it");
    play.put_her(beside + Vec2::new(0.0, 600.0));
    walk(&mut play, Vec2::ZERO, 1);
    assert!(!play.city().has_power());
}

/// A row that comes once in a run and has come is in no later dawn of it.
#[test]
fn a_dawn_is_told_what_has_come_once_already() {
    const ONCE: &str = "burning_building";
    let mut play = play("day=3");
    let planned = |play: &Play| {
        let plans = play.events().plans().plans();
        plans.iter().any(|plan| plan.row().id() == ONCE)
    };
    dawns_again(&mut play, |_| {});
    assert!(planned(&play), "the day has its fire");
    dawns_again(&mut play, |run| {
        run.attempt_spend_mut().consume_one_shot(ONCE);
    });
    assert!(!planned(&play), "it burns a second time");
}

/// A gatehouse's boom shuts the road from curb to curb while it is down: she cannot walk by beside its middle.
#[test]
fn a_lowered_boom_shuts_the_road_from_curb_to_curb() {
    let mut play = play("day=9&invincible");
    let plans = play.events().plans().plans().iter();
    let booms: Vec<_> = plans.filter(|plan| plan.is_a_boom()).cloned().collect();
    assert!(!booms.is_empty());
    let mut stopped = 0;
    for boom in &booms {
        let (at, on) = (boom.body_at(), boom.faces());
        for beside in [-34.0, 34.0] {
            play.put_her(at - on * 60.0 + on.orthogonal() * beside);
            for _ in 0..60 {
                let before = (place(&play) - at).dot(on);
                walk(&mut play, on, 1);
                let living = play.events().living();
                let mut here = living.ids().iter().filter_map(|id| living.now(*id));
                let is_down = here.any(|event| event.body_place == at && event.solid.is_some());
                let now = (place(&play) - at).dot(on);
                assert!(
                    !(is_down && before < 0.0 && now >= 0.0),
                    "through the boom at {at:?}, {beside} px beside its middle"
                );
                stopped += u32::from(is_down && now == before);
            }
        }
    }
    assert!(stopped > 0, "none was down");
}

/// Whoever comes in at her side is drawn where he is between two steps, or he jerks against a camera that glides.
#[test]
fn an_event_is_drawn_between_the_last_two_steps() {
    let mut play = play("parent=mother");
    walk(&mut play, Vec2::ZERO, 60);
    let on = |play: &mut Play, between: f64| {
        let list = picture(play, between);
        let his = places_of(play, &list, "events/neighbor");
        his.first().expect("the neighbor leaves with her").center()
    };
    let [from, half, to] = [0.0, 0.5, 1.0].map(|between| on(&mut play, between));
    assert!(from.distance_to(to) > 1.0, "he walks: {from:?} and {to:?}");
    assert!(
        half.distance_to((from + to) * 0.5) < 0.6,
        "{half:?} is not half way"
    );
}

/// Who stands where feet are level is who was written first: she, what happens, the crowd.
#[test]
fn she_is_written_before_what_happens_and_that_before_the_crowd() {
    let mut play = play("parent=mother");
    walk(&mut play, Vec2::ZERO, 10);
    let list = play.draw(1.0).clone();
    let line = |begins: &str| {
        let is_it = |drawn: &paint::Drawn| match drawn.what {
            Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
                play.made.pictures.name(picture).starts_with(begins)
            }
            _ => false,
        };
        let line = list.drawn().iter().position(is_it);
        line.unwrap_or_else(|| panic!("no {begins}"))
    };
    let [her, his, crowd] = [
        "illustrated/mother/",
        "events/neighbor",
        "illustrated/crowd-",
    ]
    .map(line);
    assert!(her < his && his < crowd, "{her}, {his}, {crowd}");
}

/// The dog that caught her keeps its colors over the grey.
#[test]
fn the_event_that_ended_the_day_keeps_its_colors() {
    let mut play = play("day=6");
    let at = place(&play) + Vec2::new(30.0, 0.0);
    comes(&mut play, "charging_dog", at);
    let mut steps = 0;
    while play.end().is_none() && steps < 90 {
        walk(&mut play, Vec2::ZERO, 1);
        steps += 1;
    }
    assert!(play.end().is_some(), "it catches her");
    let list = picture(&mut play, 1.0);
    let is_the_dog = |drawn: &paint::Drawn| match drawn.what {
        Shape::Picture { picture, .. } => {
            let name = play.made.pictures.name(picture);
            name.starts_with("illustrated/charging-dog/")
        }
        _ => false,
    };
    let mut in_color = list.drawn().iter();
    assert!(in_color.any(|drawn| drawn.shine == paint::Shine::InItsOwnColor && is_the_dog(drawn)));
}

/// Policemen hold a street before the region wall stands and guards after, behind the barriers of who sends them.
#[test]
fn a_roadblock_has_the_men_and_the_barriers_of_its_day() {
    let days = [
        (
            "day=5",
            "illustrated/policeman/",
            "illustrated/barrier-kit/police_",
        ),
        (
            "day=9",
            "illustrated/guard/",
            "illustrated/barrier-kit/police_",
        ),
        (
            "day=14",
            "illustrated/guard/",
            "illustrated/barrier-kit/army_",
        ),
    ];
    for (day, man, barrier) in days {
        let mut play = play(day);
        let at = place(&play) + Vec2::new(150.0, 40.0);
        comes(&mut play, "roadblock", at);
        walk(&mut play, Vec2::ZERO, 1);
        let list = picture(&mut play, 1.0);
        for name in [man, barrier] {
            let there = places_of(&play, &list, name);
            let there = there.iter().any(|on| on.grow(20.0).has_point(at));
            assert!(there, "{day}: no {name}");
        }
    }
}

/// Nothing outside reaches her meter while a hut looks her over, and what is loud there keeps its rim all the same.
#[test]
fn what_is_loud_keeps_its_rim_while_a_hut_holds_her() {
    let mut play = play("day=6&tile=60,20");
    stand_a_gatehouse_before_her(&mut play);
    let holds = |play: &Play| play.day().her().now().hold.detained_for > 0.0;
    for _ in 0..200 {
        walk(&mut play, Vec2::RIGHT, 1);
        if holds(&play) {
            break;
        }
    }
    assert!(holds(&play), "the hut takes her");
    let beside_the_hut = place(&play) + Vec2::new(0.0, 60.0);
    let loud = comes(&mut play, LOUD, beside_the_hut);
    walk(&mut play, Vec2::ZERO, 20);
    play.light_the_rims(1.0);
    assert!(holds(&play), "it has not let her out");
    let rims = play.rims_now();
    let is_its = |rim: &(SourceId, HaloNow)| rim.0 == SourceId::Event(loud) && rim.1.strength > 0.1;
    assert!(rims.iter().any(is_its), "{rims:?}");
}
