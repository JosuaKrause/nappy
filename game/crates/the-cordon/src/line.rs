//! The line the tape stands on: the park's ground, half a barrier's depth in, cut into stretches of about a tile in
//! clockwise order from the north-west corner. A side with a wall behind it needs no tape.
//!
//! Replaces the stretches of `src/resistance/park_cordon.gd`.

use base::floats::{ceili, fposmod, maxf, roundi};
use base::{Cell, CellRect, Rect, Vec2, polygons, tuning};
use facts::{Closed, RoadClosure, WorldMap};

/// How deep a taped stretch's body is, across the line.
pub(crate) const TAPE_DEPTH: f64 = 8.0;
/// How far outside the tape the officers walk round it.
pub(crate) const OFFICER_OUTSIDE: f64 = 16.0;

/// One stretch of the edge, from `a` to `b` clockwise.
#[derive(Clone, Debug)]
pub(crate) struct Stretch {
    pub(crate) a: Vec2,
    pub(crate) b: Vec2,
    /// The way out from the side of the park it is on.
    pub(crate) outward: Cell,
    /// Whether its edge opens onto walkable ground at all.
    pub(crate) needed: bool,
    pub(crate) taped: bool,
    /// The edge tiles it stands on, recorded as obstructed once it is taped.
    pub(crate) tiles: Vec<Cell>,
}

impl Stretch {
    pub fn length(&self) -> f64 {
        self.a.distance_to(self.b)
    }

    pub fn across(&self) -> bool {
        self.outward.y != 0
    }

    /// The solid body of its tape, the middle and the size: the whole length of it, `TAPE_DEPTH` across the line.
    pub fn body(&self) -> (Vec2, Vec2) {
        let (feet, length) = (feet_of(self.a, self.b), self.length());
        if self.across() {
            (feet, Vec2::new(length, TAPE_DEPTH))
        } else {
            let up = Vec2::new(0.0, -length * 0.5);
            (feet + up, Vec2::new(TAPE_DEPTH, length))
        }
    }
}

#[derive(Clone, Debug, Default)]
pub(crate) struct Line {
    pub(crate) stretches: Vec<Stretch>,
    /// The rectangle the tape stands on. She is shut in when she is inside it as the last gap is taped.
    pub(crate) rect: Rect,
}

/// Where the tape from `a` to `b` stands, which its body is laid from and its picture sorts by: the middle of one across the
/// screen, the nearer end of one that goes up it.
pub(crate) fn feet_of(a: Vec2, b: Vec2) -> Vec2 {
    let (far, near) = if a.y() > b.y() { (b, a) } else { (a, b) };
    if (near.y() - far.y()).abs() > (near.x() - far.x()).abs() {
        near
    } else {
        Vec2::new(
            far.x() + (near.x() - far.x()) * 0.5,
            far.y() + (near.y() - far.y()) * 0.5,
        )
    }
}

/// Where an officer stands beside a point of the line: out from it, off the park.
pub(crate) fn outside(point: Vec2, outward: Cell) -> Vec2 {
    point + outward.to_vec2() * OFFICER_OUTSIDE
}

/// The nearest tile of `rect` to `tile`.
pub(crate) fn into(rect: CellRect, mut tile: Cell) -> Cell {
    let end = rect.end();
    tile.x = tile.x.max(rect.position.x).min(end.x - 1);
    tile.y = tile.y.max(rect.position.y).min(end.y - 1);
    tile
}

impl Line {
    /// The line round `tiles`, which cover `area` in px; `runs` are the park's own ways in
    /// ([`RoadClosure::fence`]), which say which stretches need tape.
    pub fn cut(world: &dyn WorldMap, tiles: CellRect, area: Rect, runs: &[RoadClosure]) -> Self {
        let rect = area.grow(-(tuning::CLOSURE_BARRIER_DEPTH * 0.5));
        let end = rect.end();
        let corners = [
            rect.position,
            Vec2::new(end.x(), rect.position.y()),
            end,
            Vec2::new(rect.position.x(), end.y()),
        ];
        let outs = [Cell::UP, Cell::RIGHT, Cell::DOWN, Cell::LEFT];
        let mut stretches = Vec::new();
        for side in 0..4 {
            let (from, to) = (corners[side], corners[(side + 1) % 4]);
            let pieces = roundi(from.distance_to(to) / tuning::TILE_SIZE as f64).max(1);
            for i in 0..pieces {
                let mut stretch = Stretch {
                    a: from.lerp(to, i as f64 / pieces as f64),
                    b: from.lerp(to, (i + 1) as f64 / pieces as f64),
                    outward: outs[side],
                    needed: false,
                    taped: false,
                    tiles: Vec::new(),
                };
                stretch.tiles = edge_tiles(world, tiles, &stretch);
                stretch.needed = runs.iter().any(|run| {
                    matches!(run.closed(), Closed::Park(side) if side.outward() == stretch.outward)
                        && stretch.tiles.iter().any(|tile| run.covers_tile(*tile))
                });
                stretches.push(stretch);
            }
        }
        Self { stretches, rect }
    }

