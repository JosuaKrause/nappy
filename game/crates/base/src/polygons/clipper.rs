//! Two outlines cut against one another, corner for corner as Godot's `Geometry2D` answers.
//!
//! **A port of the part of Clipper2 the old game reaches**: closed outlines, one against one, filled by odd and even,
//! no corner kept that stands in a line. It is a port and not something smaller, since the shade is laid by cutting
//! what an earlier cut left: outlines with dents, of any number of corners, that share sides with one another, where
//! which corner comes first and how a place is rounded reach the next cut.
//!
//! A level line sweeps from the lowest place (the greatest `y`) up. The edges it meets stand from left to right in a
//! chain; the answer's rings begin, grow and close where edges start, cross and end.
//!
//! Ported from Clipper2 1.5.4 (`clipper.engine.cpp`), copyright Angus Johnson 2010-2025, as Godot 4.7 calls it
//! (`core/math/geometry_2d.cpp`), under the Boost Software License 1.0, which stands in `clipper/LICENSE-CLIPPER2.txt`.
//!
//! **Which name here is which there**, for who lays the two side by side or brings a fix over: `Edge` is `Active`,
//! `Low` `LocalMinima`, `Spot` `Point64`, the chain (`left`, `right`) the AEL, `sorted_*` and `next_run` the SEL and
//! `jump`, `in_the_other` `wind_cnt2`, `Ring` `OutRec`, `Corner` `OutPt`. `x_at` is `TopX`, `stands_right_of`
//! `IsValidAelOrder`, `meet` `IntersectEdges`, `part_if_joined` `Split`, `join_to_the_left` `CheckJoinLeft`, `go_on`
//! `UpdateEdgeIntoAEL`, `end_at_the_top` `DoMaxima`, `walk_level` `DoHorizontal`, `find_crossings`
//! `BuildIntersectList`, `begin_ring` and `end_rings` `AddLocalMinPoly` and `AddLocalMaxPoly`, `lay_levels_together`
//! and `sew` `ConvertHorzSegsToJoins` and `ProcessHorzJoins`, `tidy` and `cut_off` `CleanCollinear` and `DoSplitOp`.

mod rings;
mod spot;
#[cfg(test)]
mod tests;

use crate::Vec2;
use rings::{CornerId, RingId, Rings};
use spot::{Spot, closest_on, crossing, off_the_line_squared, turn};
use std::collections::BinaryHeap;

type EdgeId = usize;
type VertexId = usize;

/// What is asked of the two outlines.
#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Cut {
    /// What of the first is not in the second.
    Less,
    /// What both cover.
    Shared,
    /// What either covers.
    Together,
}

/// The answer to `cut`. A hole is a ring that runs the other way.
pub fn cut(cut: Cut, first: &[Vec2], second: &[Vec2]) -> Vec<Vec<Vec2>> {
    let mut sweep = Sweep::new(cut);
    sweep.add(first, false);
    sweep.add(second, true);
    sweep.run()
}

/// A corner of an outline that was handed in.
struct Vertex {
    at: Spot,
    next: VertexId,
    before: VertexId,
    /// Whether the outline turns down again here.
    is_top: bool,
}

/// Where an outline turns up again: two edges start here.
struct Low {
    vertex: VertexId,
    is_second: bool,
}

/// Which neighbor an edge lies upon, while neither draws a ring since both would draw the same line.
#[derive(Clone, Copy, PartialEq, Eq)]
enum Joined {
    No,
    Left,
    Right,
}

/// A side of an outline while the sweep is at its height. It becomes the next side where it ends, up to the outline's
/// next top.
struct Edge {
    bottom: Spot,
    top: Spot,
    /// Where it is at the sweep's height.
    x: i64,
    /// How far `x` goes for each step of `y`; endless, by its sign, for a level one.
    slope: f64,
    /// Whether it follows its outline forward or backward.
    forward: bool,
    vertex_top: VertexId,
    low: usize,
    is_left_of_its_low: bool,
    /// Whether the other outline covers the ground beside it.
    in_the_other: bool,
    ring: Option<RingId>,
    joined: Joined,
    left: Option<EdgeId>,
    right: Option<EdgeId>,
    /// The same chain in the order the edges will have at the next height, and the start of the next run in it.
    sorted_left: Option<EdgeId>,
    sorted_right: Option<EdgeId>,
    next_run: Option<EdgeId>,
}

struct Crossing {
    at: Spot,
    left: EdgeId,
    right: EdgeId,
}

