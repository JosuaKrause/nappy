//! Rules two parts have to work out alike, taken over from the old contract scripts: the boxes of junctions, the
//! crosswalks that are hers, what a source will have netted her, the mark over her head, a warning's clock. Each stands
//! here once, since two copies that differ in a last digit would let two parts disagree about one moment.

use crate::{
    Alert, BabyNow, Brakes, EventNow, EventPhase, ExcitementSources, HerNow, LiveEvents, SourceId,
    decay_taken_over,
};
use base::crowd_numbers::{CAR_ZEBRA_WAIT_RADIUS, junction_at};
use base::floats::{clampf, fposmod, maxf, minf, signf};
use base::{
    Cell, HerGround, Rect, StreetKind, StreetLattice, Vec2, VehicleFootprint, tuning, vehicle_touch,
};
use facts::{BodyStance, CityNow, EventPlan, TrafficSignals, WorldMap};
use rows::event_def::Look;
use rows::{EventDef, PictureSizes, event_pictures, kit_fire};
use std::rc::Rc;

/// The junction boxes along a street, by their number from its beginning. Replaces `src/crowd/junction_boxes.gd`:
/// positions in px along the street, `forward` for one that goes the way they grow.
pub mod junction_boxes {
    use base::StreetSection;
    use facts::CrowdLanes;

    /// The middle of box `index`.
    pub fn center(crossing: &StreetSection, index: i32) -> f64 {
        crossing.middle_px(i64::from(index))
    }

    /// The box `along` lies in, `None` between two.
    pub fn holding(crossing: &StreetSection, along: f64) -> Option<i32> {
        let index = CrowdLanes::corridor_at(crossing, along);
        (index >= 0).then_some(index as i32)
    }

    /// The next box whose near edge is not passed yet.
    pub fn ahead(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        holding(crossing, along).unwrap_or_else(|| below(crossing, along) + i32::from(forward))
    }

    /// The next box that lies wholly past `along`, the one it stands in left out.
    pub fn past(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        match holding(crossing, along) {
            Some(inside) => inside + if forward { 1 } else { -1 },
            None => ahead(crossing, along, forward),
        }
    }

    /// The last box left behind.
    pub fn behind(crossing: &StreetSection, along: f64, forward: bool) -> i32 {
        holding(crossing, along).unwrap_or_else(|| below(crossing, along) + i32::from(!forward))
    }

    /// Where one that goes so comes into box `index`.
    pub fn entry(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        let index = i64::from(index);
        if forward {
            crossing.start_px(index)
        } else {
            crossing.end_px(index)
        }
    }

    /// Where it leaves it.
    pub fn exit(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        let index = i64::from(index);
        if forward {
            crossing.end_px(index)
        } else {
            crossing.start_px(index)
        }
    }

    /// The last place short of box `index` that keeps its crosswalk free.
    pub fn short_of(crossing: &StreetSection, index: i32, forward: bool) -> f64 {
        entry(crossing, index, forward) + if forward { -1.0 } else { 1.0 }
    }

    /// The box at or below `along`: the one it lies in, or the last one toward the low end.
    fn below(crossing: &StreetSection, along: f64) -> i32 {
        crossing.index_at_px(along) as i32
    }
}

/// What she is to a vehicle: the ground she stands on, where she goes, and the crosswalks she may go over. Made once a
/// step for all cars by [`CrosswalkWish::her_on_the_street`]. Replaces `src/world/her_on_the_street.gd`.
#[derive(Clone, Debug, PartialEq)]
pub struct HerOnTheStreet {
    pub ground: HerGround,
    pub going: Vec2,
    pub crossings: Vec<HerCrossing>,
    /// The horn the road she is by needs, in seconds.
    pub horn_seconds: f64,
}

impl HerOnTheStreet {
    /// How far short of the ground she walks over a vehicle stands, in px.
    pub const STANDS_SHORT: f64 = 6.0;

    /// How far from her middle any of her can be soon, touching included.
    pub fn comes_to(&self) -> f64 {
        self.ground.reach()
            + vehicle_touch::TOUCHES_WITHIN
            + self.going.length() * vehicle_touch::SEES_HER_COME
    }
    /// The ground of `crossing` with what she leans over its edge, and how far short of it a vehicle stands for her.
    pub fn leans_over(&self, crossing: &HerCrossing) -> Rect {
        crossing
            .ground
            .grow(self.ground.reach() + Self::STANDS_SHORT)
    }
    /// Whether anything of hers, where she can be soon or one of her crosswalks, is on `way`, ground that holds all a
    /// vehicle will drive over: what lets a car far from her ask nothing more.
    pub fn is_near(&self, way: Rect) -> bool {
        let soon = Rect::at(self.ground.middle(), Vec2::ZERO).grow(self.comes_to());
        let leans = self.crossings.iter().map(|one| self.leans_over(one));
        leans.fold(soon, Rect::merge).intersects(way)
    }
}

/// A crosswalk near her, as ground she may go over: from when it is hers, until she is at a curb. Replaces
/// `src/world/her_crossing.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HerCrossing {
    pub ground: Rect,
    /// The road it lies over runs up the picture.
    pub road_runs_up: bool,
    /// Seconds until it is hers for a car that drives over it; 0 for now, infinite for never. Asked by
    /// [`HerCrossing::seconds_until_hers`], since it is not all of the answer.
    pub hers_in: f64,
    /// She wants to cross here; and she is on its road or walks to it, as against standing at the curb.
    pub wants_to_cross: bool,
    pub steps_out: bool,
}

impl HerCrossing {
    /// In how many seconds she has the right to it against a vehicle: at once against one that turns onto it out of another
    /// street, which has no light of its own there and gives no whole horn.
    pub fn seconds_until_hers(&self, turns_onto_it: bool) -> f64 {
        if turns_onto_it { 0.0 } else { self.hers_in }
    }
    /// Its ground with all of her on it as far along the street as she is, while she steps out: her stroller past its end is
    /// in the way of a vehicle that has only just left it.
    pub fn ground_with(&self, her: &HerGround) -> Rect {
        if !self.steps_out {
            return self.ground;
        }
        let along = if self.road_runs_up {
            Vec2::DOWN
        } else {
            Vec2::RIGHT
        };
        let mut whole = self.ground;
        for circle in her.circles() {
            let middle =
                self.nearest_to(circle.middle) * (Vec2::ONE - along) + circle.middle * along;
            let reach = along * circle.radius();
            whole = whole.expand(middle - reach).expand(middle + reach);
        }
        whole
    }
    /// The place on it nearest to `from`.
    pub fn nearest_to(&self, from: Vec2) -> Vec2 {
        from.clamp(self.ground.position, self.ground.end())
    }
}

