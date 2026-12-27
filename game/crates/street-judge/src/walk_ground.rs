//! The escape's walk stays open past everything that stands on it.
//!
//! Replaces `src/events/model/walk_ground.gd`. Every street of the walk keeps one sidewalk from junction to junction, and
//! nothing cuts the walk anywhere else: whatever two places on the rim round a candidate were joined without it are joined
//! with it. All is counted as it stands for the whole walk, at the body it has, what it leaves behind and the ground its
//! catch shuts included; what moves is traffic and closes nothing.

use crate::bands::closes_a_sidewalk_band;
use crate::reads::Read;
use base::floats::{ceili, floori, maxf, minf, roundi};
use base::{Cell, Disc, GroundShape, OrderedMap, OrderedSet, Rect, StreetId, Vec2, tuning};
use facts::{BodyStance, CityNow, DayWalk, EventPlan, ShutGround, WorldMap};
use std::rc::Rc;

/// How far apart, in px, the places are that her middle is asked about: a quarter of a tile, so that a gap she fits through
/// has one in it.
const STEP: f64 = 8.0;

/// The side of the squares standing pieces are filed in, in px.
const CHUNK: f64 = 128.0;

/// How far apart the discs that cover a long piece may be, in px.
const DISC_PITCH: f64 = 8.0;

/// One solid piece of something that stands for the whole walk.
#[derive(Clone, Debug)]
struct Held {
    center: Vec2,
    shape: GroundShape,
    axis: Vec2,
    rounding: f64,
    held_within_squared: f64,
}

impl Held {
    fn new(center: Vec2, shape: GroundShape, along: Vec2) -> Self {
        let held = shape.reach() + tuning::PLAYER_BODY_RADIUS;
        Self {
            center,
            axis: along.normalized(),
            rounding: if shape.is_rect() {
                0.0
            } else {
                shape.rounding_radius()
            },
            held_within_squared: held * held,
            shape,
        }
    }

    /// Whether it keeps her middle off `at`.
    fn stops_her_at(&self, at: Vec2) -> bool {
        let offset = at - self.center;
        if offset.length_squared() >= self.held_within_squared {
            return false;
        }
        let across = Vec2::new(-self.axis.y(), self.axis.x());
        let local = Vec2::new(offset.dot(self.axis), offset.dot(across));
        self.shape.distance_to_spine(local) < self.rounding + tuning::PLAYER_BODY_RADIUS
    }

    fn reaches(&self, rect: Rect, margin: f64) -> bool {
        rect.grow(self.shape.reach() + margin)
            .has_point(self.center)
    }

    /// The piece under discs that cover all of it: a long one as a row of them, each grown to cover the gaps between.
    fn discs(&self) -> Vec<Disc> {
        if self.shape.is_segment() {
            let half = self.shape.spine_half_length();
            let along = self.axis * half;
            let count = ceili(half * 2.0 / DISC_PITCH) + 1;
            let gaps = (count - 1) as f64;
            let pitch = half * 2.0 / gaps;
            let grown = Vec2::new(self.shape.rounding_radius(), pitch * 0.5).length();
            return (0..count)
                .map(|index| self.center - along + along * (2.0 * index as f64 / gaps))
                .map(|at| Disc::new(at, grown))
                .collect();
        }
        if self.shape.is_rect() {
            let half = self.shape.rect_half_extents();
            let down = if half.x() >= half.y() {
                self.axis
            } else {
                self.axis.orthogonal()
            };
            let length = maxf(half.x(), half.y());
            let count = ceili(length * 2.0 / DISC_PITCH);
            let each = length * 2.0 / count as f64;
            let radius = Vec2::new(minf(half.x(), half.y()), each * 0.5).length();
            return (0..count)
                .map(|index| self.center + down * (each * (index as f64 + 0.5) - length))
                .map(|at| Disc::new(at, radius))
                .collect();
        }
        vec![Disc::new(self.center, self.shape.rounding_radius())]
    }
}