struct Sweep {
    cut: Cut,
    vertices: Vec<Vertex>,
    lows: Vec<Low>,
    next_low: usize,
    edges: Vec<Edge>,
    leftmost: Option<EdgeId>,
    /// The first of `sorted_right`'s chain; between two heights, of the level edges still to be walked.
    sorted_first: Option<EdgeId>,
    heights: BinaryHeap<i64>,
    /// The height the sweep comes from.
    bottom_y: i64,
    crossings: Vec<Crossing>,
    rings: Rings,
    /// Set where the edges contradict one another, which only rounding can bring about: then there is no answer.
    failed: bool,
}

/// The slope of a level edge.
const LEVEL: f64 = f64::MAX;

fn slope(from: Spot, to: Spot) -> f64 {
    let dy = (to.y - from.y) as f64;
    if dy != 0.0 {
        (to.x - from.x) as f64 / dy
    } else if to.x > from.x {
        -LEVEL
    } else {
        LEVEL
    }
}

impl Edge {
    fn is_level(&self) -> bool {
        self.top.y == self.bottom.y
    }

    fn x_at(&self, y: i64) -> i64 {
        if y == self.top.y || self.top.x == self.bottom.x {
            self.top.x
        } else if y == self.bottom.y {
            self.bottom.x
        } else {
            let along = (self.slope * (y - self.bottom.y) as f64).round_ties_even();
            // Far above its top, a side that is nearly level lies beyond every `i64`: only the walk of a level side
            // asks there, of outlines far wider than a city. Clipper2's cast then gives the least one on the machine
            // the recordings are made on, whichever way the side leans, and its sum wraps.
            let along = if along.abs() < i64::MAX as f64 {
                along as i64
            } else {
                i64::MIN
            };
            self.bottom.x.wrapping_add(along)
        }
    }
}

impl Sweep {
    fn new(cut: Cut) -> Self {
        Self {
            cut,
            vertices: Vec::new(),
            lows: Vec::new(),
            next_low: 0,
            edges: Vec::new(),
            leftmost: None,
            sorted_first: None,
            heights: BinaryHeap::new(),
            bottom_y: 0,
            crossings: Vec::new(),
            rings: Rings::default(),
            failed: false,
        }
    }

    /// Takes an outline in and finds its lows and tops. One that lies too far out is left away whole.
    fn add(&mut self, outline: &[Vec2], is_second: bool) {
        let Some(mut spots) = outline
            .iter()
            .map(|place| Spot::of(*place))
            .collect::<Option<Vec<Spot>>>()
        else {
            return;
        };
        spots.dedup();
        if spots.len() < 3 {
            return;
        }
        if spots.last() == spots.first() {
            spots.pop();
        }
        let (start, count) = (self.vertices.len(), spots.len());
        let vertices = spots.iter().enumerate().map(|(nth, at)| Vertex {
            at: *at,
            next: start + (nth + 1) % count,
            before: start + (nth + count - 1) % count,
            is_top: false,
        });
        self.vertices.extend(vertices);
        // Whether the outline goes up where it comes to its first corner.
        let first_y = spots[0].y;
        let Some(other) = spots.iter().rev().find(|spot| spot.y != first_y) else {
            return;
        };
        let went_up_at_first = other.y > first_y;
        let mut goes_up = went_up_at_first;
        for nth in 1..count {
            let (y, last_y) = (spots[nth].y, spots[nth - 1].y);
            if y > last_y && goes_up {
                self.vertices[start + nth - 1].is_top = true;
                goes_up = false;
            } else if y < last_y && !goes_up {
                self.lows.push(Low {
                    vertex: start + nth - 1,
                    is_second,
                });
                goes_up = true;
            }
        }
        if goes_up != went_up_at_first {
            let vertex = start + count - 1;
            if went_up_at_first {
                self.lows.push(Low { vertex, is_second });
            } else {
                self.vertices[vertex].is_top = true;
            }
        }
    }

    fn run(mut self) -> Vec<Vec<Vec2>> {
        let vertices = &self.vertices;
        self.lows.sort_by_key(|low| {
            let at = vertices[low.vertex].at;
            (std::cmp::Reverse(at.y), at.x)
        });
        let heights = self.lows.iter().map(|low| vertices[low.vertex].at.y);
        self.heights.extend(heights);
        let mut height = self.next_height();
        while let Some(y) = height
            && !self.failed
        {
            self.start_edges_at(y);
            self.walk_the_level_edges();
            self.rings.lay_levels_together();
            self.bottom_y = y;
            height = self.next_height();
            if let Some(top) = height {
                self.cross_edges_up_to(top);
                self.end_edges_at(top);
                self.walk_the_level_edges();
            }
        }
        if self.failed {
            return Vec::new();
        }
        self.rings.sew();
        self.rings.outlines()
    }

