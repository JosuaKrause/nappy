//! The outlines an answer is made of, while they are made: rings of corners, begun at a low point, grown at both
//! ends, joined where two meet, and tidied when all are there.
//!
//! Ported from Clipper2 1.5.4 (`clipper.engine.cpp`: `OutRec`, `OutPt` and what works on them), copyright Angus
//! Johnson 2010-2025, under the Boost Software License 1.0, which stands beside this file as LICENSE-CLIPPER2.txt.

use super::EdgeId;
use super::spot::{Spot, cross, crossing, turn, twice_the_triangle};
use crate::Vec2;

pub type RingId = usize;
pub type CornerId = usize;

struct Corner {
    at: Spot,
    /// The ring it was put into. What that ring has become since, [`Rings::now`] says.
    ring: RingId,
    next: CornerId,
    before: CornerId,
    /// Whether a level stretch that was laid beside others began here: it is laid only once.
    begins_a_level: bool,
}

/// One outline. While it is open, `front` is the edge that grows it at `first` and `back` the one that grows it at
/// the corner after that.
#[derive(Default)]
struct Ring {
    front: Option<EdgeId>,
    back: Option<EdgeId>,
    /// `None` once it was joined to another or thrown away.
    first: Option<CornerId>,
    joined_to: Option<RingId>,
}

/// A stretch of a ring that runs level, from its westmost corner to its eastmost.
#[derive(Clone, Copy)]
struct Level {
    west: CornerId,
    east: CornerId,
    goes_east: bool,
}

/// All rings of one answer.
#[derive(Default)]
pub struct Rings {
    rings: Vec<Ring>,
    corners: Vec<Corner>,
    /// Corners at which a level stretch may lie on another, at the height the sweep is at.
    level_corners: Vec<CornerId>,
    /// Two corners at one place each, where two rings are to become one, or one ring two.
    seams: Vec<(CornerId, CornerId)>,
}

impl Rings {
    /// The edge that grows the front of `ring`, and the one that grows its back.
    pub fn grown_by(&self, ring: RingId) -> (Option<EdgeId>, Option<EdgeId>) {
        (self.rings[ring].front, self.rings[ring].back)
    }

    pub fn hand_to(&mut self, ring: RingId, front: Option<EdgeId>, back: Option<EdgeId>) {
        self.rings[ring].front = front;
        self.rings[ring].back = back;
    }

    /// A new ring of the one corner `at`.
    pub fn begin(&mut self, at: Spot, front: EdgeId, back: EdgeId) -> RingId {
        let ring = self.rings.len();
        let first = self.lone_corner(at, ring);
        self.rings.push(Ring {
            front: Some(front),
            back: Some(back),
            first: Some(first),
            joined_to: None,
        });
        ring
    }

    /// Puts a corner at the end of `ring` that grows, unless that end stands there already.
    pub fn grow(&mut self, ring: RingId, at_the_front: bool, at: Spot) -> Option<CornerId> {
        let front = self.rings[ring].first?;
        let back = self.corners[front].next;
        let end = if at_the_front { front } else { back };
        if self.corners[end].at == at {
            return Some(end);
        }
        let new = self.lone_corner(at, ring);
        self.link(front, new);
        self.link(new, back);
        if at_the_front {
            self.rings[ring].first = Some(new);
        }
        Some(new)
    }

    /// The corner at that end of `ring`.
    pub fn end(&self, ring: RingId, at_the_front: bool) -> Option<CornerId> {
        let front = self.rings[ring].first?;
        Some(if at_the_front {
            front
        } else {
            self.corners[front].next
        })
    }

    /// Both ends of `ring` have met at `corner`.
    pub fn close(&mut self, ring: RingId, corner: CornerId) {
        let ring = &mut self.rings[ring];
        ring.first = Some(corner);
        ring.front = None;
        ring.back = None;
    }

