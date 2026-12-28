//! A pursuer in the street: what a torn sheet's man leaves of the day, what a heated patrol's whole visit costs her, and
//! walking at a van's man who takes people. These are the root's since each asks the manager, the events, her and the
//! meter together.
//!
//! Carries over cases of `tests/test_pursuer_on_foot.gd`.

use super::whole_days::{among, is_out};
use super::*;
use base::{Cell, TileType};
use facts::{EventId, Mover, WorldMap as _};
use ports::{CrowdId, EventPhase, HerPlaced, SourceId, Spawn};
use rows::event_catalogue::OFFICER_STOP_EXCITEMENT;

/// She is put at `place`, walking right or left at her walking pace, and a step of `delta` goes by.
fn step_at(play: &mut Play, delta: f64, place: Vec2, way: f64) {
    let her = HerPlaced {
        place,
        facing: Vec2::new(way, 0.0),
        velocity: Vec2::new(tuning::WALK_SPEED * way, 0.0),
        run_excess: 0.0,
        stride: 0.0,
    };
    let placed = crate::Placed {
        her,
        camera: place,
        camera_margin: 0.0,
    };
    play.step_to(delta, HerKeys::default(), Some(&placed));
}

/// The middle of a sidewalk tile of a street running across the screen, beside a house and away from home.
fn a_sidewalk_across(play: &Play) -> Vec2 {
    let city = play.city().now();
    let size = city.world_size();
    let grid = city.map.grid();
    let ground = |x, y| city.tile_type_at_world(grid.middle_of(Cell::new(x, y)));
    let (width, height) = ((size.x() / 32.0) as i32, (size.y() / 32.0) as i32);
    for y in 3..height - 3 {
        for x in 8..width - 8 {
            let along = (x - 6..=x + 6).all(|x| ground(x, y) == TileType::Sidewalk);
            let by_a_house = ground(x, y - 1) == TileType::Building;
            let off_home = (x - 6..=x + 6).all(|x| !city.map.is_on_home_block(Cell::new(x, y)));
            if along && by_a_house && off_home {
                return grid.middle_of(Cell::new(x, y));
            }
        }
    }
    panic!("this city has such a sidewalk");
}

/// What the director hands her as she walks: the log's lines of what is put in front of her.
fn walked(play: &mut Play, from: Vec2, seconds: f64) -> Vec<String> {
    const TICK: f64 = 0.1;
    play.take_lines();
    let (mut place, mut way) = (from, 1.0);
    let width = play.city().now().world_size().x();
    for _ in 0..(seconds / TICK) as u32 {
        step_at(play, TICK, place, way);
        place = Vec2::new(place.x() + tuning::WALK_SPEED * way * TICK, place.y());
        if place.x() < 64.0 || place.x() > width - 64.0 {
            way = -way;
        }
    }
    let lines = play.take_lines();
    lines
        .into_iter()
        .filter(|line| line.contains("ahead"))
        .collect()
}

#[test]
fn a_tear_and_its_pursuer_move_nothing_the_day_draws() {
    let run = |is_torn: bool| {
        let mut play = play("day=6&invincible");
        let from = a_sidewalk_across(&play);
        step_at(&mut play, STEP, from, 1.0);
        let owed = play.events().owed();
        if is_torn {
            send_a_pursuer(&mut play);
            assert_eq!(play.events().owed(), owed, "nothing more is owed at once");
        }
        // Both stand the same ticks while his badge runs, so that every clock is the same in both.
        for _ in 0..120 {
            step_at(&mut play, STEP, from, 1.0);
        }
        assert_eq!(
            is_out(&play, "policeman_giving_chase"),
            usize::from(is_torn)
        );
        let handed = walked(&mut play, from, 60.0);
        let plans = play.events().plans().plans().len();
        (handed, play.events().owed(), plans)
    };
    let (plain, torn) = (run(false), run(true));
    assert!(
        plain.0.len() >= 2,
        "the day hands her events: {:?}",
        plain.0
    );
    assert_eq!(plain, torn);
}

/// A stretch of road across the screen clear of the junctions at its ends, which nothing of the day shuts to a man on
/// foot: the lane a car drives east on, and where she stands on the sidewalk across the other lane, past its middle.
fn a_lane_and_her_beside_it(play: &Play, mover: Mover) -> (Vec2, Vec2) {
    let city = play.city().now();
    let grid = city.map.grid();
    let size = city.world_size();
    let ground = |x, y| city.tile_type_at_world(grid.middle_of(Cell::new(x, y)));
    let (width, height) = ((size.x() / 32.0) as i32, (size.y() / 32.0) as i32);
    let across = [
        TileType::Sidewalk,
        TileType::Road,
        TileType::Road,
        TileType::Sidewalk,
    ];
    for y in 4..height - 4 {
        for x in 20..width - 30 {
            let is_clear = (x..x + 10).all(|x| {
                (0..4).all(|row| {
                    let cell = Cell::new(x, y - 1 + row);
                    ground(x, y - 1 + row) == across[row as usize] && city.passable(cell, mover)
                })
            });
            let is_a_box_before = ground(x - 1, y) != TileType::Road;
            if is_clear && is_a_box_before && !city.map.is_on_home_block(Cell::new(x, y + 2)) {
                let her = grid.middle_of(Cell::new(x, y + 2));
                let her = Vec2::new(grid.middle_of(Cell::new(x, y)).x() - 16.0 + 220.0, her.y());
                return (grid.middle_of(Cell::new(x - 11, y)), her);
            }
        }
    }
    panic!("this city has such a street");
}