    fn next_height(&mut self) -> Option<i64> {
        let y = self.heights.pop()?;
        while self.heights.peek() == Some(&y) {
            self.heights.pop();
        }
        Some(y)
    }

    fn low_at(&self, edge: EdgeId) -> Spot {
        self.vertices[self.lows[self.edges[edge].low].vertex].at
    }

    fn is_second(&self, edge: EdgeId) -> bool {
        self.lows[self.edges[edge].low].is_second
    }

    /// The corner of its outline that `edge` goes to after its top.
    fn vertex_after(&self, edge: EdgeId) -> VertexId {
        let edge = &self.edges[edge];
        self.along(edge.vertex_top, edge.forward)
    }

    fn along(&self, vertex: VertexId, forward: bool) -> VertexId {
        let vertex = &self.vertices[vertex];
        if forward { vertex.next } else { vertex.before }
    }

    /// The top of the other edge that started at the same low as `edge`, while neither has gone on.
    fn top_across_the_low(&self, edge: EdgeId) -> Spot {
        let Edge {
            vertex_top,
            forward,
            ..
        } = self.edges[edge];
        self.vertices[self.along(self.along(vertex_top, !forward), !forward)].at
    }

    fn is_at_its_top(&self, edge: EdgeId) -> bool {
        self.vertices[self.edges[edge].vertex_top].is_top
    }

    /// Whether `edge` is the one that grows its ring's front. An edge without a ring grows none.
    fn is_front(&self, edge: EdgeId) -> bool {
        let ring = self.edges[edge].ring;
        ring.is_some_and(|ring| self.rings.grown_by(ring).0 == Some(edge))
    }

    /// Whether the answer ends at `edge`.
    fn bounds_the_answer(&self, edge: EdgeId) -> bool {
        let inside = self.edges[edge].in_the_other;
        match self.cut {
            Cut::Shared => inside,
            Cut::Together => !inside,
            Cut::Less => inside == self.is_second(edge),
        }
    }

    // Edges that start.

    fn start_edges_at(&mut self, y: i64) {
        while let Some(low) = self.lows.get(self.next_low)
            && self.vertices[low.vertex].at.y == y
        {
            let vertex = low.vertex;
            let (mut left, mut right) = (self.new_edge(vertex, false), self.new_edge(vertex, true));
            self.next_low += 1;
            let (one, other) = (&self.edges[left], &self.edges[right]);
            let is_swapped = if one.is_level() {
                one.slope == -LEVEL
            } else if other.is_level() {
                other.slope == LEVEL
            } else {
                one.slope < other.slope
            };
            if is_swapped {
                (left, right) = (right, left);
            }
            self.start_two(left, right);
        }
    }

    fn new_edge(&mut self, vertex: VertexId, forward: bool) -> EdgeId {
        let bottom = self.vertices[vertex].at;
        let vertex_top = self.along(vertex, forward);
        let top = self.vertices[vertex_top].at;
        self.edges.push(Edge {
            bottom,
            top,
            x: bottom.x,
            slope: slope(bottom, top),
            forward,
            vertex_top,
            low: self.next_low,
            is_left_of_its_low: false,
            in_the_other: false,
            ring: None,
            joined: Joined::No,
            left: None,
            right: None,
            sorted_left: None,
            sorted_right: None,
            next_run: None,
        });
        self.edges.len() - 1
    }

    fn start_two(&mut self, left: EdgeId, right: EdgeId) {
        self.edges[left].is_left_of_its_low = true;
        self.place_in_the_chain(left);
        self.edges[left].in_the_other = self.is_in_the_other(left);
        self.edges[right].in_the_other = self.edges[left].in_the_other;
        self.chain(Some(right), self.edges[left].right);
        self.chain(Some(left), Some(right));
        let bottom = self.edges[left].bottom;
        if self.bounds_the_answer(left) {
            self.begin_ring(left, right, bottom, true);
            if !self.edges[left].is_level() {
                self.join_to_the_left(left, bottom, None);
            }
        }
        while let Some(beyond) = self.edges[right].right
            && self.stands_right_of(beyond, right)
        {
            self.meet(right, beyond, bottom);
            self.change_places(right, beyond);
        }
        if self.edges[right].is_level() {
            self.walk_later(right);
        } else {
            self.join_to_the_right(right, bottom, None);
            self.heights.push(self.edges[right].top.y);
        }
        if self.edges[left].is_level() {
            self.walk_later(left);
        } else {
            self.heights.push(self.edges[left].top.y);
        }
    }

