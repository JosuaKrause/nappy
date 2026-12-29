//! Throwaway: what day 1's straight way to the shown park is in twenty cities. Never committed.
#![allow(dead_code)]
mod fits;
mod rig;

use base::{Cell, Rect, StreetId, Vec2, tuning};
use facts::{CityNow, EventPlan, Mover, Tile, TutorialRoute, WorldMap as _};
use ports::{LessonRoutes as _, LiveEvents as _, Told};
use routes::{LaidWalks, routes_for_day};
use rows::DaySpec;
use std::collections::VecDeque;
use std::fmt::Write as _;
use the_game::Play;

const G: f64 = 8.0;
const R: f64 = tuning::PLAYER_BODY_RADIUS;

fn seeds() -> Vec<i64> {
    match std::env::var("DAY_ONE_SEEDS") {
        Ok(text) => text.split(',').map(|one| one.parse().expect("a seed")).collect(),
        Err(_) => (1..=20).collect(),
    }
}

fn say(line: &str) {
    use std::io::Write as _;
    let path = std::env::var("DAY_ONE_OUT").expect("DAY_ONE_OUT");
    let mut file = std::fs::OpenOptions::new().create(true).append(true).open(path).expect("out");
    writeln!(file, "{line}").expect("written");
}

struct Laid {
    /// The unit step from her door to the first junction, and the one the long run takes.
    across: Cell,
    turn: Cell,
    j0: Cell,
    direct: Vec<StreetId>,
    behind_end: Cell,
    opposite: Option<StreetId>,
}

fn key(a: Cell, b: Cell) -> StreetId {
    StreetId {
        junction: Cell::new(a.x.min(b.x), a.y.min(b.y)),
        runs_up: a.x == b.x,
    }
}

fn laid(route: &TutorialRoute) -> Laid {
    let at = route.junctions();
    let across = at[1] - at[0];
    let turn = at[2] - at[1];
    let step = |n: i32| Cell::new(at[0].x + turn.x * n, at[0].y + turn.y * n);
    let direct = (0..3).map(|n| key(step(n), step(n + 1))).collect();
    let other = at[0] - turn;
    Laid {
        across,
        turn,
        j0: at[0],
        direct,
        behind_end: at[0] - across,
        opposite: facts::map::street_network::StreetNetwork::in_bounds(other).then(|| key(at[0], other)),
    }
}

/// Which 8 px cells her middle can stand on.
struct Fine {
    size: (usize, usize),
    free: Vec<bool>,
    road: Vec<bool>,
}

impl Fine {
    fn of(city: CityNow<'_>, plans: &[&EventPlan], row_free: bool) -> Self {
        let world = city.world_size();
        let size = ((world.x() / G) as usize, (world.y() / G) as usize);
        let mut free = vec![false; size.0 * size.1];
        let mut road = vec![false; size.0 * size.1];
        let mover = Mover::of(Mover::GROUND | Mover::POSTS | Mover::CLOSED);
        let no = facts_junction();
        for y in 0..size.1 {
            for x in 0..size.0 {
                let at = Vec2::new((x as f64 + 0.5) * G, (y as f64 + 0.5) * G);
                let on = |dx: f64, dy: f64| {
                    let tile = city.world_to_tile(at + Vec2::new(dx, dy));
                    city.in_bounds(tile) && city.passable(tile, mover)
                };
                let i = y * size.0 + x;
                free[i] = on(0.0, 0.0) && on(R, 0.0) && on(-R, 0.0) && on(0.0, R) && on(0.0, -R);
                let tile = city.world_to_tile(at);
                road[i] = city.in_bounds(tile)
                    && Tile::is_road(city.tile_at(tile))
                    && city.map.lattice().junction_at(tile) == no;
            }
        }
        if !row_free {
            for plan in plans.iter().filter(|plan| plan.is_placed() && plan.obstructs()) {
                let b = plan.bounds();
                let reach = R + plan.blocking_radius() + 40.0;
                let (x0, y0) = (((b.position.x() - reach) / G).max(0.0) as usize, ((b.position.y() - reach) / G).max(0.0) as usize);
                let (x1, y1) = (((b.end().x() + reach) / G) as usize, ((b.end().y() + reach) / G) as usize);
                for y in y0..y1.min(size.1) {
                    for x in x0..x1.min(size.0) {
                        let at = Vec2::new((x as f64 + 0.5) * G, (y as f64 + 0.5) * G);
                        if plan.keeps_her_off(at) {
                            free[y * size.0 + x] = false;
                        }
                    }
                }
            }
        }
        Self { size, free, road }
    }

