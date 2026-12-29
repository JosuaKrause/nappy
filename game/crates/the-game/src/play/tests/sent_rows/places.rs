//! **Where she starts**, found from the map's own ground and never from the through roads, so that a change to those cannot
//! move her: the places of the old suite, by the same sums.

use base::{Cell, StreetLattice, TileType, Vec2};
use facts::{CityNow, Mover, WorldMap};

/// Plain sidewalk tiles she starts from on each axis, in each city.
const PLAIN_EACH_AXIS: usize = 2;
/// Of the streets on past a box that are not a car's and not paved, one in this many is a place she starts before.
const STUB_ONE_IN: usize = 6;
/// How far short of the box past her she stands, before a dead end and toward a field, in tiles.
const BEFORE_THE_BOX: i64 = 2;
/// Streets running on through three boxes, on each axis, in each city.
const FIELDS_EACH_AXIS: usize = 1;
/// How far past the second box past her the lorry stands, along the street, in tiles: past where that box's leg ends by
/// more than the lorry's field, and short of the third box.
const LORRY_PAST: i64 = 7;
/// How far back from a paved box she stands, in tiles: right beside it, and a few tiles back.
const BACK_FROM_THE_BOX: [i64; 2] = [0, 6];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Plain,
    BeforeAPavedBox,
    BeforeAStub,
    BeforeACorner,
    PastAPavedBox,
    TowardAField,
}

/// Her place and heading, what kind of place it is, and where a lorry stands for it.
#[derive(Clone, Copy, Debug)]
pub struct Spot {
    pub her: Vec2,
    pub heading: Vec2,
    pub kind: Kind,
    pub lorry: Option<Vec2>,
}

const OUTS: [Cell; 4] = [
    Cell { x: 0, y: -1 },
    Cell { x: 0, y: 1 },
    Cell { x: -1, y: 0 },
    Cell { x: 1, y: 0 },
];

fn vec(cell: Cell) -> Vec2 {
    Vec2::new(f64::from(cell.x), f64::from(cell.y))
}

fn cell(x: i64, y: i64) -> Cell {
    Cell::new(x as i32, y as i32)
}

struct Ground<'a> {
    city: CityNow<'a>,
    lattice: &'a StreetLattice,
    /// How many junction boxes the lattice has each way.
    boxes: Cell,
}

/// Every place she starts from, of every kind.
pub fn of(city: CityNow<'_>) -> Vec<Spot> {
    let lattice = city.map.lattice();
    let size = city.map.size_in_tiles();
    let before = lattice.streets_before(Cell::new(size.x - 1, size.y - 1));
    let ground = Ground {
        city,
        lattice,
        boxes: Cell::new(before.x + 1, before.y + 1),
    };
    let mut spots = ground.plain();
    spots.extend(ground.before_dead_ends());
    spots.extend(ground.past_paved_boxes());
    spots.extend(ground.toward_fields());
    spots
}