    /// Makes `right` the neighbor to the right of `left`; `None` is the chain's end.
    fn chain(&mut self, left: Option<EdgeId>, right: Option<EdgeId>) {
        match left {
            Some(left) => self.edges[left].right = right,
            None => self.leftmost = right,
        }
        if let Some(right) = right {
            self.edges[right].left = left;
        }
    }

    fn place_in_the_chain(&mut self, edge: EdgeId) {
        let mut left = None;
        let mut right = self.leftmost;
        while let Some(resident) = right
            && self.stands_right_of(resident, edge)
        {
            left = right;
            right = self.edges[resident].right;
        }
        // Two that are joined stay side by side.
        if let Some(resident) = left
            && self.edges[resident].joined == Joined::Right
        {
            left = right;
            right = right.and_then(|resident| self.edges[resident].right);
        }
        self.chain(left, Some(edge));
        self.chain(Some(edge), right);
    }

    /// Whether `newcomer`, which starts here, belongs to the right of `resident`.
    fn stands_right_of(&self, resident: EdgeId, newcomer: EdgeId) -> bool {
        let (old, new) = (&self.edges[resident], &self.edges[newcomer]);
        if new.x != old.x {
            return new.x > old.x;
        }
        match turn(old.top, new.bottom, new.top) {
            0 => {}
            way => return way < 0,
        }
        // They run in one line, so the way they turn next decides.
        if !self.is_at_its_top(resident) && old.top.y > new.top.y {
            let after = self.vertices[self.vertex_after(resident)].at;
            return turn(new.bottom, old.top, after) <= 0;
        }
        if !self.is_at_its_top(newcomer) && new.top.y > old.top.y {
            let after = self.vertices[self.vertex_after(newcomer)].at;
            return turn(new.bottom, new.top, after) >= 0;
        }
        let is_left = new.is_left_of_its_low;
        let y = new.bottom.y;
        if old.bottom.y != y || self.low_at(resident).y != y {
            return is_left;
        }
        // Both start here.
        if old.is_left_of_its_low != is_left {
            return is_left;
        }
        let across = self.top_across_the_low(resident);
        if turn(across, old.bottom, old.top) == 0 {
            return true;
        }
        (turn(across, new.bottom, self.top_across_the_low(newcomer)) > 0) == is_left
    }

    /// Whether the other outline covers the ground beside `edge`, counted from the nearest edge of its own outline.
    fn is_in_the_other(&self, edge: EdgeId) -> bool {
        let own = self.is_second(edge);
        let mut before = self.edges[edge].left;
        while let Some(other) = before
            && self.is_second(other) != own
        {
            before = self.edges[other].left;
        }
        let (mut inside, mut at) = match before {
            Some(other) => (self.edges[other].in_the_other, self.edges[other].right),
            None => (false, self.leftmost),
        };
        while let Some(other) = at
            && other != edge
        {
            inside ^= self.is_second(other) != own;
            at = self.edges[other].right;
        }
        inside
    }

    // The answer's rings.

    /// Begins a ring at `at` between two neighbors. `is_new` where the two edges begin there as well.
    fn begin_ring(&mut self, left: EdgeId, right: EdgeId, at: Spot, is_new: bool) {
        let mut before = self.edges[left].left;
        while let Some(other) = before
            && self.edges[other].ring.is_none()
        {
            before = self.edges[other].left;
        }
        let left_is_front = match before {
            Some(other) => self.is_front(other) != is_new,
            None => is_new,
        };
        let (front, back) = if left_is_front {
            (left, right)
        } else {
            (right, left)
        };
        let ring = self.rings.begin(at, front, back);
        self.edges[left].ring = Some(ring);
        self.edges[right].ring = Some(ring);
    }

    fn grow(&mut self, edge: EdgeId, at: Spot) -> Option<CornerId> {
        let is_front = self.is_front(edge);
        self.rings.grow(self.edges[edge].ring?, is_front, at)
    }

    /// The rings of two neighbors end at `at`: one ring is closed, two become one.
    fn end_rings(&mut self, left: EdgeId, right: EdgeId, at: Spot) {
        self.part_if_joined(left, at);
        self.part_if_joined(right, at);
        if self.is_front(left) == self.is_front(right) {
            self.failed = true;
            return;
        }
        let corner = self.grow(left, at);
        let (Some(corner), Some(ring), Some(other)) =
            (corner, self.edges[left].ring, self.edges[right].ring)
        else {
            self.failed = true;
            return;
        };
        if ring == other {
            self.rings.close(ring, corner);
            self.edges[left].ring = None;
            self.edges[right].ring = None;
        } else {
            self.join_rings(left, right);
        }
    }

