//! The day's units, the things a draw fills in one go (a street, a junction box, an alley, a park or a square), and
//! which of them touch.
//!
//! Replaces `src/events/model/day_units.gd` and `src/events/model/placement_unit.gd`.

use base::floats::clampf;
use base::hash::hash_text;
use base::{CellRect, OrderedMap, OrderedSet, Random, Rect, RectBuckets, StreetLattice, Vec2};
use facts::{Location, LocationKind, PlanId};
use ports::{LocationId, UnitId};
use rows::PlacementView;
use rows::placement_ground::Kind;

/// A unit's kind in its name, which enters its rank and its stream: another word moves every draw.
fn kind_name(kind: Kind) -> &'static str {
    match kind {
        Kind::Street => "street",
        Kind::Junction => "junction",
        Kind::Alley => "alley",
        Kind::Open => "open",
    }
}

fn unit_kind(kind: LocationKind) -> Kind {
    match kind {
        LocationKind::Sidewalk | LocationKind::Section => Kind::Street,
        LocationKind::Alley => Kind::Alley,
        LocationKind::Open => Kind::Open,
        LocationKind::Junction => Kind::Junction,
    }
}

/// What a unit drew.
#[derive(Clone, Debug)]
pub(crate) struct Drawn {
    /// The plans by their numbers, in the order drawn, a row handed to her walk among them unplaced and the rows owed
    /// to the director after them.
    pub plans: Vec<PlanId>,
    /// Which of the unit's draws made them: a draw that read the rows of an earlier one, since dropped, is stale.
    pub generation: u32,
}

#[derive(Clone, Debug)]
pub(crate) struct Unit {
    pub kind: Kind,
    pub tiles: CellRect,
    pub bounds: Rect,
    /// A street's sections first, then its sidewalks.
    pub locations: Vec<LocationId>,
    /// Its kind and its tiles, the same on every start of the day.
    pub name: String,
    /// Of two that touch, the lower draws first.
    pub rank: i64,
    /// The most permissive of its locations' views: whose bag it draws from.
    pub view: PlacementView,
    /// What it drew, once it has.
    pub drawn: Option<Drawn>,
    pub stream_seed: i64,
}

impl Unit {
    /// The unit's own stream, anew each time.
    pub(crate) fn stream(&self) -> Random {
        Random::new(self.stream_seed)
    }

    pub(crate) fn draws_before(&self, other: &Unit) -> bool {
        (self.rank, &self.name) < (other.rank, &other.name)
    }

    /// How far `at` is from the unit's ground, 0 within it.
    pub(crate) fn distance_from(&self, at: Vec2) -> f64 {
        let end = self.bounds.end();
        let nearest = Vec2::new(
            clampf(at.x(), self.bounds.position.x(), end.x()),
            clampf(at.y(), self.bounds.position.y(), end.y()),
        );
        at.distance_to(nearest)
    }

    pub(crate) fn is_drawn(&self) -> bool {
        self.drawn.is_some()
    }
}

/// Every unit of the day in the order the day's locations name them, which is what a walk drawn whole is drawn in.
#[derive(Clone, Debug)]
pub(crate) struct Units {
    units: Vec<Unit>,
    /// The units each touches, in the order they draw.
    touching: Vec<Vec<u32>>,
    buckets: RectBuckets,
}

impl Units {
    /// Groups the day's places into units by kind and what each is a part of, and works out which touch which.
    /// `locations` come in the book's order.
    pub(crate) fn of(
        lattice: &StreetLattice,
        locations: &[(LocationId, &Location)],
        day_seed: i64,
    ) -> Self {
        type Key = (Kind, i32, i32);
        let mut grouped: OrderedMap<Key, (CellRect, Vec<(LocationId, PlacementView)>)> =
            OrderedMap::new();
        for (id, location) in locations {
            let kind = unit_kind(location.kind());
            let whole = location.part_of();
            let key = (kind, whole.position.x, whole.position.y);
            grouped
                .get_or_insert_with(key, || (whole, Vec::new()))
                .1
                .push((*id, location.view()));
        }
        let units: Vec<Unit> = grouped
            .iter()
            .map(|((kind, _, _), (tiles, places))| {
                let name = format!(
                    "{}:({}, {}, {}, {})",
                    kind_name(*kind),
                    tiles.position.x,
                    tiles.position.y,
                    tiles.size.x,
                    tiles.size.y
                );
                let view = places
                    .iter()
                    .map(|(_, view)| *view)
                    .min()
                    .unwrap_or(PlacementView::OffTheRoute)
                    .min(PlacementView::OffTheRoute);
                Unit {
                    kind: *kind,
                    tiles: *tiles,
                    bounds: lattice.grid().rect_of(*tiles),
                    locations: places.iter().map(|(id, _)| *id).collect(),
                    rank: hash_text(&format!("{day_seed}:unit-rank:{name}")),
                    stream_seed: hash_text(&format!("{day_seed}:unit:{name}")),
                    name,
                    view,
                    drawn: None,
                }
            })
            .collect();
        let touching = touching(lattice, &units);
        let bounds: Vec<Rect> = units.iter().map(|unit| unit.bounds).collect();
        Self {
            units,
            touching,
            buckets: RectBuckets::new(&bounds),
        }
    }

    pub(crate) fn len(&self) -> u32 {
        u32::try_from(self.units.len()).expect("a day has few units")
    }

    pub(crate) fn unit(&self, id: UnitId) -> &Unit {
        &self.units[id.0 as usize]
    }