/// Follows her along the curbs, once a step, and says which crosswalks are hers: the one answer for the crowd's cars and
/// the events'. `crowd` keeps it and lets it follow her in the crowd's step before the cars are told of her, so
/// the events' cars, which step earlier, read the one of the step before. Replaces `src/world/crosswalk_wish.gd`.
///
/// She wants to cross a street while she is on its road at a crosswalk; standing at the curb at the end of one, on the
/// half of the sidewalk against the road, or walking there in any direction but away from the road, for the first
/// [`CrosswalkWish::HOLDS_SECONDS`] of every turn, so that the traffic goes on past somebody who only stands there; and
/// walking toward a crosswalk near it. At the curb of a main road her light tells her when to walk, so standing there is
/// no wish. Being near is not wanting.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CrosswalkWish {
    /// What is known of her on the streets that run up the picture, and on those across it.
    up: AtAStreet,
    across: AtAStreet,
    /// She stepped onto the crosswalk of the one direction, or the other, with the right to it, which is hers until she
    /// is off that road.
    kept_up: bool,
    kept_across: bool,
    crossings: Vec<HerCrossing>,
}

/// What is known of her on the street of one direction.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
struct AtAStreet {
    /// Seconds she has stood at the curb, wrapped at the two halves of a turn together.
    stood: f64,
    /// Which side of the road she was last at the curb on, -1 for the low side and 1 for the high one, 0 for neither.
    curb: i8,
    on_the_road: bool,
    wants: bool,
    /// Whether she is on the road at the crosswalk or walks toward it, and whether she stands level with it.
    steps_out: bool,
    beside: bool,
}

impl CrosswalkWish {
    /// How long a car waits for somebody standing at the curb: long enough to see it stand and to step off.
    const HOLDS_SECONDS: f64 = 5.0;
    /// How long the traffic then goes on before it waits for her again: enough for the cars that queued to leave.
    const GOES_SECONDS: f64 = 6.0;
    /// How far past the end of the paint, along the street, the curb still belongs to the crosswalk: about her width.
    const CURB_PAST_THE_PAINT: f64 = 12.0;
    /// The least cosine between how she walks and the way to a place for her to be walking toward it: within 45 degrees.
    const TOWARD: f64 = 0.7;
    /// How far past the end of the paint the ground she comes to next is hers: a third of a second of her run.
    const CUTS_THE_CORNER_BY: f64 = tuning::RUN_SPEED / 3.0;
    /// How far along a street a crosswalk is looked for as ground she may get to.
    const NEAR_HER: f64 = tuning::CAR_ZEBRA_SIGHT;
    /// How far off a street's sidewalk she counts as coming to its crosswalks: as far as she runs while the fastest car
    /// comes to a stand.
    const COMES_TO_IT: f64 =
        tuning::RUN_SPEED * (Brakes::NOTICES_WITHIN + tuning::CAR_SPEED.y() / tuning::CAR_BRAKE);

    /// One step of `delta` seconds. The lights say from when a crosswalk of the main road is hers.
    pub fn follow(
        &mut self,
        delta: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        lights: &TrafficSignals,
    ) {
        let Some(lattice) = world.lattice() else {
            self.forget();
            return;
        };
        Self::look(&mut self.up, true, delta, her, world, lattice);
        Self::look(&mut self.across, false, delta, her, world, lattice);
        self.crossings.clear();
        let street = AStreet {
            world,
            lights,
            lattice,
            her_at: her.place,
        };
        self.kept_up = street.find_the_crossings(
            true,
            &self.up,
            her.velocity.y(),
            self.kept_up,
            &mut self.crossings,
        );
        self.kept_across = street.find_the_crossings(
            false,
            &self.across,
            her.velocity.x(),
            self.kept_across,
            &mut self.crossings,
        );
    }

    /// Nobody is there.
    pub fn forget(&mut self) {
        *self = Self::default();
    }

    /// What she is to a vehicle now.
    pub fn her_on_the_street(&self, her: &HerNow, world: &dyn WorldMap) -> HerOnTheStreet {
        let road = world.road_px_at(world.world_to_tile(her.place));
        HerOnTheStreet {
            ground: her.ground,
            going: her.velocity,
            crossings: self.crossings.clone(),
            horn_seconds: tuning::car_horn_time(road),
        }
    }

    /// Where she is on the streets of one direction, and whether she wants to cross there.
    fn look(
        side: &mut AtAStreet,
        vertical: bool,
        delta: f64,
        her: &HerNow,
        world: &dyn WorldMap,
        lattice: &StreetLattice,
    ) {
        side.wants = false;
        side.steps_out = false;
        side.beside = false;
        let street = lattice.streets(vertical);
        let (cross, along) = across_and_along(vertical, her.place);
        let into = street.into_px(cross);
        let paint = if into <= street.width_px() {
            nearest_paint(world, lattice, vertical, street.index_at_px(cross), along)
        } else {
            None
        };
        let Some(paint) = paint else {
            side.leaves_the_curb();
            return;
        };
        let to_the_paint = clampf(along, paint.x(), paint.y()) - along;
        side.beside = to_the_paint.abs() <= Self::CURB_PAST_THE_PAINT;
        let low = street.sidewalk_px();
        let high = low + street.road_px();
        if into > low && into < high {
            side.on_the_road = true;
            side.wants = true;
            side.steps_out = true;
            return;
        }
        let nearer: i8 = if into <= low { -1 } else { 1 };
        // The way to the nearest of the paint, across and along the street, and how she walks, measured alike.
        let to_the_road = if nearer < 0 { low - into } else { high - into };
        let way = Vec2::new(to_the_road, to_the_paint);
        let velocity = her.velocity;
        let pace = if vertical {
            velocity
        } else {
            Vec2::new(velocity.y(), velocity.x())
        };
        let walks = world.ground_rule().travel().length(velocity) > tuning::IDLE_SPEED_THRESHOLD;
        let heading = pace.normalized();
        side.steps_out = walks && heading.dot(way.normalized()) >= Self::TOWARD;
        side.wants = side.steps_out;
        if to_the_road.abs() > street.sidewalk_px() * 0.5 || !side.beside {
            side.leaves_the_curb();
            return;
        }
        if side.on_the_road {
            // Off the road where she stepped onto it is a start given up, and she waits as before.
            side.stood = if side.curb != nearer {
                Self::HOLDS_SECONDS
            } else {
                0.0
            };
            side.on_the_road = false;
        }
        side.curb = nearer;
        let leaves = walks && heading.x() * signf(to_the_road) <= -Self::TOWARD;
        let tile = world.world_to_tile(her.place);
        let a_light_tells_her = world.street_kind_at(vertical, tile) == StreetKind::Main;
        side.wants =
            side.wants || (side.stood < Self::HOLDS_SECONDS && !leaves && !a_light_tells_her);
        side.stood = fposmod(side.stood + delta, Self::HOLDS_SECONDS + Self::GOES_SECONDS);
    }
}