    /// Makes the rings of `one` and `other` one, which keeps the older's place in the answer.
    fn join_rings(&mut self, one: EdgeId, other: EdgeId) {
        let (Some(ring), Some(gone)) = (self.edges[one].ring, self.edges[other].ring) else {
            return;
        };
        if gone < ring {
            return self.join_rings(other, one);
        }
        let at_the_front = self.is_front(one);
        let grows_on = self.rings.join(ring, gone, at_the_front);
        if let Some(edge) = grows_on {
            self.edges[edge].ring = Some(ring);
        }
        self.edges[one].ring = None;
        self.edges[other].ring = None;
    }

    /// `one` and `other` grow each other's ring from here on.
    fn swap_rings(&mut self, one: EdgeId, other: EdgeId) {
        let (ring, other_ring) = (self.edges[one].ring, self.edges[other].ring);
        if ring == other_ring {
            if let Some(ring) = ring {
                let (front, back) = self.rings.grown_by(ring);
                self.rings.hand_to(ring, back, front);
            }
            return;
        }
        for (ring, from, to) in [(ring, one, other), (other_ring, other, one)] {
            if let Some(ring) = ring {
                let (front, back) = self.rings.grown_by(ring);
                if front == Some(from) {
                    self.rings.hand_to(ring, Some(to), back);
                } else {
                    self.rings.hand_to(ring, front, Some(to));
                }
            }
        }
        self.edges[one].ring = other_ring;
        self.edges[other].ring = ring;
    }

    // Neighbors that lie upon one another.

    /// `edge` and its neighbor stop being joined at `at`, and a ring begins between them.
    fn part_if_joined(&mut self, edge: EdgeId, at: Spot) {
        let (left, right) = match self.edges[edge].joined {
            Joined::No => return,
            Joined::Right => (Some(edge), self.edges[edge].right),
            Joined::Left => (self.edges[edge].left, Some(edge)),
        };
        if let (Some(left), Some(right)) = (left, right) {
            self.edges[left].joined = Joined::No;
            self.edges[right].joined = Joined::No;
            self.begin_ring(left, right, at, true);
        }
    }

    /// Joins `edge` to its left neighbor where the two lie upon one another at `at`. With `reach` the neighbor may lie
    /// so far off, squared; without, both have to be at the same `x`.
    fn join_to_the_left(&mut self, edge: EdgeId, at: Spot, reach: Option<f64>) {
        if let Some(left) = self.edges[edge].left
            && self.lie_together(edge, left, at, reach)
        {
            self.join(left, edge, at);
        }
    }

    fn join_to_the_right(&mut self, edge: EdgeId, at: Spot, reach: Option<f64>) {
        if let Some(right) = self.edges[edge].right
            && self.lie_together(edge, right, at, reach)
        {
            self.join(edge, right, at);
        }
    }

    fn lie_together(&self, edge: EdgeId, neighbor: EdgeId, at: Spot, reach: Option<f64>) -> bool {
        let (edge, neighbor) = (&self.edges[edge], &self.edges[neighbor]);
        let both = [edge, neighbor];
        if both.iter().any(|one| one.ring.is_none() || one.is_level()) {
            return false;
        }
        // Not for the last step or two of an edge.
        if both.iter().any(|one| at.y < one.top.y + 2) && both.iter().any(|one| one.bottom.y > at.y)
        {
            return false;
        }
        let is_near = match reach {
            Some(reach) => off_the_line_squared(at, neighbor.bottom, neighbor.top) <= reach,
            None => edge.x == neighbor.x,
        };
        is_near && turn(edge.top, at, neighbor.top) == 0
    }

    fn join(&mut self, left: EdgeId, right: EdgeId, at: Spot) {
        if self.edges[left].ring == self.edges[right].ring {
            self.end_rings(left, right, at);
        } else {
            self.join_rings(left, right);
        }
        self.edges[left].joined = Joined::Right;
        self.edges[right].joined = Joined::Left;
    }

    // Edges that cross.