/// What a byte says of a place her middle may stand: not asked yet, she fits, she does not.
const UNASKED: u8 = 0;
const FITS: u8 = 1;
const DOES_NOT_FIT: u8 = 2;

/// The ground of the walk with everything that stands on it. It only ever gains bodies.
pub(crate) struct WalkGround {
    standing: Vec<Held>,
    chunks: OrderedMap<Cell, Vec<usize>>,
    /// The plans put down already.
    put_down: OrderedSet<u64>,
    fits: Vec<u8>,
    size: Cell,
    /// What the walk has to join whatever stands: where she starts and where it ends.
    ends: Vec<Cell>,
    streets: Vec<StreetId>,
}

/// Places of a grid `size` wide and high round a candidate, by row.
#[derive(Clone, Copy)]
struct Box2 {
    first: Cell,
    size: Cell,
}

impl Box2 {
    fn len(self) -> usize {
        (self.size.x * self.size.y) as usize
    }
    fn index(self, column: i32, row: i32) -> usize {
        (row * self.size.x + column) as usize
    }
}

fn cell_of(at: Vec2, side: f64) -> Cell {
    Cell::new(floori(at.x() / side) as i32, floori(at.y() / side) as i32)
}

impl WalkGround {
    /// The ground with `standing` put down on it, for the walk `walk`.
    pub(crate) fn new(city: CityNow<'_>, standing: &[EventPlan], walk: &DayWalk) -> Self {
        let world = city.world_size();
        let size = Cell::new(
            ceili(world.x() / STEP) as i32 + 1,
            ceili(world.y() / STEP) as i32 + 1,
        );
        let start = Some(walk.start()).filter(|at| *at != Vec2::INF);
        let mut ground = Self {
            standing: Vec::new(),
            chunks: OrderedMap::new(),
            put_down: OrderedSet::new(),
            fits: vec![UNASKED; (size.x * size.y) as usize],
            size,
            ends: start
                .into_iter()
                .chain(walk.ends())
                .map(|at| Cell::new(roundi(at.x() / STEP) as i32, roundi(at.y() / STEP) as i32))
                .collect(),
            streets: walk.streets_on_the_walk().to_vec(),
        };
        for plan in standing {
            ground.put_down(city, plan);
        }
        ground
    }

    pub(crate) fn put_down_once(&mut self, city: CityNow<'_>, read: &Read) {
        if self.put_down.insert(read.number) {
            self.put_down(city, &read.plan);
        }
    }

    fn put_down(&mut self, city: CityNow<'_>, plan: &EventPlan) {
        for held in held_by(city, plan) {
            let reach = held.shape.reach();
            let round = Vec2::new(reach, reach);
            let low = cell_of(held.center - round, CHUNK);
            let high = cell_of(held.center + round, CHUNK);
            for chunk in base::CellRect::at(low, high + Cell::ONE - low).cells() {
                self.chunks
                    .get_or_insert_with(chunk, Vec::new)
                    .push(self.standing.len());
            }
            self.standing.push(held);
        }
    }

    /// Whether the walk stays open with `candidate` standing too.
    pub(crate) fn accepts(&mut self, city: CityNow<'_>, candidate: &EventPlan) -> bool {
        let own = held_by(city, candidate);
        own.is_empty()
            || self.leaves_a_sidewalk_open(city, &own) && self.keeps_the_walk_joined(city, &own)
    }

    fn standing_near(&self, rect: Rect) -> Vec<&Held> {
        let low = cell_of(rect.position, CHUNK);
        let high = cell_of(rect.end(), CHUNK);
        let mut found = OrderedSet::new();
        for chunk in base::CellRect::at(low, high + Cell::ONE - low).cells() {
            for index in self.chunks.get(&chunk).into_iter().flatten() {
                if self.standing[*index].reaches(rect, 0.0) {
                    found.insert(*index);
                }
            }
        }
        found.iter().map(|index| &self.standing[*index]).collect()
    }