impl AtAStreet {
    /// She is at no curb of this direction: what was counted there begins again.
    fn leaves_the_curb(&mut self) {
        self.stood = 0.0;
        self.curb = 0;
        self.on_the_road = false;
    }
}

/// What the crosswalks near her are read from, lent for one step.
struct AStreet<'a> {
    world: &'a dyn WorldMap,
    lights: &'a TrafficSignals,
    lattice: &'a StreetLattice,
    her_at: Vec2,
}

impl AStreet<'_> {
    /// Adds the crosswalks near her over the streets that run up the picture (`vertical`) or across it, and answers
    /// whether she is on that road with the right to it, `kept` from before or hers now. She `goes_along` the street at so
    /// many px a second.
    ///
    /// **She has the right to a crosswalk over an ordinary street always**, a light there or not, and over the main road
    /// from her green, never with the power out: what drives along the main road then owes her its horn alone.
    fn find_the_crossings(
        &self,
        vertical: bool,
        side: &AtAStreet,
        goes_along: f64,
        kept: bool,
        found: &mut Vec<HerCrossing>,
    ) -> bool {
        let (world, lattice) = (self.world, self.lattice);
        let street = lattice.streets(vertical);
        let (cross, along) = across_and_along(vertical, self.her_at);
        let mut index = street.index_at_px(cross);
        let mut into = street.into_px(cross);
        if into - street.width_px() > CrosswalkWish::COMES_TO_IT {
            // Beside a block, and no nearer to the street on this side of it: the next one's.
            index += 1;
            into = cross - street.start_px(index);
            if into < -CrosswalkWish::COMES_TO_IT {
                return false;
            }
        }
        let on_the_road =
            into > street.sidewalk_px() && into < street.sidewalk_px() + street.road_px();
        let low = street.start_px(index) + street.sidewalk_px();
        let on_its_line = if vertical {
            Vec2::new(low, along)
        } else {
            Vec2::new(along, low)
        };
        let is_main =
            world.street_kind_at(vertical, world.world_to_tile(on_its_line)) == StreetKind::Main;
        let crossing = lattice.cross_streets(vertical);
        let axis = world.grid().axis(vertical);
        let mut keeps = false;
        for paint in paints_along(world, lattice, vertical, index, along) {
            let gap = (clampf(along, paint.x(), paint.y()) - along).abs();
            if gap > CrosswalkWish::NEAR_HER {
                continue;
            }
            let middle = axis.index_at((paint.x() + paint.y()) * 0.5);
            let junction = junction_at(crossing.index_at(middle), index, vertical);
            let is_lit = self.lights.is_signalled(junction);
            let mut hers_in = 0.0;
            if is_main && !(on_the_road && kept) {
                hers_in = if is_lit {
                    self.lights.seconds_until_green(junction, !vertical)
                } else {
                    f64::INFINITY
                };
            }
            let is_at_it = gap <= CAR_ZEBRA_WAIT_RADIUS;
            keeps = keeps || (on_the_road && is_at_it && hers_in == 0.0);
            // While she walks it she is waited for beside the paint too, the corner she cuts included, as far as she is
            // and comes to next: a car's side beside her is in her way before she is level with it. On its road she is
            // waited for as she comes to it along the street, before she is there. So is somebody who walks to the road at
            // the paint and will leave it.
            let mut ends = paint;
            let steps_out = side.steps_out && is_at_it;
            let next = along + goes_along * vehicle_touch::SEES_HER_COME;
            let comes_to_it =
                (clampf(next, paint.x(), paint.y()) - next).abs() <= CAR_ZEBRA_WAIT_RADIUS;
            if (on_the_road && (is_at_it || comes_to_it)) || (steps_out && gap == 0.0) {
                let beside = Vec2::new(
                    paint.x() - CrosswalkWish::CUTS_THE_CORNER_BY,
                    paint.y() + CrosswalkWish::CUTS_THE_CORNER_BY,
                );
                let here = clampf(along, beside.x(), beside.y());
                let next = clampf(next, beside.x(), beside.y());
                ends = Vec2::new(
                    minf(paint.x(), minf(here, next)),
                    maxf(paint.y(), maxf(here, next)),
                );
            }
            // Where a light decides, it tells her when, and standing there is no wish.
            let wants = steps_out
                || (side.wants
                    && side.beside
                    && gap <= CrosswalkWish::CURB_PAST_THE_PAINT
                    && !is_lit
                    && !is_main);
            let at = if vertical {
                Vec2::new(low, ends.x())
            } else {
                Vec2::new(ends.x(), low)
            };
            let size = Vec2::new(street.road_px(), ends.y() - ends.x());
            let size = if vertical {
                size
            } else {
                Vec2::new(size.y(), size.x())
            };
            found.push(HerCrossing {
                ground: Rect::at(at, size),
                road_runs_up: vertical,
                hers_in,
                wants_to_cross: wants,
                steps_out,
            });
        }
        on_the_road && (kept || keeps)
    }
}

/// A place as a street of one direction counts it: across its width, and along it.
fn across_and_along(vertical: bool, at: Vec2) -> (f64, f64) {
    if vertical {
        (at.x(), at.y())
    } else {
        (at.y(), at.x())
    }
}

/// The low and the high end, along the street, of the nearest crosswalk over street `index` within
/// [`CAR_ZEBRA_WAIT_RADIUS`] of `along`; of two as near the further along.
fn nearest_paint(
    world: &dyn WorldMap,
    lattice: &StreetLattice,
    vertical: bool,
    index: i64,
    along: f64,
) -> Option<Vec2> {
    let mut best = None;
    let mut nearest = CAR_ZEBRA_WAIT_RADIUS;
    for ends in paints_along(world, lattice, vertical, index, along) {
        let gap = (clampf(along, ends.x(), ends.y()) - along).abs();
        if gap <= nearest {
            nearest = gap;
            best = Some(ends);
        }
    }
    best
}

/// The low and the high end, along the street, of every crosswalk over street `index` within
/// [`CrosswalkWish::NEAR_HER`] of the tile `along` is on, and of one a tile further off at the most, from the low end up.
fn paints_along<'a>(
    world: &'a dyn WorldMap,
    lattice: &StreetLattice,
    vertical: bool,
    index: i64,
    along: f64,
) -> impl Iterator<Item = Vec2> + 'a {
    let axis = world.grid().axis(vertical);
    let street = lattice.streets(vertical);
    let road = street.start_of(index) + street.road_start();
    let here = axis.index_at(along);
    let mut tile = axis.index_at(axis.start_of(here) - CrosswalkWish::NEAR_HER);
    let last = axis.index_at(axis.start_of(here + 1) + CrosswalkWish::NEAR_HER);
    let is_painted = move |one: i64| {
        world.is_crossing(if vertical {
            Cell::new(road as i32, one as i32)
        } else {
            Cell::new(one as i32, road as i32)
        })
    };
    std::iter::from_fn(move || {
        while tile <= last {
            if !is_painted(tile) {
                tile += 1;
                continue;
            }
            let mut first = tile;
            while is_painted(first - 1) {
                first -= 1;
            }
            while is_painted(tile) {
                tile += 1;
            }
            return Some(Vec2::new(axis.start_of(first), axis.start_of(tile)));
        }
        None
    })
}