    pub(crate) fn unit_mut(&mut self, id: UnitId) -> &mut Unit {
        &mut self.units[id.0 as usize]
    }

    /// The units `id` touches, the one that draws first first.
    pub(crate) fn touching(&self, id: UnitId) -> impl Iterator<Item = UnitId> {
        self.touching[id.0 as usize].iter().map(|at| UnitId(*at))
    }

    /// The undrawn units any part of whose bounds lies within `radius` of `at`, nearest first, a tie by the draw
    /// order.
    pub(crate) fn undrawn_within(&self, at: Vec2, radius: f64) -> Vec<UnitId> {
        let near: Vec<usize> = if radius.is_infinite() {
            (0..self.units.len()).collect()
        } else {
            let corner = Vec2::new(radius, radius);
            self.buckets.near(Rect::at(at - corner, corner * 2.0))
        };
        let mut ranked: Vec<(f64, usize)> = near
            .into_iter()
            .filter(|index| !self.units[*index].is_drawn())
            .map(|index| (self.units[index].distance_from(at), index))
            .filter(|(distance, _)| *distance <= radius)
            .collect();
        ranked.sort_by(|one, two| {
            let (first, second) = (&self.units[one.1], &self.units[two.1]);
            one.0
                .total_cmp(&two.0)
                .then_with(|| (first.rank, &first.name).cmp(&(second.rank, &second.name)))
        });
        ranked
            .into_iter()
            .map(|(_, index)| UnitId(index as u32))
            .collect()
    }
}

/// Which units touch: two that meet one junction box, or border one alley, park or square. A street meets the boxes at
/// its ends and a box itself; a lot's frame is every block it overlaps grown by a street's width, so it meets every box
/// the frame covers, and every unit the frame covers borders it, the lot itself included.
fn touching(lattice: &StreetLattice, units: &[Unit]) -> Vec<Vec<u32>> {
    // A box's junction, or a lot's number, to the units that meet or border it.
    let mut meeting: OrderedMap<(i32, i32), OrderedSet<u32>> = OrderedMap::new();
    let mut bordering: OrderedMap<u32, OrderedSet<u32>> = OrderedMap::new();
    let mut boxes: OrderedMap<(i32, i32), CellRect> = OrderedMap::new();
    for unit in units {
        if unit.kind == Kind::Junction {
            let junction = lattice.junction_at(unit.tiles.position);
            boxes.insert((junction.x, junction.y), unit.tiles);
        }
    }
    let covered = |rect: CellRect| {
        let mut found = Vec::new();
        let across = lattice.across();
        let up = lattice.up();
        let rows = across.index_at(i64::from(rect.position.y))
            ..=across.index_at(i64::from(rect.end().y - 1));
        for y in rows {
            let columns =
                up.index_at(i64::from(rect.position.x))..=up.index_at(i64::from(rect.end().x - 1));
            for x in columns {
                let junction = (x as i32, y as i32);
                if boxes
                    .get(&junction)
                    .is_some_and(|tiles| rect.intersects(*tiles))
                {
                    found.push(junction);
                }
            }
        }
        found
    };
    for (at, unit) in (0u32..).zip(units) {
        match unit.kind {
            Kind::Junction => {
                let junction = lattice.junction_at(unit.tiles.position);
                meeting
                    .get_or_insert_with((junction.x, junction.y), OrderedSet::new)
                    .insert(at);
            }
            Kind::Street => {
                for junction in covered(unit.tiles.grow(1)) {
                    meeting
                        .get_or_insert_with(junction, OrderedSet::new)
                        .insert(at);
                }
            }
            Kind::Alley | Kind::Open => {
                let frame = frame_of(lattice, unit.tiles);
                bordering.get_or_insert_with(at, OrderedSet::new).insert(at);
                for rect in &frame {
                    for junction in covered(*rect) {
                        meeting
                            .get_or_insert_with(junction, OrderedSet::new)
                            .insert(at);
                    }
                }
                for (other, its) in (0u32..).zip(units) {
                    if other != at && frame.iter().any(|rect| rect.intersects(its.tiles)) {
                        bordering
                            .get_or_insert_with(at, OrderedSet::new)
                            .insert(other);
                    }
                }
            }
        }
    }
    let mut touched: Vec<OrderedSet<u32>> = units.iter().map(|_| OrderedSet::new()).collect();
    for group in meeting.values().chain(bordering.values()) {
        for one in group.iter() {
            for other in group.iter() {
                if one != other {
                    touched[*one as usize].insert(*other);
                }
            }
        }
    }
    touched
        .into_iter()
        .map(|set| {
            let mut found: Vec<u32> = set.iter().copied().collect();
            found.sort_by(|one, two| {
                let (first, second) = (&units[*one as usize], &units[*two as usize]);
                (first.rank, &first.name).cmp(&(second.rank, &second.name))
            });
            found
        })
        .collect()
}

/// A lot's frame: every block its tiles overlap, with the streets round it and the boxes at its corners.
fn frame_of(lattice: &StreetLattice, tiles: CellRect) -> Vec<CellRect> {
    let zero = base::Cell::ZERO;
    let first = lattice.block_of(tiles.position).max(zero);
    let last = lattice
        .block_of(tiles.end() - base::Cell::new(1, 1))
        .max(zero);
    let mut frame = Vec::new();
    for by in first.y..=last.y {
        for bx in first.x..=last.x {
            let block = lattice.block_rect(base::Cell::new(bx, by));
            frame.push(lattice.with_the_streets_round(block));
        }
    }
    frame
}

#[cfg(test)]
mod tests;
