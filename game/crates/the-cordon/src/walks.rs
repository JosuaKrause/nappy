//! How an officer's walk is laid before he walks it: round the day's bodies and what stands in the park, off the park
//! for who works round it. Every question is asked of a [`Read`], the ground and the picture of one moment.
//!
//! Replaces the laying of walks in `src/resistance/park_cordon.gd`.

use base::floats::ceili;
use base::{Cell, CellRect, Vec2, tuning};
use facts::{CityNow, Mover, WorldMap};
use ports::{InView, PathAsk, Sight, StartAsk, StartRule, WayFinder, WhereToStart};

const TILE: f64 = tuning::TILE_SIZE as f64;
/// How many tiles round a point a walk is laid through looks for ground an officer may stand on.
pub(crate) const STANDING_SEARCH: i32 = 3;
/// The same for the end of a taper's round, off the park, where the first finds none.
pub(crate) const OUTSIDE_SEARCH: i32 = 8;
/// How near the person he walks out an escort's way up to them ends.
const BESIDE: f64 = TILE * 1.5;

/// What walks are laid by: lent for one question's worth of the step.
#[derive(Clone, Copy)]
pub(crate) struct Read<'a> {
    pub world: &'a dyn WorldMap,
    pub city: CityNow<'a>,
    pub ways: &'a dyn WayFinder,
    pub starts: &'a dyn WhereToStart,
    pub view: &'a dyn InView,
    /// What an officer draws, about his feet: nothing of him may be seen to appear or vanish.
    pub drawing: base::Rect,
    /// The park's block.
    pub block: Cell,
}

/// An officer walks as a figure on foot, with no reach ahead of him.
pub(crate) fn officer_walks() -> Mover {
    Mover::on_foot(0.0)
}

pub(crate) fn no_ground() -> CellRect {
    CellRect::default()
}

pub(crate) fn length_of(points: &[Vec2]) -> f64 {
    points
        .windows(2)
        .fold(0.0, |total, leg| total + leg[0].distance_to(leg[1]))
}

/// The length of the walk from `from` down `points`.
pub(crate) fn length_from(from: Vec2, points: &[Vec2]) -> f64 {
    let mut at = from;
    points.iter().fold(0.0, |total, &point| {
        let leg = at.distance_to(point);
        at = point;
        total + leg
    })
}

