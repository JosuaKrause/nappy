//! The streets as a net: which junctions there are, the street between two of them, and how many ways lead from one street to others.
//!
//! Replaces `src/routes/street_network.gd`.

use crate::below::*;

/// Which side of a block a segment runs along.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum BlockSide {
    North,
    South,
    West,
    East,
}

/// The street lattice as a graph: junctions, and the segments of street between them. The tile grid answers "may I
/// stand here". This answers "can I get there, and is there more than one way" — the question a day's closures are
/// validated against. It is a couple of hundred junctions and segments rather than ten thousand tiles, so
/// validating a whole day costs less than a single tile-level flood fill.
#[derive(Clone, Debug)]
pub struct StreetNetwork {
    /// Every street in the lattice, built here once and never written after: the streets, the same streets by key,
    /// and the junction adjacency the traversals below walk.
    segments: Vec<Segment>,
    by_key: OrderedMap<StreetId, usize>,
    /// Junction adjacency, as node -> the neighbor nodes, in the order of the streets that lead to them. The old list
    /// held each street's key beside its node, which no traversal read.
    adjacency: Vec<Vec<usize>>,
    lattice: StreetLattice,
}

impl StreetNetwork {
    /// Junctions per axis: one at each end of every block, so one more than there are blocks.
    pub fn junction_count() -> Cell {
        tuning::CITY_BLOCKS + Cell::ONE
    }

    pub fn in_bounds(junction: Cell) -> bool {
        let count = Self::junction_count();
        junction.x >= 0 && junction.y >= 0 && junction.x < count.x && junction.y < count.y
    }

    /// The network of `lattice`, whose arithmetic says where each street and junction lies.
    pub fn new(lattice: &StreetLattice) -> Self {
        let count = Self::junction_count();
        let mut segments = Vec::new();
        for y in 0..count.y {
            for x in 0..count.x {
                let junction = Cell::new(x, y);
                if x < count.x - 1 {
                    segments.push(Segment::new(lattice, junction, true));
                }
                if y < count.y - 1 {
                    segments.push(Segment::new(lattice, junction, false));
                }
            }
        }
        let mut by_key = OrderedMap::new();
        for (index, segment) in segments.iter().enumerate() {
            by_key.insert(segment.key(), index);
        }
        let mut adjacency = vec![Vec::new(); Self::node_total() as usize];
        for segment in &segments {
            let u = Self::node_of(segment.a) as usize;
            let v = Self::node_of(segment.b) as usize;
            adjacency[u].push(v);
            adjacency[v].push(u);
        }
        Self {
            segments,
            by_key,
            adjacency,
            lattice: lattice.clone(),
        }
    }

    /// Every street in the city, in a fixed order. The lattice's own list: read it, never write it.
    pub fn segments(&self) -> &[Segment] {
        &self.segments
    }

    /// The segment with this key, or null.
    pub fn by_key(&self, key: StreetId) -> Option<&Segment> {
        self.by_key.get(&key).map(|&index| &self.segments[index])
    }

    /// The four streets that meet at a junction — three at an edge, two at a corner.
    pub fn at_junction(&self, junction: Cell) -> Vec<Segment> {
        [
            (junction, false),
            (junction - Cell::RIGHT, false),
            (junction, true),
            (junction - Cell::DOWN, true),
        ]
        .into_iter()
        .filter_map(|(junction, runs_up)| self.by_key(StreetId { junction, runs_up }))
        .copied()
        .collect()
    }

    /// The street running along one side of a block; none at the edge of the city.
    pub fn beside_block(&self, block: Cell, side: BlockSide) -> Option<&Segment> {
        let (junction, runs_up) = match side {
            BlockSide::North => (block, false),
            BlockSide::South => (block + Cell::DOWN, false),
            BlockSide::West => (block, true),
            BlockSide::East => (block + Cell::RIGHT, true),
        };
        self.by_key(StreetId { junction, runs_up })
    }

