//! **Where something sent at her may start**: the rules a start is held to, each by its name ([`StartRule`]), and the
//! searches that answer a start by them. So that nothing appears in her picture.
//!
//! - `LegalGround`: ground the day leaves to her and to whatever is sent at her (`WorldMap::is_legal_ground()`);
//! - `GroundEvenIfHeld`: the same, held ground allowed;
//! - `OpenToIt`: ground the thing can stand on today;
//! - `OutOfSight`: everything it can draw wholly outside the camera's whole view, and no nearer her than
//!   `base::offscreen::min_boundary()`;
//! - `OffTheView`: the place itself nowhere in the camera's whole view, the covered corners included;
//! - `DrawingOffTheView`: no part of what it draws in that view;
//! - `ClearOfTheBoundary`: the straight line to her passes through no body of the day's region wall or district door;
//! - `ClearRun`: open to it, and its straight way to her open, since a pursuer chases in a straight line;
//! - `ReachesHer`: the chase it takes from there reaches her within the ground a start beside her would take, never
//!   through the boundary.
//!
//! Replaces `src/world/spawn_siting.gd`.

use base::floats::{is_equal_approx, is_zero_approx, maxf};
use base::polygons::closest_on_segment;
use base::{Cell, OrderedSet, Rect, Vec2, offscreen, sort};
use facts::{Mover, SitingRegion, WorldMap};
use ports::{InView, SeenGround, Sight, Start, StartAsk, StartRule, WayFinder, WhereToStart};

use crate::Navigator;

/// The rules a start a pursuer is sent from passes before his way to her is asked, in the order they are asked.
const STANDS: [StartRule; 3] = [
    StartRule::LegalGround,
    StartRule::OffTheView,
    StartRule::ClearOfTheBoundary,
];
/// The rules a start across the street passes once it is out of sight.
const ACROSS: [StartRule; 3] = [
    StartRule::LegalGround,
    StartRule::OffTheView,
    StartRule::ReachesHer,
];

/// The siting of one day: it keeps the day's region, the walls' and doors' bodies as discs and the walled alleys, and
/// nothing else. The root hands it over at dawn and again when the day replaces its plan of the walls; the default is
/// no region, as before the wall's first day.
#[derive(Clone, Debug, Default)]
pub struct SpawnSiting {
    region: SitingRegion,
}

/// The camera's whole view placement is measured against: the view's picture with its margin and no covered corners,
/// or, where the camera has looked through none, the view about her.
fn seen_from(view: &dyn InView, her: Vec2) -> SeenGround {
    if view.picture().has_area() {
        SeenGround {
            picture: view.picture_to_place_out_of(),
            margin: 0.0,
            covered: None,
        }
    } else {
        SeenGround::around(her)
    }
}

/// Just off screen along `way` (of length 1) from `her`: the nearest place at which a drawing of `drawing` about its
/// feet is wholly outside the view, never nearer than the view's half height.
fn just_out_of(view: &SeenGround, drawing: Rect, her: Vec2, way: Vec2) -> Vec2 {
    her + way * view.clear_of_sight(her, way, drawing, offscreen::min_boundary())
}

/// How far to her side a thing drawing `drawing` starts when it comes along her own street, on whichever side is
/// further.
fn beside_distance(view: &SeenGround, drawing: Rect, her: Vec2) -> f64 {
    let right = just_out_of(view, drawing, her, Vec2::RIGHT).distance_to(her);
    let left = just_out_of(view, drawing, her, Vec2::LEFT).distance_to(her);
    maxf(right, left).ceil()
}

/// Whether any part of a drawing of `drawing` about its feet, standing at `at`, is in the camera's whole view right
/// now: its center and its four corners, since the screen is far larger than the box. One that draws nothing is its
/// feet.
fn draws_on_the_view(view: &dyn InView, drawing: Rect, at: Vec2) -> bool {
    let whole = view.picture_to_place_out_of();
    if !drawing.has_area() {
        return whole.has_point(at);
    }
    let center = at + drawing.center();
    let half = drawing.size * 0.5;
    let (low, high) = (whole.position - Vec2::ONE, whole.end() + Vec2::ONE);
    let may_touch = center.x() + half.x() >= low.x()
        && center.x() - half.x() <= high.x()
        && center.y() + half.y() >= low.y()
        && center.y() - half.y() <= high.y();
    may_touch
        && [
            center,
            center + half,
            center - half,
            center + Vec2::new(half.x(), -half.y()),
            center + Vec2::new(-half.x(), half.y()),
        ]
        .into_iter()
        .any(|corner| whole.has_point(corner))
}

