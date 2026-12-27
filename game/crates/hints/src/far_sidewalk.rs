//! The street across a point of her way, and where she stands to it.
//!
//! Replaces `src/player/hints/far_sidewalk.gd` and `src/player/hints/her_place.gd`.

use crate::{Around, frame::HintFrame, nearest_crossing::NearestCrossing};
use base::{Cell, Rect, TileType, Vec2, floats::signf, tuning};
use facts::{CityNow, EventId, WorldMap};
use ports::EventNow;

/// Her own width: the room her own sidewalk must leave beside a solid body.
pub(crate) const ROOM: f64 = 2.0 * tuning::PLAYER_BODY_RADIUS;
/// The room the far sidewalk must leave beside a solid body to be open: a body's reach is where her center comes to
/// rest against it, so it holds her radius already.
const FAR_ROOM: f64 = tuning::PLAYER_BODY_RADIUS;
/// How far one sample of a pass beside a thing reaches along the street, in px.
const PASS_STEP: f64 = 8.0;
/// How far, in the parts of a unit heading, the across part may fall short of the along part for the heading still
/// to count as across, so that a diagonal is not decided by rounding.
const ACROSS_SLACK: f64 = 0.01;

/// **Her own sidewalk's lanes, the far sidewalk's beyond the carriageway, how much room a body leaves beside her
/// line, and whether crossing is an answer.** How wide each tile across is, is the map's grid's answer. A point on
/// no sidewalk has no lanes: the point itself stands in for the lane.
#[derive(Clone, Debug)]
pub(crate) struct FarSidewalk {
    on_way: Vec2,
    axis: Vec2,
    across: Vec2,
    edge_plus: f64,
    edge_minus: f64,
    her_lanes: Vec<Vec2>,
    far_lanes: Vec<Vec2>,
    /// How far from her line the far sidewalk starts and ends, toward it.
    far_near: f64,
    far_end: f64,
    on_a_sidewalk: bool,
}

impl FarSidewalk {
    /// The street at `on_way`, a point down the middle of her sidewalk, which runs `direction`.
    pub(crate) fn new(city: CityNow<'_>, on_way: Vec2, direction: Vec2) -> Self {
        let mut axis = if direction.x().abs() > direction.y().abs() {
            Vec2::new(signf(direction.x()), 0.0)
        } else {
            Vec2::new(0.0, signf(direction.y()))
        };
        if axis == Vec2::ZERO {
            axis = Vec2::RIGHT;
        }
        let mut street = Self {
            on_way,
            axis,
            across: axis.orthogonal(),
            edge_plus: 0.0,
            edge_minus: 0.0,
            her_lanes: Vec::new(),
            far_lanes: Vec::new(),
            far_near: 0.0,
            far_end: 0.0,
            on_a_sidewalk: false,
        };
        street.read(city);
        street
    }

    fn read(&mut self, city: CityNow<'_>) {
        let plus = self.tiles_run(city, 1.0, 0, 0.0, true, 1);
        let minus = self.tiles_run(city, -1.0, 0, 0.0, true, 1);
        self.on_a_sidewalk = plus.len() + minus.len() > 0;
        if !self.on_a_sidewalk {
            return;
        }
        self.edge_plus = plus.last().map_or(0.0, |lane| lane.y());
        self.edge_minus = minus.last().map_or(0.0, |lane| lane.y());
        for lane in &plus {
            self.her_lanes
                .push(self.on_way + self.across * middle(*lane));
        }
        for lane in &minus {
            self.her_lanes
                .push(self.on_way - self.across * middle(*lane));
        }
        let lattice = city.map.lattice();
        let section = lattice.streets(self.axis.y() != 0.0);
        for toward in [1.0, -1.0] {
            let (run, edge) = if toward > 0.0 {
                (&plus, self.edge_plus)
            } else {
                (&minus, self.edge_minus)
            };
            let carriageway = self.tiles_run(city, toward, run.len(), edge, false, section.road());
            let Some(last) = carriageway.last() else {
                continue;
            };
            let far = self.tiles_run(
                city,
                toward,
                run.len() + carriageway.len(),
                last.y(),
                true,
                lattice.sidewalk(),
            );
            for lane in &far {
                self.far_lanes
                    .push(self.on_way + self.across * toward * middle(*lane));
            }
            if let (Some(first), Some(last)) = (far.first(), far.last()) {
                self.far_near = first.x();
                self.far_end = last.y();
            }
            break;
        }
    }