/// A heated patrol comes past on `day`, stops beside her and lets its man out, who walks up, stops her and walks back;
/// the car drives on. She stands the whole time. What the two of them alone give her, and where the car stood.
fn a_whole_visit(day: i64) -> (f64, Vec2, Vec2) {
    let mut play = play(&format!("day={day}&invincible"));
    let rows = &play.city().rows;
    let patrol = rows.by_id("police_patrol").expect("a row");
    let hot = rows.heated(&patrol, tuning::RESISTANCE_GOAL);
    let man_row = rows.man_out_of(&hot, &play.day().spec);
    let (from, her) = a_lane_and_her_beside_it(&play, ports::mover_for(&man_row));
    step_at(&mut play, STEP, her, 1.0);
    let to = from + Vec2::new(1200.0, 0.0);
    let asked = Spawn {
        route: vec![from, to],
        was_warned: true,
        ..Spawn::at(&hot, from, Vec2::RIGHT)
    };
    let living = play.events().living();
    let before: Vec<EventId> = living.ids().to_vec();
    let car = among(&mut play, |events, among| events.spawn(&asked, among));
    let (mut given, mut man, mut stood) = (0.0, None, Vec2::ZERO);
    for _ in 0..1200 {
        step_at(&mut play, STEP, her, 1.0);
        let living = play.events().living();
        let car_now = living.now(car);
        if man.is_none() {
            man = living.ids().iter().copied().find(|id| {
                let row = living.now(*id).map(|now| now.row.id().to_owned());
                !before.contains(id) && *id != car && row.as_deref() == Some(man_row.id())
            });
            stood = car_now.as_ref().map_or(Vec2::ZERO, |now| now.place);
        }
        let ours = [Some(car), man].map(|id| id.map(SourceId::Event));
        let city = play.city().now();
        for (source, rate) in living.sources_at(&city, her) {
            if ours.contains(&Some(source)) {
                given += rate * STEP;
            }
        }
        let man_is_back = man.is_some_and(|id| living.now(id).is_none());
        let is_far =
            car_now.is_none_or(|now| now.place.distance_to(her) > hot.heard_within() + 60.0);
        if man_is_back && is_far {
            return (given, stood, her);
        }
    }
    panic!("day {day}: the car did not stop for her and leave again");
}

/// What the whole of a heated patrol's visit costs her, standing still: a substantial price and never by itself the end
/// of the day (the player: it needs to give a substantial cost but not lethal directly). A policeman gets out on day 8
/// and a guardsman on day 9.
#[test]
fn a_heated_patrols_whole_visit_costs_much_and_never_ends_a_calm_day_by_itself() {
    for day in [8, 9] {
        let (given, stood, her) = a_whole_visit(day);
        assert!(stood.x() < her.x(), "day {day}: it stopped short of her");
        assert!(
            given > OFFICER_STOP_EXCITEMENT && given < tuning::METER_MAX - 10.0,
            "day {day}: {given}"
        );
    }
}

/// What walking toward a hunting van comes to.
struct VanWalk {
    is_caught: bool,
    has_given_up: bool,
    /// The meter at its highest, and how far it rose from the step she began to run.
    peak: f64,
    rise: f64,
}