    fn cell(&self, at: Vec2) -> usize {
        (at.y() / G) as usize * self.size.0 + (at.x() / G) as usize
    }

    fn place(&self, i: usize) -> Vec2 {
        Vec2::new(((i % self.size.0) as f64 + 0.5) * G, ((i / self.size.0) as f64 + 0.5) * G)
    }

    /// The shortest way from `from` to the first cell `to` says yes to, over cells `may` lets.
    fn way(&self, from: Vec2, may: impl Fn(Vec2, bool) -> bool, to: impl Fn(Vec2) -> bool) -> Result<Vec<Vec2>, Vec<Vec2>> {
        let start = self.cell(from);
        let mut came = vec![usize::MAX; self.free.len()];
        let mut queue = VecDeque::from([start]);
        came[start] = start;
        let mut reached = Vec::new();
        while let Some(i) = queue.pop_front() {
            let here = self.place(i);
            reached.push(here);
            if to(here) {
                let mut way = vec![here];
                let mut at = i;
                while came[at] != at {
                    at = came[at];
                    way.push(self.place(at));
                }
                way.reverse();
                return Ok(way);
            }
            for d in [1isize, -1, self.size.0 as isize, -(self.size.0 as isize)] {
                let n = i as isize + d;
                if n < 0 || n as usize >= self.free.len() {
                    continue;
                }
                let n = n as usize;
                if came[n] == usize::MAX && self.free[n] && may(self.place(n), self.road[n]) {
                    came[n] = i;
                    queue.push_back(n);
                }
            }
        }
        Err(reached)
    }
}

fn box_px(city: CityNow<'_>, junction: Cell) -> Vec2 {
    city.tile_rect_to_world(city.map.lattice().box_rect(junction)).center()
}

fn facts_junction() -> Cell {
    Cell::new(-1, -1)
}

fn name(key: StreetId) -> String {
    format!("{},{}{}", key.junction.x, key.junction.y, if key.runs_up { "v" } else { "h" })
}

fn what_shuts(city: CityNow<'_>, plans: &[&EventPlan], street: StreetId) -> String {
    let segment = city.map.street_network().by_key(street).expect("a street");
    if !city.map.has_street(street) {
        return "ABSENT".into();
    }
    let rect = city.tile_rect_to_world(segment.tile_rect());
    let mut found = String::new();
    let mover = Mover::of(Mover::CLOSED);
    if segment.tile_rect().cells().any(|tile| !city.is_clear_today(tile, mover)) {
        found.push_str("CLOSURE ");
    }
    for plan in plans.iter().filter(|plan| plan.is_placed() && rect.has_point(plan.body_at())) {
        let at = plan.body_at() - rect.position;
        let _ = write!(found, "{}@{:.0},{:.0}{} ", plan.row_id(), at.x(), at.y(), if plan.obstructs() { "#" } else { "" });
    }
    if city.map.is_main_road_segment(segment) {
        found.push_str("MAIN ");
    }
    if city.map.is_a_precinct(segment) {
        found.push_str("PRECINCT ");
    }
    found
}

fn hints_of(play: &Play) -> Vec<String> {
    play.told()
        .iter()
        .filter_map(|told| match told {
            Told::ThoughtPutUp(thought) => Some(thought.hint.to_string()),
            _ => None,
        })
        .collect()
}