    /// Puts all corners of `other` onto the front of `ring`, or onto its back, and gives the edge that grows that end now.
    pub fn join(&mut self, ring: RingId, other: RingId, at_the_front: bool) -> Option<EdgeId> {
        let (front, others) = (self.rings[ring].first?, self.rings[other].first?);
        let (back, others_back) = (self.corners[front].next, self.corners[others].next);
        self.link(front, others_back);
        self.link(others, back);
        if at_the_front {
            self.rings[ring].first = Some(others);
        }
        let gone = &mut self.rings[other];
        let (front, back) = (gone.front.take(), gone.back.take());
        gone.first = None;
        gone.joined_to = Some(ring);
        let kept = &mut self.rings[ring];
        if at_the_front {
            kept.front = front;
            front
        } else {
            kept.back = back;
            back
        }
    }

    /// Notes that the ring of `corner` may run level there.
    pub fn may_be_level(&mut self, corner: CornerId) {
        self.level_corners.push(corner);
    }

    /// Finds the level stretches at the sweep's height that lie on one another and run opposite ways, and notes a seam
    /// for each two: there two outlines share a side, which is to be none.
    pub fn lay_levels_together(&mut self) {
        let corners = std::mem::take(&mut self.level_corners);
        let mut levels: Vec<Level> = Vec::new();
        for corner in corners {
            levels.extend(self.level_at(corner));
        }
        levels.sort_by_key(|level| self.corners[level.west].at.x);
        for one in 0..levels.len() {
            for other in one + 1..levels.len() {
                let (mut a, mut b) = (levels[one], levels[other]);
                let x = |corner: CornerId| self.corners[corner].at.x;
                if x(b.west) >= x(a.east) || a.goes_east == b.goes_east || x(b.east) <= x(a.west) {
                    continue;
                }
                a.west = self.along_the_level(a.west, a.goes_east, x(b.west));
                b.west = self.along_the_level(b.west, b.goes_east, x(a.west));
                (levels[one], levels[other]) = (a, b);
                let (east, west) = if a.goes_east { (a, b) } else { (b, a) };
                let after = self.doubled(east.west, true);
                let before = self.doubled(west.west, false);
                self.seams.push((after, before));
            }
        }
    }

    /// Sews every seam: two rings become one, or one falls into two.
    pub fn sew(&mut self) {
        for (after, before) in std::mem::take(&mut self.seams) {
            let ring = self.now(self.corners[after].ring);
            let other = self.now(self.corners[before].ring);
            let (next, last) = (self.corners[after].next, self.corners[before].before);
            self.link(after, before);
            self.link(last, next);
            if ring == other {
                let new = self.rings.len();
                self.rings.push(Ring {
                    first: Some(next),
                    ..Ring::default()
                });
                let mut corner = next;
                loop {
                    self.corners[corner].ring = new;
                    corner = self.corners[corner].next;
                    if corner == next {
                        break;
                    }
                }
                if let Some(first) = self.rings[ring].first
                    && self.corners[first].ring == new
                {
                    self.rings[ring].first = Some(after);
                    self.corners[after].ring = ring;
                }
            } else {
                self.rings[other].first = None;
                self.rings[other].joined_to = Some(ring);
            }
        }
    }

    /// The outlines, tidied, in the order their rings were begun.
    pub fn outlines(mut self) -> Vec<Vec<Vec2>> {
        let mut outlines = Vec::new();
        let mut ring = 0;
        // Tidying a ring can cut new ones off it, which come at the end.
        while ring < self.rings.len() {
            self.tidy(ring);
            outlines.extend(self.outline(ring));
            ring += 1;
        }
        outlines
    }

    fn lone_corner(&mut self, at: Spot, ring: RingId) -> CornerId {
        let new = self.corners.len();
        self.corners.push(Corner {
            at,
            ring,
            next: new,
            before: new,
            begins_a_level: false,
        });
        new
    }

    fn link(&mut self, one: CornerId, next: CornerId) {
        self.corners[one].next = next;
        self.corners[next].before = one;
    }