    fn leaves_a_sidewalk_open(&self, city: CityNow<'_>, own: &[Held]) -> bool {
        self.streets.iter().all(|key| {
            let Some(street) = city.map.street_network().by_key(*key) else {
                return true;
            };
            let rect = street.tile_rect();
            let ground = city.tile_rect_to_world(rect);
            if !own
                .iter()
                .any(|held| held.reaches(ground, tuning::PLAYER_BODY_RADIUS))
            {
                return true;
            }
            let mut near: Vec<&Held> = own.iter().collect();
            near.extend(self.standing_near(ground.grow(tuning::PLAYER_BODY_RADIUS)));
            let horizontal = street.is_horizontal();
            let bands = city.map.lattice().sidewalk_bands(rect, horizontal);
            bands.into_iter().any(|band| {
                let reach = city
                    .tile_rect_to_world(band)
                    .grow(tuning::PLAYER_BODY_RADIUS);
                let bodies: Vec<ShutGround> = near
                    .iter()
                    .filter(|held| held.reaches(reach, 0.0))
                    .flat_map(|held| held.discs())
                    .filter(|disc| reach.grow(disc.radius()).has_point(disc.middle))
                    .map(|disc| ShutGround::disc(disc.middle, disc.radius()))
                    .collect();
                !closes_a_sidewalk_band(city, band, horizontal, &bodies)
            })
        })
    }

    /// Whether every two places on the rim of the box round the candidate, and an end of the walk inside it, are joined
    /// inside the box as they were without it. The candidate changes nothing outside, so every walk that was there still is.
    fn keeps_the_walk_joined(&mut self, city: CityNow<'_>, own: &[Held]) -> bool {
        let mut low = Vec2::INF;
        let mut high = -Vec2::INF;
        for held in own {
            let reach = held.shape.reach() + tuning::PLAYER_BODY_RADIUS;
            low = low.min(held.center - Vec2::new(reach, reach));
            high = high.max(held.center + Vec2::new(reach, reach));
        }
        let first = cell_of(low, STEP) - Cell::ONE;
        let last = Cell::new(
            ceili(high.x() / STEP) as i32 + 1,
            ceili(high.y() / STEP) as i32 + 1,
        );
        let window = Box2 {
            first,
            size: last - first + Cell::ONE,
        };
        let ground = Rect::at(first.to_vec2() * STEP, (last - first).to_vec2() * STEP);
        let mut held_already = vec![false; window.len()];
        for held in self.standing_near(ground.grow(tuning::PLAYER_BODY_RADIUS)) {
            lay(held, window, &mut held_already);
        }
        let mut held_now = vec![false; window.len()];
        for held in own {
            lay(held, window, &mut held_now);
        }
        let mut before = vec![false; window.len()];
        let mut after = vec![false; window.len()];
        for row in 0..window.size.y {
            for column in 0..window.size.x {
                let index = window.index(column, row);
                if !held_already[index] && self.she_fits(city, first + Cell::new(column, row)) {
                    before[index] = true;
                    after[index] = !held_now[index];
                }
            }
        }
        if before == after {
            return true;
        }
        let mut keys = Vec::new();
        for column in 0..window.size.x {
            keys.extend([
                window.index(column, 0),
                window.index(column, window.size.y - 1),
            ]);
        }
        for row in 1..window.size.y - 1 {
            keys.extend([window.index(0, row), window.index(window.size.x - 1, row)]);
        }
        let inside = base::CellRect::at(Cell::ZERO, window.size);
        let ends = self.ends.iter().map(|end| *end - first);
        keys.extend(
            ends.filter(|end| inside.has_cell(*end))
                .map(|end| window.index(end.x, end.y)),
        );
        let was = pieces_of(&before, window.size.x as usize);
        let now = pieces_of(&after, window.size.x as usize);
        let mut joined: Vec<Option<usize>> = vec![None; window.len()];
        keys.into_iter()
            .filter(|key| before[*key])
            .all(|key| after[key] && *joined[was[key]].get_or_insert(now[key]) == now[key])
    }