struct Walked {
    came: bool,
    log: String,
    most: f64,
    seconds: f64,
}

/// Holds her keys toward each point, stepping aside where something stops her, as a person feeling their way round does.
fn walk_the(play: &mut Play, points: &[Vec2], limit: f64, trail: &mut Vec<Vec2>) -> Walked {
    let mut out = Walked { came: true, log: String::new(), most: 0.0, seconds: 0.0 };
    for (n, &point) in points.iter().enumerate() {
        let started = rig::her(play).direction_to(point);
        let (mut best, mut since, mut aside, mut spent) = (f64::INFINITY, 0.0, 0, 0.0);
        loop {
            let her = rig::her(play);
            let to = point - her;
            if to.length() < 6.0 || (to.length() < 24.0 && to.dot(started) < 0.0) || (aside > 0 && to.length() < 48.0) {
                break;
            }
            if spent > limit || play.end().is_some() {
                let _ = write!(out.log, " STUCK before point {n} at {:.0},{:.0}, {:.0} px short", her.x(), her.y(), to.length());
                out.came = false;
                return out;
            }
            spent += rig::STEP;
            out.seconds += rig::STEP;
            if to.length() < best - 1.0 {
                (best, since) = (to.length(), 0.0);
            } else {
                since += rig::STEP;
            }
            if since > 0.7 {
                (aside, since) = (aside + 1, 0.0);
            }
            let straight = to.normalized();
            let way = if aside > 0 && since < 0.25 + 0.2 * f64::from(aside) {
                straight.orthogonal() * if aside % 2 == 0 { 1.0 } else { -1.0 }
            } else {
                straight
            };
            rig::step(play, way, false);
            for hint in hints_of(play) {
                let _ = write!(out.log, " [{hint} {:.1}s]", out.seconds);
            }
            out.most = out.most.max(play.day().baby().now().excitement);
            if trail.last().is_none_or(|last| last.distance_to(rig::her(play)) > 12.0) {
                trail.push(rig::her(play));
            }
        }
    }
    out
}

fn band_middles(city: CityNow<'_>, street: StreetId) -> [Vec2; 2] {
    let segment = *city.map.street_network().by_key(street).expect("a street");
    let bands = city.map.lattice().sidewalk_bands(segment.tile_rect(), segment.is_horizontal());
    [city.tile_rect_to_world(bands[0]).center(), city.tile_rect_to_world(bands[1]).center()]
}

