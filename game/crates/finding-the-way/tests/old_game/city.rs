//! The questions of a city day, each written as `game/recordings/finding-the-way/questions.gd` puts it to the old game,
//! under the same name and drawing its inputs in the same order.

use crate::asking::{Answers, Asking, Inputs};
use crate::drawn;
use crate::ground::Day;
use base::{
    Cell, CellRect, HerGround, OrderedSet, Rect, TileType, Vec2, VehicleFootprint, tuning,
    vehicle_footprint,
};
use facts::{BodyOwner, CityNow, DrivenWay, Mover, WorldMap, walk_repair};
use finding_the_way::{ChaseWay, Navigator, SpawnSiting, SweptWalk, WayPastHer};
use ports::{
    ChaseWays, HerCrossing, HerOnTheStreet, PastHer, PathAsk, SeenGround, Sight, StartAsk,
    StartRule, SweptWalks, WayFinder, WhereToStart, goal_of,
};

/// How many tiles a swept walk is read at.
const TILES_READ: usize = 24;

const RULES: [StartRule; 9] = [
    StartRule::LegalGround,
    StartRule::GroundEvenIfHeld,
    StartRule::OpenToIt,
    StartRule::OutOfSight,
    StartRule::OffTheView,
    StartRule::DrawingOffTheView,
    StartRule::ClearOfTheBoundary,
    StartRule::ClearRun,
    StartRule::ReachesHer,
];

/// A question about a day that changes nothing on it.
type Question = fn(&Day, &mut Inputs, &mut Answers);

pub fn ask_of_a_day(asking: &mut Asking, mut day: Day) {
    let label = day.label.clone();
    let standing: [(&str, Question); 18] = [
        ("passable", passable),
        ("step", step),
        ("move", moves),
        ("walk", walks),
        ("line", line),
        ("open way", open_way),
        ("path", path),
        ("way out", way_out),
        ("trim", trim),
        ("reaches", reaches),
        ("allows", allows),
        ("open where legal", open_where_legal),
        ("comes to her", comes_to_her),
        ("start", start),
        ("across", across),
        ("just out", just_out),
        ("sweep", sweep),
        ("repair", repair),
    ];
    for (name, question) in standing {
        asking.ask(&format!("{name} {label}"), |i, o| question(&day, i, o));
    }
    asking.ask(&format!("chase {label}"), |i, o| chase(&mut day, i, o));
    asking.ask(&format!("her ways {label}"), |i, o| her_ways(&day, i, o));
}

// ---------------------------------------------------------------------------------------------- what is drawn ---

/// A place near a tile of `list`, or a little off her walk where the list is empty.
fn near(day: &Day, i: &mut Inputs, list: &[Cell]) -> Vec2 {
    if list.is_empty() {
        return by_her(day, i);
    }
    let mut tile = list[i.index(list.len())];
    tile += i.cell(-2, 2);
    let offset = i.offset(-16.0, 16.0);
    day.now().tile_to_world(tile) + offset
}

fn by_her(day: &Day, i: &mut Inputs) -> Vec2 {
    let at = day.walk[i.index(day.walk.len())].0;
    at + i.offset(-48.0, 48.0)
}

fn place(day: &Day, i: &mut Inputs) -> Vec2 {
    match i.whole(0, 6) {
        0 | 1 => near(day, i, &day.bodies),
        2 => near(day, i, &day.closed),
        3 => near(day, i, &day.soft),
        4 => {
            let mouths: Vec<Cell> = day.walled.iter().map(|rect| rect.position).collect();
            near(day, i, &mouths)
        }
        5 => by_her(day, i),
        _ => {
            let size = day.now().world_size();
            let x = i.between(-64.0, size.x() + 64.0);
            Vec2::new(x, i.between(-64.0, size.y() + 64.0))
        }
    }
}

/// Where something goes to from `from`.
fn other(day: &Day, i: &mut Inputs, from: Vec2) -> Vec2 {
    match i.whole(0, 3) {
        0 => from + i.offset(-40.0, 40.0),
        1 => {
            let far = i.between(-200.0, 200.0);
            from + if i.yes() {
                Vec2::new(far, 0.0)
            } else {
                Vec2::new(0.0, far)
            }
        }
        2 => from + i.offset(-300.0, 300.0),
        _ => place(day, i),
    }
}