/// A source of excitement as its owner knows it: what it gives where, and later. Implemented by an event's core and by
/// a body of the crowd, so that the sums below stand once.
///
/// **It is asked for no reach.** The sums ask it at every place and moment, so [`Gives::gives_at`] answers 0 where it
/// cannot be felt, which is what the old skips by reach and by the silent distance come to.
pub trait Gives {
    /// What it gives at `at` when it will be `after` seconds older and gone on as it goes, a second, walls counted.
    fn gives_at(&self, world: &dyn WorldMap, at: Vec2, after: f64) -> f64;
    /// How long it still gives anything, in seconds.
    fn horizon(&self) -> f64;
    /// Whether its own way brings its deadly reach over her and the stroller, standing still on this ground: a car of the
    /// events counts her on the carriageway alone, which the world says.
    fn strikes(&self, world: &dyn WorldMap, her: &HerGround) -> bool;
    /// px a second it goes on at while the next seconds are reckoned, zero for one that stands. **One that moves has to
    /// answer it**: where neither it nor she moves nothing changes and it has no cost ahead ([`expected_impact`]).
    fn goes_at(&self) -> Vec2 {
        Vec2::default()
    }
    /// Whether the next seconds are reckoned at all; one that is taken as it is now has no cost ahead.
    fn is_reckoned_ahead(&self) -> bool {
        true
    }
    /// The points a chase costs somebody at `at` if it catches her, 0 for one that chases nobody: its cost ahead is never
    /// less than that.
    fn costs_if_it_catches(&self, at: Vec2) -> f64 {
        let _ = at;
        0.0
    }
    /// Whether it gives nothing to her, who is at `at` and goes on at `velocity`, now and at every moment the sums look
    /// ahead to ([`tuning::EXPECTED_IMPACT_HORIZON`]), however it and she close in on each other: then the sums leave it
    /// out without asking moment by moment. `false` where it cannot tell, and it is asked.
    fn is_out_of_reach(&self, at: Vec2, velocity: Vec2) -> bool {
        let _ = (at, velocity);
        false
    }
}

/// A source that gives the same everywhere for as long as it lasts.
#[derive(Clone, Copy, Debug)]
pub struct FakeGives {
    pub gives: f64,
    pub lasts: f64,
    pub strikes: bool,
}

impl Gives for FakeGives {
    fn gives_at(&self, _world: &dyn WorldMap, _at: Vec2, after: f64) -> f64 {
        if after <= self.lasts { self.gives } else { 0.0 }
    }
    fn horizon(&self) -> f64 {
        self.lasts
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        self.strikes
    }
}

/// The places round which units are drawn ahead for a way that is kept: every eighth tile of it, and its last. Replaces
/// `WayConfirmation.ground_round()`.
pub fn ground_round(way: &[base::Cell], world: &dyn WorldMap) -> Vec<Vec2> {
    let every_eighth = way.iter().step_by(8).chain(way.last());
    every_eighth
        .map(|tile| world.tile_to_world(*tile))
        .collect()
}

/// Slack on each reach in px, so that a rounding of a plan's own distances never leaves out one it would count.
const PLAN_SLACK: f64 = 0.5;

/// Those of `among` whose box comes within `spacing` of `ground`, or within their own field where that is wider, by
/// their place in the list. The first look every rule takes. Replaces `src/events/model/plan_boxes.gd`; what it kept to
/// be quick is an implementer's own matter.
pub fn plans_near(ground: Rect, spacing: f64, among: &[&EventPlan]) -> Vec<usize> {
    let (from, to) = (ground.position, ground.end());
    let is_near = |plan: &EventPlan| {
        if !plan.is_placed() {
            return false;
        }
        let held = plan.bounds();
        let reach = maxf(spacing, plan.field_reach()) + PLAN_SLACK;
        let across = maxf(
            maxf(held.position.x() - to.x(), from.x() - held.end().x()),
            0.0,
        );
        let down = maxf(
            maxf(held.position.y() - to.y(), from.y() - held.end().y()),
            0.0,
        );
        across * across + down * down < reach * reach
    };
    let near = among.iter().enumerate().filter(|(_, plan)| is_near(plan));
    near.map(|(line, _)| line).collect()
}

/// Whether a body of `row` here stands over the foot of a tree or a lamp, or in a tree's pit where it keeps off those.
/// Replaces `src/events/model/street_rules/fixture_ground_rule.gd`, whose verdict over a plan is this one for a plan that
/// stands still.
pub fn stands_over_a_foot(city: CityNow<'_>, row: &EventDef, at: Vec2, facing: Vec2) -> bool {
    if !row.has_a_body() || row.stands_in_ranks() {
        return false;
    }
    let (row, stance) = stance_of(city, row, at, facing);
    is_in_a_pit(city, &row, &stance) || city.map.fixtures().has_a_foot_under(&stance.pieces())
}

/// How `row` stands at `at`. The stance holds its row by a counted reference, so the row is copied for it.
fn stance_of(
    city: CityNow<'_>,
    row: &EventDef,
    at: Vec2,
    facing: Vec2,
) -> (Rc<EventDef>, BodyStance) {
    let row = Rc::new(row.clone());
    let stance = BodyStance::of(&city, &row, at, facing);
    (row, stance)
}

fn is_in_a_pit(city: CityNow<'_>, row: &EventDef, stance: &BodyStance) -> bool {
    if !row.body().keeps_off_tree_pits() {
        return false;
    }
    let ground = if row.body().stands_on_its_ground() {
        stance.parked_ground()
    } else {
        stance.ground_it_covers().bounds(0.0)
    };
    city.map.fixtures().has_a_pit_under(ground)
}

/// The pit alone, for a wall that may stand over a foot.
pub fn stands_in_a_pit(city: CityNow<'_>, row: &EventDef, at: Vec2, facing: Vec2) -> bool {
    if !row.has_a_body() || row.stands_in_ranks() || !row.body().keeps_off_tree_pits() {
        return false;
    }
    let (row, stance) = stance_of(city, row, at, facing);
    is_in_a_pit(city, &row, &stance)
}

