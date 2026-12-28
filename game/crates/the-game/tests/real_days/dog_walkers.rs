//! **Day 1's dog walker is met twice before her door, walking or running it**: on the street that teaches noise on her way
//! to the tutorial park, and once more on her walk home, each time within the reach of its field, and each one sent to her
//! by the director. A walker the dawn placed does not count.
//!
//! The old suite is `tests/test_tutorial_dog_walkers.gd` with its rig `tests/tutorial_walk_rig.gd`: its cities, run seed,
//! paces and bound. She walks the old rig's line, from her door along the day's route to the park, into it and back, on the
//! sidewalk she comes onto the lesson street by. Unlike that rig she is not moved along it: her keys are held toward the
//! next point of it, so the camera, her slide past things and the crowd are the game's own.
//!
//! **The run is invincible**, since the old rig had no meter and nothing that ended a day. Without `OLD_SWEEPS=all` the
//! city of 4400 alone is walked and run; with it, all twenty-four.

use crate::rig::{self, STEP};
use base::{Cell, Vec2};
use facts::{CityNow, TutorialRoute, WorldMap};
use ports::{LessonRoutes as _, LiveEvents as _};
use routes::{LaidWalks, routes_for_day};
use rows::DaySpec;
use rows::tutorial_lessons::Lesson;
use std::collections::BTreeSet;
use the_game::Play;

/// The row that is taught.
const ROW: &str = "dog_walker";
const RUN_SEED: i64 = 2;
/// How long she may take to one point of her line, in seconds, before the walk is given up.
const TO_A_POINT: f64 = 20.0;
/// How near a point counts where something stands on it, in px.
const NEAR_ENOUGH: f64 = 48.0;

fn seeds() -> Vec<i64> {
    let first = (0..6).map(|i| 4400 + i * 31);
    let second = (0..12).map(|i| 5152 + i * 13);
    let third = (0..6).map(|i| 71717 + i * 91);
    first.chain(second).chain(third).collect()
}

#[test]
fn she_meets_both_dog_walkers_of_day_1_when_she_walks_it() {
    holds_at(false, 0);
}

#[test]
fn she_meets_both_dog_walkers_of_day_1_when_she_runs_it() {
    holds_at(true, 0);
}

#[test]
fn she_meets_both_dog_walkers_of_day_1_in_every_other_city_walking() {
    holds_at(false, 1);
}

#[test]
fn she_meets_both_dog_walkers_of_day_1_in_every_other_city_running() {
    holds_at(true, 1);
}

/// The first city alone for `part` 0, every other one for 1, which is asked for by a word.
fn holds_at(runs: bool, part: usize) {
    if part > 0 && !rig::is_the_large_set_asked_for() {
        return;
    }
    let seeds = seeds();
    let asked = if part == 0 { &seeds[..1] } else { &seeds[1..] };
    let mut walked = 0;
    let mut failed = Vec::new();
    for &seed in asked {
        let pace = if runs { "runs" } else { "walks" };
        if let Some(met) = walk(seed, runs) {
            walked += 1;
            if !met.on_three {
                failed.push(format!(
                    "seed {seed}, she {pace}: no sent walker within reach on the lesson's street: {}",
                    met.log
                ));
            }
            if !met.home {
                failed.push(format!(
                    "seed {seed}, she {pace}: no second sent walker within reach on her way home: {}",
                    met.log
                ));
            }
        }
    }
    assert!(walked > 0, "there were tutorial routes to walk");
    assert!(failed.is_empty(), "{}", failed.join("\n"));
}

#[derive(Default)]
struct Met {
    on_three: bool,
    home: bool,
    log: String,
}

/// Whom she has seen.
struct Seen {
    id: facts::EventId,
    sent: bool,
    leg_home: bool,
    on_three: bool,
    nearest: f64,
}

/// What the walk watches as it goes.
struct Watch<'a> {
    route: &'a TutorialRoute,
    known: BTreeSet<facts::EventId>,
    sent: BTreeSet<facts::EventId>,
    seen: Vec<Seen>,
    stood_in_the_park: bool,
    reach: f64,
}

