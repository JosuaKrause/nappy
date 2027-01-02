//! **A place near the mark she has just read**: on the circle round her that her paths reach, drawn from the day's stream
//! and out of her view. The way there is as long as the circle is wide, wherever she reads the mark; where nothing on it
//! takes the task, the nearest place that does.

use super::pick::{self, Wanted};
use super::{Lent, mark};
use base::{Cell, OrderedSet, Rect, TileType, Vec2, tuning, words};
use facts::{WorldMap, mark_reach};
use ports::{AroundHer, SendAsk, StartRule, WayOnFoot};
use rows::EventDef;
use std::rc::Rc;

/// The box round its place that anything a task brings is drawn in: six tiles across and eight up.
const BOX: Rect = Rect::new(
    -3.0 * tuning::TILE_SIZE as f64,
    -4.0 * tuning::TILE_SIZE as f64,
    6.0 * tuning::TILE_SIZE as f64,
    8.0 * tuning::TILE_SIZE as f64,
);

/// The ground a task's thing may be put down on, by the numbers a step names it by.
const GROUND: [TileType; 2] = [TileType::Sidewalk, TileType::Square];

const STEPS: [Cell; 4] = [Cell::LEFT, Cell::RIGHT, Cell::UP, Cell::DOWN];

/// Whether nothing a task brings to `at` would be in her view.
pub(super) fn is_unseen(around: &AroundHer<'_>, at: Vec2) -> bool {
    mark::is_unseen(around, BOX, at)
}

/// Every tile of these types, type by type.
pub(super) fn tiles_of(around: &AroundHer<'_>, types: &[i64]) -> Vec<Cell> {
    let Some(city) = around.on.ground.city() else {
        return Vec::new();
    };
    types
        .iter()
        .flat_map(|&kind| {
            let ground = GROUND.into_iter().find(|ground| *ground as i64 == kind);
            ground.map_or(&[][..], |ground| city.tiles_of_type(ground))
        })
        .copied()
        .collect()
}

/// Draws the ground round her as far as `reach` and what is seen from there, so that a place is judged by what stands on
/// it and not by what has not drawn yet.
pub(super) fn draw_the_ground(reach: f64, lent: &mut Lent<'_, '_, '_>) {
    let ask = SendAsk::TheGroundRound(lent.around.her.place, reach + lent.around.draw.draw_ahead());
    lent.task.sender.ask(ask, lent.around);
}

/// Where her paths end at the circle round her: the first tile of each on it or past it, and those within.
pub(super) struct Circle {
    pub(super) edge: OrderedSet<Cell>,
    pub(super) inside: OrderedSet<Cell>,
}

impl Circle {
    /// Whether her paths reach this tile, inside it or on its edge.
    pub(super) fn has(&self, tile: &Cell) -> bool {
        self.inside.has(tile) || self.edge.has(tile)
    }

    /// The one round where she stands, over ground nothing shuts today. Empty where she stands on no ground.
    pub(super) fn round_her(around: &AroundHer<'_>) -> Self {
        let mut circle = Self {
            edge: OrderedSet::new(),
            inside: OrderedSet::new(),
        };
        let Some(city) = around.on.ground.city() else {
            return circle;
        };
        let start = city.world_to_tile(around.her.place);
        if !city.map.is_walkable(start) {
            return circle;
        }
        let center = city.tile_to_world(start);
        let radius = mark_reach(city.map.lattice());
        circle.inside.insert(start);
        let mut queue = vec![start];
        let mut head = 0;
        while head < queue.len() {
            let tile = queue[head];
            head += 1;
            for step in STEPS {
                let next = tile + step;
                if circle.has(&next) || !city.map.is_walkable(next) || around.reach.is_shut(next) {
                    continue;
                }
                if city.tile_to_world(next).distance_to(center) >= radius {
                    circle.edge.insert(next);
                    continue;
                }
                circle.inside.insert(next);
                queue.push(next);
            }
        }
        circle
    }
}

/// A tile of `candidates` for `row` near the mark at `mark`, which a way of the kind `by` leads to.
pub(super) fn pick_near(
    candidates: &[Cell],
    row: &Rc<EventDef>,
    mark: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<Cell> {
    let radius = mark_reach(lent.around.on.ground.city()?.map.lattice());
    draw_the_ground(radius, lent);
    let around = &mut *lent.around;
    let circle = Circle::round_her(around);
    let near: Vec<Cell> = candidates
        .iter()
        .copied()
        .filter(|tile| {
            circle.edge.has(tile) && is_unseen(around, around.on.ground.tile_to_world(*tile))
        })
        .collect();
    let wanted = Wanted {
        legal: StartRule::LegalGround,
        by,
        while_she_walks: true,
        row: Some(row),
    };
    let drawn = pick::pick_reachable(
        &near,
        wanted,
        lent.chance,
        lent.ways,
        around,
        lent.task.confirms,
    );
    if drawn.is_some() {
        return drawn;
    }
    let nearest = nearest_to_the_mark(candidates, row, mark, by, lent);
    let how_far = nearest.map_or_else(
        || "none".to_owned(),
        |tile| {
            let at = lent.around.on.ground.tile_to_world(tile);
            format!("{}px away", words::fixed(at.distance_to(mark), 0))
        },
    );
    let radius = words::fixed(radius, 0);
    let line = format!(
        "nothing qualifies where a path reaches the {radius}px circle round her; the nearest that does is {how_far}"
    );
    lent.around.trace.note("contact", line);
    nearest
}

/// The tile nearest the mark that takes `row` out of her view and that a way is confirmed to: the nearest first, and only
/// that one's way is asked about.
fn nearest_to_the_mark(
    candidates: &[Cell],
    row: &Rc<EventDef>,
    mark: Vec2,
    by: WayOnFoot,
    lent: &mut Lent<'_, '_, '_>,
) -> Option<Cell> {
    let mut refused = vec![false; candidates.len()];
    loop {
        let around = &mut *lent.around;
        let mut nearest = None;
        let mut nearest_far = f64::INFINITY;
        for (index, &tile) in candidates.iter().enumerate() {
            if refused[index] {
                continue;
            }
            let at = around.on.ground.tile_to_world(tile);
            let far = at.distance_to(mark);
            if far >= nearest_far
                || !mark::is_open(around, &StartRule::CONTACT_GROUND, at)
                || !around.reach.reaches(tile, by)
                || !is_unseen(around, at)
                || pick::stands_in_something(around, row, tile)
            {
                continue;
            }
            nearest = Some(index);
            nearest_far = far;
        }
        let index = nearest?;
        let tile = candidates[index];
        let stands = lent.ways.lead_to(
            tile,
            by,
            &mut |around| mark::nothing_stands_on(around, tile),
            around,
            lent.task.confirms,
        );
        if stands {
            return Some(tile);
        }
        refused[index] = true;
    }
}

#[cfg(test)]
mod tests;