/// The middle of what burns of a house front that is on fire, in px along the front from its foot, `None` where nothing
/// does: a fire on any one tile of a front burns its whole width. The engine stops before it. Replaces
/// `BuildingFire.middle()`.
///
/// Half way between the west end of the first window, door, shop or way into a public house that burns and the east end of
/// the last, each as wide as the picture of its fire with no flame out of it (`sizes`). A window the fire leaves out
/// counts for nothing, and so does the hole in the roof.
pub fn middle_of_the_fire(parts: &crate::FrontParts, sizes: &PictureSizes) -> Option<f64> {
    let (mut from, mut to) = (f64::INFINITY, f64::NEG_INFINITY);
    let mut burn = |opening: kit_fire::Loop, at: Vec2| {
        let size = event_pictures::native_size(sizes, &opening.picture(0));
        let lit = Rect::at(at - opening.ground_point(), size);
        from = minf(from, lit.position.x());
        to = maxf(to, lit.end().x());
    };
    for &(window, at) in &parts.windows {
        if parts.kept_from_fire.contains(&window) {
            continue;
        }
        // A ground floor's window has bars, and only one of an upper floor is told tall.
        let which = match (window.y, parts.in_stone.contains(&window)) {
            (0, false) => kit_fire::Opening::Barred,
            (0, true) => kit_fire::Opening::BarredInStone,
            (_, true) => kit_fire::Opening::InStone,
            (_, false) if parts.tall.contains(&window) => kit_fire::Opening::Tall,
            (_, false) => kit_fire::Opening::Plain,
        };
        burn(kit_fire::window(which, kit_fire::Flame::Inside), at);
    }
    if let Some(at) = parts.entrance {
        burn(kit_fire::door(), at);
    }
    for &at in &parts.shops {
        burn(kit_fire::shop(), at);
    }
    if let Some(at) = parts.portico {
        burn(kit_fire::porch(), at);
    }
    if let Some((which, at)) = parts.stone_entrance {
        burn(kit_fire::entrance(which), at);
    }
    (from <= to).then_some((from + to) * 0.5)
}

/// The car that is called to a front, whose ground the road has to hold.
const ENGINE: &str = "fire_truck";

/// How much unbroken road a front's street needs on one side, but for the length of the engine, in px. The engine is
/// created out of her sight, level with her or further up: the width of the view, what its shadow reaches past it, the
/// road its warning wants open beyond for as far as her view can come in the badge's second, with the longest lead a run
/// may ask to grow, and the steps it is looked for in.
const ROOM_BUT_FOR_ITS_LENGTH: f64 =
    835.0 + tuning::RUN_SPEED * tuning::WARNING_ALONE_MAX + tuning::CAMERA_LEAD_GROWS_ACROSS_MOST;

/// Road a car drives on at `tile`: asphalt or a crosswalk, and no pedestrian street's paving.
fn is_open_road(city: CityNow<'_>, tile: Cell) -> bool {
    let map = city.map;
    city.in_bounds(tile)
        && (map.is_carriageway(tile) || map.is_crossing(tile))
        && map.is_driveable_at(false, tile)
}

fn is_paved(city: CityNow<'_>, tile: Cell) -> bool {
    city.in_bounds(tile) && !city.map.is_driveable_at(false, tile)
}

/// Whether the street across the screen whose road's first row is `row` meets a pedestrian street anywhere, asked of the
/// middle of each of its blocks and boxes: a precinct paves the whole of either.
fn meets_paving(city: CityNow<'_>, row: i32) -> bool {
    let up = city.map.lattice().up();
    let last = up.index_at(i64::from(city.map.size_in_tiles().x - 1));
    (0..=last).any(|index| {
        let tiles = [up.start_of(index) + up.road_start(), up.block_middle(index)];
        tiles
            .iter()
            .any(|x| is_paved(city, Cell::new(*x as i32, row)))
    })
}

/// Whether the road before a house front is too short for the engine that comes to it, on both sides. The stops
/// themselves are [`crate::GroundForRows::stops_for`]. Replaces `src/events/model/roads_to_a_front.gd`.
pub fn is_short_of_road(city: CityNow<'_>, front: base::Cell) -> bool {
    let map = city.map;
    let across = map.lattice().across();
    let offset = i64::from(map.corridor_offsets(front).y);
    if offset < 0 {
        return false;
    }
    let road = Cell::new(front.x, front.y + (across.road_start() - offset) as i32);
    if !meets_paving(city, road.y) {
        return false;
    }
    // The first tile of the row each way from the road tile that is no road, itself where it is none.
    let wide = map.size_in_tiles().x;
    let is_road = |x: i32| is_open_road(city, Cell::new(x, road.y));
    let west = (0..=road.x).rev().find(|x| !is_road(*x)).unwrap_or(-1);
    let east = (road.x..wide).find(|x| !is_road(*x)).unwrap_or(wide);
    // The road each way of the road tile's middle, kept in the 32 bits of a place as the old game keeps it.
    let left = if west == road.x {
        Vec2::ZERO
    } else {
        let grid = map.grid();
        let middle = grid.middle_of(road).x();
        Vec2::new(
            middle - grid.start_of(Cell::new(west + 1, road.y)).x(),
            grid.start_of(Cell::new(east, road.y)).x() - middle,
        )
    };
    let engine = VehicleFootprint::of(ENGINE);
    let room = ROOM_BUT_FOR_ITS_LENGTH + 2.0 * engine.half_length(false);
    if left.x() >= room || left.y() >= room {
        return false;
    }
    is_paved(city, Cell::new(west, road.y)) || is_paved(city, Cell::new(east, road.y))
}

/// Whether a thing at `at` that goes along `path` keeps `reach` px clear of every door of the day. Asked of a place
/// before it is given and of a leg before it is gone. Replaces `DoorClearanceRule.clear_of_the_doors()`.
pub fn is_clear_of_the_doors(at: Vec2, path: &[Vec2], doors: &[Vec2], reach: f64) -> bool {
    let limit = base::tuning::CHECKPOINT_EVENT_GAP + reach;
    let distance = |door: Vec2| {
        if path.len() < 2 {
            return door.distance_to(at);
        }
        let to_leg = |leg: &[Vec2]| {
            door.distance_to(base::polygons::closest_on_segment(door, leg[0], leg[1]))
        };
        path.windows(2).map(to_leg).fold(f64::INFINITY, f64::min)
    };
    doors.iter().all(|door| distance(*door) >= limit)
}

/// How long a point stays in the window the halo is colored by, in seconds: a source's ([`Landed::lately`]), her own and
/// what went out ([`crate::BabyNow::from_herself`], [`crate::BabyNow::decay_lately`]) alike. As long as the cost ahead is
/// reckoned.
pub const LANDED_WINDOW: f64 = base::tuning::EXPECTED_IMPACT_HORIZON;

/// What one source has put on her meter, kept beside the source by its owner.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Landed {
    /// In the window the halo is colored by, and since it exists.
    pub lately: f64,
    pub ever: f64,
}