    pub fn perimeter(&self) -> f64 {
        self.stretches
            .iter()
            .fold(0.0, |total, stretch| total + stretch.length())
    }

    /// The distance clockwise round the line, from the north-west corner, of the point of it nearest `point`.
    pub fn along(&self, point: Vec2) -> f64 {
        let (mut best, mut nearest, mut walked) = (0.0, f64::INFINITY, 0.0);
        for stretch in &self.stretches {
            let on = polygons::closest_on_segment(point, stretch.a, stretch.b);
            let distance = on.distance_to(point);
            if distance < nearest {
                nearest = distance;
                best = walked + stretch.a.distance_to(on);
            }
            walked += stretch.length();
        }
        best
    }

    /// The index of the stretch whose `a` is nearest the distance `s` round the line.
    pub fn boundary_at(&self, s: f64) -> usize {
        let perimeter = self.perimeter();
        let (mut best, mut nearest, mut walked) = (0, f64::INFINITY, 0.0);
        for (i, stretch) in self.stretches.iter().enumerate() {
            let difference =
                (fposmod(walked - s + perimeter * 0.5, perimeter) - perimeter * 0.5).abs();
            if difference < nearest {
                nearest = difference;
                best = i;
            }
            walked += stretch.length();
        }
        best
    }

    fn before(&self, k: usize) -> usize {
        (k + self.stretches.len() - 1) % self.stretches.len()
    }

    /// Whether the gap at stretch `k` is two stretches wide: the one before it needs tape on the same side.
    fn is_two_wide(&self, k: usize) -> bool {
        let before = self.before(k);
        let other = &self.stretches[before];
        other.needed && other.outward == self.stretches[k].outward && before != k
    }

    /// The stretches a gap at stretch `k` is.
    pub fn gap_of(&self, k: usize) -> Vec<usize> {
        if self.is_two_wide(k) {
            vec![k, self.before(k)]
        } else {
            vec![k]
        }
    }

    /// Where the gap at stretch `k` is: the boundary between its two stretches, or the middle of its one.
    pub fn gap_point(&self, k: usize) -> Vec2 {
        let stretch = &self.stretches[k];
        if self.is_two_wide(k) {
            stretch.a
        } else {
            (stretch.a + stretch.b) * 0.5
        }
    }

    /// The stretches that may be the last gap, nearest `her` first, level ones in the line's own order.
    pub fn candidates_nearest_first(&self, her: Vec2) -> Vec<usize> {
        let mut found: Vec<(usize, f64)> = (0..self.stretches.len())
            .filter(|&k| self.stretches[k].needed)
            .map(|k| (k, her.distance_to(self.gap_point(k))))
            .collect();
        base::sort::sort_custom(
            &mut found,
            |a, b| {
                if a.1 == b.1 { a.0 < b.0 } else { a.1 < b.1 }
            },
        );
        found.into_iter().map(|(k, _)| k).collect()
    }

    pub fn needed_count(&self) -> usize {
        self.stretches.iter().filter(|s| s.needed).count()
    }

    pub fn every_needed_is_taped(&self) -> bool {
        self.stretches.iter().all(|s| !s.needed || s.taped)
    }
}

/// The tiles of the park's edge row a stretch stands over.
fn edge_tiles(world: &dyn WorldMap, rect: CellRect, stretch: &Stretch) -> Vec<Cell> {
    let mut found = Vec::new();
    let half = tuning::TILE_SIZE as f64 * 0.5;
    let steps = ceili(maxf(stretch.length() / half, 0.0)).max(1);
    for i in 0..=steps {
        let place = stretch.a.lerp(stretch.b, i as f64 / steps as f64);
        let tile = into(rect, world.world_to_tile(place));
        if !found.contains(&tile) {
            found.push(tile);
        }
    }
    found
}

#[cfg(test)]
mod tests;