fn mover(i: &mut Inputs) -> Mover {
    let lanes = Mover::LANES_UP | Mover::LANES_ACROSS;
    match i.whole(0, 9) {
        0 => Mover::on_foot(0.0),
        1 => Mover::on_foot(9.0),
        2 => Mover::on_foot(i.between(0.0, 40.0)),
        3 => Mover::vehicle(i.between(0.0, 30.0)),
        4 => Mover::put_down(),
        5 => Mover::lattice(),
        6 => Mover::ground(),
        7 => {
            let radius = i.between(0.0, 12.0);
            Mover::new(
                Mover::on_foot(0.0).layers_blocked() | Mover::STREETS,
                radius,
            )
        }
        8 => {
            let layers = i.whole(0, 1023) & !lanes;
            Mover::new(layers, i.between(0.0, 12.0))
        }
        _ => Mover::on_foot(14.0),
    }
}

fn chain(day: &Day, i: &mut Inputs, from: Vec2, most: i64) -> Vec<Vec2> {
    let mut at = from;
    (0..i.whole(1, most))
        .map(|_| {
            at = other(day, i, at);
            at
        })
        .collect()
}

fn some_cells(day: &Day, i: &mut Inputs, at: Vec2, most: i64) -> Vec<Cell> {
    (0..i.whole(0, most))
        .map(|_| {
            let near = i.cell(-2, 2);
            day.now().world_to_tile(at) + near
        })
        .collect()
}

// ---------------------------------------------------------------------------------------------- the navigator ---

fn passable(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let at = place(day, i);
    o.yes(Navigator.passable_at(&day.now(), at, mover(i)));
}

fn step(day: &Day, i: &mut Inputs, o: &mut Answers) {
    for _ in 0..4 {
        let from = place(day, i);
        let to = other(day, i, from);
        o.place(Navigator::part_of_the_step(
            &day.now(),
            from,
            to - from,
            mover(i),
        ));
    }
}

fn moves(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let from = place(day, i);
    let to = other(day, i, from);
    o.place(Navigator.move_to(&day.now(), from, to, mover(i)));
}

fn walks(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let from = place(day, i);
    let points = chain(day, i, from, 6);
    let distance = i.between(0.0, 600.0);
    let walked = Navigator.walk(&day.now(), from, &points, distance, mover(i));
    o.place(walked.at);
    o.places(&walked.left);
    o.place(walked.heading);
    o.place(walked.toward);
    o.number(walked.travelled);
    o.number(walked.unwalked);
    o.yes(walked.stopped);
}

fn line(day: &Day, i: &mut Inputs, o: &mut Answers) {
    for _ in 0..4 {
        let from = place(day, i);
        let to = other(day, i, from);
        let mover = mover(i);
        let own = some_cells(day, i, to, 3);
        o.yes(Navigator.clear_line(&day.now(), from, to, mover, &own));
    }
}

fn open_way(day: &Day, i: &mut Inputs, o: &mut Answers) {
    for _ in 0..4 {
        let from = place(day, i);
        let to = other(day, i, from);
        o.yes(Navigator.is_open_way(&day.now(), from, to, mover(i)));
    }
}

fn path(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let now = day.now();
    let from = place(day, i);
    let across = i.between(-600.0, 600.0);
    let to = if i.yes() {
        from + Vec2::new(across, i.between(-600.0, 600.0))
    } else {
        place(day, i)
    };
    let mut asked = PathAsk {
        from,
        to,
        mover: mover(i),
        avoid: CellRect::default(),
        inner: CellRect::default(),
        near: 0.0,
    };
    let kind = i.whole(0, 2);
    if kind == 0 {
        asked.near = if i.yes() { i.between(1.0, 80.0) } else { 0.0 };
        o.places(&Navigator.path(&now, &asked));
        return;
    }
    let middle = now.world_to_tile((asked.from + asked.to) * 0.5);
    let corner = middle - i.cell(0, 6);
    let size = i.cell(3, 14);
    asked.avoid = CellRect::at(corner, size);
    if kind == 1 {
        asked.near = if i.yes() { i.between(1.0, 80.0) } else { 0.0 };
        o.places(&Navigator.path(&now, &asked));
        return;
    }
    if i.yes() {
        asked.to = now.tile_to_world(corner + size + i.cell(0, 3));
        asked.from = now.tile_to_world(corner - i.cell(1, 3));
    }
    asked.inner = asked.avoid.grow(-1);
    o.places(&Navigator.path(&now, &asked));
}