    /// A second corner at the place of `corner`, right after it or right before.
    fn doubled(&mut self, corner: CornerId, after: bool) -> CornerId {
        let new = self.lone_corner(self.corners[corner].at, self.corners[corner].ring);
        let (one, next) = if after {
            (corner, self.corners[corner].next)
        } else {
            (self.corners[corner].before, corner)
        };
        self.link(one, new);
        self.link(new, next);
        new
    }

    /// The ring that holds the corners of `ring` today.
    fn now(&self, mut ring: RingId) -> RingId {
        while self.rings[ring].first.is_none()
            && let Some(other) = self.rings[ring].joined_to
        {
            ring = other;
        }
        ring
    }

    /// The whole level stretch round `corner`, or `None` where there is none or it was given before.
    fn level_at(&mut self, corner: CornerId) -> Option<Level> {
        let ring = &self.rings[self.now(self.corners[corner].ring)];
        let y = self.corners[corner].at.y;
        let before = |corner: CornerId| self.corners[corner].before;
        let next = |corner: CornerId| self.corners[corner].next;
        let is_level = |corner: CornerId| self.corners[corner].at.y == y;
        let (mut from, mut to) = (corner, corner);
        if ring.front.is_some() {
            // The ring is open between these two.
            let front = ring.first?;
            let back = next(front);
            while from != back && is_level(before(from)) {
                from = before(from);
            }
            while to != front && is_level(next(to)) {
                to = next(to);
            }
        } else {
            while before(from) != to && is_level(before(from)) {
                from = before(from);
            }
            while next(to) != from && is_level(next(to)) {
                to = next(to);
            }
        }
        let goes_east = match self.corners[from].at.x.cmp(&self.corners[to].at.x) {
            std::cmp::Ordering::Less => true,
            std::cmp::Ordering::Greater => false,
            std::cmp::Ordering::Equal => return None,
        };
        let (west, east) = if goes_east { (from, to) } else { (to, from) };
        if self.corners[west].begins_a_level {
            return None;
        }
        self.corners[west].begins_a_level = true;
        Some(Level {
            west,
            east,
            goes_east,
        })
    }

    /// The last corner eastward from `corner` on its level that does not lie beyond `x`.
    fn along_the_level(&self, mut corner: CornerId, goes_east: bool, x: i64) -> CornerId {
        let y = self.corners[corner].at.y;
        loop {
            let Corner { next, before, .. } = self.corners[corner];
            let further = if goes_east { next } else { before };
            let at = self.corners[further].at;
            if at.y != y || at.x > x {
                return corner;
            }
            corner = further;
        }
    }

    /// The four places round `corner`: the one before it, its own and the two after.
    fn places_round(&self, corner: CornerId) -> [Spot; 4] {
        let Corner { next, before, .. } = self.corners[corner];
        let far = self.corners[next].next;
        [before, corner, next, far].map(|corner| self.corners[corner].at)
    }

    fn is_a_triangle(&self, corner: CornerId) -> bool {
        let Corner { next, before, .. } = self.corners[corner];
        self.corners[next].next == before
    }

    /// Whether `corner` is one of a triangle of which two corners touch.
    fn is_a_tiny_triangle(&self, corner: CornerId) -> bool {
        let [before, at, next, _] = self.places_round(corner);
        self.is_a_triangle(corner)
            && (before.touches(next) || at.touches(next) || at.touches(before))
    }

    /// Whether the ring through `corner` still covers any ground.
    fn is_an_outline(&self, corner: CornerId) -> bool {
        let Corner { next, before, .. } = self.corners[corner];
        next != corner && next != before && !self.is_a_tiny_triangle(corner)
    }

    /// Takes out every corner that stands in one line with its neighbors, then what crosses itself.
    fn tidy(&mut self, ring: RingId) {
        let Some(mut start) = self.rings[ring].first else {
            return;
        };
        if !self.is_an_outline(start) {
            self.rings[ring].first = None;
            return;
        }
        let mut corner = start;
        loop {
            let [before, at, next, _] = self.places_round(corner);
            let after = self.corners[corner].next;
            if turn(before, at, next) == 0 {
                let last = self.corners[corner].before;
                if self.rings[ring].first == Some(corner) {
                    self.rings[ring].first = Some(last);
                }
                self.link(last, after);
                if !self.is_an_outline(after) {
                    self.rings[ring].first = None;
                    return;
                }
                start = after;
                corner = after;
                continue;
            }
            corner = after;
            if corner == start {
                break;
            }
        }
        self.cut_at_crossings(ring);
    }