/// What all sources together will put on her meter in the next seconds, and she as she was when that was found: made once
/// a picture ([`crate::PicturePart::Glows`]) by [`all_that_lands`], and read by every caret until the next one is made.
/// The root keeps it and lends it.
///
/// **A caret goes by the last picture.** She may have moved a step since; the old game's carets do the same, since a source
/// heard of her from the halo alone. A body of the crowd takes her place from here too ([`crate::CrowdBody::mark`]), an
/// event is told her place of now.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct AllThatLands {
    pub her: HerGround,
    /// px a second on the picture.
    pub her_velocity: Vec2,
    /// What goes out of the meter where she stood if nothing comes in, a second, and how much of a cost reaches it.
    pub decay_rate: f64,
    pub sensitivity: f64,
    /// Points that land from all sources together, and those that go out meanwhile.
    pub total: f64,
    pub decay_taken: f64,
}

/// The seconds from one moment ahead to the next, as the series of a source is laid out over
/// [`base::tuning::EXPECTED_IMPACT_HORIZON`]: the first stands this long after now.
pub const AHEAD_IN_STEPS_OF: f64 = 0.25;

/// Finds it for this picture: every source of every owner in the order they are listed, each one's series added up
/// moment by moment, then the baby's own part taken ([`crate::decay_taken_over`]). Replaces the sums of
/// `ExcitementHalo._pick_and_predict()`, whose order of adding it keeps.
pub fn all_that_lands(
    owners: &[&dyn ExcitementSources],
    world: &dyn WorldMap,
    her: &HerNow,
    baby: &BabyNow,
) -> AllThatLands {
    let mut series = [0.0; AHEAD_MOMENTS];
    for owner in owners {
        for source in owner.sources() {
            owner.add_what_it_will_give(source, world, her, &mut series);
        }
    }
    let mut total = 0.0;
    for moment in &mut series {
        *moment *= baby.sensitivity;
        total += *moment;
    }
    AllThatLands {
        her: her.ground,
        her_velocity: her.velocity,
        decay_rate: baby.decay_rate,
        sensitivity: baby.sensitivity,
        total: total * AHEAD_IN_STEPS_OF,
        decay_taken: decay_taken_over(baby, &series, AHEAD_IN_STEPS_OF),
    }
}

/// The moments of a series, as [`ahead_steps`] counts them, for an array made where one is needed.
const AHEAD_MOMENTS: usize = (tuning::EXPECTED_IMPACT_HORIZON / AHEAD_IN_STEPS_OF + 0.5) as usize;

/// Adds what one source will give her in each moment ahead to `series`: the body of
/// [`ExcitementSources::add_what_it_will_give`], which the owner calls for one that is not outranked.
pub fn add_what_it_will_give(
    source: &dyn Gives,
    her: &HerNow,
    world: &dyn WorldMap,
    series: &mut [f64],
) {
    if source.is_out_of_reach(her.place, her.velocity) {
        return;
    }
    if stays_as_it_is(source, her.velocity) {
        // What it gives now, held for every moment: a named approximation, as its gain of 0 is.
        let rate = source.gives_at(world, her.place, 0.0);
        if rate > 0.0 {
            series.iter_mut().for_each(|moment| *moment += rate);
        }
        return;
    }
    for (step, moment) in (1_u32..).zip(series.iter_mut()) {
        let after = f64::from(step) * AHEAD_IN_STEPS_OF;
        *moment += source.gives_at(world, her.place + her.velocity * after, after);
    }
}

/// What the source will net her in the next seconds more than it gives now, if both go on as they do, with its share of
/// what goes out taken off; never less than a chase costs that catches her. Every caret is this number. `lands` is `None`
/// for a source no picture has met yet: then she stands, and nothing goes out. Replaces
/// `ExcitementSource.expected_impact_at()`; the steps of its sum are part of what is compared, so its body keeps the old
/// order of adding.
pub fn expected_impact(
    source: &dyn Gives,
    at: Vec2,
    lands: Option<&AllThatLands>,
    world: &dyn WorldMap,
) -> f64 {
    // What the last picture found: without one she stands, nothing goes out and nothing is damped.
    let her_velocity = lands.map_or(Vec2::ZERO, |found| found.her_velocity);
    let sensitivity = lands.map_or(1.0, |found| found.sensitivity);
    let mut gross = 0.0;
    if !stays_as_it_is(source, her_velocity) {
        let current = source.gives_at(world, at, 0.0);
        let mut integral = 0.0;
        for step in 1..=ahead_steps() {
            let after = f64::from(step) * AHEAD_IN_STEPS_OF;
            let rate = source.gives_at(world, at + her_velocity * after, after);
            integral += rate * AHEAD_IN_STEPS_OF;
        }
        let gain = integral - current * tuning::EXPECTED_IMPACT_HORIZON;
        gross = maxf(gain * sensitivity, 0.0);
    }
    let mut net = 0.0;
    if gross > 0.0 {
        net = lands.map_or(gross, |found| {
            net_landed(gross, found.total, found.decay_taken)
        });
    }
    maxf(net, source.costs_if_it_catches(at))
}

/// How many moments ahead the series of a source is laid out over.
fn ahead_steps() -> u32 {
    base::floats::roundi(tuning::EXPECTED_IMPACT_HORIZON / AHEAD_IN_STEPS_OF) as u32
}

/// Whether the next seconds are not reckoned for this source: it is taken as it is now, or neither it nor she moves.
fn stays_as_it_is(source: &dyn Gives, her_velocity: Vec2) -> bool {
    (source.goes_at().is_zero_approx() && her_velocity.is_zero_approx())
        || !source.is_reckoned_ahead()
}

/// A source's share of what was landed, with its share of the decay taken off. Replaces `ExcitementSource.net_landed()`.
pub fn net_landed(landed: f64, total_landed: f64, decay: f64) -> f64 {
    if total_landed <= 0.0 {
        return 0.0;
    }
    maxf(0.0, landed - decay * (landed / total_landed))
}

/// The mark over her head that the events raise for the ground she stands on: only for what ends the day, and
/// [`Alert::Now`] only where it comes nearer; for a car of the events what [`LiveEvents::closes_on`] says. The crowd's cars raise their own. Replaces
/// `WarningBoard.warn_about_the_ground_she_is_on()`.
pub fn mark_over_her(
    events: &dyn LiveEvents,
    world: &dyn WorldMap,
    her: &HerNow,
) -> (Alert, Option<SourceId>) {
    let mut found = (Alert::None, None);
    for &id in events.ids() {
        let Some(event) = events.now(id) else {
            continue;
        };
        let level = if event.row.drives() {
            // A car that drives warns as a crowd car's horn does.
            if events.closes_on(id, world, her) {
                Alert::Soon
            } else {
                Alert::None
            }
        } else {
            mark_of(event, her)
        };
        if level > found.0 {
            found = (level, Some(SourceId::Event(id)));
        }
    }
    found
}