    pub(crate) fn is_on_a_sidewalk(&self) -> bool {
        self.on_a_sidewalk
    }

    pub(crate) fn has_a_far_side(&self) -> bool {
        !self.far_lanes.is_empty()
    }

    /// The screen step across the street toward its far sidewalk, the street's own fact; zero for no far side.
    pub(crate) fn way_across(&self) -> Cell {
        if self.far_lanes.is_empty() {
            return Cell::ZERO;
        }
        (self.across * self.toward_the_far_side()).to_cell()
    }

    /// How far `point` is across her line, toward one side of the street, negative on the other.
    fn across_of(&self, point: Vec2) -> f64 {
        (point - self.on_way).dot(self.across)
    }

    /// How far `point` is along the street from the point of her way, negative behind it.
    pub(crate) fn along_of(&self, point: Vec2) -> f64 {
        (point - self.on_way).dot(self.axis)
    }

    /// The middle of the lane of her sidewalk furthest from `point`; the point of her way itself on no sidewalk.
    fn farthest_lane_from(&self, point: Vec2) -> Vec2 {
        let mut far = self.on_way;
        let mut most = -1.0;
        for &lane in &self.her_lanes {
            if point.distance_to(lane) > most {
                most = point.distance_to(lane);
                far = lane;
            }
        }
        far
    }

    /// That lane, taken along the street to abreast of `point`.
    pub(crate) fn farthest_lane_abreast_of(&self, point: Vec2) -> Vec2 {
        let lane = self.farthest_lane_from(point);
        lane + self.axis * (self.along_of(point) - self.along_of(lane))
    }

    /// The middle of the lane of the far sidewalk furthest from `point`; `None` for no far side.
    pub(crate) fn farthest_far_lane_from(&self, point: Vec2) -> Option<Vec2> {
        let mut far: Option<Vec2> = None;
        for &lane in &self.far_lanes {
            if far.is_none_or(|so_far| point.distance_to(lane) > point.distance_to(so_far)) {
                far = Some(lane);
            }
        }
        far
    }

    /// The widest gap between `body` and an edge of her sidewalk; zero where the point is on no sidewalk.
    pub(crate) fn room_beside(&self, body: Rect) -> f64 {
        if !self.on_a_sidewalk {
            return 0.0;
        }
        let offset = self.across_of(body.center());
        let half = self.half_across(body);
        (self.edge_plus - (offset + half)).max(self.edge_minus + (offset - half))
    }

    /// Her sidewalk's stretch from the point of her way `px` along the street, the width of both lanes.
    pub(crate) fn her_stretch(&self, px: f64) -> Rect {
        self.band(-self.edge_minus, self.edge_plus, 0.0, px)
    }

    fn far_stretch(&self, from_px: f64, to_px: f64) -> Rect {
        self.band(self.far_edge(true), self.far_edge(false), from_px, to_px)
    }

