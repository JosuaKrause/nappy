//! The edge of a calm area: where it is entered, and the streets and junctions it opens onto.
//!
//! Replaces `src/routes/calm_edge.gd`.

use crate::below::*;
use crate::map::today::tile_as_shown;
use base::sort;

/// The edge of one calm area: the ground outside it that touches it, its ways in and where a route to it ends.
#[derive(Clone, Debug)]
pub struct CalmEdge {
    rect: CellRect,
    frontage: Vec<Cell>,
    cells: Vec<Cell>,
    cell_set: CellSet,
    street_keys: Vec<StreetId>,
    junction_list: Vec<Cell>,
    /// The junctions round the area that a street of the city reaches, those a route can come to, each with the cells
    /// a route that comes to it ends on.
    come_to: OrderedMap<Cell, Vec<Cell>>,
    ways_in: Vec<CalmEntrance>,
    /// Side -> the cells in front of a way in on that side, in the edge's order.
    in_front: OrderedMap<Cell, Vec<Cell>>,
    lattice: StreetLattice,
    route_cells: RouteCells,
}

/// The four steps to a neighbor, in the order the edge's ground is found in.
const NEIGHBOR_OFFSETS: [Cell; 4] = [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN];
/// The sides in the order she would walk round the area, clockwise from the north-west corner.
const ROUND: [Cell; 4] = [Cell::UP, Cell::RIGHT, Cell::DOWN, Cell::LEFT];

impl CalmEdge {
    /// The edge of the calm area whose rect is `rect` on `map`.
    pub fn of(map: &CityMap, rect: CellRect) -> Self {
        let mut edge = Self {
            rect,
            frontage: Vec::new(),
            cells: Vec::new(),
            cell_set: CellSet::new(),
            street_keys: Vec::new(),
            junction_list: Vec::new(),
            come_to: OrderedMap::new(),
            ways_in: Vec::new(),
            in_front: OrderedMap::new(),
            lattice: map.lattice().clone(),
            route_cells: map.route_cells().clone(),
        };
        edge.find_the_ground(map);
        edge.find_the_streets_and_junctions(map);
        edge.find_the_ways_in(map);
        edge.find_the_junctions_a_route_comes_to(map);
        edge
    }

    /// The walkable ground outside the area next to ground of it. What stands on the area's own tile is not asked,
    /// since a side that is shut is a side all the same.
    fn find_the_ground(&mut self, map: &CityMap) {
        let mut seen = CellSet::new();
        for tile in self.rim() {
            if !Tile::is_walkable(tile_as_shown(map, tile)) {
                continue;
            }
            for offset in NEIGHBOR_OFFSETS {
                let neighbor = tile + offset;
                if self.rect.has_cell(neighbor) || seen.has(&neighbor) || !map.is_walkable(neighbor)
                {
                    continue;
                }
                seen.insert(neighbor);
                self.frontage.push(neighbor);
                self.cell_set.insert(self.route_cells.cell_of(neighbor));
            }
        }
        self.cells = self.cell_set.iter().copied().collect();
        self.cells.sort_by_key(|cell| (cell.y, cell.x));
    }

    /// The area's outermost tiles in reading order, each once: no other tile of it has a neighbor outside.
    fn rim(&self) -> Vec<Cell> {
        let mut found = Vec::new();
        let end = self.rect.end();
        for y in self.rect.position.y..end.y {
            let is_a_side = y == self.rect.position.y || y == end.y - 1;
            let step = if is_a_side {
                1
            } else {
                1.max(self.rect.size.x - 1)
            };
            let mut x = self.rect.position.x;
            while x < end.x {
                found.push(Cell::new(x, y));
                x += step;
            }
        }
        found
    }

    /// The streets that hold a cell of the edge and the junctions at their ends, with any junction whose box holds
    /// a cell of the edge (a T on a zone's side), each once, in the edge's cell order.
    fn find_the_streets_and_junctions(&mut self, map: &CityMap) {
        let mut streets = StreetSet::new();
        let mut junctions = CellSet::new();
        for cell in &self.cells {
            for tile in map.rect_tiles(self.route_cells.rect_of(*cell)) {
                let junction = map.lattice().junction_at(tile);
                if junction != Cell::new(-1, -1) && junctions.insert(junction) {
                    self.junction_list.push(junction);
                }
                let Some(segment) = map.street_network().segment_containing(tile) else {
                    continue;
                };
                if !map.has_street(segment.key()) || streets.has(&segment.key()) {
                    continue;
                }
                streets.insert(segment.key());
                self.street_keys.push(segment.key());
                for end in [segment.a(), segment.b()] {
                    if junctions.insert(end) {
                        self.junction_list.push(end);
                    }
                }
            }
        }
    }