/// Whether `mover` can stand on `tile` today: on the map and passable for it.
fn is_open_to(world: &dyn WorldMap, tile: Cell, mover: Mover) -> bool {
    world.in_bounds(tile) && world.passable(tile, mover)
}

/// Whether a drawing of `drawing` about its feet, standing at `at`, is wholly outside `view`, and at least the view's
/// half height from her.
fn is_out_of_sight(view: &SeenGround, drawing: Rect, her: Vec2, at: Vec2) -> bool {
    if at.distance_to(her) + 0.5 < offscreen::min_boundary() {
        return false;
    }
    let drawn = if drawing.has_area() {
        Rect::at(at + drawing.position, drawing.size)
    } else {
        Rect::at(at - Vec2::ONE * 0.5, Vec2::ONE)
    };
    !view.sees_any(drawn)
}

/// How a thing walks: on foot where the asker names none.
fn walks(asked: &StartAsk) -> Mover {
    asked.mover.unwrap_or_else(|| Mover::on_foot(0.0))
}

impl SpawnSiting {
    pub fn new(region: SitingRegion) -> Self {
        Self { region }
    }

    /// The region from here on: a new day's, or the same day's after a door fell out of use.
    pub fn use_region(&mut self, region: SitingRegion) {
        self.region = region;
    }

    /// Whether the straight line from `from` to `to` passes through one of the region's bodies that could stand in a
    /// run at `her` from `beside` away.
    fn runs_through(&self, from: Vec2, to: Vec2, her: Vec2, beside: f64) -> bool {
        self.region
            .discs
            .iter()
            .filter(|disc| disc.middle.distance_to(her) <= beside + disc.radius())
            .any(|disc| {
                closest_on_segment(disc.middle, from, to).distance_to(disc.middle) <= disc.radius()
            })
    }

    /// Whether `at` passes `rule` for `asked`.
    fn passes(&self, sight: Sight<'_>, rule: StartRule, asked: &StartAsk, at: Vec2) -> bool {
        let world = sight.world;
        let her = asked.her;
        let mover = walks(asked);
        // Asked for by the rules of the ground alone: a place that is nowhere (`Vec2::INF`, the spot of a mark's guard who
        // has none) has no tile, and is asked about her picture only.
        let tile = || world.world_to_tile(at);
        let beside = || beside_distance(&seen_from(sight.view, her), asked.drawing, her);
        // A map with no ground is open ground, which the rules about the ground say yes to.
        let open = !world.has_ground();
        let walled = &self.region.walled_alleys;
        match rule {
            StartRule::LegalGround => open || world.is_legal_ground(tile(), walled, false),
            StartRule::GroundEvenIfHeld => open || world.is_legal_ground(tile(), walled, true),
            StartRule::OpenToIt => open || is_open_to(world, tile(), mover),
            StartRule::OutOfSight => {
                is_out_of_sight(&seen_from(sight.view, her), asked.drawing, her, at)
            }
            StartRule::OffTheView => !sight.view.picture_to_place_out_of().has_point(at),
            StartRule::DrawingOffTheView => !draws_on_the_view(sight.view, asked.drawing, at),
            StartRule::ClearOfTheBoundary => !self.runs_through(at, her, her, beside()),
            StartRule::ClearRun => {
                (open || is_open_to(world, tile(), mover))
                    && world.clear_line(at, her, Some(mover), &OrderedSet::new())
            }
            StartRule::ReachesHer => {
                let limit = beside();
                Navigator::chase_reaches(world, at, her, mover, limit, |from, to| {
                    self.runs_through(from, to, her, limit)
                })
            }
        }
    }

    fn passes_every(
        &self,
        sight: Sight<'_>,
        rules: &[StartRule],
        asked: &StartAsk,
        at: Vec2,
    ) -> bool {
        rules
            .iter()
            .all(|&rule| self.passes(sight, rule, asked, at))
    }
}

impl WhereToStart for SpawnSiting {
    fn allows(&self, sight: Sight<'_>, rules: &[StartRule], asked: &StartAsk, at: Vec2) -> bool {
        self.passes_every(sight, rules, asked, at)
    }