    /// Every street running along the outside of a rect of blocks, in a fixed order. One block has four and this is
    /// `beside_block` four times over.
    pub fn around_blocks(&self, blocks: CellRect) -> Vec<Segment> {
        let mut found = Vec::new();
        let mut add = |junction: Cell, runs_up: bool| {
            if let Some(segment) = self.by_key(StreetId { junction, runs_up }) {
                found.push(*segment);
            }
        };
        let end = blocks.end();
        for x in blocks.position.x..end.x {
            add(Cell::new(x, blocks.position.y), false);
            add(Cell::new(x, end.y), false);
        }
        for y in blocks.position.y..end.y {
            add(Cell::new(blocks.position.x, y), true);
            add(Cell::new(end.x, y), true);
        }
        found
    }

    /// The street a tile is on, or none when the tile is inside a junction or inside a block. A junction belongs to
    /// no street on purpose: it is where the choice is made.
    pub fn segment_containing(&self, tile: Cell) -> Option<&Segment> {
        let offsets = self.lattice.offsets_at(tile);
        let across_x = offsets.x >= 0;
        let across_y = offsets.y >= 0;
        if across_x == across_y {
            return None; // a junction (both) or a block interior (neither)
        }
        let junction = self.lattice.streets_before(tile);
        self.by_key(StreetId {
            junction,
            runs_up: across_x,
        })
    }

    /// The graph node a junction is, for the traversals below.
    pub fn node_of(junction: Cell) -> i64 {
        i64::from(junction.y) * i64::from(Self::junction_count().x) + i64::from(junction.x)
    }

    pub fn node_total() -> i64 {
        let count = Self::junction_count();
        i64::from(count.x) * i64::from(count.y)
    }

    /// How many distinct routes lead from the doorstep street to a calm area today, counted up to `cap` — asking
    /// for more than the invariant needs is wasted work. Distinct means sharing no street. Two routes may cross at
    /// a junction; if they run down the same street they are one route with a detour in it.
    pub fn route_count(
        &self,
        from: &Segment,
        access: &[Segment],
        closed: &StreetSet,
        cap: i64,
    ) -> i64 {
        if access.is_empty() {
            return 0;
        }
        let total = Self::node_total() as usize + 2;
        let source = total - 2;
        let sink = total - 1;

        // Residual capacities, at from * total + to. A street is one unit in each direction, which is the standard
        // reduction for edge-disjoint paths in an undirected graph: a flow that used both directions of one street
        // cancels to a flow that uses neither, so the value counts streets and not lanes.
        let mut capacity = vec![0_i64; total * total];
        let mut links = self.adjacency.clone();
        links.resize(total, Vec::new());
        for segment in &self.segments {
            if closed.has(&segment.key()) {
                continue;
            }
            let u = Self::node_of(segment.a) as usize;
            let v = Self::node_of(segment.b) as usize;
            capacity[u * total + v] = 1;
            capacity[v * total + u] = 1;
        }
        for junction in [from.a, from.b] {
            let node = Self::node_of(junction) as usize;
            capacity[source * total + node] = 1;
            links[source].push(node);
        }
        for segment in access {
            if closed.has(&segment.key()) {
                continue;
            }
            for junction in [segment.a, segment.b] {
                let node = Self::node_of(junction) as usize;
                if capacity[node * total + sink] > 0 {
                    continue;
                }
                capacity[node * total + sink] = 1;
                links[node].push(sink);
            }
        }

        let mut found = 0;
        while found < cap && augment(&mut capacity, &links, total, source, sink) {
            found += 1;
        }
        found
    }
}

/// One street, from one junction to the next: the frontage of the blocks either side of it. A segment is the unit a
/// closure works in. Closing half a street would be a closure the player cannot see the shape of, and closing a
/// whole corridor would remove a route rather than narrow the choice.
///
/// It is small and is copied. The old one carried the lattice along; here what it asked of it is worked out as it is made.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Segment {
    /// The lower-numbered of the two junctions it joins.
    a: Cell,
    b: Cell,
    horizontal: bool,
    /// The street with the two junction boxes at its ends.
    run: CellRect,
    /// The tiles between its two junctions (`tile_rect()`), asked for tile by tile and worked out once.
    tiles: CellRect,
}