    /// What becomes of the rings where `left` crosses `right` at `at`. The two change places afterwards.
    fn meet(&mut self, left: EdgeId, right: EdgeId, at: Spot) {
        self.part_if_joined(left, at);
        self.part_if_joined(right, at);
        let same_outline = self.is_second(left) == self.is_second(right);
        if !same_outline {
            self.edges[left].in_the_other ^= true;
            self.edges[right].in_the_other ^= true;
        }
        match (self.edges[left].ring, self.edges[right].ring) {
            (Some(ring), Some(other)) => {
                if !same_outline {
                    self.end_rings(left, right, at);
                } else if self.is_front(left) || ring == other {
                    self.end_rings(left, right, at);
                    self.begin_ring(left, right, at, false);
                } else {
                    self.grow(left, at);
                    self.grow(right, at);
                    self.swap_rings(left, right);
                }
            }
            (Some(_), None) => {
                self.grow(left, at);
                self.swap_rings(left, right);
            }
            (None, Some(_)) => {
                self.grow(right, at);
                self.swap_rings(left, right);
            }
            (None, None) => {
                if !same_outline || (self.bounds_the_answer(left) && self.bounds_the_answer(right))
                {
                    self.begin_ring(left, right, at, false);
                }
            }
        }
    }

    /// `left` and the neighbor to its right change places in the chain.
    fn change_places(&mut self, left: EdgeId, right: EdgeId) {
        let (before, after) = (self.edges[left].left, self.edges[right].right);
        self.chain(before, Some(right));
        self.chain(Some(right), Some(left));
        self.chain(Some(left), after);
    }

    fn leave_the_chain(&mut self, edge: EdgeId) {
        let Edge { left, right, .. } = self.edges[edge];
        self.chain(left, right);
    }

    fn cross_edges_up_to(&mut self, top: i64) {
        self.find_crossings(top);
        let mut crossings = std::mem::take(&mut self.crossings);
        // Clipper2 leaves the order of two at one place to its library's sort, which keeps it for up to 16 crossings. No
        // cut of the game's cities has more than two between two heights.
        crossings.sort_by_key(|crossing| (std::cmp::Reverse(crossing.at.y), crossing.at.x));
        for nth in 0..crossings.len() {
            // Only neighbors can cross. Where rounding has put another crossing first, the next that can goes ahead.
            let ready = crossings[nth..].iter().position(|crossing| {
                let left = &self.edges[crossing.left];
                left.right == Some(crossing.right) || left.left == Some(crossing.right)
            });
            let Some(ready) = ready else {
                self.failed = true;
                return;
            };
            crossings.swap(nth, nth + ready);
            let Crossing { at, left, right } = crossings[nth];
            self.meet(left, right, at);
            self.change_places(left, right);
            self.edges[left].x = at.x;
            self.edges[right].x = at.x;
            self.join_to_the_left(right, at, Some(0.25));
            self.join_to_the_right(left, at, Some(0.35));
        }
    }

    /// Sorts the edges into their order at `top` by merging runs, and notes each two that change places on the way.
    fn find_crossings(&mut self, top: i64) {
        let mut at = self.leftmost;
        self.sorted_first = at;
        while let Some(edge) = at {
            let edge = &mut self.edges[edge];
            edge.sorted_left = edge.left;
            edge.sorted_right = edge.right;
            edge.next_run = edge.right;
            edge.x = edge.x_at(top);
            at = edge.right;
        }
        while let Some(first) = self.sorted_first
            && self.edges[first].next_run.is_some()
        {
            let mut last_base = None;
            let mut run = Some(first);
            while let Some(left) = run
                && let Some(right) = self.edges[left].next_run
            {
                let end = self.edges[right].next_run;
                last_base = Some(self.merge_runs(left, right, end, last_base, top));
                run = end;
            }
        }
    }

    /// Merges the run that starts at `left` with the one at `right`, which ends before `end`, and gives the first of
    /// the merged run back. `last_base` is the first of the run before.
    fn merge_runs(
        &mut self,
        left: EdgeId,
        right: EdgeId,
        end: Option<EdgeId>,
        last_base: Option<EdgeId>,
        top: i64,
    ) -> EdgeId {
        let mut base = left;
        self.edges[left].next_run = end;
        let (mut left, mut left_end, mut right) = (Some(left), Some(right), Some(right));
        while left != left_end
            && right != end
            && let (Some(one), Some(moved)) = (left, right)
        {
            if self.edges[moved].x >= self.edges[one].x {
                left = self.edges[one].sorted_right;
                continue;
            }
            let mut passed = self.edges[moved].sorted_left;
            while let Some(other) = passed {
                self.note_crossing(other, moved, top);
                if other == one {
                    break;
                }
                passed = self.edges[other].sorted_left;
            }
            right = self.edges[moved].sorted_right;
            left_end = right;
            self.sorted_chain(self.edges[moved].sorted_left, right);
            self.sorted_chain(self.edges[one].sorted_left, Some(moved));
            self.sorted_chain(Some(moved), Some(one));
            if one == base {
                base = moved;
                self.edges[base].next_run = end;
                match last_base {
                    Some(last) => self.edges[last].next_run = Some(base),
                    None => self.sorted_first = Some(base),
                }
            }
        }
        base
    }