    /// `OpenToIt` of a tile that legal ground has already passed, asked of what the day lays down alone: about a third
    /// of the cost, which a search over a band of a thousand tiles asks. A mover kept to street ground is asked whole.
    fn is_open_where_legal(&self, sight: Sight<'_>, asked: &StartAsk, tile: Cell) -> bool {
        let world = sight.world;
        if !world.has_ground() {
            return true;
        }
        let mover = walks(asked);
        if mover.is_blocked_by(Mover::STREETS) {
            let at = world.tile_to_world(tile);
            return self.passes(sight, StartRule::OpenToIt, asked, at);
        }
        world.is_clear_today(tile, mover)
    }

    /// Its way crosses her view and is open to it until it is level with her. What closes the way behind her is not
    /// asked, and one that passes her view by never comes.
    fn comes_to_her(&self, sight: Sight<'_>, asked: &StartAsk, at: Vec2, way: Vec2) -> bool {
        let view = seen_from(sight.view, asked.her);
        let seen_after = view.comes_into_view_after(at, way, asked.drawing);
        if seen_after == f64::INFINITY {
            return false;
        }
        let far = maxf((asked.her - at).dot(way), seen_after);
        Navigator.is_open_way(sight.world, at, at + way * far, walks(asked))
    }

    /// The first of the bearings whose start just out of sight passes [`STANDS`] and has a clear run at her; with
    /// `may_walk_round`, one below her whose own chase reaches her too. None where none has: the asker asks again as she
    /// walks on.
    fn start_out_of_sight(
        &self,
        sight: Sight<'_>,
        asked: &StartAsk,
        bearings: &[Vec2],
        may_walk_round: bool,
    ) -> Option<Start> {
        let view = seen_from(sight.view, asked.her);
        for &bearing in bearings {
            let at = just_out_of(&view, asked.drawing, asked.her, bearing);
            if !self.passes_every(sight, &STANDS, asked, at) {
                continue;
            }
            if self.passes(sight, StartRule::ClearRun, asked, at) {
                return Some(Start {
                    at,
                    clear: true,
                    beside: is_zero_approx(bearing.y()),
                    across: false,
                });
            }
            if may_walk_round
                && at.y() > asked.her.y()
                && self.passes(sight, StartRule::ReachesHer, asked, at)
            {
                return Some(Start {
                    at,
                    clear: false,
                    beside: false,
                    across: true,
                });
            }
        }
        None
    }

    /// The nearest tile center below her that is out of sight and passes [`ACROSS`]: he comes out of the block opposite
    /// and crosses at her. Ties go to the one nearer straight below her. `Vec2::INF` when no tile qualifies.
    fn across_the_street(&self, sight: Sight<'_>, asked: &StartAsk) -> Vec2 {
        let world = sight.world;
        let her = asked.her;
        let view = seen_from(sight.view, her);
        let furthest = beside_distance(&view, asked.drawing, her);
        let reach = (world.grid().most_tiles_in(furthest) + 1) as i32;
        let middle = world.world_to_tile(her);
        let mut candidates = Vec::new();
        for down in 1..=reach {
            for across in -reach..=reach {
                let center = world.tile_to_world(middle + Cell::new(across, down));
                let offset = center - her;
                if offset.y() <= 0.0 || offset.length() > furthest {
                    continue;
                }
                if is_out_of_sight(&view, asked.drawing, her, center) {
                    candidates.push(center);
                }
            }
        }
        sort::sort_custom(&mut candidates, |a, b| {
            let (from_a, from_b) = (a.distance_squared_to(her), b.distance_squared_to(her));
            if !is_equal_approx(from_a, from_b) {
                return from_a < from_b;
            }
            (a.x() - her.x()).abs() < (b.x() - her.x()).abs()
        });
        candidates
            .into_iter()
            .find(|&at| self.passes_every(sight, &ACROSS, asked, at))
            .unwrap_or(Vec2::INF)
    }

    fn just_out_of_sight(&self, sight: Sight<'_>, box_: Rect, her: Vec2, way: Vec2) -> Vec2 {
        just_out_of(&seen_from(sight.view, her), box_, her, way)
    }
}

#[cfg(test)]
mod tests;