fn way_out(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let now = day.now();
    let from = place(day, i);
    let her = other(day, i, from);
    let beyond = i.between(0.0, 500.0);
    let mover = mover(i);
    let mut avoid = CellRect::default();
    if i.yes() {
        let corner = now.world_to_tile(from) - i.cell(0, 8);
        avoid = CellRect::at(corner, i.cell(2, 16));
    }
    o.places(&Navigator.way_out(&now, from, her, beyond, mover, avoid));
}

fn trim(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let from = place(day, i);
    let mut route = vec![from];
    route.extend(chain(day, i, from, 5));
    let mover = mover(i);
    o.places(&Navigator.trim(&day.now(), &route, mover));
    o.yes(Navigator.keeps_whole(&day.now(), &route, mover));
}

fn reaches(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let from = place(day, i);
    let to = other(day, i, from);
    let mover = mover(i);
    let limit = i.between(0.0, 700.0);
    let avoid = some_cells(day, i, to, 6);
    o.yes(Navigator.reaches(&day.now(), from, to, mover, limit, &avoid));
}

// --------------------------------------------------------------------------------------------- where to start ---

/// Who asks, and the view of the step, which some questions have none of.
fn asker(day: &Day, i: &mut Inputs) -> (StartAsk, SeenGround) {
    let her = day.walk[i.index(day.walk.len())].0;
    let mut drawing = Rect::default();
    if i.whole(0, 4) != 0 {
        let wide = i.between(8.0, 200.0);
        let tall = i.between(8.0, 120.0);
        drawing = Rect::new(-wide * 0.5, -tall, wide, tall + i.between(0.0, 12.0));
    }
    let mover = mover(i);
    let mut view = SeenGround {
        picture: Rect::default(),
        margin: 0.0,
        covered: None,
    };
    if i.whole(0, 3) != 0 {
        let middle = her + i.offset(-60.0, 60.0);
        let mut half = tuning::VIEW_HALF_EXTENT;
        if i.yes() {
            half *= i.between(0.6, 1.4);
        }
        view.picture = Rect::at(middle - half, half * 2.0);
        view.margin = if i.yes() { i.between(0.0, 40.0) } else { 0.0 };
    }
    let asked = StartAsk {
        her,
        drawing,
        mover: Some(mover),
        in_sight: false,
    };
    (asked, view)
}

/// A place to ask a rule of: about her, or anywhere.
fn about(day: &Day, i: &mut Inputs, her: Vec2) -> Vec2 {
    if i.whole(0, 3) == 0 {
        return place(day, i);
    }
    let x = i.between(-560.0, 560.0);
    her + Vec2::new(x, i.between(-420.0, 420.0))
}

fn siting(day: &Day) -> SpawnSiting {
    SpawnSiting::new(day.region.clone())
}

fn allows(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    let siting = siting(day);
    for _ in 0..4 {
        let at = about(day, i, asked.her);
        for rule in RULES {
            o.yes(siting.allows(sight, &[rule], &asked, at));
        }
    }
}

fn open_where_legal(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    let siting = siting(day);
    for _ in 0..8 {
        let at = place(day, i);
        let tile = now.world_to_tile(at);
        if siting.allows(sight, &[StartRule::LegalGround], &asked, at) {
            o.yes(siting.is_open_where_legal(sight, &asked, tile));
        }
    }
}

/// Along an axis, or a way that both languages make the same: no angle is taken.
fn a_way(i: &mut Inputs) -> Vec2 {
    match i.whole(0, 5) {
        0 => Vec2::RIGHT,
        1 => Vec2::LEFT,
        2 => Vec2::UP,
        3 => Vec2::DOWN,
        _ => i.offset(-1.0, 1.0).normalized(),
    }
}