    /// Rounding can make a side cross the next but one. The small triangle behind the crossing is cut off.
    fn cut_at_crossings(&mut self, ring: RingId) {
        let Some(mut corner) = self.rings[ring].first else {
            return;
        };
        if self.is_a_triangle(corner) {
            return;
        }
        loop {
            let [before, at, next, far] = self.places_round(corner);
            let after = self.corners[corner].next;
            if cross(before, at, next, far) {
                let farther = self.corners[self.corners[after].next].next;
                if cross(before, at, far, self.corners[farther].at) {
                    // The side crosses two in a row: one more corner, where those two meet, parts them.
                    let new = self.doubled(corner, false);
                    self.corners[new].at = far;
                } else {
                    if let Some(first) = self.rings[ring].first
                        && (first == corner || first == after)
                    {
                        self.rings[ring].first = Some(self.corners[first].before);
                    }
                    self.cut_off(ring, corner);
                    let Some(first) = self.rings[ring].first else {
                        return;
                    };
                    corner = first;
                    if self.is_a_triangle(corner) {
                        return;
                    }
                    continue;
                }
            } else {
                corner = after;
            }
            if self.rings[ring].first == Some(corner) {
                return;
            }
        }
    }

    /// Cuts `corner` and the one after it off `ring`, where the sides before and behind the two cross. They become a
    /// ring of their own if they cover ground worth it.
    fn cut_off(&mut self, ring: RingId, corner: CornerId) {
        let Corner { next, before, .. } = self.corners[corner];
        let far = self.corners[next].next;
        let [before_at, at, next_at, far_at] = self.places_round(corner);
        self.rings[ring].first = Some(before);
        let meet = crossing(before_at, at, next_at, far_at).unwrap_or_default();
        let whole = self.ground(before);
        if whole.abs() < 2.0 {
            self.rings[ring].first = None;
            return;
        }
        let cut = twice_the_triangle(meet, at, next_at);
        if meet == before_at || meet == far_at {
            self.link(before, far);
        } else {
            let new = self.lone_corner(meet, ring);
            self.link(before, new);
            self.link(new, far);
        }
        if cut.abs() >= 1.0 && (cut.abs() > whole.abs() || (cut > 0.0) == (whole > 0.0)) {
            let new_ring = self.rings.len();
            let tip = self.lone_corner(meet, new_ring);
            self.link(next, tip);
            self.link(tip, corner);
            self.rings.push(Ring {
                first: Some(tip),
                ..Ring::default()
            });
        }
    }

    /// The ground inside the ring through `corner`, over 0 for one way round and under it for the other.
    fn ground(&self, corner: CornerId) -> f64 {
        let mut twice = 0.0;
        let mut at = corner;
        loop {
            let Corner {
                at: here,
                next,
                before,
                ..
            } = self.corners[at];
            let last = self.corners[before].at;
            twice += (last.y + here.y) as f64 * (last.x - here.x) as f64;
            at = next;
            if at == corner {
                return twice * 0.5;
            }
        }
    }

    fn outline(&self, ring: RingId) -> Option<Vec<Vec2>> {
        let first = self.rings[ring].first?;
        let Corner {
            next: start,
            before,
            ..
        } = self.corners[first];
        if start == first || start == before {
            return None;
        }
        let mut last = self.corners[start].at;
        let mut outline = vec![last.place()];
        let mut corner = self.corners[start].next;
        while corner != start {
            let at = self.corners[corner].at;
            if at != last {
                last = at;
                outline.push(at.place());
            }
            corner = self.corners[corner].next;
        }
        (outline.len() != 3 || !self.is_a_tiny_triangle(start)).then_some(outline)
    }
}