impl Watch<'_> {
    fn step(&mut self, play: &mut Play, way: Vec2, runs: bool, home: bool) {
        let owed = play.events().owed();
        rig::step(play, way, runs);
        let was_sent = play.events().owed() < owed;
        let her = rig::her(play);
        let city = play.city().now();
        let tile = city.world_to_tile(her);
        self.stood_in_the_park |= self.route.has_in_its_park(city, tile);
        let picture = rig::picture(play);
        let living = play.events().living();
        for id in living.ids() {
            let now = living.now(*id).expect("it is listed");
            let is_new = self.known.insert(*id);
            if now.row.id() != ROW {
                continue;
            }
            if is_new && was_sent {
                self.sent.insert(*id);
            }
            let found = self.seen.iter().position(|seen| seen.id == *id);
            let index = match found {
                Some(index) => index,
                None => {
                    if !now.drawn.intersects(picture) {
                        continue;
                    }
                    self.seen.push(Seen {
                        id: *id,
                        sent: self.sent.contains(id),
                        leg_home: home,
                        on_three: false,
                        nearest: f64::INFINITY,
                    });
                    self.seen.len() - 1
                }
            };
            let entry = &mut self.seen[index];
            let gap = now.place.distance_to(her);
            // Nearest on the leg it was first seen on: one met on the way out and passed again on the way home counts
            // where she met it first.
            if entry.leg_home == home && gap < entry.nearest {
                entry.nearest = gap;
                entry.on_three = !home && self.route.is_on_lesson(&Lesson::NoiseWithLessRoom, tile);
            }
        }
    }

    fn met(&self) -> Met {
        let within = |seen: &&Seen| seen.sent && seen.nearest <= self.reach;
        let log: Vec<String> = self
            .seen
            .iter()
            .map(|seen| {
                format!(
                    "{}{} {:.0}px{}",
                    if seen.leg_home { "home" } else { "out" },
                    if seen.on_three { ", on the street" } else { "" },
                    seen.nearest,
                    if seen.sent { " sent" } else { "" }
                )
            })
            .collect();
        Met {
            on_three: self.seen.iter().filter(within).any(|seen| seen.on_three),
            home: self.seen.iter().filter(within).any(|seen| seen.leg_home),
            log: format!(
                "[{}]{}",
                log.join("; "),
                if self.stood_in_the_park {
                    ""
                } else {
                    " never stood in the park"
                }
            ),
        }
    }
}

/// Her walk of day 1 in the city of `seed`, `None` where the city has no route to walk.
fn walk(seed: i64, runs: bool) -> Option<Met> {
    let mut play = rig::play(seed, RUN_SEED, "day=1&invincible");
    let spec = DaySpec::for_day(1, play.config().day_length_for(1));
    let route = LaidWalks::on(play.city().now())
        .route_for(spec.tutorial_walk())?
        .clone();
    let line = to_the_park(play.city().now(), &route);
    let out = keeping_her_sidewalk(play.city().now(), &line, &route, false);
    if out.len() < 2 {
        return None;
    }
    let mut back = keeping_her_sidewalk(play.city().now(), &line, &route, true);
    back.push(play.city().now().map.doorstep_world_position());
    let reach = rig::row(&play, ROW).field_reach();
    let mut watch = Watch {
        route: &route,
        known: BTreeSet::new(),
        sent: BTreeSet::new(),
        seen: Vec::new(),
        stood_in_the_park: false,
        reach,
    };
    for (points, home) in [(out, false), (back, true)] {
        for point in points {
            if !go_to(&mut play, &mut watch, point, runs, home) {
                let mut met = watch.met();
                met.log.push_str(&format!(
                    " and could not walk to {point:?} from {:?}",
                    rig::her(&play)
                ));
                met.on_three = false;
                met.home = false;
                return Some(met);
            }
        }
    }
    Some(watch.met())
}