/// How long before the radius that ends the day the mark says now, in seconds.
const LETHAL_MARK_LEAD: f64 = 0.7;

/// The mark one event that does not drive raises.
fn mark_of(event: &EventNow, her: &HerNow) -> Alert {
    // Only what ends the day is marked: a mark for every number about to move would be one she may ignore.
    if event.phase == EventPhase::Gone || !event.row.ends_the_day() {
        return Alert::None;
    }
    // His raised hand and the van stopping are the warning, and a barrier whose guard has left it waits for nobody.
    if event.is.warning_by_his_hand_alone
        || event.phase == EventPhase::BarrierAlone
        || event.guard.is_some_and(|guard| guard.is_gone)
    {
        return Alert::None;
    }
    let core = event.row.core_within();
    let gap = event.place.distance_to(her.place) - core;
    // Soon is what cannot kill her yet, a telegraph running or a pursuer that has not noticed her, over its whole outer
    // radius, which is what it promises her time to walk out of. Now is about this moment.
    if event.is.telegraphing || event.is.waiting {
        return if gap + core <= event.row.heard_within() {
            Alert::Soon
        } else {
            Alert::None
        };
    }
    let to_her = her.place - event.place;
    if to_her.length_squared() < 1.0 {
        return Alert::Now;
    }
    // Both speeds are in it: it is down as soon as she opens the gap, and up for a thing that stands as she walks into it.
    let closing = (event.velocity - her.velocity).dot(to_her.normalized());
    if closing > 0.0 && gap <= closing * LETHAL_MARK_LEAD {
        Alert::Now
    } else {
        Alert::None
    }
}

/// How far somebody of the crowd whose middle is `distance` from hers has to be moved to stand clear of her, in px: 0
/// for one neither in `reach` nor `touched`. Replaces `Bump.overlap()`.
pub fn bump_overlap(distance: f64, touched: bool, reach: f64) -> f64 {
    // A contact begins within `reach` and lasts, once it has begun, until the two are a little further apart, so a pair
    // just moved apart is not on the threshold of the next contact.
    if distance >= tuning::BUMP_CLEAR_RADIUS || (distance >= reach && !touched) {
        return 0.0;
    }
    tuning::BUMP_CLEAR_RADIUS - distance
}

/// The way two who stand in each other are moved apart, of length 1; `heading` decides where they stand on one place.
/// Replaces `Bump.direction()`.
pub fn bump_direction(away: Vec2, heading: Vec2) -> Vec2 {
    let out = if away.length() > 0.01 {
        away.normalized()
    } else {
        Vec2::RIGHT
    };
    if out.dot(heading).abs() <= 0.5 {
        return out;
    }
    // Where straight away from her is along his way, he steps to its side: pushed down his own line he would be
    // ploughed ahead of her and never get out of the way.
    let side = Vec2::new(-heading.y(), heading.x());
    if side.dot(away) >= 0.0 { side } else { -side }
}

/// The share of a burst that is left, 0 to 1, with so many seconds of it to go. Replaces `Bump.startle_left()`.
pub fn startle_left(seconds: f64, lasts: f64) -> f64 {
    clampf(seconds / lasts, 0.0, 1.0)
}

/// A tile, as the walk is measured.
const TILE: f64 = tuning::TILE_SIZE as f64;

/// A question that had no answer, asked again only once she has gone a tile from where it was refused and a while has
/// passed. Replaces `src/events/simulation/asked_again.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct AskedAgain {
    after: f64,
    refused_at: Option<Vec2>,
    left: f64,
}

impl Default for AskedAgain {
    /// A second.
    fn default() -> Self {
        Self::after(1.0)
    }
}

impl AskedAgain {
    /// Asked again no sooner than this many seconds after a refusal.
    pub fn after(seconds: f64) -> Self {
        Self {
            after: seconds,
            refused_at: None,
            left: 0.0,
        }
    }
    pub fn refuse(&mut self, her: Vec2) {
        self.refused_at = Some(her);
        self.left = self.after;
    }
    pub fn was_refused(&self) -> bool {
        self.refused_at.is_some()
    }
    /// Whether it may be asked now; asked once a step, since it counts the time.
    pub fn is_due(&mut self, delta: f64, her: Vec2) -> bool {
        let Some(refused_at) = self.refused_at else {
            return true;
        };
        self.left -= delta;
        self.left <= 0.0 && refused_at.distance_to(her) >= TILE
    }
}

/// A warning's own clock, stated on the clock of what it warns of, so that nothing has to count it. What it was held is
/// kept apart and taken off last, as in the old game, since the two orders of one sum differ in the last digit.
/// Replaces `src/events/simulation/warning.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct WarningClock {
    /// When it began, `None` for one that does not run, how long it lasts, and how long it was held.
    began: Option<f64>,
    lasts: f64,
    held: f64,
}

impl WarningClock {
    pub fn start(&mut self, now: f64, lasts: f64) {
        *self = Self {
            began: Some(now),
            lasts,
            held: 0.0,
        };
    }
    pub fn stop(&mut self) {
        *self = Self {
            lasts: self.lasts,
            ..Self::default()
        };
    }
    pub fn is_running(&self) -> bool {
        self.began.is_some()
    }
    /// Seconds it has run at `now`, 0 for one that does not.
    pub fn elapsed(&self, now: f64) -> f64 {
        self.began.map_or(0.0, |began| now - began - self.held)
    }
    /// Seconds left at `now`; all of them for one that does not run.
    pub fn left(&self, now: f64) -> f64 {
        (self.lasts - self.elapsed(now)).max(0.0)
    }
    /// Whether it ran and is over.
    pub fn has_run(&self, now: f64) -> bool {
        self.is_running() && self.elapsed(now) >= self.lasts
    }
    /// It stands still for this long.
    pub fn hold(&mut self, seconds: f64) {
        self.held += seconds;
    }
}

/// What the crowd takes for seen. The picture between two steps, the one on the screen and the square round the
/// camera differ, and each has its question. Made by the root from the camera and the screen. Replaces
/// `src/crowd/crowd_view.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct CrowdView {
    /// The ground every drawing is asked against, larger than the screen by its margin.
    pub drawn: Rect,
    /// The ground on the screen.
    pub shown: Rect,
    /// The square round the camera that holds the picture both upright and turned; with no size while there is no camera.
    pub square: Rect,
}

impl CrowdView {
    /// Whether `at` is out of the picture however the screen is turned, by `room` px. Without a camera, whether it is out
    /// of sight of `otherwise`.
    pub fn is_beyond(&self, at: Vec2, room: f64, otherwise: Vec2) -> bool {
        if !self.square.has_area() {
            return at.distance_to(otherwise) > base::tuning::OUT_OF_SIGHT;
        }
        let half = self.square.size / 2.0;
        let off = at - (self.square.position + half);
        off.x().abs() > half.x() + room || off.y().abs() > half.y() + room
    }
}