fn comes_to_her(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    let siting = siting(day);
    for _ in 0..4 {
        let at = about(day, i, asked.her);
        let mut way = a_way(i);
        if i.yes() {
            way = (asked.her - at).normalized();
        }
        o.yes(siting.comes_to_her(sight, &asked, at, way));
    }
}

fn start(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    let bearings: Vec<Vec2> = (0..i.whole(1, 5)).map(|_| a_way(i)).collect();
    let may_walk_round = i.yes();
    let found = siting(day).start_out_of_sight(sight, &asked, &bearings, may_walk_round);
    o.yes(found.is_some());
    if let Some(found) = found {
        o.place(found.at);
        o.yes(found.clear);
        o.yes(found.beside);
        o.yes(found.across);
    }
}

fn across(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    o.place(siting(day).across_the_street(sight, &asked));
}

fn just_out(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let (asked, view) = asker(day, i);
    let now = day.now();
    let sight = Sight {
        world: &now,
        view: &view,
    };
    let way = a_way(i);
    o.place(siting(day).just_out_of_sight(sight, asked.drawing, asked.her, way));
}

// ---------------------------------------------------------------------------------------------- swept walks ---

/// A goal as it is drawn: its number, where it stands, how far a touch counts, and the beat it paces.
#[derive(Clone)]
struct Goal {
    number: u32,
    at: Vec2,
    reach: f64,
    beat: Vec<Vec2>,
}

impl Goal {
    fn swept(&self, now: &CityNow<'_>) -> (u32, Vec<Cell>) {
        goal_of(now, self.number, self.at, self.reach, &self.beat)
    }
}

fn goals(day: &Day, i: &mut Inputs) -> Vec<Goal> {
    (0..i.whole(1, 4) as u32)
        .map(|n| {
            let at = place(day, i);
            let reach = i.between(0.0, 64.0);
            let mut beat = Vec::new();
            if i.whole(0, 2) == 0 {
                beat.push(at);
                for _ in 0..i.whole(1, 3) {
                    let x = i.between(-200.0, 200.0);
                    let last = beat[beat.len() - 1];
                    beat.push(
                        last + if i.yes() {
                            Vec2::new(x, 0.0)
                        } else {
                            Vec2::new(0.0, x)
                        },
                    );
                }
            }
            Goal {
                number: 7 * n + 3,
                at,
                reach,
                beat,
            }
        })
        .collect()
}

fn read_a_field(day: &Day, i: &mut Inputs, o: &mut Answers, walk: &SweptWalk) {
    for _ in 0..TILES_READ {
        let at = place(day, i);
        let tile = day.now().world_to_tile(at);
        o.whole(walk.length_at(tile).map_or(-1, i64::from));
        o.whole(walk.nearest_at(tile).map_or(-1, i64::from));
    }
}

fn sweep(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let goals = goals(day, i);
    let now = day.now();
    let swept: Vec<_> = goals.iter().map(|goal| goal.swept(&now)).collect();
    let mut walk = SweptWalk::default();
    walk.sweep(&now, &swept);
    for _ in 0..3 {
        let budget = i.whole(1, 3000) as u32;
        o.whole(i64::from(walk.advance(&now, budget)));
        o.yes(walk.is_done());
        read_a_field(day, i, o, &walk);
    }
    while !walk.is_done() {
        o.whole(i64::from(walk.advance(&now, 5000)));
    }
    read_a_field(day, i, o, &walk);
    let mut others = goals;
    others.reverse();
    let kind = i.whole(0, 2);
    if kind == 1 {
        others[0].at += i.offset(-64.0, 64.0);
    }
    if kind == 2 && others.len() > 1 {
        others.pop();
    }
    let others: Vec<_> = others.iter().map(|goal| goal.swept(&now)).collect();
    // A sweep of the same goals is kept, and stays done; any other begins again.
    walk.sweep(&now, &others);
    o.yes(walk.is_done());
}