    fn sorted_chain(&mut self, left: Option<EdgeId>, right: Option<EdgeId>) {
        if let Some(left) = left {
            self.edges[left].sorted_right = right;
        }
        if let Some(right) = right {
            self.edges[right].sorted_left = left;
        }
    }

    fn note_crossing(&mut self, left: EdgeId, right: EdgeId, top: i64) {
        let (one, other) = (&self.edges[left], &self.edges[right]);
        let mut at = crossing(one.bottom, one.top, other.bottom, other.top)
            .unwrap_or(Spot { x: one.x, y: top });
        // Rounding can put the crossing above or below the stretch the sweep is in.
        if at.y > self.bottom_y || at.y < top {
            let (slant, other_slant) = (one.slope.abs(), other.slope.abs());
            // The flatter of the two says where, if it is nearly level.
            let flatter = if slant > other_slant { one } else { other };
            if flatter.slope.abs() > 100.0 {
                at = closest_on(at, flatter.bottom, flatter.top);
            } else {
                at.y = if at.y < top { top } else { self.bottom_y };
                let steeper = if slant < other_slant { one } else { other };
                at.x = steeper.x_at(at.y);
            }
        }
        self.crossings.push(Crossing { at, left, right });
    }

    // Edges that end.

    fn end_edges_at(&mut self, y: i64) {
        self.sorted_first = None;
        let mut at = self.leftmost;
        while let Some(edge) = at {
            if self.edges[edge].top.y != y {
                self.edges[edge].x = self.edges[edge].x_at(y);
            } else {
                let top = self.edges[edge].top;
                self.edges[edge].x = top.x;
                if self.is_at_its_top(edge) {
                    at = self.end_at_the_top(edge);
                    continue;
                }
                self.grow(edge, top);
                self.go_on(edge);
                if self.edges[edge].is_level() {
                    self.walk_later(edge);
                }
            }
            at = self.edges[edge].right;
        }
    }

    /// Ends `edge` and the one that comes up to the same top from the other side, and gives the next edge to look at.
    fn end_at_the_top(&mut self, edge: EdgeId) -> Option<EdgeId> {
        let Edge {
            left,
            right,
            top,
            vertex_top,
            ..
        } = self.edges[edge];
        let mut pair = right;
        while let Some(other) = pair
            && self.edges[other].vertex_top != vertex_top
        {
            pair = self.edges[other].right;
        }
        let Some(pair) = pair else {
            // The other one is level and ends both when it is walked.
            return right;
        };
        self.part_if_joined(edge, top);
        self.part_if_joined(pair, self.edges[pair].top);
        while let Some(between) = self.edges[edge].right
            && between != pair
        {
            self.meet(edge, between, top);
            self.change_places(edge, between);
        }
        if self.edges[edge].ring.is_some() {
            self.end_rings(edge, pair, top);
        }
        self.leave_the_chain(edge);
        self.leave_the_chain(pair);
        match left {
            Some(left) => self.edges[left].right,
            None => self.leftmost,
        }
    }

    /// `edge` becomes the next side of its outline; level sides in a row become one.
    fn go_on(&mut self, edge: EdgeId) {
        let vertex_top = self.vertex_after(edge);
        let bottom = self.edges[edge].top;
        let top = self.vertices[vertex_top].at;
        let going = &mut self.edges[edge];
        going.bottom = bottom;
        going.vertex_top = vertex_top;
        going.top = top;
        going.x = bottom.x;
        going.slope = slope(bottom, top);
        self.part_if_joined(edge, bottom);
        if self.edges[edge].is_level() {
            self.take_in_level_sides(edge);
            return;
        }
        self.heights.push(top.y);
        self.join_to_the_left(edge, bottom, None);
        self.join_to_the_right(edge, bottom, Some(0.35));
    }

    fn take_in_level_sides(&mut self, edge: EdgeId) {
        loop {
            let after = self.vertex_after(edge);
            let at = self.vertices[after].at;
            if at.y != self.edges[edge].top.y {
                break;
            }
            self.edges[edge].vertex_top = after;
            self.edges[edge].top = at;
            if self.is_at_its_top(edge) {
                break;
            }
        }
        let Edge { bottom, top, .. } = self.edges[edge];
        self.edges[edge].slope = slope(bottom, top);
    }

    // Level edges.

    fn walk_later(&mut self, edge: EdgeId) {
        self.edges[edge].sorted_right = self.sorted_first;
        self.sorted_first = Some(edge);
    }