/// The way a camera takes that is not hers, as an opening picture's. Whoever sets a car down asks whether it would
/// drive into the picture. Implemented by `day-flow`. Replaces `src/world/camera_way.gd`.
pub trait CameraWay {
    /// How far the camera is on its way, in seconds.
    fn now(&self) -> f64;
    fn point_at(&self, moment: f64) -> Vec2;
    fn ends_at(&self) -> f64;
    fn lets_a_car_drive(&self, from: Vec2, velocity: Vec2, since: f64, until: f64) -> bool;
    /// The way as a value of its own, which answers [`CameraWay::point_at`] the same for every moment after the lent one is
    /// gone. The timetable of the shot's cars keeps one, since it is asked what the picture shows later in the shot.
    fn kept(&self) -> Box<dyn CameraWay>;
}

/// A camera that stands still and minds no car.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeCameraWay(pub Vec2);

impl CameraWay for FakeCameraWay {
    fn now(&self) -> f64 {
        0.0
    }
    fn point_at(&self, _moment: f64) -> Vec2 {
        self.0
    }
    fn ends_at(&self) -> f64 {
        0.0
    }
    fn lets_a_car_drive(&self, _from: Vec2, _velocity: Vec2, _since: f64, _until: f64) -> bool {
        true
    }
    fn kept(&self) -> Box<dyn CameraWay> {
        Box::new(*self)
    }
}

/// A door of a vehicle, from its look and the way it is turned: where one gets out, and which picture shows it how far
/// open. Replaces `src/events/data/vehicle_door.gd`.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct VehicleDoor {
    slides: bool,
    is_in_the_back: bool,
    /// Its two edges along the wall it is in, from the vehicle's middle and forward, or to the right in the back.
    from: f64,
    to: f64,
    /// How far its wall is from the vehicle's middle, and how far it stands out of that wall once open.
    off: f64,
    proud: f64,
}

impl VehicleDoor {
    /// Between a vehicle and whoever got out of it, in px.
    pub const CLEAR: f64 = 1.0;
    /// Between two who get out by one door, from middle to middle, in px.
    pub const TWO_APART: f64 = 28.0;
    /// Until a sliding door is open, and until one is through a door that turns, in seconds.
    const SLIDE_TAKES: f64 = 0.15;
    const THROUGH_AFTER: f64 = 0.2;
    const SLIDE_PICTURES: u32 = 3;
    /// The cosine of how far a door that turns stands open, 70 degrees, by its bits: the old game's own.
    const OPEN_COSINE: f64 = f64::from_bits(0x3fd5_e3a8_748a_0bf7);

    /// The door the men of a vehicle that looks so get out by, `None` for a look that has none.
    pub fn of(look: Look, heading: Vec2) -> Option<Self> {
        let side_is_edge_on = heading.y().abs() > heading.x().abs();
        let (name, slides, is_in_the_back, from, to, proud) = if look == Look::FireEngine {
            ("fire_truck", false, false, 65.0, 83.4, 0.0)
        } else if look == Look::PoliceCar {
            ("police_car", false, false, -3.2, 10.6, 0.0)
        } else if look == Look::RiotVan && side_is_edge_on {
            ("riot_van", false, true, -22.4, 22.4, 0.0)
        } else if look == Look::RiotVan {
            ("riot_van", true, false, -12.0, 12.0, 3.0)
        } else if look == Look::UnmarkedVan && side_is_edge_on {
            ("unmarked_van", false, true, -20.4, 20.4, 0.0)
        } else if look == Look::UnmarkedVan {
            ("unmarked_van", true, false, -17.0, 9.0, 0.0)
        } else {
            return None;
        };
        let body = VehicleFootprint::of(name).on_the_ground();
        let wall = if is_in_the_back { body.x() } else { body.y() };
        Some(Self {
            slides,
            is_in_the_back,
            from,
            to,
            off: wall * 0.5,
            proud,
        })
    }

    /// Where the `place`th of `of` who get out stands, whose body reaches so far: along the vehicle from its middle, and
    /// out of it. One who comes out by a door that turns stands behind its open leaf.
    pub fn stands_at(&self, reach: f64, place: i64, of: i64) -> Vec2 {
        let apart = maxf(Self::TWO_APART, 2.0 * reach + Self::CLEAR);
        let across = apart * (of - 1) as f64;
        let aside = apart * place as f64 - across * 0.5;
        let out = self.off + self.proud + reach + Self::CLEAR;
        if self.is_in_the_back {
            return Vec2::new(-out, aside);
        }
        let mut along = (self.from + self.to) * 0.5;
        if !self.slides {
            let leaf_reaches_back_to = self.to - (self.to - self.from) * Self::OPEN_COSINE;
            along = minf(
                along,
                leaf_reaches_back_to - reach - Self::CLEAR - across * 0.5,
            );
        }
        Vec2::new(along + aside, out)
    }
    pub fn stands_proud(&self) -> f64 {
        self.proud
    }
    /// The picture shows its wall, `out` being the side whoever gets out goes to.
    pub fn is_in_view(&self, heading: Vec2, out: Vec2) -> bool {
        let faces = if self.is_in_the_back { -heading } else { out };
        faces.y() > -0.01
    }
    /// How many pictures it has on its way open.
    pub fn pictures(&self) -> u32 {
        if self.slides { Self::SLIDE_PICTURES } else { 1 }
    }
    /// Seconds until somebody is through.
    pub fn through_after(&self) -> f64 {
        if self.slides {
            Self::SLIDE_TAKES
        } else {
            Self::THROUGH_AFTER
        }
    }
}

/// What a day's summary, a brief, an ending says. The words are made here from the run and a screen lays them out.
/// Replaces `src/ui/summary_model.gd`.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Summary {
    pub heading: String,
    pub title: String,
    pub is_the_title_a_sentence: bool,
    pub note: String,
    /// The body's opening prose, which a screen breaks between sentences; `body` follows it as it stands.
    pub body_prose: String,
    pub body: String,
    pub brief: String,
    pub offers_to_continue: bool,
    pub tells_of_a_loss: bool,
}

/// A press that began on a button of one screen and may not press what the next one lays under the same finger.
/// Replaces `src/ui/release_latch.gd`.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct ReleaseLatch {
    held: Option<(Vec2, f64)>,
}

impl ReleaseLatch {
    pub fn arm(&mut self, center: Vec2, radius: f64) {
        self.held = Some((center, radius));
    }
    /// The finger is here now; once it has left the circle the latch is open.
    pub fn update(&mut self, finger: Vec2) {
        self.held = self
            .held
            .filter(|(center, radius)| center.distance_to(finger) <= *radius);
    }
    pub fn holds(&self) -> bool {
        self.held.is_some()
    }
}

#[cfg(test)]
mod tests;