impl Segment {
    /// The lower-numbered of its two junctions: its left or its upper end.
    pub fn a(&self) -> Cell {
        self.a
    }

    /// The other junction.
    pub fn b(&self) -> Cell {
        self.b
    }

    /// Whether it runs across the screen.
    pub fn is_horizontal(&self) -> bool {
        self.horizontal
    }

    /// The street of `lattice` from junction `from` one block on, east where `runs_horizontal` and south where not.
    pub fn new(lattice: &StreetLattice, from: Cell, runs_horizontal: bool) -> Self {
        let b = from
            + if runs_horizontal {
                Cell::RIGHT
            } else {
                Cell::DOWN
            };
        Self {
            a: from,
            b,
            horizontal: runs_horizontal,
            run: lattice.box_rect(from).merge(lattice.box_rect(b)),
            tiles: lattice.street_rect(from, runs_horizontal),
        }
    }

    /// Hashable identity, for the "closed today" set.
    pub fn key(&self) -> StreetId {
        StreetId {
            junction: self.a,
            runs_up: !self.horizontal,
        }
    }

    /// How a street of its direction is laid out across: its width, its sidewalks and its road.
    pub fn section<'a>(&self, lattice: &'a StreetLattice) -> &'a StreetSection {
        lattice.streets(!self.horizontal)
    }

    /// The tiles between the two junctions: one block long, one corridor wide.
    pub fn tile_rect(&self) -> CellRect {
        self.tiles
    }

    /// The street and the two junction boxes at its ends, and nothing past them.
    pub fn run_rect(&self) -> CellRect {
        self.run
    }

    /// The one-tile strip where the street meets the junction at one of its ends. A closure is sealed here rather
    /// than in the middle of the street, so that it is visible from the junction — which is the last moment the
    /// player can still choose another way.
    pub fn mouth_rect(&self, at_a: bool) -> CellRect {
        let rect = self.tiles;
        let end = rect.end();
        if self.horizontal {
            let x = if at_a { rect.position.x } else { end.x - 1 };
            return CellRect::new(x, rect.position.y, 1, rect.size.y);
        }
        let y = if at_a { rect.position.y } else { end.y - 1 };
        CellRect::new(rect.position.x, y, rect.size.x, 1)
    }

    pub fn other_end(&self, junction: Cell) -> Cell {
        if junction == self.a { self.b } else { self.a }
    }

    /// The corner of `junction`'s box where one of the street's sidewalks meets it: 0 west or 1 east, 0 north or 1 south.
    /// `side` is the sidewalk's place in `StreetLattice::sidewalk_bands()`, 0 for the upper or the left one.
    pub fn corner_at(&self, side: i64, junction: Cell) -> Cell {
        let other = self.other_end(junction);
        if self.horizontal {
            Cell::new(i32::from(other.x >= junction.x), side as i32)
        } else {
            Cell::new(side as i32, i32::from(other.y >= junction.y))
        }
    }
}

/// One more unit of flow from `source` to `sink`, or false when there is no way through left. A breadth-first search
/// over `links`, taking only links with capacity left, then one unit moved along the way found.
fn augment(
    capacity: &mut [i64],
    links: &[Vec<usize>],
    total: usize,
    source: usize,
    sink: usize,
) -> bool {
    let mut previous: Vec<Option<usize>> = vec![None; total];
    previous[source] = Some(source);
    let mut queue = vec![source];
    let mut head = 0;
    while head < queue.len() {
        let node = queue[head];
        head += 1;
        if node == sink {
            break;
        }
        for &next in &links[node] {
            if previous[next].is_some() || capacity[node * total + next] <= 0 {
                continue;
            }
            previous[next] = Some(node);
            queue.push(next);
        }
    }
    if previous[sink].is_none() {
        return false;
    }
    let mut at = sink;
    while at != source {
        let before = previous[at].expect("every node on the way found has the one before it");
        capacity[before * total + at] -= 1;
        capacity[at * total + before] += 1;
        at = before;
    }
    true
}

#[cfg(test)]
mod tests;