impl Ground<'_> {
    fn sidewalk_at(&self, tile: Cell) -> bool {
        self.city.in_bounds(tile) && self.city.tile_at(tile) == TileType::Sidewalk
    }

    fn plain_sidewalk(&self, tile: Cell) -> bool {
        self.sidewalk_at(tile) && self.city.sidewalk_inward(tile) != Cell::ZERO
    }

    fn plain(&self) -> Vec<Spot> {
        let (mut up, mut across) = (Vec::new(), Vec::new());
        let size = self.city.size_in_tiles();
        for y in 0..size.y {
            for x in 0..size.x {
                let tile = Cell::new(x, y);
                if !self.sidewalk_at(tile) {
                    continue;
                }
                let inward = self.city.sidewalk_inward(tile);
                if inward == Cell::ZERO {
                    continue;
                }
                let vertical = inward.x != 0;
                let outer = self.sidewalk_at(Cell::new(tile.x - inward.x, tile.y - inward.y));
                let by = if outer {
                    self.lattice.sidewalk() as i32
                } else {
                    1
                };
                let road = Cell::new(tile.x - inward.x * by, tile.y - inward.y * by);
                if !self.city.in_bounds(road)
                    || self.city.tile_at(road) != TileType::Road
                    || !self.city.map.is_driveable_at(vertical, road)
                {
                    continue;
                }
                if vertical {
                    up.push(tile);
                } else {
                    across.push(tile);
                }
            }
        }
        let mut spots = Vec::new();
        for (vertical, tiles) in [(true, up), (false, across)] {
            let along = if vertical { Vec2::DOWN } else { Vec2::RIGHT };
            for k in 0..PLAIN_EACH_AXIS {
                let tile = tiles[(k + 1) * tiles.len() / (PLAIN_EACH_AXIS + 1)];
                spots.push(Spot {
                    her: self.city.tile_to_world(tile),
                    heading: if k % 2 == 0 { along } else { -along },
                    kind: Kind::Plain,
                    lorry: None,
                });
            }
        }
        spots
    }

    fn on_the_lattice(&self, junction: Cell) -> bool {
        junction.x >= 0 && junction.y >= 0 && junction.x < self.boxes.x && junction.y < self.boxes.y
    }

    /// Where a car that passes her comes to a dead end on its second leg.
    fn before_dead_ends(&self) -> Vec<Spot> {
        let mut spots = Vec::new();
        let mut stubs = 0;
        for y in 0..self.boxes.y {
            for x in 0..self.boxes.x {
                let junction = Cell::new(x, y);
                for out in OUTS {
                    let next = Cell::new(x + out.x, y + out.y);
                    let first = Cell::new(x - out.x * 2, y - out.y * 2);
                    let behind = Cell::new(x - out.x, y - out.y);
                    if !self.on_the_lattice(next)
                        || !self.on_the_lattice(first)
                        || !self.is_a_cars(first, out)
                        || !self.is_a_cars(behind, out)
                    {
                        continue;
                    }
                    let goes_on = self.is_a_cars(junction, out);
                    let kind = if !goes_on && self.is_paved(next, out) {
                        Kind::BeforeAPavedBox
                    } else if !goes_on {
                        stubs += 1;
                        if stubs % STUB_ONE_IN != 0 {
                            continue;
                        }
                        Kind::BeforeAStub
                    } else if self.ways_out(next) < 2 {
                        Kind::BeforeACorner
                    } else {
                        continue;
                    };
                    if let Some((her, _)) = self.short_of(behind, out, BEFORE_THE_BOX) {
                        spots.push(Spot {
                            her,
                            heading: -vec(out),
                            kind,
                            lorry: None,
                        });
                    }
                }
            }
        }
        spots
    }

    /// Beside a street that runs into a paved junction box, back from it, walking away from it.
    fn past_paved_boxes(&self) -> Vec<Spot> {
        let mut spots = Vec::new();
        let side = self.lattice.sidewalk() as i32 - 1;
        for column in 0..self.boxes.x {
            for row in 0..self.boxes.y {
                let square = self.lattice.box_rect(Cell::new(column, row));
                for out in OUTS {
                    let vertical = out.x == 0;
                    let across = if vertical {
                        Cell::new(1, 0)
                    } else {
                        Cell::new(0, 1)
                    };
                    let rim = if out.x + out.y < 0 {
                        square.position
                    } else {
                        Cell::new(
                            square.position.x + out.x * (square.size.x - 1),
                            square.position.y + out.y * (square.size.y - 1),
                        )
                    };
                    let width = self.lattice.sidewalk() as i32;
                    let edge = Cell::new(rim.x + across.x * width, rim.y + across.y * width);
                    let outside = Cell::new(edge.x + out.x, edge.y + out.y);
                    if !self.city.in_bounds(outside)
                        || self.city.tile_at(outside) != TileType::Road
                        || !self.city.map.is_driveable_at(vertical, outside)
                        || self.city.map.is_driveable_at(vertical, edge)
                    {
                        continue;
                    }
                    for back in BACK_FROM_THE_BOX {
                        let along = back as i32 + 1;
                        let tile = Cell::new(
                            rim.x + across.x * side + out.x * along,
                            rim.y + across.y * side + out.y * along,
                        );
                        if self.plain_sidewalk(tile) {
                            spots.push(Spot {
                                her: self.city.tile_to_world(tile),
                                heading: vec(out),
                                kind: Kind::PastAPavedBox,
                                lorry: None,
                            });
                        }
                    }
                }
            }
        }
        spots
    }

    /// **Streets a car drives on through three boxes past her, with a lethal row beyond the second**: a reversing lorry
    /// stands on the sidewalk across the street from her, past the second box.
    fn toward_fields(&self) -> Vec<Spot> {
        let mut spots = Vec::new();
        for out in [Cell::new(0, 1), Cell::new(1, 0)] {
            let mut found = 0;
            for y in (0..self.boxes.y).rev() {
                for x in (0..self.boxes.x).rev() {
                    if found >= FIELDS_EACH_AXIS {
                        break;
                    }
                    let first = Cell::new(x, y);
                    let at = |k: i32| Cell::new(x + out.x * k, y + out.y * k);
                    let runs_on = self.on_the_lattice(at(-1))
                        && self.on_the_lattice(at(3))
                        && (-1..3).all(|k| self.is_a_cars(at(k), out));
                    if !runs_on {
                        continue;
                    }
                    let Some((her, offset)) = self.short_of(first, out, BEFORE_THE_BOX) else {
                        continue;
                    };
                    let Some(lorry) = self.across_past(at(1), out, offset) else {
                        continue;
                    };
                    spots.push(Spot {
                        her,
                        heading: -vec(out),
                        kind: Kind::TowardAField,
                        lorry: Some(lorry),
                    });
                    found += 1;
                }
            }
        }
        spots
    }

    /// The first sidewalk tile across the street from her, `LORRY_PAST` tiles past junction box `junction` going `out`,
    /// where she stands `offset` across it.
    fn across_past(&self, junction: Cell, out: Cell, offset: i64) -> Option<Vec2> {
        let vertical = out.x == 0;
        let street = self.lattice.streets(vertical);
        let cross = self.lattice.cross_streets(vertical);
        let past = cross.end_of(i64::from(if vertical { junction.y } else { junction.x }))
            + LORRY_PAST
            - 1;
        let corridor = street.start_of(i64::from(if vertical { junction.x } else { junction.y }));
        let far = if offset < self.lattice.sidewalk() {
            [street.width() - 2, street.width() - 1]
        } else {
            [1, 0]
        };
        far.into_iter()
            .map(|offset| {
                if vertical {
                    cell(corridor + offset, past)
                } else {
                    cell(past, corridor + offset)
                }
            })
            .find(|tile| self.sidewalk_at(*tile))
            .map(|tile| self.city.tile_to_world(tile))
    }

    /// Where she stands short of junction box `junction`, coming from the side a car driving `out` comes from, and the
    /// offset of her sidewalk tile across its street.
    fn short_of(&self, junction: Cell, out: Cell, back: i64) -> Option<(Vec2, i64)> {
        let vertical = out.x == 0;
        let street = self.lattice.streets(vertical);
        let cross = self.lattice.cross_streets(vertical);
        let along_index = i64::from(if vertical { junction.y } else { junction.x });
        let forward = (if vertical { out.y } else { out.x }) > 0;
        let near = if forward {
            cross.start_of(along_index)
        } else {
            cross.end_of(along_index) - 1
        };
        let along = if forward { near - back } else { near + back };
        let corridor = street.start_of(i64::from(if vertical { junction.x } else { junction.y }));
        for offset in [1, street.width() - 2, 0, street.width() - 1] {
            let tile = if vertical {
                cell(corridor + offset, along)
            } else {
                cell(along, corridor + offset)
            };
            if self.plain_sidewalk(tile) {
                return Some((self.city.tile_to_world(tile), offset));
            }
        }
        None
    }

    /// Whether the lanes in the middle of junction box `junction`, as a car driving `out` crosses it, are paving.
    fn is_paved(&self, junction: Cell, out: Cell) -> bool {
        let vertical = out.y != 0;
        let street = self.lattice.streets(vertical);
        let cross = self.lattice.cross_streets(vertical);
        let middle = cross.start_of(i64::from(if vertical { junction.y } else { junction.x }))
            + cross.width() / 2;
        street.road_lanes().iter().any(|lane| {
            let across =
                street.start_of(i64::from(if vertical { junction.x } else { junction.y })) + lane;
            let tile = if vertical {
                cell(across, middle)
            } else {
                cell(middle, across)
            };
            self.city.in_bounds(tile) && !self.city.map.is_driveable_at(vertical, tile)
        })
    }

    fn ways_out(&self, junction: Cell) -> usize {
        OUTS.iter()
            .filter(|out| {
                self.on_the_lattice(Cell::new(junction.x + out.x, junction.y + out.y))
                    && self.is_a_cars(junction, **out)
            })
            .count()
    }

    /// Whether the street from the middle of junction box `junction` to the middle of the next one `out` is a car's to
    /// drive: both lanes, every tile, carriageway, no paving, on the map, and ground a vehicle may stand on.
    fn is_a_cars(&self, junction: Cell, out: Cell) -> bool {
        let vertical = out.y != 0;
        let street = self.lattice.streets(vertical);
        let cross = self.lattice.cross_streets(vertical);
        let from = if out.x + out.y > 0 {
            junction
        } else {
            Cell::new(junction.x + out.x, junction.y + out.y)
        };
        let along_index = i64::from(if vertical { from.y } else { from.x });
        let across = street.start_of(i64::from(if vertical { from.x } else { from.y }));
        let vehicle = Mover::vehicle(0.0);
        let first = cross.start_of(along_index) + cross.road_start();
        let last = cross.start_of(along_index + 1) + cross.road_end();
        street.road_lanes().iter().all(|lane| {
            (first..last).all(|along| {
                let tile = if vertical {
                    cell(across + lane, along)
                } else {
                    cell(along, across + lane)
                };
                self.city.in_bounds(tile)
                    && self.city.is_carriageway(tile)
                    && self.city.map.is_driveable_at(vertical, tile)
                    && self.city.passable(tile, vehicle)
            })
        })
    }
}