    fn walk_the_level_edges(&mut self) {
        while let Some(edge) = self.sorted_first {
            self.sorted_first = self.edges[edge].sorted_right;
            self.walk_level(edge);
        }
    }

    /// The outline's top at the end of the level sides `edge` stands on, or `None` where it goes up again there.
    fn top_on_this_level(&self, edge: EdgeId) -> Option<VertexId> {
        let Edge {
            mut vertex_top,
            forward,
            ..
        } = self.edges[edge];
        let y = self.vertices[vertex_top].at.y;
        loop {
            let after = self.along(vertex_top, forward);
            if self.vertices[after].at.y != y {
                return self.vertices[vertex_top].is_top.then_some(vertex_top);
            }
            vertex_top = after;
        }
    }

    /// Whether a level edge is walked eastward, and the span it covers.
    fn way_of_level(&self, level: EdgeId, end: Option<VertexId>) -> (bool, i64, i64) {
        let edge = &self.edges[level];
        if edge.bottom.x == edge.top.x {
            let mut other = edge.right;
            while let Some(beyond) = other
                && Some(self.edges[beyond].vertex_top) != end
            {
                other = self.edges[beyond].right;
            }
            (other.is_some(), edge.x, edge.x)
        } else if edge.x < edge.top.x {
            (true, edge.x, edge.top.x)
        } else {
            (false, edge.top.x, edge.x)
        }
    }

    /// Takes the level edge `level` past every edge it runs over, up to its end or to the top of its outline.
    fn walk_level(&mut self, level: EdgeId) {
        let y = self.edges[level].bottom.y;
        let end = self.top_on_this_level(level);
        let start = Spot {
            x: self.edges[level].x,
            y,
        };
        if let Some(corner) = self.grow(level, start) {
            self.rings.may_be_level(corner);
        }
        loop {
            let (goes_east, west, east) = self.way_of_level(level, end);
            while let Some(other) = if goes_east {
                self.edges[level].right
            } else {
                self.edges[level].left
            } {
                if Some(self.edges[other].vertex_top) == end {
                    self.end_level(level, other, goes_east);
                    return;
                }
                if end != Some(self.edges[level].vertex_top)
                    && self.level_ends_before(level, other, goes_east, west, east)
                {
                    break;
                }
                let x = self.edges[other].x;
                let at = Spot { x, y };
                if goes_east {
                    self.meet(level, other, at);
                    self.change_places(level, other);
                    self.join_to_the_left(other, at, None);
                } else {
                    self.meet(other, level, at);
                    self.change_places(other, level);
                    self.join_to_the_right(other, at, None);
                }
                self.edges[level].x = x;
                if let Some(ring) = self.edges[level].ring
                    && let Some(corner) = self.rings.end(ring, self.is_front(level))
                {
                    self.rings.may_be_level(corner);
                }
            }
            let top = self.edges[level].top;
            let goes_on_level = self.vertices[self.vertex_after(level)].at.y == top.y;
            let corner = self.grow(level, top);
            if !goes_on_level && let Some(corner) = corner {
                self.rings.may_be_level(corner);
            }
            self.go_on(level);
            if !goes_on_level {
                return;
            }
        }
    }

    /// Whether the walk of `level` is over before it comes to `other`.
    fn level_ends_before(
        &self,
        level: EdgeId,
        other: EdgeId,
        goes_east: bool,
        west: i64,
        east: i64,
    ) -> bool {
        let edge = &self.edges[other];
        if (goes_east && edge.x > east) || (!goes_east && edge.x < west) {
            return true;
        }
        if edge.x != self.edges[level].top.x || edge.is_level() {
            return false;
        }
        // Both go on from the same place: whichever leans farther out stays outside.
        let after = self.vertices[self.vertex_after(level)].at;
        let x = edge.x_at(after.y);
        if goes_east {
            x >= after.x
        } else {
            x <= after.x
        }
    }

    /// `level` has come to `other`, which ends at the same top.
    fn end_level(&mut self, level: EdgeId, other: EdgeId, goes_east: bool) {
        if self.edges[level].ring.is_some() {
            self.part_if_joined(other, self.edges[other].top);
            while self.edges[level].vertex_top != self.edges[other].vertex_top {
                self.grow(level, self.edges[level].top);
                self.go_on(level);
            }
            let top = self.edges[level].top;
            if goes_east {
                self.end_rings(level, other, top);
            } else {
                self.end_rings(other, level, top);
            }
        }
        self.leave_the_chain(other);
        self.leave_the_chain(level);
    }
}
