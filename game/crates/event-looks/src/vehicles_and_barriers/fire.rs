//! What burns: a house front with smoke over its top floor, a loop in each of its windows, doors and shops and a hole in
//! its roof, the stairs' fire in the escape, and flames where no front stands behind. Replaces
//! `src/events/simulation/views/fire_look.gd` and `building_fire.gd`.

mod smoke;

use crate::common::Stage;
use base::{Cell, Rect, Vec2, angles, floats::ceili, floats::floori, sort};
use paint::{DrawList, Drawn, Layer, Look, Pictures, Shape};
use ports::{EventSeen, FrontParts};
use rows::kit_fire::{self, Flame, Loop, Opening};
use rows::{event_def::Look as Picture, event_pictures, picture_names};

/// How many pictures a second the flames go through.
const PICTURES_A_SECOND: f64 = 10.0;
/// What burns on the roof: how far west of the middle of the front the hole is, how far its picture's foot reaches to
/// each side of it and what room it needs.
const HOLE_ASIDE: f64 = -6.0;
const HOLE_WEST: f64 = 33.0;
const HOLE_EAST: f64 = 31.0;
const HOLE_STEP: f64 = 8.0;
const HOLE_LEAST_WIDTH: f64 = 96.0;
const HOLE_LEAST_ROWS: u32 = 2;
const HOLE_ROW: u32 = 1;
/// From how many windows on one may stand with its fire inside.
const QUIET_FROM: usize = 6;
/// The front's fire is sorted this far before the wall, so that whoever walks along it passes before it.
const BEFORE_THE_WALL: f64 = 1.0;
/// How far over a front's wall its fire may reach, for whether any of it is in view.
const OVER_THE_HEAD: f64 = 200.0;

const ON_THE_STAIRS_PICTURES: i64 = 8;
const ON_THE_STAIRS_BOX: Rect = Rect::new(-89.0, -58.0, 104.0, 179.0);

/// See the module.
#[derive(Clone, Copy, Debug, Default)]
pub struct FireLook;

impl Look<EventSeen> for FireLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        if seen.row.look().picture() != Picture::BurningBuilding {
            return;
        }
        let front = seen.front.as_deref().filter(|_| !seen.row.has_a_body());
        let box_of_it = front.map(box_of_a_front);
        let Some(mut stage) = Stage::reaching(seen, between, pictures, list, box_of_it) else {
            return;
        };
        let stage = &mut stage;
        if seen.row.has_a_body() {
            on_the_stairs(stage);
        } else if let Some(front) = front {
            on_a_front(stage, front);
        } else {
            where_it_stands(stage);
        }
        stage.caret();
    }
}

/// Which picture of the loops shows `age` seconds into the fire.
fn step_at(age: f64) -> i64 {
    floori(age * PICTURES_A_SECOND)
}

/// Roughly what a front's fire covers, from its windows and open wall.
fn box_of_a_front(front: &FrontParts) -> Rect {
    let windows = front.windows.iter().map(|(_, at)| at.x());
    let walls = front.open_wall.iter().map(|(_, to)| *to);
    let east = windows.chain(walls).fold(0.0, f64::max);
    Rect::new(
        front.foot.x() - 64.0,
        front.foot.y() + front.head - OVER_THE_HEAD,
        east + 128.0,
        OVER_THE_HEAD - front.head + 64.0,
    )
}

/// One loop laid at its ground point, its pictures begun `starts_at` steps in.
struct Burning {
    loop_of: Loop,
    at: Vec2,
    starts_at: i64,
}

fn on_a_front(stage: &mut Stage<'_>, front: &FrontParts) {
    let step = step_at(stage.seen.age);
    let feet = front.foot.y() + BEFORE_THE_WALL;
    // The smoke lies behind the flames.
    smoke::lay(stage, front, step);
    for piece in lay_out(front) {
        let first = piece.loop_of.picture(0);
        let (Some(picture), Some(shows)) = (
            stage.pictures.find(&first),
            stage
                .pictures
                .find(&piece.loop_of.picture(step + piece.starts_at)),
        ) else {
            continue;
        };
        let size = stage.pictures.region(picture).size;
        let corner = front.foot + (piece.at - piece.loop_of.ground_point());
        let on = Rect::at(corner, size);
        stage
            .list
            .add(Drawn::new(Layer::Entities, feet, Shape::picture(shows, on)));
    }
    for &(name, at) in &front.standing_out {
        if let Some(picture) = stage.pictures.find(name) {
            let on = Rect::at(front.foot + at.position, at.size);
            stage.list.add(Drawn::new(
                Layer::Entities,
                feet,
                Shape::picture(picture, on),
            ));
        }
    }
}

/// Everything that burns on a front, in the order it is drawn: the roof's hole, the ground floor, the windows from the
/// top floor down and each floor from the east.
fn lay_out(front: &FrontParts) -> Vec<Burning> {
    let hole = hole_in(front);
    let mut pieces = Vec::new();
    if let Some(at) = hole {
        pieces.push(Burning {
            loop_of: kit_fire::roof(),
            at,
            starts_at: 0,
        });
    }
    light_the_ground_floor(front, &mut pieces);
    light_the_windows(front, hole, &mut pieces);
    pieces
}