    /// The junctions round the area that have a street, whether or not they are of `junction_list`, and where a
    /// route that comes to each ends: an archway can open straight into the box of a junction no street of the
    /// area leads to. Those from the one the area's north-west tile is counted from to the one past its far corner:
    /// any other is a block or more away, further than a way in reaches.
    fn find_the_junctions_a_route_comes_to(&mut self, map: &CityMap) {
        let first = self.lattice.streets_before(self.rect.position);
        let last = self.lattice.streets_before(self.rect.end()) + Cell::ONE;
        for y in first.y..=last.y {
            for x in first.x..=last.x {
                let junction = Cell::new(x, y);
                let has_a_street = map
                    .street_network()
                    .at_junction(junction)
                    .iter()
                    .any(|street| map.has_street(street.key()));
                if has_a_street {
                    let ends = self.ends_of_a_route_at(junction);
                    self.come_to.insert(junction, ends);
                }
            }
        }
    }

    /// The ways in: each side cut into the stretches she can step in along, and the stretches that meet at a corner
    /// of the area put together.
    fn find_the_ways_in(&mut self, map: &CityMap) {
        let mut round_the_area: Vec<Opening> = Vec::new();
        for side in ROUND {
            let mut on_it = self.openings_of(map, side);
            let in_front = self.cells_in_front_of(&on_it);
            self.in_front.insert(side, in_front);
            if side == Cell::DOWN || side == Cell::LEFT {
                on_it.reverse();
            }
            round_the_area.append(&mut on_it);
        }
        let count = round_the_area.len();
        let mut goes_on = Vec::with_capacity(count);
        for i in 0..count {
            goes_on.push(self.meet_at_a_corner(&mut round_the_area, i, (i + 1) % count));
        }
        // The walk round starts where one way in ends, so none is cut in two; a way in with no end is the whole
        // edge, and any start will do.
        let first = goes_on
            .iter()
            .position(|goes| !goes)
            .map_or(0, |at| at + 1);
        let mut together = Vec::new();
        for k in 0..count {
            let i = (first + k) % count;
            together.push(round_the_area[i].clone());
            if !goes_on[i] || k == count - 1 {
                self.ways_in.push(CalmEntrance::new(&together));
                together.clear();
            }
        }
        sort::sort_custom(&mut self.ways_in, |a, b| {
            is_read_before(a.first_tile(), b.first_tile())
        });
    }

    /// The stretches of the side `out` faces that she can step in along, from west to east or north to south. Every
    /// side is read whole, corner tiles included: a corner tile is on both of its sides.
    fn openings_of(&self, map: &CityMap, out: Cell) -> Vec<Opening> {
        let mut found = Vec::new();
        let along = Cell::new(out.y.abs(), out.x.abs());
        let side = self.side(out);
        let length = side.size.x.max(side.size.y);
        let mut start = -1;
        for i in 0..=length {
            let tile = side.position + along * i;
            let is_open = i < length && map.is_walkable(tile) && map.is_walkable(tile + out);
            if is_open && start < 0 {
                start = i;
            } else if !is_open && start >= 0 {
                found.push(Opening::new(
                    out,
                    CellRect::at(
                        side.position + along * start,
                        Cell::ONE + along * (i - start - 1),
                    ),
                ));
                start = -1;
            }
        }
        found
    }

    /// The area's own tiles along the side `out` faces.
    fn side(&self, out: Cell) -> CellRect {
        let mut from = self.rect.position;
        if out == Cell::DOWN {
            from.y = self.rect.end().y - 1;
        } else if out == Cell::RIGHT {
            from.x = self.rect.end().x - 1;
        }
        let size = if out.y != 0 {
            Cell::new(self.rect.size.x, 1)
        } else {
            Cell::new(1, self.rect.size.y)
        };
        CellRect::at(from, size)
    }

    /// Whether the opening at `next` goes on round the corner the one at `opening` ends at on a walk clockwise round
    /// the area, and tells both that they turn it: both reach the corner's tile, which is on both sides.
    fn meet_at_a_corner(&self, openings: &mut [Opening], opening: usize, next: usize) -> bool {
        let out = openings[opening].outward;
        let next_side = Cell::new(-out.y, out.x);
        if openings[next].outward != next_side {
            return false;
        }
        let corner = self.side(out).intersection(self.side(next_side)).position;
        if !openings[opening].strip.has_cell(corner) || !openings[next].strip.has_cell(corner) {
            return false;
        }
        openings[opening].turn(true);
        openings[next].turn(false);
        true
    }