fn json_of(city: CityNow<'_>, route: &TutorialRoute, l: &Laid, plans: &[&EventPlan], straight: &[Vec2], turn: &[Vec2], bubble: Option<Vec2>, seed: i64, tree: &facts::RouteTree) -> String {
    let lattice = city.map.lattice();
    let far = l.behind_end - Cell::new(0, 0);
    let last = *route.junctions().last().expect("a junction");
    let end = last + l.turn;
    let all = [far - l.across - l.turn, end + l.across + l.turn];
    let lo = Cell::new(all[0].x.min(all[1].x).max(0), all[0].y.min(all[1].y).max(0));
    let hi = Cell::new(all[0].x.max(all[1].x).min(11), all[0].y.max(all[1].y).min(11));
    let a = lattice.box_rect(lo).position;
    let b = lattice.box_rect(hi).end();
    let mut rows = String::new();
    for y in a.y..b.y {
        rows.push('"');
        for x in a.x..b.x {
            let tile = Cell::new(x, y);
            let kind = city.tile_at(tile);
            let c = if !city.is_clear_today(tile, Mover::of(Mover::CLOSED)) {
                'X'
            } else if route.has_in_its_park(city, tile) {
                'P'
            } else if Tile::is_calm(kind) {
                'p'
            } else if Tile::is_road(kind) {
                'r'
            } else if kind == base::TileType::Alley {
                'a'
            } else if kind == base::TileType::Home {
                'H'
            } else if Tile::is_walkable(kind) {
                if tree.carries_a_route(tile) { 't' } else { 's' }
            } else {
                'b'
            };
            rows.push(c);
        }
        rows.push_str("\",");
    }
    rows.pop();
    let origin = city.tile_rect_to_world(base::CellRect::at(a, Cell::ONE)).position;
    let tile = city.tile_rect_to_world(base::CellRect::at(a, Cell::ONE)).size;
    let pts = |line: &[Vec2]| line.iter().map(|p| format!("[{:.0},{:.0}]", p.x() - origin.x(), p.y() - origin.y())).collect::<Vec<_>>().join(",");
    let bodies: Vec<String> = plans
        .iter()
        .filter(|plan| plan.is_placed())
        .map(|plan| {
            let g: Rect = plan.body_ground().bounds(0.0);
            format!("[\"{}\",{:.0},{:.0},{:.0},{:.0},{}]", plan.row_id(), g.position.x() - origin.x(), g.position.y() - origin.y(), g.size.x(), g.size.y(), plan.obstructs())
        })
        .collect();
    let edge = |tile: Cell| city.tile_rect_to_world(base::CellRect::at(tile, Cell::ONE)).position - origin;
    let xs: Vec<String> = (a.x..=b.x).map(|x| format!("{:.0}", edge(Cell::new(x, a.y)).x())).collect();
    let ys: Vec<String> = (a.y..=b.y).map(|y| format!("{:.0}", edge(Cell::new(a.x, y)).y())).collect();
    let line: Vec<Vec2> = route.junctions().iter().map(|j| box_px(city, *j)).collect();
    let bubble = bubble.map(|p| vec![p]).unwrap_or_default();
    format!(
        "{{\"seed\":{seed},\"xs\":[{}],\"ys\":[{}],\"tile\":[{},{}],\"rows\":[{rows}],\"bodies\":[{}],\"route\":[{}],\"straight\":[{}],\"turn\":[{}],\"bubble\":[{}],\"door\":[{}]}}",
        xs.join(","), ys.join(","), tile.x(), tile.y(), bodies.join(","), pts(&line), pts(straight), pts(turn), pts(&bubble), pts(&[city.map.doorstep_world_position()])
    )
}