/// The doors, shops and porch, each begun by how many burn before it.
fn light_the_ground_floor(front: &FrontParts, pieces: &mut Vec<Burning>) {
    let doors = front.entrance.map(|at| (kit_fire::door(), at));
    let shops = front.shops.iter().map(|&at| (kit_fire::shop(), at));
    let porch = front.portico.map(|at| (kit_fire::porch(), at));
    let stone = front
        .stone_entrance
        .map(|(which, at)| (kit_fire::entrance(which), at));
    let all = doors.into_iter().chain(shops).chain(porch).chain(stone);
    for (loop_of, at) in all {
        let starts_at = 3 * pieces.len() as i64;
        pieces.push(Burning {
            loop_of,
            at,
            starts_at,
        });
    }
}

fn light_the_windows(front: &FrontParts, hole: Option<Vec2>, pieces: &mut Vec<Burning>) {
    let mut cells: Vec<(Cell, Vec2)> = front.windows.clone();
    sort::sort_custom(&mut cells, |a, b| {
        if a.0.y != b.0.y {
            a.0.y > b.0.y
        } else {
            a.0.x > b.0.x
        }
    });
    let top = cells.first().map(|(cell, _)| cell.y);
    for &(cell, at) in &cells {
        if front.kept_from_fire.contains(&cell) {
            continue;
        }
        let east = Cell::new(cell.x + 1, cell.y);
        let is_last = !front.windows.iter().any(|(other, _)| *other == east);
        let mut flame = flame_in(cell, is_last, cells.len() >= QUIET_FROM);
        if let (Some(hole), true) = (hole, Some(cell.y) == top) {
            flame = kit_fire::beside_the_hole(flame, hole.x() - at.x());
        }
        let in_stone = front.in_stone.contains(&cell);
        // A ground floor's window has bars, and only one of an upper floor is told tall.
        let which = match (cell.y, in_stone) {
            (0, false) => Opening::Barred,
            (0, true) => Opening::BarredInStone,
            (_, true) => Opening::InStone,
            (_, false) if front.tall.contains(&cell) => Opening::Tall,
            (_, false) => Opening::Plain,
        };
        pieces.push(Burning {
            loop_of: kit_fire::window(which, flame),
            at,
            starts_at: i64::from(3 * cell.x + 2 * cell.y),
        });
    }
}

/// The flame of one window, mixed by its column and floor so that no two neighbors burn alike.
fn flame_in(cell: Cell, is_last: bool, may_be_quiet: bool) -> Flame {
    let (x, y) = (i64::from(cell.x), i64::from(cell.y));
    if may_be_quiet && (2 * x + 2 * y + 3 * x * y) % 6 == 2 {
        return Flame::Inside;
    }
    if is_last {
        return Flame::Small;
    }
    let mixed = (x * 7 + y * 5 + x * x * 3 + x * y * 2) % 11;
    let flames = [Flame::Tall, Flame::Small, Flame::TallToo, Flame::Small];
    let turn = x + 2 * y + i64::from(mixed > 7);
    flames[turn.rem_euclid(4) as usize]
}

/// Where the roof's hole burns: the middle of the widest stretch of open wall, or the nearest place to it that no
/// equipment stands on; none on a front too narrow or too low for it.
fn hole_in(front: &FrontParts) -> Option<Vec2> {
    let mut widest = (0.0, 0.0);
    for &(from, to) in &front.open_wall {
        if to - from > widest.1 - widest.0 {
            widest = (from, to);
        }
    }
    if widest.1 - widest.0 < HOLE_LEAST_WIDTH || front.roof_rows < HOLE_LEAST_ROWS {
        return None;
    }
    let (west, east) = (widest.0 + HOLE_WEST, widest.1 - HOLE_EAST);
    let middle = (widest.0 + widest.1) * 0.5 + HOLE_ASIDE;
    for away in 0..=ceili((east - west) / HOLE_STEP) {
        for side in [-1.0, 1.0] {
            let x = middle + side * away as f64 * HOLE_STEP;
            let fits = x >= west && x <= east;
            if fits && front.roof_is_free(HOLE_ROW, x - HOLE_WEST, x + HOLE_EAST) {
                return Some(Vec2::new(x, front.head - kit_fire::HOLE_OVER_THE_HEAD));
            }
        }
    }
    None
}

/// The stairs' fire, lit by itself whatever the light of the hallway.
fn on_the_stairs(stage: &mut Stage<'_>) {
    let frame = step_at(stage.seen.age).rem_euclid(ON_THE_STAIRS_PICTURES);
    let name = format!("illustrated/escape-rooms/fire_{frame}");
    let tint = picture_names::own_light(stage.list.now().light);
    if let Some(picture) = stage.pictures.find(&name) {
        let lift = Vec2::new(0.0, stage.bob());
        let on = Rect::at(
            stage.at + ON_THE_STAIRS_BOX.position + lift,
            ON_THE_STAIRS_BOX.size,
        );
        stage.add(Shape::picture(picture, on), tint);
    }
}

/// Five flames that flicker on the event's place, as high as it is loud.
fn where_it_stands(stage: &mut Stage<'_>) {
    let strength = stage.seen.intensity.max(0.2);
    for i in 0..5 {
        let offset = (f64::from(i) - 2.0) * 11.0;
        let flicker = 1.0 + 0.25 * angles::sin(stage.seen.age * 9.0 + f64::from(i) * 1.7);
        let height = (34.0 + f64::from(i % 2) * 14.0) * strength * flicker;
        stage.stand(
            event_pictures::FLAME,
            Vec2::new(offset, 0.0),
            Some(Vec2::new(18.0, height)),
            false,
            base::Color::WHITE,
        );
    }
}

#[cfg(test)]
mod tests;