    /// The cells she steps in from along `openings`, in the edge's order.
    fn cells_in_front_of(&self, openings: &[Opening]) -> Vec<Cell> {
        let mut wanted = CellSet::new();
        for opening in openings {
            let strip = opening.strip;
            for y in strip.position.y..strip.end().y {
                for x in strip.position.x..strip.end().x {
                    wanted.insert(self.route_cells.cell_of(Cell::new(x, y) + opening.outward));
                }
            }
        }
        self.those_in(&wanted)
    }

    /// The cells of the edge that are in `wanted`, in the edge's order.
    fn those_in(&self, wanted: &CellSet) -> Vec<Cell> {
        self.cells
            .iter()
            .filter(|cell| wanted.has(cell))
            .copied()
            .collect()
    }

    /// The cells of the edge, as cell coordinates, in reading order.
    pub fn cells(&self) -> &[Cell] {
        &self.cells
    }

    /// The tiles of the edge that touch the area, those next to its ground, in the reading order of the area's
    /// tiles they are next to: where a search that walks tiles leaves the area.
    pub fn frontage(&self) -> &[Cell] {
        &self.frontage
    }

    /// The keys of the streets that hold a cell of the edge: for a one-block park the four streets round it, for a
    /// courtyard none, since its archway touches it from inside the block.
    pub fn streets(&self) -> &[StreetId] {
        &self.street_keys
    }

    /// The park's junctions: the junctions at the ends of its streets, and any junction whose box holds a cell of
    /// the edge. A route to the area ends at the first of them it reaches.
    pub fn junctions(&self) -> &[Cell] {
        &self.junction_list
    }

    /// Whether the cell holding `tile` is a cell of the edge.
    pub fn touches(&self, tile: Cell) -> bool {
        self.cell_set.has(&self.route_cells.cell_of(tile))
    }

    /// The ways in, in the reading order of their first tiles: one for an open park, its whole edge.
    pub fn ways_in(&self) -> &[CalmEntrance] {
        &self.ways_in
    }

    /// Where a route to the area that comes to `junction` ends: the cells she steps in from, as cell coordinates in
    /// the edge's order. On each side of the area the junction is on, they are the cells in front of a way in that
    /// lie in or beside the junction's box, so an open park is entered right at the corner; and where a side has
    /// none there, the nearest one along it. None at a junction that is on no side with a way in, and none at one
    /// with no street, as in the middle of a lot that took its streets in.
    pub fn end_cells_at(&self, junction: Cell) -> Vec<Cell> {
        self.come_to.get(&junction).cloned().unwrap_or_default()
    }

    /// `end_cells_at()` for a junction that has a street.
    fn ends_of_a_route_at(&self, junction: Cell) -> Vec<Cell> {
        let around = self.lattice.box_rect(junction);
        let beside = [
            around.grow_individual(1, 0, 1, 0),
            around.grow_individual(0, 1, 0, 1),
        ];
        let mut ends = CellSet::new();
        for side in ROUND {
            let in_front = self
                .in_front
                .get(&side)
                .expect("every side has its cells in front");
            let mut is_at_the_box = false;
            for cell in in_front {
                let rect = self.route_cells.rect_of(*cell);
                if rect.intersects(beside[0]) || rect.intersects(beside[1]) {
                    ends.insert(*cell);
                    is_at_the_box = true;
                }
            }
            if !is_at_the_box && !in_front.is_empty() && self.is_on_the_side(around, side) {
                ends.insert(self.nearest_along(in_front, around, side));
            }
        }
        self.those_in(&ends)
    }

    /// Whether a street along the side `out` faces runs through `around` or ends at it: the box holds a tile of the
    /// line just outside that side, or of its first tile past either end.
    fn is_on_the_side(&self, around: CellRect, out: Cell) -> bool {
        let mut line = self.side(out);
        line.position += out;
        around.intersects(line.grow_individual(
            out.y.abs(),
            out.x.abs(),
            out.y.abs(),
            out.x.abs(),
        ))
    }