fn probe(seed: i64) {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let spec = DaySpec::for_day(1, play.config().day_length_for(1));
    let walks = LaidWalks::on(play.city().now());
    let route = walks.route_for(spec.tutorial_walk()).expect("a walk").clone();
    let l = laid(&route);
    let door = play.city().now().map.doorstep_world_position();
    let trail_a;
    let mut found_way: Option<Vec<Vec2>> = None;
    {
        let city = play.city().now();
        let tree = routes_for_day(city, 1, Some(&route));
        let plans: Vec<&EventPlan> = play.day().planned().plan().plans().iter().collect();
        let mut line = format!(
            "SEED {seed} across {} turn {} main {} j0 {},{}",
            if l.across.x > 0 { "east" } else { "west" },
            if l.turn.y > 0 { "down" } else { "up" },
            city.map.main_road_corridor(),
            l.j0.x,
            l.j0.y
        );
        for (n, street) in l.direct.iter().enumerate() {
            let segment = city.map.street_network().by_key(*street).expect("a street");
            let _ = write!(
                line,
                "\n  D{} {} {}: {}",
                n + 1,
                name(*street),
                if tree.walks_the_street(segment) { "ON-A-ROUTE" } else { "off" },
                what_shuts(city, &plans, *street)
            );
        }
        let home = route.doorstep_street();
        let _ = write!(line, "\n  home {}: {}", name(home), what_shuts(city, &plans, home));
        if let Some(other) = l.opposite {
            let segment = city.map.street_network().by_key(other).expect("a street");
            let _ = write!(line, "\n  opposite {} {}: {}", name(other), if tree.walks_the_street(segment) { "ON-A-ROUTE" } else { "off" }, what_shuts(city, &plans, other));
        }
        let mut leave = Vec::new();
        for branch in tree.branches().iter().filter(|branch| branch.area != route.park_block()) {
            for way in &branch.routes {
                // From the park home: the last cells are at her street.
                let streets: Vec<String> = {
                    let mut seen: Vec<StreetId> = Vec::new();
                    for cell in way.iter().rev() {
                        let tile = city.world_to_tile(tree.cell_center(*cell));
                        if let Some(segment) = city.map.street_network().segment_containing(tile)
                            && seen.last() != Some(&segment.key())
                        {
                            seen.push(segment.key());
                        }
                    }
                    seen.into_iter().take(3).map(name).collect()
                };
                leave.push(streets.join(">"));
            }
        }
        let _ = write!(line, "\n  other ways leave by: {}", leave.join(" | "));
        // The straight way.
        let fine = Fine::of(city, &plans, false);
        let lattice = city.map.lattice();
        let at = |n: i32| Cell::new(l.j0.x, l.j0.y + l.turn.y * n);
        let mut ground: Vec<Rect> = vec![city.tile_rect_to_world(segment_rect(city, home))];
        for n in 0..5 {
            ground.push(city.tile_rect_to_world(lattice.box_rect(at(n))));
        }
        for n in 0..4 {
            ground.push(city.tile_rect_to_world(segment_rect(city, key(at(n), at(n + 1)))));
        }
        let beside = key(at(3), at(3) + l.across);
        ground.push(city.tile_rect_to_world(segment_rect(city, beside)));
        let is_park = |p: Vec2| route.has_in_its_park(city, city.world_to_tile(p));
        let on = |p: Vec2| ground.iter().any(|rect| rect.has_point(p)) || is_park(p);
        let progress = |reached: &[Vec2]| {
            let start = box_px(city, l.j0).y();
            reached.iter().filter(|p| ground[1..].iter().any(|r| r.has_point(**p))).map(|p| (p.y() - start) * f64::from(l.turn.y)).fold(0.0, f64::max)
        };
        let whole = (box_px(city, at(3)).y() - box_px(city, at(0)).y()).abs();
        for (what, roads) in [("sidewalks", false), ("with the road", true)] {
            match fine.way(door, |p, road| on(p) && (roads || !road), is_park) {
                Ok(way) => {
                    let _ = write!(line, "\n  STRAIGHT {what}: OPEN {:.0} px", way.len() as f64 * G);
                    found_way = Some(way.iter().copied().enumerate().filter(|(n, _)| n % 5 == 4 || n + 1 == way.len()).map(|(_, p)| p).collect());
                }
                Err(reached) => { let _ = write!(line, "\n  STRAIGHT {what}: SHUT after {:.0} of {whole:.0} px", progress(&reached)); }
            }
        }
        for (what, roads) in [("sidewalks", false), ("with the road", true)] {
            match fine.way(door, |_, road| roads || !road, is_park) {
                Ok(way) => {
                    let mut seen: Vec<StreetId> = Vec::new();
                    for p in &way {
                        if let Some(s) = city.map.street_network().segment_containing(city.world_to_tile(*p)) && seen.last() != Some(&s.key()) { seen.push(s.key()); }
                    }
                    let lessons = route.lesson_streets();
                    let on_route = lessons.iter().filter(|k| seen.contains(k)).count();
                    let _ = write!(line, "\n  SHORTEST {what}: {:.0} px, {on_route} of {} lesson streets: {}", way.len() as f64 * G, lessons.len(), seen.into_iter().map(name).collect::<Vec<_>>().join(">"));
                }
                Err(_) => { let _ = write!(line, "\n  SHORTEST {what}: none"); }
            }
        }
        say(&line);
        // Her points on the straight way: her door's sidewalk to the corner, then up the nearer sidewalk of each street.
        let side = |street: StreetId, near: Vec2| {
            let [one, other] = band_middles(city, street);
            if one.distance_to(near) < other.distance_to(near) { one } else { other }
        };
        let own = side(home, door);
        let near = side(l.direct[0], door);
        let mut points = vec![Vec2::new(near.x(), own.y())];
        for n in 1..=3 {
            points.push(Vec2::new(near.x(), box_px(city, at(n)).y()));
        }
        let park = city.tile_rect_to_world(route.found().park_rect);
        points.push(Vec2::new(near.x(), park.center().y()));
        points.push(park.center());
        trail_a = points;
    }
    let _ = &trail_a;
    let trail_a = found_way.clone().unwrap_or(trail_a);
    let mut straight = Vec::new();
    let walked = walk_the(&mut play, &trail_a, 14.0, &mut straight);
    let in_park = straight.iter().any(|p| route.has_in_its_park(play.city().now(), play.city().now().world_to_tile(*p)));
    say(&format!("  WALK straight: {} in {:.0} s, most excitement {:.0}, in the park {in_park}:{}", if walked.came { "CAME" } else { "STOPPED" }, walked.seconds, walked.most, walked.log));
    let (mut turn_trail, mut bubble) = (Vec::new(), None);
    for back in [false, true] {
        let mut trail = Vec::new();
        let up = turn_walk(seed, &route, &l, back, &mut trail);
        if !back {
            turn_trail = trail;
            bubble = up;
        }
    }
    let play = rig::play(seed, seed, "day=1&invincible");
    let city = play.city().now();
    let tree = routes_for_day(city, 1, Some(&route));
    let plans: Vec<&EventPlan> = play.day().planned().plan().plans().iter().collect();
    say(&format!("MAP {}", json_of(city, &route, &l, &plans, &straight, &turn_trail, bubble, seed, &tree)));
}