fn digest(o: &mut Answers, field: &[i32]) {
    let (mut sum, mut weighed, mut reached) = (0i64, 0i64, 0i64);
    for &steps in field {
        sum += i64::from(steps);
        weighed = (weighed * 31 + i64::from(steps) + 3) & 0x7fff_ffff;
        reached += i64::from(steps >= 0);
    }
    o.whole(sum);
    o.whole(weighed);
    o.whole(reached);
}

/// A walk field from the door, repaired for more shut ground, beside the field made anew: each kind of repair in turn.
fn repair(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let now = day.now();
    let width = now.size_in_tiles().x as usize;
    let home = now.world_to_tile(day.map.doorstep_world_position());
    let drawn: Vec<Cell> = (0..i.whole(0, 60))
        .map(|_| now.world_to_tile(place(day, i)))
        .collect();
    let blocked: OrderedSet<Cell> = drawn.into_iter().filter(|&tile| tile != home).collect();
    let field = now.walk_field(home, &blocked);
    let reached: Vec<usize> = (0..field.len()).filter(|&at| field[at] > 0).collect();
    let tile_of = |at: usize| Cell::new((at % width) as i32, (at / width) as i32);
    for kind in 0..6 {
        let mut shut = Vec::new();
        match kind {
            0 => {
                let at = reached[i.whole(0, (reached.len() as i64 - 1).min(40)) as usize];
                for d in -6..=6 {
                    let step = if i.yes() {
                        Cell::new(d, 0)
                    } else {
                        Cell::new(0, d)
                    };
                    shut.push(tile_of(at) + step);
                }
            }
            1 => {
                for _ in 0..i.whole(1, 8) {
                    shut.push(tile_of(reached[i.index(reached.len())]));
                }
            }
            2 => {
                for _ in 0..i.whole(1, 6) {
                    let at = place(day, i);
                    let tile = now.world_to_tile(at);
                    if now.in_bounds(tile) && field[tile.y as usize * width + tile.x as usize] < 0 {
                        shut.push(tile);
                    }
                }
            }
            3 => {
                for _ in 0..i.whole(100, 600) {
                    shut.push(tile_of(reached[i.index(reached.len())]));
                }
            }
            4 => {
                let tile = tile_of(reached[i.index(reached.len())]);
                for d in [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN] {
                    shut.push(tile + d);
                }
            }
            _ => shut.push(home),
        }
        let mut indices = Vec::new();
        let mut both = blocked.clone();
        for tile in shut {
            if !now.in_bounds(tile) {
                continue;
            }
            indices.push(tile.y as usize * width + tile.x as usize);
            both.insert(tile);
        }
        let repaired = walk_repair::shut_more(&field, width, &indices);
        o.yes(repaired.is_none());
        if let Some(repaired) = repaired {
            let anew = now.walk_field(home, &both);
            assert!(
                repaired == anew,
                "{}: repair {kind} is not the field made anew",
                day.label
            );
            digest(o, &repaired);
            digest(o, &anew);
        }
    }
}

// -------------------------------------------------------------------------------------------------- a chase ---