/// The escape's van comes down her street on day 10 as she walks toward it from an empty meter, stops and lets its man
/// out. Where `runs_after` says so, she turns and runs away from him that long after he is out; else she walks on.
fn walks_at_a_hunting_van(runs_after: Option<f64>) -> VanWalk {
    let mut play = play("day=10");
    let rows = &play.city().rows;
    let van = Rc::clone(rows.escape_van());
    let man_row = rows.man_out_of(&van, &play.day().spec);
    let (from, her) = a_lane_and_her_beside_it(&play, ports::mover_for(&man_row));
    play.put_her(her);
    play.day.baby.set_meters(0.0, 0.0);
    let asked = Spawn {
        route: vec![from, from + Vec2::new(1200.0, 0.0)],
        was_warned: true,
        ..Spawn::at(&van, from, Vec2::RIGHT)
    };
    let before: Vec<EventId> = play.events().living().ids().to_vec();
    among(&mut play, |events, among| events.spawn(&asked, among));
    let (mut man, mut out_for, mut at_the_run) = (None, 0.0, None);
    let mut walk = VanWalk {
        is_caught: false,
        has_given_up: false,
        peak: 0.0,
        rise: 0.0,
    };
    for _ in 0..(14.0 / STEP) as u32 {
        let living = play.events().living();
        if man.is_none() {
            man = living.ids().iter().copied().find(|id| {
                let row = living.now(*id).map(|now| now.row.id().to_owned());
                !before.contains(id) && row.as_deref() == Some(man_row.id())
            });
        }
        let he = man.and_then(|id| living.now(id));
        let mut keys = HerKeys {
            way: Vec2::LEFT,
            runs: false,
        };
        if man.is_some() {
            out_for += STEP;
            if runs_after.is_some_and(|after| out_for > after) {
                let at = he.as_ref().map_or(from, |he| he.place);
                let away = if play.day().her().now().place.x() >= at.x() {
                    Vec2::RIGHT
                } else {
                    Vec2::LEFT
                };
                keys = HerKeys {
                    way: away,
                    runs: true,
                };
                at_the_run.get_or_insert(play.day().baby().now().excitement);
            }
        }
        play.step(STEP, keys);
        let meter = play.day().baby().now().excitement;
        walk.peak = base::floats::maxf(walk.peak, meter);
        if let Some(at_the_run) = at_the_run {
            walk.rise = base::floats::maxf(walk.rise, meter - at_the_run);
        }
        if play.end().is_some() {
            walk.is_caught = true;
            return walk;
        }
        let living = play.events().living();
        walk.has_given_up =
            man.is_some_and(|id| (living.now(id)).is_none_or(|he| he.phase >= EventPhase::Leaving));
        if walk.has_given_up {
            break;
        }
    }
    assert!(man.is_some(), "the van stopped for her and let its man out");
    walk
}

/// Walking into the raised hand of a van's man and turning to run costs her the run and not the day: she gets away, the
/// meter never fills from empty, and her running costs little. Walking on, she is taken.
#[test]
fn running_from_a_vans_raised_hand_gets_away_on_the_real_meter_and_walking_on_does_not() {
    let ran = walks_at_a_hunting_van(Some(base::pursuit::PURSUIT_REACTION));
    assert!(!ran.is_caught && ran.has_given_up);
    assert!(ran.peak < tuning::METER_MAX, "{}", ran.peak);
    assert!(ran.rise < 30.0, "{}", ran.rise);
    assert!(walks_at_a_hunting_van(None).is_caught);
}

/// Each walker of the crowd: where they are and their coat.
fn walkers(play: &Play) -> Vec<(Vec2, base::Color)> {
    let seen = play.people().crowd().seen();
    let of_walkers = seen
        .into_iter()
        .filter(|body| matches!(body.id, CrowdId::Walker(_)));
    of_walkers.map(|body| (body.place, body.coat)).collect()
}

/// A van's man takes somebody of the crowd: the one the crowd gives up is the one he holds, in the coat they walked
/// in, from the step they leave the crowd, and the crowd is as many as before. Carries over
/// `tests/test_van_takes_a_passer_by.gd`.
#[test]
fn the_walker_a_vans_man_takes_is_held_in_their_own_coat_and_the_crowd_stays_as_many() {
    let mut play = play("day=6&invincible");
    let rows = &play.city().rows;
    let van = rows.by_id("abduction").expect("a row");
    let man_row = rows.man_out_of(&van, &play.day().spec);
    assert!(
        man_row
            .pursuit()
            .is_some_and(|chase| chase.take().is_some())
    );
    let (from, her) = a_lane_and_her_beside_it(&play, ports::mover_for(&man_row));
    play.put_her(her);
    let asked = Spawn {
        route: vec![from, from + Vec2::new(1200.0, 0.0)],
        was_warned: true,
        ..Spawn::at(&van, from, Vec2::RIGHT)
    };
    let mut car = among(&mut play, |events, among| events.spawn(&asked, among));
    for _ in 0..(120.0 / STEP) as u32 {
        let before = walkers(&play);
        step_at(&mut play, STEP, her, 1.0);
        let living = play.events().living();
        let held = living
            .ids()
            .iter()
            .find_map(|id| living.seen(*id).and_then(|seen| seen.holds));
        if let Some((at, coat)) = held {
            let was_there = |walker: &&(Vec2, base::Color)| walker.0.distance_to(at) < 0.5;
            let walker = before.iter().find(was_there).expect("a walker stood there");
            assert_eq!(walker.1, coat, "in the coat they wore");
            let after = walkers(&play);
            assert_eq!(after.len(), before.len());
            let is_left =
                |other: &(Vec2, base::Color)| other.1 == coat && other.0.distance_to(at) < 32.0;
            assert!(
                !after.iter().any(is_left),
                "they are gone from where he holds them"
            );
            return;
        }
        // A van that found nobody drives on, and the next one comes.
        if living.now(car).is_none() {
            car = among(&mut play, |events, among| events.spawn(&asked, among));
        }
    }
    panic!("no van took anybody in two minutes");
}