fn segment_rect(city: CityNow<'_>, street: StreetId) -> base::CellRect {
    city.map.street_network().by_key(street).expect("a street").tile_rect()
}

/// Her walk along her own street and straight on over the crossing street where the route turns.
fn turn_walk(seed: i64, route: &TutorialRoute, l: &Laid, back: bool, trail: &mut Vec<Vec2>) -> Option<Vec2> {
    let mut play = rig::play(seed, seed, "day=1&invincible");
    let (own, other, boxed, corners, blocks, van_past);
    {
        let city = play.city().now();
        let door = city.map.doorstep_world_position();
        let [one, two] = band_middles(city, route.doorstep_street());
        (own, other) = if one.distance_to(door) < two.distance_to(door) { (one.y(), two.y()) } else { (two.y(), one.y()) };
        let bend = route.bend().expect("a bend");
        boxed = city.tile_rect_to_world(city.map.lattice().box_rect(route.junctions()[1]));
        corners = bend.corners.iter().map(|c| city.tile_rect_to_world(*c)).collect::<Vec<_>>();
        blocks = bend.ahead.iter().map(|c| city.tile_rect_to_world(*c)).collect::<Vec<_>>();
        let first = city.tile_rect_to_world(segment_rect(city, route.lesson_streets()[0]));
        van_past = play.day().planned().plan().plans().iter()
            .filter(|p| p.is_placed() && p.row_id() == "moving_van" && first.has_point(p.body_at()))
            .map(|p| p.body_at().x() + f64::from(l.across.x) * 150.0).next();
    }
    let ax = f64::from(l.across.x);
    // How far past the box's near side she is, along her way.
    let near_side = if ax > 0.0 { boxed.position.x() } else { boxed.end().x() };
    let along = |p: Vec2| (p.x() - near_side) * ax;
    let corner_from = corners.iter().map(|c| if ax > 0.0 { along(c.position) } else { along(c.end()) }).fold(f64::INFINITY, f64::min);
    let mut line = own;
    let ahead = {
        let city = play.city().now();
        let at = route.junctions()[1];
        let plans: Vec<&EventPlan> = play.day().planned().plan().plans().iter().collect();
        what_shuts(city, &plans, key(at, at + l.across))
    };
    let (mut own_half, mut own_and_some) = (None, None);
    let mut crossed = false;
    let (mut seen_at, mut up, mut stuck, mut last) = (None, None, 0.0, rig::her(&play));
    let mut log = String::new();
    let mut spent = 0.0;
    let mut front = [f64::NAN; 2];
    let mut best = [0.0f64; 2];
    while spent < 40.0 {
        spent += rig::STEP;
        let her = rig::her(&play);
        if !crossed && van_past.is_none_or(|v| (v - her.x()) * ax < 420.0) {
            crossed = true;
            line = other;
        }
        if back && crossed && van_past.is_some_and(|v| (her.x() - v) * ax > 0.0) {
            line = own;
        }
        let off = line - her.y();
        let way = if off.abs() > 4.0 { Vec2::new(if off.abs() > 40.0 { 0.0 } else { ax }, off.signum()).normalized() } else { Vec2::new(ax, 0.0) };
        rig::step(&mut play, way, false);
        let her = rig::her(&play);
        if trail.last().is_none_or(|t: &Vec2| t.distance_to(her) > 12.0) { trail.push(her); }
        for hint in hints_of(&play) {
            let _ = write!(log, " [{hint} at {:.0}]", along(her));
            if hint == "turn_here" && up.is_none() { up = Some(her); }
        }
        let picture = rig::picture(&play);
        let living = play.events().living();
        let mut half = [false; 2];
        let mut some = [0.0f64; 2];
        for id in living.ids() {
            let now = living.now(*id).expect("listed");
            for (side, block) in blocks.iter().enumerate() {
                if now.solid_box.is_some() && block.has_point(now.body_place) {
                    let share = now.drawn.intersection(picture).area() / now.drawn.area();
                    half[side] |= share >= 0.5;
                    best[side] = best[side].max(share);
                    some[side] = some[side].max(share);
                    let solid = now.solid_box.expect("solid");
                    let face = if ax > 0.0 { along(solid.position) } else { along(solid.end()) };
                    if front[side].is_nan() || face < front[side] { front[side] = face; }
                }
            }
        }
        let mine = usize::from(her.y() > boxed.center().y());
        if half[mine] && own_half.is_none() { own_half = Some(along(her)); }
        if half[mine] && some[1 - mine] > 0.0 && own_and_some.is_none() { own_and_some = Some(along(her)); }
        if half == [true, true] && seen_at.is_none() { seen_at = Some(her); }
        stuck = if her.distance_to(last) < 0.5 { stuck + rig::STEP } else { 0.0 };
        last = her;
        if along(her) > 40.0 && stuck > 1.5 { break; }
    }
    say(&format!(
        "  TURN {}: box {:.0} px across her way, far corner from {corner_from:.0}, blocks' faces {:.0}/{:.0}, both half seen at {}, bubble at {}, she stopped at {:.0}, most seen of upper {:.2} lower {:.2}, picture {:.0}x{:.0};{log}",
        if back { "own side" } else { "far side" },
        boxed.size.x(),
        front[0], front[1],
        seen_at.map_or("never".into(), |p| format!("{:.0}", along(p))),
        up.map_or("never".into(), |p| format!("{:.0}", along(p))),
        along(last), best[0], best[1], rig::picture(&play).size.x(), rig::picture(&play).size.y()
    ));
    say(&format!("    ahead: {ahead}; her own half seen at {own_half:?}, with some of the other at {own_and_some:?}"));
    up
}

#[test]
fn day_one() {
    for seed in seeds() {
        probe(seed);
    }
}

#[test]
fn fits_everywhere() {
    let last = std::env::var("DAY_ONE_CITIES").map_or(3, |n| n.parse().expect("a number"));
    fits::over(1..=last);
}