/// A chaser after her as she walks, with ground shut on the way and given back.
fn chase(day: &mut Day, i: &mut Inputs, o: &mut Answers) {
    let start = i.index(day.walk.len());
    let mut her = day.walk[start].0;
    let mut mover = Mover::on_foot(9.0);
    if i.whole(0, 3) == 0 {
        mover = Mover::vehicle(16.0);
    }
    let mut at = day.map.doorstep_world_position();
    for _ in 0..40 {
        let far = if i.yes() { 1800.0 } else { 300.0 };
        let there = her + i.offset(-far, far);
        let now = day.now();
        if now.passable(now.world_to_tile(there), mover) {
            at = there;
            break;
        }
    }
    let mut way = ChaseWay::new();
    let mut shut = false;
    let shuts_at = i.whole(20, 120) as usize;
    let pace = i.between(40.0, 190.0);
    let owner = BodyOwner::Cordon(1);
    for step in 0..240 {
        let index = (start + step / 12).min(day.walk.len() - 2);
        let share = (step % 12) as f64 / 12.0;
        her = day.walk[index].0.lerp(day.walk[index + 1].0, share);
        if step == shuts_at {
            shut = true;
            let middle = day.now().world_to_tile((at + her) * 0.5);
            let tiles: Vec<Cell> = (-4..=4)
                .map(|d| {
                    middle
                        + if i.yes() {
                            Cell::new(d, 0)
                        } else {
                            Cell::new(0, d)
                        }
                })
                .collect();
            day.today.obstruct_tiles(owner, &tiles, false);
        }
        if shut && step == shuts_at + 90 {
            shut = false;
            day.today.release_obstruction(owner);
        }
        let now = day.now();
        way.keep_fresh(&now, mover, her, at);
        let tiles_from = match way.tiles_from(&now, mover, at) {
            Some(tiles) => i64::from(tiles),
            None if way.knows_the_way(&now, at) => -1,
            None => -2,
        };
        let straight_tiles = way.tiles_straight_from(at);
        let straight = (her - at).normalized();
        let heading = way.toward(&now, mover, at, her, straight);
        at += Navigator::part_of_the_step(&now, at, heading * (pace / 30.0), mover);
        if step % 4 == 0 {
            o.whole(tiles_from);
            o.whole(i64::from(straight_tiles));
            o.place(heading);
            o.place(at);
        }
        if step % 60 == 30 {
            o.places(&way.way_from(&now, mover, at));
        }
    }
    if shut {
        day.today.release_obstruction(owner);
    }
}

// --------------------------------------------------------------------------------- the way past her in a city ---

/// Cars on the streets she walks by and a crosswalk of hers there, as she walks on.
fn her_ways(day: &Day, i: &mut Inputs, o: &mut Answers) {
    let now = day.now();
    let (her, going) = day.walk[i.index(day.walk.len())];
    let mut faces = Vec2::DOWN;
    if going != Vec2::ZERO {
        faces = going.normalized();
    }
    let ground = HerGround::with_stroller(
        her,
        her + faces * tuning::PLAYER_BODY_RADIUS,
        drawn::PRAM_RADIUS,
    );
    let tile = now.world_to_tile(her);
    let mut zebra = None;
    for ring in 0..12 {
        for dy in -ring..=ring {
            for dx in -ring..=ring {
                let near = tile + Cell::new(dx, dy);
                if zebra.is_none() && now.in_bounds(near) && now.tile_at(near) == TileType::Crossing
                {
                    zebra = Some(near);
                }
            }
        }
        if zebra.is_some() {
            break;
        }
    }
    let middle = zebra.map_or(her, |zebra| now.tile_to_world(zebra));
    let runs_up = i.yes();
    let size = Vec2::new(96.0, 64.0);
    let x = i.between(-20.0, 20.0);
    let corner = middle - size * 0.5 + Vec2::new(x, i.between(-20.0, 20.0));
    let ground_rect = Rect::at(
        corner,
        if runs_up {
            size
        } else {
            Vec2::new(size.y(), size.x())
        },
    );
    let steps_out = i.yes();
    let hers_in = [0.0, 0.0, 0.4, f64::INFINITY][i.index(4)];
    let her_on_the_street = HerOnTheStreet {
        ground,
        going,
        crossings: vec![HerCrossing {
            ground: ground_rect,
            road_runs_up: runs_up,
            hers_in,
            wants_to_cross: steps_out || i.yes(),
            steps_out,
        }],
        horn_seconds: 0.0,
    };
    let car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    for _ in 0..8 {
        let heading = [Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::DOWN][i.index(4)];
        let mut way = DrivenWay::new(&car);
        let off = i.between(-70.0, 70.0);
        let back = i.between(-60.0, 360.0);
        let from = middle - heading * back + heading.orthogonal() * off;
        way.goes_straight(from, heading, i.between(80.0, 500.0));
        let answer = WayPastHer.of(
            &way,
            drawn::CAR_BRAKES,
            &her_on_the_street,
            &her_on_the_street.crossings,
        );
        let road = i.between(20.0, 250.0);
        let may_set_off = WayPastHer.may_set_off(&way, &her_on_the_street, road);
        o.number(answer.pace);
        o.number(answer.room);
        o.yes(answer.holds_before_the_junction);
        o.yes(may_set_off);
    }
}