    /// Whether the ground lets her middle stand on this place: the tile under it and the four her body reaches are open.
    fn she_fits(&mut self, city: CityNow<'_>, place: Cell) -> bool {
        if !base::CellRect::at(Cell::ZERO, self.size).has_cell(place) {
            return false;
        }
        let index = (place.y * self.size.x + place.x) as usize;
        if self.fits[index] == UNASKED {
            let at = place.to_vec2() * STEP;
            let reach = tuning::PLAYER_BODY_RADIUS - 1.0;
            let (east, south) = (Vec2::new(reach, 0.0), Vec2::new(0.0, reach));
            let is_open = |at: Vec2| {
                let tile = city.world_to_tile(at);
                city.in_bounds(tile) && city.is_walkable(tile) && !city.today.is_closed(tile)
            };
            let fits = [at, at + east, at - east, at + south, at - south]
                .into_iter()
                .all(is_open);
            self.fits[index] = if fits { FITS } else { DOES_NOT_FIT };
        }
        self.fits[index] == FITS
    }
}

/// The ground a plan holds her off for the whole walk: its body, that of what it leaves behind, and the ground its catch
/// shuts where it holds its place, as far as that goes beyond her own body.
fn held_by(city: CityNow<'_>, plan: &EventPlan) -> Vec<Held> {
    let row = plan.row();
    let mut found: Vec<Held> = [Some(Rc::clone(row)), row.left_behind()]
        .into_iter()
        .flatten()
        .filter(|row| !row.moves())
        .flat_map(|row| BodyStance::of(&city, &row, plan.placed_at(), plan.faces()).pieces())
        .map(|piece| Held::new(piece.center(), *piece.ground_shape(), piece.axis()))
        .collect();
    let reach = plan.catch_shuts_within() - tuning::PLAYER_BODY_RADIUS;
    if reach > 0.0 {
        let stands = BodyStance::of_plan(&city, plan).center();
        found.push(Held::new(stands, GroundShape::point(reach), Vec2::RIGHT));
    }
    found
}

/// Marks every place of the window that `held` keeps her middle off.
fn lay(held: &Held, window: Box2, marks: &mut [bool]) {
    let reach = held.shape.reach() + tuning::PLAYER_BODY_RADIUS;
    let low = |at: f64, first: i32| (floori((at - reach) / STEP) as i32 - first).max(0);
    let high = |at: f64, first: i32, count: i32| {
        (ceili((at + reach) / STEP) as i32 - first).min(count - 1)
    };
    let (x, y) = (held.center.x(), held.center.y());
    for row in low(y, window.first.y)..=high(y, window.first.y, window.size.y) {
        for column in low(x, window.first.x)..=high(x, window.first.x, window.size.x) {
            let index = window.index(column, row);
            let at = (window.first + Cell::new(column, row)).to_vec2() * STEP;
            marks[index] = marks[index] || held.stops_her_at(at);
        }
    }
}

/// Which piece of open ground, joined four ways, each place is of; 0 for one that is shut as well as for the first.
fn pieces_of(open: &[bool], width: usize) -> Vec<usize> {
    let mut piece_of: Vec<Option<usize>> = vec![None; open.len()];
    let mut count = 0;
    for start in 0..open.len() {
        if !open[start] || piece_of[start].is_some() {
            continue;
        }
        piece_of[start] = Some(count);
        let mut waiting = vec![start];
        while let Some(at) = waiting.pop() {
            let column = at % width;
            let neighbors = [
                (column + 1 < width).then_some(at + 1),
                (column > 0).then(|| at - 1),
                Some(at + width).filter(|next| *next < open.len()),
                at.checked_sub(width),
            ];
            for next in neighbors.into_iter().flatten() {
                if open[next] && piece_of[next].is_none() {
                    piece_of[next] = Some(count);
                    waiting.push(next);
                }
            }
        }
        count += 1;
    }
    piece_of
        .into_iter()
        .map(Option::unwrap_or_default)
        .collect()
}

#[cfg(test)]
mod tests;