/// Holds her keys toward `point` until she is there, stepping aside where something stops her. Answers whether she came.
fn go_to(play: &mut Play, watch: &mut Watch<'_>, point: Vec2, runs: bool, home: bool) -> bool {
    let started = rig::her(play).direction_to(point);
    let (mut best, mut since_better, mut aside) = (f64::INFINITY, 0.0, 0);
    let mut spent = 0.0;
    loop {
        let her = rig::her(play);
        let to = point - her;
        // There, or past it, or as near as what stands on the point lets her come: the old rig walked through the things
        // of the street, and she does not.
        if to.length() < 6.0
            || (to.length() < 24.0 && to.dot(started) < 0.0)
            || (aside > 0 && to.length() < NEAR_ENOUGH)
        {
            return true;
        }
        if spent > TO_A_POINT || play.end().is_some() {
            return false;
        }
        spent += STEP;
        if to.length() < best - 1.0 {
            (best, since_better) = (to.length(), 0.0);
        } else {
            since_better += STEP;
        }
        if since_better > 1.0 {
            (aside, since_better) = (aside + 1, 0.0);
        }
        let straight = to.normalized();
        // A way round what stands before her: to one side and then the other, each a little longer.
        let way = if aside > 0 && since_better < 0.2 + 0.15 * f64::from(aside) {
            let side = if aside % 2 == 0 { 1.0 } else { -1.0 };
            straight.orthogonal() * side
        } else {
            straight
        };
        watch.step(play, way, runs, home);
    }
}

/// Her way from the doorstep to the tutorial park: the cell centers of the first route of the day's branch to the park, from
/// the doorstep end out, and one more point on the park's own ground near where it ends.
fn to_the_park(city: CityNow<'_>, route: &TutorialRoute) -> Vec<Vec2> {
    let tree = routes_for_day(city, 1, Some(route));
    let mut points: Vec<Vec2> = Vec::new();
    for branch in tree.branches() {
        if branch.area != route.park_block() || branch.routes.is_empty() {
            continue;
        }
        points = branch.routes[0]
            .iter()
            .rev()
            .map(|cell| tree.cell_center(*cell))
            .collect();
        break;
    }
    let Some(last) = points.last() else {
        return points;
    };
    let end = city.world_to_tile(*last);
    if !route.has_in_its_park(city, end) {
        let mut near: Option<Cell> = None;
        for dy in -8..9 {
            for dx in -8..9 {
                let tile = Cell::new(end.x + dx, end.y + dy);
                let off = |tile: Cell| (tile.x - end.x).pow(2) + (tile.y - end.y).pow(2);
                if route.has_in_its_park(city, tile)
                    && near.is_none_or(|best| off(tile) < off(best))
                {
                    near = Some(tile);
                }
            }
        }
        if let Some(tile) = near {
            points.push(city.tile_to_world(tile));
        }
    }
    points
}

/// The line to the park, walked home or not, on the sidewalk of the lesson's street nearer the street she comes from: its
/// points on that street moved across to that sidewalk, and those of the junction box she comes onto it by that lie on the
/// other half of the box left out.
fn keeping_her_sidewalk(
    city: CityNow<'_>,
    line: &[Vec2],
    route: &TutorialRoute,
    homeward: bool,
) -> Vec<Vec2> {
    let mut points = line.to_vec();
    if homeward {
        points.reverse();
    }
    if points.is_empty() {
        return points;
    }
    let network = city.map.street_network();
    let streets = route.lesson_streets();
    let street = network.by_key(streets[1]).expect("a street of the lesson");
    let coming = network
        .by_key(streets[if homeward { 2 } else { 0 }])
        .expect("a street of the lesson");
    let sidewalk = city
        .tile_rect_to_world(route.line_sidewalk(coming))
        .center();
    let way = route.way_toward_her_along(&Lesson::NoiseWithLessRoom, sidewalk, homeward);
    let across = if street.is_horizontal() {
        Vec2::DOWN
    } else {
        Vec2::RIGHT
    };
    let middle = city.tile_rect_to_world(street.tile_rect()).center();
    let side = base::floats::signf((way[0] - middle).dot(across));
    let lattice = city.map.lattice();
    let junction = route.junctions()[if homeward { 2 } else { 1 }];
    let square = lattice.box_rect(junction);
    let mut kept = Vec::new();
    for mut point in points {
        let tile = city.world_to_tile(point);
        if street.tile_rect().has_cell(tile) {
            point += across * (way[0] - point).dot(across);
        } else if square.has_cell(tile) && base::floats::signf((point - middle).dot(across)) != side
        {
            continue;
        }
        kept.push(point);
    }
    kept
}