    /// **Whether crossing is an answer**: a far sidewalk whose stretch from `from_px` to `to_px` along the street
    /// has every tile open and no body centered on it that leaves her no room (a checkpoint's hut or boom always
    /// shuts it), no thing in sight whose noise a walk along it would leave her higher for, and a crosswalk within
    /// reach.
    pub(crate) fn is_a_way_across(
        &self,
        around: &Around<'_>,
        crossings: &mut NearestCrossing,
        from_px: f64,
        to_px: f64,
    ) -> bool {
        if self.far_lanes.is_empty() {
            return false;
        }
        let stretch = self.far_stretch(from_px, to_px);
        let is_loud = |thing: &EventNow| {
            let lane = self.farthest_far_lane_from(thing.body_place);
            self.pass_net_beside(around, thing.id, lane, from_px, to_px) > 0.0
        };
        if around.rows_in_sight().any(is_loud) {
            return false;
        }
        let shuts = |body: &EventNow| {
            body.row.detains_again()
                || body.row.is_a_boom()
                || body
                    .solid_box
                    .is_some_and(|solid| self.far_room_beside(solid) <= FAR_ROOM)
        };
        if around.bodies_centred_on(stretch).any(shuts) {
            return false;
        }
        let city = around.city;
        let first = city.world_to_tile(stretch.position + Vec2::ONE);
        let last = city.world_to_tile(stretch.end() - Vec2::ONE);
        for y in first.y..=last.y {
            for x in first.x..=last.x {
                if !city.is_open(Cell::new(x, y)) {
                    return false;
                }
            }
        }
        crossings.is_near(&city, city.world_to_tile(self.on_way))
    }

    /// **The points a walk along `lane` nets her**, from `from_px` to `to_px` along the street, while she is inside
    /// the reach of the thing, at a walk and awake: its field averaged over a whole beat less the walking decay,
    /// summed over the lane's samples. Positive is a rise in her meter over the pass.
    pub(crate) fn pass_net_beside(
        &self,
        around: &Around<'_>,
        id: EventId,
        lane: Option<Vec2>,
        from_px: f64,
        to_px: f64,
    ) -> f64 {
        let (Some(lane), Some(thing)) = (lane, around.event(id)) else {
            return 0.0;
        };
        let along = self.along_of(thing.body_place);
        let reach = thing.row.heard_within();
        let mut net = 0.0;
        let mut px = (along - reach).max(from_px);
        let to = (along + reach).min(to_px);
        while px <= to {
            let field = around
                .events
                .mean_at(id, lane + self.axis * (px - self.along_of(lane)));
            if field > 0.0 {
                net += (field - tuning::EXCITEMENT_DECAY_WALKING) * PASS_STEP / tuning::WALK_SPEED;
            }
            px += PASS_STEP;
        }
        net
    }

    /// Whether `point` stands across the street: within the far sidewalk's band.
    pub(crate) fn stands_across(&self, point: Vec2) -> bool {
        if self.far_lanes.is_empty() {
            return false;
        }
        let offset = self.across_of(point);
        offset >= self.far_edge(true) && offset <= self.far_edge(false)
    }

    /// Whether `point` still stands on her side of the street: on her own sidewalk's lanes or the carriageway.
    pub(crate) fn is_on_her_side(&self, point: Vec2) -> bool {
        if self.far_lanes.is_empty() {
            return false;
        }
        let toward = self.toward_the_far_side();
        let offset = self.across_of(point) * toward;
        let away = if toward > 0.0 {
            self.edge_minus
        } else {
            self.edge_plus
        };
        offset >= -away && offset < self.far_near
    }

    pub(crate) fn is_between_the_sidewalks(&self, point: Vec2) -> bool {
        if self.far_lanes.is_empty() {
            return false;
        }
        let toward = self.toward_the_far_side();
        let offset = self.across_of(point) * toward;
        let near = if toward > 0.0 {
            self.edge_plus
        } else {
            self.edge_minus
        };
        offset >= near && offset <= self.far_near
    }

    /// Whether `direction`, a unit heading, is headed across the street toward its far sidewalk: a diagonal counts.
    pub(crate) fn is_headed_across(&self, direction: Vec2) -> bool {
        if self.far_lanes.is_empty() || direction.is_zero_approx() {
            return false;
        }
        direction.dot(self.across) * self.toward_the_far_side()
            >= direction.dot(self.axis).abs() - ACROSS_SLACK
    }