impl Read<'_> {
    fn ask(&self, her: Vec2, mover: Option<Mover>) -> StartAsk {
        StartAsk {
            her,
            drawing: if mover.is_some() {
                base::Rect::default()
            } else {
                self.drawing
            },
            mover,
            in_sight: false,
        }
    }

    fn sight(&self) -> Sight<'_> {
        Sight {
            world: self.world,
            view: self.view,
        }
    }

    /// Whether any of an officer's figure standing at `feet` would be seen.
    pub fn seen(&self, feet: Vec2) -> bool {
        let asked = self.ask(Vec2::ZERO, None);
        !self
            .starts
            .allows(self.sight(), &[StartRule::DrawingOffTheView], &asked, feet)
    }

    /// Whether `tile` is ground open to an officer.
    pub fn open_to_him(&self, tile: Cell) -> bool {
        let asked = self.ask(Vec2::ZERO, Some(officer_walks()));
        let at = self.world.tile_to_world(tile);
        self.starts
            .allows(self.sight(), &[StartRule::OpenToIt], &asked, at)
    }

    /// Whether an officer may stand on `tile` today, off `avoid`.
    pub fn stands(&self, tile: Cell, avoid: CellRect) -> bool {
        self.open_to_him(tile) && !avoid.has_cell(tile)
    }

    /// `point` where an officer may stand on it, else the middle of the nearest tile within `reach` tiles that he may
    /// stand on, off `avoid`; `point` itself where none is.
    pub fn standing_point(&self, point: Vec2, avoid: CellRect, reach: i32) -> Vec2 {
        let tile = self.world.world_to_tile(point);
        if self.stands(tile, avoid) {
            return point;
        }
        let (mut best, mut nearest) = (point, f64::INFINITY);
        for dy in -reach..=reach {
            for dx in -reach..=reach {
                let near = tile + Cell::new(dx, dy);
                let center = self.world.tile_to_world(near);
                if center.distance_to(point) < nearest && self.stands(near, avoid) {
                    nearest = center.distance_to(point);
                    best = center;
                }
            }
        }
        best
    }

    /// Whether an officer walks the whole straight line.
    fn walks_whole(&self, from: Vec2, to: Vec2) -> bool {
        let leg = to - from;
        self.ways.step(self.world, from, leg, officer_walks()) == leg
    }

    fn path(&self, from: Vec2, to: Vec2, avoid: CellRect, inner: CellRect, near: f64) -> Vec<Vec2> {
        let asked = PathAsk {
            from,
            to,
            mover: officer_walks(),
            avoid,
            inner,
            near,
        };
        self.ways.path(self.world, &asked)
    }

    /// **A walk laid through `points` from `from`**, each leg straight where he walks the whole of it, else the way
    /// round, never entering `avoid` but for its outer ring of tiles where going outside is far longer. A point on
    /// ground he may not stand on gives way to the nearest he may; `settle` false keeps every point, for the rest of a
    /// walk already laid.
    pub fn lay(&self, from: Vec2, points: &[Vec2], avoid: CellRect, settle: bool) -> Vec<Vec2> {
        let inner = if avoid.has_area() {
            avoid.grow(-1)
        } else {
            avoid
        };
        let mut laid = Vec::new();
        let mut at = from;
        for &point in points {
            let mut to = point;
            if settle {
                to = self.standing_point(point, avoid, STANDING_SEARCH);
                if to == point && !self.stands(self.world.world_to_tile(point), avoid) {
                    to = self.standing_point(point, inner, STANDING_SEARCH);
                }
            }
            let mut way = Vec::new();
            if !self.walks_whole(at, to) {
                let cut = if inner == avoid { no_ground() } else { inner };
                way = self.path(at, to, avoid, cut, 0.0);
            }
            if way.is_empty() {
                way.push(to);
            }
            laid.extend(way);
            at = to;
        }
        self.round_what_stands(from, laid)
    }

    /// `points` led round what stands in the park where whoever walks can take that way: who sits gets up to the front
    /// of their bench, and nobody goes through one, nor through a fountain.
    fn round_what_stands(&self, from: Vec2, points: Vec<Vec2>) -> Vec<Vec2> {
        let Some(park) = self.city.map.park_furniture(self.block) else {
            return points;
        };
        let mut led = Vec::new();
        let mut at = from;
        for &point in &points {
            let way = park.way_round_what_stands(at, point);
            let mut is_open = true;
            for number in 0..way.len().saturating_sub(1) {
                let start = if number == 0 { at } else { way[number - 1] };
                is_open = is_open && self.walks_whole(start, way[number]);
            }
            if is_open && way.len() > 1 && self.walks_whole(way[way.len() - 2], point) {
                led.extend(way);
            } else {
                led.push(point);
            }
            at = point;
        }
        led
    }

    /// An escort's way up to his person: straight to beside them where nothing stands between, else the way round to
    /// beside them and on toward them as far as the ground lets him.
    pub fn way_up_to(&self, from: Vec2, to: Vec2) -> Vec<Vec2> {
        let walks = officer_walks();
        let straight = self.ways.trim(self.world, &[from, to], walks);
        if straight.len() > 1 && straight[1].distance_to(to) <= BESIDE {
            return vec![straight[1]];
        }
        let mut way = self.path(from, to, no_ground(), no_ground(), BESIDE);
        if way.last() == Some(&to) {
            return way;
        }
        let last = *way.last().unwrap_or(&from);
        let toward = self.ways.trim(self.world, &[last, to], walks);
        if toward.len() > 1 {
            way.push(toward[1]);
        } else if way.is_empty() {
            way.push(from);
        }
        way
    }

    /// The tiles a walk from `from` down `points` crosses, the one it starts on left out.
    pub fn tiles_along(&self, from: Vec2, points: &[Vec2]) -> Vec<Cell> {
        let mut crossed: Vec<Cell> = Vec::new();
        let start = self.world.world_to_tile(from);
        let mut at = from;
        for &point in points {
            let steps = ceili(at.distance_to(point) / (TILE * 0.25)).max(1);
            for i in 1..=steps {
                let tile = self
                    .world
                    .world_to_tile(at.lerp(point, i as f64 / steps as f64));
                if tile != start && !crossed.contains(&tile) {
                    crossed.push(tile);
                }
            }
            at = point;
        }
        crossed
    }
}

#[cfg(test)]
mod tests;