    /// The one of `in_front`, never empty, with the shortest walk to it from `around` along the side `out` faces,
    /// the first of two as near.
    fn nearest_along(&self, in_front: &[Cell], around: CellRect, out: Cell) -> Cell {
        let across_the_screen = out.y != 0;
        let along = |cell: Cell| if across_the_screen { cell.x } else { cell.y };
        let mut nearest = in_front[0];
        let mut least = -1;
        for cell in in_front {
            let rect = self.route_cells.rect_of(*cell);
            let walk = (along(rect.position) - along(around.end()))
                .max(along(around.position) - along(rect.end()));
            if least < 0 || walk < least {
                least = walk;
                nearest = *cell;
            }
        }
        nearest
    }

    /// The tile of the area beside `cell`, a cell a route to it ends on, or `(-1, -1)` for a cell that is not
    /// beside it. It is in another cell than `cell`: a court's archway shares one with the court.
    pub fn tile_inside_from(&self, cell: Cell) -> Cell {
        let rect = self.route_cells.rect_of(cell);
        for y in rect.position.y..rect.end().y {
            for x in rect.position.x..rect.end().x {
                for offset in NEIGHBOR_OFFSETS {
                    let neighbor = Cell::new(x, y) + offset;
                    if self.rect.has_cell(neighbor) && self.route_cells.cell_of(neighbor) != cell {
                        return neighbor;
                    }
                }
            }
        }
        Cell::new(-1, -1)
    }
}

/// One straight stretch of a way in along one side of the area: the area's own tiles she steps onto, as a strip one
/// tile deep. Where the way in goes on round a corner of the area, the stretch says at which of its ends.
#[derive(Clone, Debug, PartialEq)]
pub struct Opening {
    outward: Cell,
    strip: CellRect,
    start_turns: bool,
    end_turns: bool,
}

impl Opening {
    /// Goes on round the corner at the end a walk clockwise round the area leaves it by (`leaving`) or comes to it
    /// by.
    fn turn(&mut self, leaving: bool) {
        let clockwise_is_forward = self.outward == Cell::UP || self.outward == Cell::RIGHT;
        if leaving == clockwise_is_forward {
            self.end_turns = true;
        } else {
            self.start_turns = true;
        }
    }

    pub fn new(out: Cell, tiles: CellRect) -> Self {
        Self {
            outward: out,
            strip: tiles,
            start_turns: false,
            end_turns: false,
        }
    }

    /// The step out of the area from it.
    pub fn outward(&self) -> Cell {
        self.outward
    }

    /// The area's own tiles along it, a strip one tile deep.
    pub fn strip(&self) -> CellRect {
        self.strip
    }

    /// Whether the way in goes on round the corner at its west or north end.
    pub fn start_turns_a_corner(&self) -> bool {
        self.start_turns
    }

    /// Whether the way in goes on round the corner at its east or south end.
    pub fn end_turns_a_corner(&self) -> bool {
        self.end_turns
    }
}

/// One way in: the stretches of the area's sides that are one opening, joined round the corners.
#[derive(Clone, Debug, PartialEq)]
pub struct CalmEntrance {
    openings: Vec<Opening>,
}

/// Whether `a` comes before `b` in reading order.
fn is_read_before(a: Cell, b: Cell) -> bool {
    a.y < b.y || (a.y == b.y && a.x < b.x)
}

impl CalmEntrance {
    /// Its first tile in reading order.
    fn first_tile(&self) -> Cell {
        let mut first = self.openings[0].strip.position;
        for opening in &self.openings {
            if is_read_before(opening.strip.position, first) {
                first = opening.strip.position;
            }
        }
        first
    }

    pub fn new(openings: &[Opening]) -> Self {
        Self {
            openings: openings.to_vec(),
        }
    }

    /// Its stretches on the side `out` faces, from west to east or north to south.
    pub fn openings_on(&self, out: Cell) -> Vec<Opening> {
        let mut found: Vec<Opening> = self
            .openings
            .iter()
            .filter(|opening| opening.outward == out)
            .cloned()
            .collect();
        sort::sort_custom(&mut found, |a, b| {
            is_read_before(a.strip.position, b.strip.position)
        });
        found
    }
}

/// Somewhere today can be won: its own ground and the streets it is entered from. The old game's
/// `ClosurePlanner.CalmArea`.
#[derive(Clone, Debug, PartialEq)]
pub struct CalmArea {
    /// The block that anchors it.
    pub block: Cell,
    /// Its tiles: what "reachable" is asked about.
    pub rect: CellRect,
    /// The streets that open onto it.
    pub access: Vec<Segment>,
}

#[cfg(test)]
mod tests;