    /// Whether the far sidewalk lies behind the way she walks: the mirror of [`FarSidewalk::is_headed_across`].
    pub(crate) fn is_headed_from_the_far_side(&self, direction: Vec2) -> bool {
        if self.far_lanes.is_empty() || direction.is_zero_approx() {
            return false;
        }
        -direction.dot(self.across) * self.toward_the_far_side()
            >= direction.dot(self.axis).abs() - ACROSS_SLACK
    }

    fn toward_the_far_side(&self) -> f64 {
        signf(self.across_of(self.far_lanes[0]))
    }

    /// The far sidewalk's low or high edge across her line, negative on the other side of it.
    fn far_edge(&self, low: bool) -> f64 {
        if self.toward_the_far_side() > 0.0 {
            return if low { self.far_near } else { self.far_end };
        }
        if low { -self.far_end } else { -self.far_near }
    }

    fn far_room_beside(&self, body: Rect) -> f64 {
        let offset = self.across_of(body.center());
        let half = self.half_across(body);
        (self.far_edge(false) - (offset + half)).max((offset - half) - self.far_edge(true))
    }

    fn half_across(&self, body: Rect) -> f64 {
        self.across.dot(body.size).abs() * 0.5
    }

    fn band(&self, low: f64, high: f64, from_px: f64, to_px: f64) -> Rect {
        let corner = self.on_way + self.across * low + self.axis * from_px;
        let far = self.on_way + self.across * high + self.axis * to_px;
        Rect::at(corner, Vec2::ZERO).expand(far)
    }

    /// **The tiles that follow each other across the street from her line**, toward its `toward` side, as the near
    /// and the far edge of each from her line: from the one `skipped` tiles out, whose near edge is `from` away, up
    /// to `cap` of them, sidewalk or carriageway. The caps are the street's own counts, so a run stays in one
    /// street. The tile beside her line is looked up half a least tile out.
    fn tiles_run(
        &self,
        city: CityNow<'_>,
        toward: f64,
        skipped: usize,
        from: f64,
        sidewalk: bool,
        cap: i64,
    ) -> Vec<Vec2> {
        let mut run = Vec::new();
        let step = (self.across * toward).to_cell();
        let skipped = i32::try_from(skipped).expect("a street is a few tiles wide");
        let beside = self.on_way + self.across * toward * (tuning::TILE_SIZE as f64 * 0.5);
        let mut tile = city.world_to_tile(beside) + step * Cell::new(skipped, skipped);
        let mut near = from;
        for _ in 0..cap {
            let kind = city.tile_at(tile);
            let wanted = if sidewalk {
                kind == TileType::Sidewalk
            } else {
                kind == TileType::Road || kind == TileType::Crossing
            };
            if !wanted {
                break;
            }
            let size = city.grid().size_of(tile);
            let far = near + if step.x != 0 { size.x() } else { size.y() };
            run.push(Vec2::new(near, far));
            near = far;
            tile += step;
        }
        run
    }
}

/// Where the middle of a tile across lies, for its near and far edge.
fn middle(tile: Vec2) -> f64 {
    (tile.x() + tile.y()) * 0.5
}

/// Where she stands to a thing's street: on her side of it, crossing it, or across it.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum HerPlace {
    OnHerSide,
    CrossingIt,
    AcrossIt,
}

/// **Where she stands relative to `street` at `frame`.** Crossing it is on its carriageway or stripes headed across;
/// across it is on its far sidewalk; every other place is her side, her own street's junction stripes included,
/// which cross a side street.
pub(crate) fn her_place(street: &FarSidewalk, city: CityNow<'_>, frame: &HintFrame) -> HerPlace {
    let here = frame.position;
    if street.stands_across(here) {
        return HerPlace::AcrossIt;
    }
    if street.is_between_the_sidewalks(here)
        && street.is_headed_across(frame.heading)
        && city.is_carriageway(city.world_to_tile(here))
    {
        return HerPlace::CrossingIt;
    }
    HerPlace::OnHerSide
}

#[cfg(test)]
mod tests;
