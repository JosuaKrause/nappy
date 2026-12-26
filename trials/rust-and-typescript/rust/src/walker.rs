//! A walker of the crowd: `LaneMover` with its `WalkerStrategy`, `LanePlan` and `WaitAtTheCurb`, function by function under
//! their names there. What only a car, an event, a closure, a body on the street or she can bring about is left out.
//! A place is 32 bits wide as Godot's Vector2 is, every other number 64.
use crate::ground::{curb_key, Curb, Rng, World, NONE, SIDEWALK};
use crate::keepers::{Keeper, NOTICE_SQ, V};
use std::f64::consts::{FRAC_1_SQRT_2, PI};

pub const DELTA: f64 = 1.0 / 30.0;
const STEER_SPEED: f64 = 90.0;
const NOTHING_AHEAD: i32 = 1 << 20;
const STANDS_BY_A_PLAN_FOR: i32 = 90;
const STEP_ASIDE: f64 = 32.0;
const STEP_ASIDE_TIME: f64 = 2.5;
const ENTRY_SPREAD: f64 = 420.0;
const NOWHERE: V = V(0.0, 0.0);

fn toward(from: f64, to: f64, by: f64) -> f64 {
    if (to - from).abs() <= by { to } else { from + sign(to - from) * by }
}
fn sign(v: f64) -> f64 { if v > 0.0 { 1.0 } else if v < 0.0 { -1.0 } else { 0.0 } }
fn is_zero(v: f64) -> bool { v.abs() < 0.00001 }
/// As Godot's clampf(), which asks nothing of the ends.
fn clamp(v: f64, a: f64, b: f64) -> f64 { if v < a { a } else if v > b { b } else { v } }

/// `WaitAtTheCurb`: no car and no red light here, so a gap is there whenever he looks.
struct AtTheCurb {
    road: i32,
    way: Option<((i32, i32, bool), f64)>,
    is_a_road: bool,
    asked_at: (i32, i32, i32, bool),
    asks_in: i32,
    is_at_it: bool,
    curb: Curb,
    place: i32,
    stands: bool,
    set_out: bool,
    steers: bool,
    settled: bool,
    turns: bool,
    line: f64,
    keeps_line: bool,
    aside_at: f64,
    aside_left: f64,
    goes: f64,
    vertical: bool,
    apart: f64,
    looks: i32,
}

pub struct Walker {
    id: u32,
    pub at: V,
    pub old: V,
    vertical: bool,
    corridor: i32,
    lane: i32,
    direction: f64,
    speed: f64,
    cruise: f64,
    centre: f64,
    junction: i32,
    detour: f64,
    to: V,
    turn_back_hold: f64,
    detour_left: f64,
    yield_left: f64,
    hurry: bool,
    tile: (i32, i32),
    tile_ground: [f32; 4],
    crossed: (i32, f64, f64),
    box_ahead: (i32, f64, f64, f64),
    scan: (i32, i32, bool, f64),
    held_by_a_body: bool,
    blocked_in: i32,
    plan_covered: f64,
    plan_ticks: i32,
    plan_step: (f64, f64),
    quiet: i32,
    went_quietly: i32,
    rng: Rng,
    c: AtTheCurb,
    pub coat: u8,
    pub walk: u8,
    pub unseen: bool,
    pub facing: u8,
    gone: f64,
    last_ground: f64,
    unseen_step: V,
}

const D: f32 = FRAC_1_SQRT_2 as f32;
pub const WAYS: [V; 8] = [V(1.0, 0.0), V(D, D), V(0.0, 1.0), V(-D, D), V(-1.0, 0.0), V(-D, -D), V(0.0, -1.0), V(D, -D)];
fn facing_after(current: u8, way: V) -> u8 {
    if way.length() <= 5.0 {
        return current;
    }
    let angle = ((way.1 as f64).atan2(way.0 as f64) * 180.0 / PI).rem_euclid(360.0);
    let candidate = ((angle + 22.5) / 45.0).floor() as u8 % 8;
    if candidate == current {
        return current;
    }
    let off = ((angle - current as f64 * 45.0 + 180.0).rem_euclid(360.0) - 180.0).abs();
    if off > 27.5 { candidate } else { current }
}

impl Walker {
    pub fn new(r: &[f64], id: u32) -> Walker {
        let at = V(r[10] as f32, r[11] as f32);
        Walker {
            id, at, old: at, to: at,
            vertical: r[4] != 0.0,
            corridor: r[5] as i32,
            lane: r[6] as i32,
            direction: r[7],
            speed: r[8],
            cruise: r[8],
            centre: r[9],
            junction: r[12] as i32,
            detour: 0.0,
            turn_back_hold: 0.0,
            detour_left: 0.0,
            yield_left: 0.0,
            hurry: false,
            tile: (0, 0),
            tile_ground: [0.0; 4],
            crossed: (-1, f64::INFINITY, f64::NEG_INFINITY),
            box_ahead: (-1, f64::INFINITY, f64::NEG_INFINITY, 0.0),
            scan: (-9999, -9999, false, 0.0),
            held_by_a_body: false,
            blocked_in: NOTHING_AHEAD,
            plan_covered: 0.0,
            plan_ticks: 0,
            plan_step: (0.0, 0.0),
            quiet: 0,
            went_quietly: 0,
            rng: Rng((r[2] as u64) << 32 | r[3] as u64),
            c: AtTheCurb {
                road: -1, way: None, is_a_road: false, asked_at: (-1, -1, -1, false), asks_in: 0, is_at_it: false,
                curb: (0, 0, 0, 0), place: NONE, stands: false, set_out: false, steers: false, settled: false, turns: false,
                line: 0.0, keeps_line: false, aside_at: 0.0, aside_left: 0.0, goes: 0.0, vertical: false,
                apart: r[14], looks: r[15] as i32,
            },
            coat: r[16] as u8,
            walk: r[17] as u8,
            unseen: false,
            facing: 2,
            gone: 0.0,
            last_ground: 0.0,
            unseen_step: NOWHERE,
        }
    }
    /// The ticks his plan still holds, and how many of them pass without a question, as one number.
    pub fn how_his_plan_stands(&self) -> f32 { (self.plan_ticks * 1000 + self.quiet) as f32 }
    fn along(&self) -> f64 { (if self.vertical { self.at.1 } else { self.at.0 }) as f64 }
    fn cross(&self) -> f64 { (if self.vertical { self.at.0 } else { self.at.1 }) as f64 }
    fn heading(&self) -> V { if self.vertical { V(0.0, self.direction as f32) } else { V(self.direction as f32, 0.0) } }
    fn set_along(&mut self, v: f64) {
        if self.vertical { self.at.1 = v as f32 } else { self.at.0 = v as f32 }
        self.end_the_plan();
    }
    fn set_cross(&mut self, v: f64) {
        if self.vertical { self.at.0 = v as f32 } else { self.at.1 = v as f32 }
        self.end_the_plan();
    }
    fn face(&mut self, vertical: bool) {
        self.vertical = vertical;
        self.crossed.2 = f64::NEG_INFINITY;
        self.box_ahead.2 = f64::NEG_INFINITY;
        self.end_the_plan();
    }
    fn offsets_at<'a>(&self, w: &'a World, along: i32) -> &'a [i32] { w.offsets(self.vertical, self.corridor, along) }
    fn lane_centre_here(&self, w: &World) -> f64 {
        let lanes = self.offsets_at(w, w.street(!self.vertical).coordinate_at(self.along())).len();
        w.street(self.vertical).walker_lane_centre(self.corridor, self.lane, lanes)
    }
    fn gap(&self) -> f64 { self.centre + self.detour - self.cross() }
    fn steers(&self) -> bool { !is_zero(self.gap()) }
    fn box_ahead(&mut self, w: &World) -> i32 {
        let along = self.along();
        let (_, from, to, dir) = self.box_ahead;
        if along <= from || along >= to || self.direction != dir {
            let c = w.street(!self.vertical);
            let tile = c.coordinate_at(along);
            let on = (c.offset_at(tile) < 0 && self.direction > 0.0) as i32;
            self.box_ahead = (c.index_at(tile) + on, c.px_of(tile), c.px_of(tile + 1), self.direction);
        }
        self.box_ahead.0
    }
    fn corridor_crossed(&mut self, w: &World) -> i32 {
        let along = self.along();
        if along < self.crossed.1 || along >= self.crossed.2 {
            let c = w.street(!self.vertical);
            let i = c.index_at_px(along);
            self.crossed = if along < c.end_px(i) { (i, c.start_px(i), c.end_px(i)) } else { (-1, c.end_px(i), c.start_px(i + 1)) };
        }
        self.crossed.0
    }

    // ---- the plan
    pub fn goes_on_quietly(&mut self, w: &mut World) -> bool {
        self.old = self.at;
        if self.quiet <= 0 || w.keepers.has_a_changed_one_near(self.at) {
            return false;
        }
        self.quiet -= 1;
        self.plan_ticks -= 1;
        self.went_quietly += 1;
        if self.turn_back_hold > 0.0 {
            self.turn_back_hold = (self.turn_back_hold - DELTA).max(0.0);
        }
        self.at = V((self.at.0 as f64 + self.plan_step.0) as f32, (self.at.1 as f64 + self.plan_step.1) as f32);
        if !w.is_well_inside(self.at.0, self.at.1) && self.has_left_the_field(w) {
            self.recycle(w);
            self.end_the_frame(w);
        } else if w.sees(self.at.0, self.at.1) {
            self.end_the_frame(w);
        }
        true
    }
    fn catch_up(&mut self) {
        let gone = std::mem::take(&mut self.went_quietly);
        if gone > 0 {
            self.c.asks_in = (self.c.asks_in - gone).max(0);
            self.advance_the_picture(V(self.plan_step.0 as f32, self.plan_step.1 as f32));
        }
    }
    fn end_the_plan(&mut self) {
        self.catch_up();
        self.plan_ticks = 0;
        self.quiet = 0;
    }
    fn go_on_by_the_plan(&mut self, w: &mut World) {
        let stood_at = self.at;
        self.at = self.to;
        self.advance_the_picture(self.at.sub(stood_at));
        self.plan_ticks = (self.plan_ticks - 1).max(0);
        self.quiet = self.is_quiet_for(w).min(self.plan_ticks);
        if !w.is_well_inside(self.at.0, self.at.1) && self.has_left_the_field(w) {
            self.recycle(w);
        }
        self.end_the_frame(w);
    }
    fn lay_a_plan(&mut self, w: &World) {
        if !w.uses_plans || !self.unseen || self.held_by_a_body || self.blocked_in <= 1 {
            return;
        }
        self.lay_it(w);
        self.quiet = self.is_quiet_for(w).min(self.plan_ticks);
    }
    fn lay_it(&mut self, w: &World) {
        if self.detour_left > 0.0 || self.yield_left > 0.0 || self.corridor_crossed(w) != self.junction || self.steers() {
            return;
        }
        let pace = self.paced();
        if pace < 0.0 {
            return;
        }
        let covered = pace * DELTA;
        let mut ticks = if covered == 0.0 { STANDS_BY_A_PLAN_FOR } else { self.ticks_on_this_ground(covered) };
        if ticks > 0 {
            ticks = w.keepers.steps_before_a_touch(self.at, self.heading().by(covered), ticks);
        }
        self.plan_covered = covered;
        self.plan_step = if self.vertical { (0.0, covered * self.direction) } else { (covered * self.direction, 0.0) };
        self.plan_ticks = ticks.max(0);
        self.quiet = 0;
    }
    fn ticks_on_this_ground(&self, covered: f64) -> i32 {
        if !self.is_on_the_tile(self.at) || self.scan != (self.tile.0, self.tile.1, self.vertical, self.direction) {
            return 0;
        }
        let along = self.along();
        let v = self.vertical as usize;
        let room = if self.direction > 0.0 {
            (self.tile_ground[2 + v] as f64).min(self.crossed.2) - along
        } else {
            along - (self.tile_ground[v] as f64).max(self.crossed.1)
        };
        (((room - 0.05) / covered).floor() as i32).max(0)
    }

    // ---- the whole step
    pub fn step(&mut self, w: &mut World) {
        self.catch_up();
        self.turn_back_hold = (self.turn_back_hold - DELTA).max(0.0);
        if self.begin_frame(w) {
            self.end_the_frame(w);
            return;
        }
        let covered = self.paced() * DELTA;
        let along = (self.along() + covered * self.direction) as f32;
        let cross = toward(self.cross(), self.centre + self.detour, STEER_SPEED * DELTA) as f32;
        self.to = if self.vertical { V(cross, along) } else { V(along, cross) };
        if self.plan_ticks > 0 && covered != self.plan_covered {
            self.end_the_plan();
        }
        if self.plan_ticks > 0 && !w.keepers.has_a_changed_one_near(self.at) {
            self.go_on_by_the_plan(w);
            return;
        }
        if w.keepers.has_any() {
            self.give_way_on_the_step(w);
        }
        if self.plan_ticks > 0 {
            self.go_on_by_the_plan(w);
            let most = w.keepers.steps_before_a_touch(self.at, self.heading().by(covered), NOTHING_AHEAD);
            self.plan_ticks = most.max(0).min(self.plan_ticks);
            self.quiet = self.quiet.min(self.plan_ticks);
            return;
        }
        if !self.is_on_the_tile(self.at) {
            self.hold_the_tile(w);
        }
        self.held_by_a_body = false;
        if !self.is_on_the_tile(self.to) {
            self.keep_out_of_a_body(w);
        }
        let stood_at = self.at;
        self.at = self.to;
        self.consider_turning(w);
        self.advance_the_picture(self.at.sub(stood_at));
        self.look_ahead(w);
        if self.blocked_in <= 1 {
            self.divert(w);
        }
        if !w.is_well_inside(self.at.0, self.at.1) && self.has_left_the_field(w) {
            self.recycle(w);
        }
        self.end_the_frame(w);
        self.lay_a_plan(w);
    }
    fn begin_frame(&mut self, w: &mut World) -> bool {
        if self.detour_left > 0.0 {
            self.detour_left = (self.detour_left - DELTA).max(0.0);
            if self.detour_left <= 0.0 {
                self.keep_off_its_line(0.0);
            }
        }
        self.yield_left = (self.yield_left - DELTA).max(0.0);
        self.advance_at_the_curb(w, self.detour_left <= 0.0, self.yield_left <= 0.0);
        let rests = self.c.settled && self.c.stands && self.c.asks_in % 3 != 0;
        self.detour_left <= 0.0 && self.yield_left <= 0.0 && rests
    }
    fn yield_factor(&self) -> f64 { if self.yield_left <= 0.0 { 1.0 } else if self.hurry { 1.7 } else { 0.0 } }
    fn paced(&self) -> f64 { self.speed * if self.c.stands { self.c.goes } else { self.yield_factor() } }
    fn velocity(&self) -> V {
        let by = if !self.c.stands { self.yield_factor() } else if self.c.turns { 1.0 } else { self.c.goes };
        self.heading().by(self.speed).by(by)
    }
    fn is_on_the_tile(&self, at: V) -> bool {
        let g = &self.tile_ground;
        at.0 >= g[0] && at.1 >= g[1] && at.0 < g[2] && at.1 < g[3]
    }
    fn hold_the_tile(&mut self, w: &World) {
        self.tile = w.tile_at(self.at.0, self.at.1);
        let (x, y) = self.tile;
        self.tile_ground = [w.up.px_of(x) as f32, w.across.px_of(y) as f32, w.up.px_of(x + 1) as f32, w.across.px_of(y + 1) as f32];
    }
    fn may_stand_at(w: &World, at: V) -> bool {
        let (x, y) = w.tile_at(at.0, at.1);
        w.is_street(x, y)
    }
    fn keep_out_of_a_body(&mut self, w: &World) {
        if Self::may_stand_at(w, self.to) || !w.is_street(self.tile.0, self.tile.1) {
            return;
        }
        self.hold_inside_the_tile(false);
        if Self::may_stand_at(w, self.to) {
            return;
        }
        self.hold_inside_the_tile(true);
        self.held_by_a_body = true;
    }
    fn hold_inside_the_tile(&mut self, along_axis: bool) {
        let g = self.tile_ground;
        if self.vertical == along_axis {
            self.to.1 = clamp(self.to.1 as f64, g[1] as f64, g[3] as f64 - 1.0) as f32;
        } else {
            self.to.0 = clamp(self.to.0 as f64, g[0] as f64, g[2] as f64 - 1.0) as f32;
        }
    }
    fn consider_turning(&mut self, w: &World) {
        let crossing = self.corridor_crossed(w);
        if crossing < 0 {
            self.junction = -1;
            return;
        }
        if crossing == self.junction {
            return;
        }
        self.junction = crossing;
        if self.rng.randf() as f64 >= 0.35 {
            return;
        }
        let mut turning = if self.rng.randf() < 0.5 { 1.0 } else { -1.0 };
        if self.no_street_ahead(w, turning) {
            turning = -turning;
            if self.no_street_ahead(w, turning) {
                return;
            }
        }
        self.turn_into(w, crossing, turning);
    }
    fn no_street_ahead(&self, w: &World, turning: f64) -> bool {
        let by = (turning * w.look_px) as f32;
        !Self::may_stand_at(w, if self.vertical { V(self.at.0 + by, self.at.1) } else { V(self.at.0, self.at.1 + by) })
    }
    fn turn_into(&mut self, w: &World, crossing: i32, turning: f64) {
        let kept = self.corridor;
        let lane = w.street(!self.vertical).nearest_sidewalk(crossing, self.along());
        self.face(!self.vertical);
        self.corridor = crossing;
        self.direction = turning;
        self.lane = lane;
        self.centre = self.lane_centre_here(w);
        self.forget_the_detour();
        self.junction = kept;
    }
    fn forget_the_detour(&mut self) {
        self.detour = 0.0;
        self.detour_left = 0.0;
        self.yield_left = 0.0;
        self.c.asks_in = 0;
    }
    fn look_ahead(&mut self, w: &mut World) {
        if !self.is_on_the_tile(self.at) {
            self.hold_the_tile(w);
        }
        let here = (self.tile.0, self.tile.1, self.vertical, self.direction);
        if here == self.scan {
            return;
        }
        self.scan = here;
        self.leave_the_precinct_by_a_sidewalk(w);
        self.blocked_in = NOTHING_AHEAD;
        let ahead = sign(self.direction) as i32;
        let (dx, dy) = if self.vertical { (0, ahead) } else { (ahead, 0) };
        let clear = w.clear_run(self.tile.0, self.tile.1, dx, dy, w.look_tiles);
        for i in clear + 1..=w.look_tiles {
            if !w.is_street(self.tile.0 + dx * i, self.tile.1 + dy * i) {
                self.blocked_in = i;
                return;
            }
        }
    }
    fn lanes_that_go_on<'a>(&self, w: &'a World, along: i32) -> &'a [i32] {
        let here = self.offsets_at(w, along);
        if here.len() == w.street(self.vertical).sidewalks.len() { here } else { self.offsets_at(w, along + 4 * sign(self.direction) as i32) }
    }
    fn leave_the_precinct_by_a_sidewalk(&mut self, w: &World) {
        let along = if self.vertical { self.tile.1 } else { self.tile.0 };
        let s = w.street(self.vertical);
        let on_one = s.sidewalks.contains(&self.lane);
        if on_one && self.offsets_at(w, along).len() == s.sidewalks.len() {
            return;
        }
        if self.lanes_that_go_on(w, along).len() != s.sidewalks.len() {
            return;
        }
        let aims = self.centre + self.detour;
        let aside = self.detour != 0.0;
        if !on_one {
            self.lane = s.nearest_sidewalk(self.corridor, aims);
        }
        self.centre = s.walker_lane_centre(self.corridor, self.lane, s.sidewalks.len());
        self.end_the_plan();
        if aside {
            let band = self.band_to_step_aside_in(w);
            self.detour_to_within(aims, band);
        }
    }
    fn divert(&mut self, w: &World) {
        let c = w.street(!self.vertical);
        let tile = c.coordinate_at(self.along());
        let crossing = c.street_at(tile);
        if crossing < 0 {
            self.turn_round();
            return;
        }
        let offset = c.offset_at(tile);
        if offset < 0 || c.is_road(offset) {
            if self.blocked_in <= 1 {
                self.turn_round();
            }
            return;
        }
        let first = if self.rng.randf() < 0.5 { 1.0 } else { -1.0 };
        if !self.no_street_ahead(w, first) {
            self.turn_into(w, crossing, first);
        } else if !self.no_street_ahead(w, -first) {
            self.turn_into(w, crossing, -first);
        } else {
            self.turn_round();
        }
    }
    fn turn_round(&mut self) {
        if self.turn_back_hold > 0.0 {
            return;
        }
        self.end_the_plan();
        self.turn_back_hold = PI / 0.09 / self.cruise.max(1.0);
        self.direction = -self.direction;
        self.forget_the_detour();
    }
    fn look_ahead_afresh(&mut self) {
        self.scan.0 = -9999;
        self.scan.1 = -9999;
        self.end_the_plan();
    }
    fn keep_off_its_line(&mut self, by: f64) {
        if by != self.detour {
            self.detour = by;
            self.end_the_plan();
        }
    }
    fn detour_to_within(&mut self, target: f64, band: (f64, f64)) { self.keep_off_its_line(clamp(target, band.0, band.1) - self.centre); }

    // ---- making way
    fn band_to_step_aside_in(&self, w: &World) -> (f64, f64) {
        let s = w.street(self.vertical);
        let along = w.street(!self.vertical).coordinate_at(self.along());
        let (first, last) = s.footway(self.lanes_that_go_on(w, along), self.lane);
        let from = s.start_px(self.corridor);
        (from + s.px_of(first), from + s.px_of(last + 1))
    }
    fn step_aside(&mut self, w: &mut World, mut away: V) {
        let (mut across, mut along) = self.apart(away);
        let is_over = self.c.set_out && !self.think_again(w);
        if across.abs() < along.abs() && self.c.stands {
            away = self.side_to_step_to(w, away);
            across = self.apart(away).0;
            along = 0.0;
        }
        if across.abs() >= along.abs() {
            let band = self.band_to_step_aside_in(w);
            self.detour_to_within(self.centre + self.detour + sign(across) * STEP_ASIDE, band);
            self.detour_left = self.detour_left.max(STEP_ASIDE_TIME);
            self.end_the_plan();
            self.c.asks_in = 0;
            return;
        }
        if is_over {
            return;
        }
        self.hurry = sign(along) == sign(self.direction);
        self.yield_left = self.yield_left.max(STEP_ASIDE_TIME);
        self.end_the_plan();
    }
    /// A way split into what goes across his street and what goes along it.
    fn apart(&self, way: V) -> (f64, f64) { if self.vertical { (way.0 as f64, way.1 as f64) } else { (way.1 as f64, way.0 as f64) } }
    fn side_to_step_to(&self, w: &World, away: V) -> V {
        let forward = self.heading();
        let side = V(-forward.1, forward.0);
        let other_side = V(-side.0, -side.1);
        let band = self.band_to_step_aside_in(w);
        let cross = self.cross();
        let (mut room, mut other) = (band.1 - cross, cross - band.0);
        if self.apart(side).0 <= 0.0 {
            std::mem::swap(&mut room, &mut other);
        }
        let lean = away.dot(side);
        if lean.abs() < 0.01 {
            return if room >= other { side } else { other_side };
        }
        let (side, other_side) = if lean < 0.0 { (other_side, side) } else { (side, other_side) };
        if lean < 0.0 {
            std::mem::swap(&mut room, &mut other);
        }
        if room < w.street(self.vertical).size_of(self.lane) * 0.5 && other > room { other_side } else { side }
    }
    fn make_way_for(&mut self, w: &mut World, k: Keeper) {
        let v = k.step.over(DELTA);
        if v == NOWHERE {
            return;
        }
        let offset = self.at.sub(k.at);
        let going = v.normal();
        if offset.dot(going) <= 0.0 || offset.length() > 1.044 * 124.2 {
            return;
        }
        let relative = self.velocity().sub(v);
        let speed = relative.dot(relative);
        if speed < 1.0 {
            return;
        }
        let closest = clamp(-offset.dot(relative) / speed, 0.0, 1.4);
        if offset.add(relative.by(closest)).length() > 30.0 {
            return;
        }
        if (going.1.abs() >= going.0.abs()) != self.vertical {
            let along = if self.vertical { k.at.1 as f64 + v.1 as f64 * closest } else { k.at.0 as f64 + v.0 as f64 * closest };
            if self.make_room(w, along) {
                return;
            }
        }
        let side = V(-going.1, going.0);
        let lateral = offset.dot(side);
        let away = if lateral.abs() < 19.0 { self.heading() } else if lateral >= 0.0 { side } else { V(-side.0, -side.1) };
        self.step_aside(w, away);
    }
    fn give_way_on_the_step(&mut self, w: &mut World) {
        let here = self.at;
        let mut near = false;
        for i in 0..w.keepers.count_near(here) {
            let k = w.keepers.one_near(here, i);
            let o = k.at.sub(here);
            if o.dot(o) > NOTICE_SQ {
                continue;
            }
            near = true;
            self.make_way_for(w, k);
        }
        if !near || !w.keepers.is_touched(here, self.to) {
            return;
        }
        let forward = self.heading();
        let mut cleared = w.keepers.clear_of_the_keepers(self.to, self.side_to_step_to(w, NOWHERE));
        if cleared == self.to {
            return;
        }
        let mut away = cleared.sub(self.to).normal();
        if Self::may_stand_at(w, cleared) {
            if away.dot(forward).abs() > 0.5 {
                away = self.side_to_step_to(w, away);
            }
        } else {
            cleared = w.keepers.clear_along(self.to, forward);
            away = cleared.sub(self.to).normal();
            if away.dot(forward) <= 0.0 && !w.keepers.overlaps_one_standing(self.to) {
                return;
            }
        }
        self.to = cleared;
        self.end_the_plan();
        if away != NOWHERE {
            self.step_aside(w, away);
        }
    }

    // ---- leaving the field and coming in anew
    fn field_along(&self, w: &World) -> (f64, f64, f64) {
        let (here, limit) = if self.vertical { (w.centre.1, w.world_h) } else { (w.centre.0, w.world_w) };
        ((here - w.radius).max(0.0) as f32 as f64, limit.min(here + w.radius) as f32 as f64, limit)
    }
    fn has_left_the_field(&self, w: &World) -> bool {
        let (lo, hi, limit) = self.field_along(w);
        let at = self.along();
        if at < -32.0 || at > limit + 32.0 {
            return true;
        }
        let lateral = if self.vertical { w.centre.0 } else { w.centre.1 };
        if (self.cross() - lateral).abs() > w.radius + w.street(self.vertical).width_px {
            return true;
        }
        if at < 0.0 || at > limit {
            return false;
        }
        if self.direction > 0.0 { at > hi || at < lo - ENTRY_SPREAD } else { at < lo || at > hi + ENTRY_SPREAD }
    }
    fn recycle(&mut self, w: &mut World) {
        self.end_the_plan();
        self.gone = 0.0;
        self.last_ground = 0.0;
        self.unseen_step = NOWHERE;
        self.look_ahead_afresh();
        self.let_go(w);
        self.rng.randf();
        let (mut limit, mut clearance) = (0.0, 0.0);
        for _ in 0..24 {
            let vertical = self.rng.randf() < 0.5;
            let corridor = w.pick_corridor(&mut self.rng, vertical);
            let along = if vertical { self.at.1 } else { self.at.0 };
            let offsets = w.offsets(vertical, corridor, w.street(!vertical).coordinate_at(along as f64));
            let lane = offsets[self.rng.below(offsets.len() as u32)];
            let direction = if self.rng.randf() < 0.5 { 1.0 } else { -1.0 };
            let speed = self.rng.range(46.0, 74.0);
            self.face(vertical);
            self.corridor = corridor;
            self.lane = lane;
            self.direction = direction;
            self.speed = speed;
            self.cruise = speed;
            self.centre = self.lane_centre_here(w);
            self.junction = -1;
            self.turn_back_hold = 0.0;
            self.forget_the_detour();
            let (lo, hi, end) = self.field_along(w);
            limit = end;
            clearance = if vertical { 38.0 } else { 9.0 };
            let reach = ENTRY_SPREAD.min(if direction > 0.0 { lo } else { limit - hi });
            let back = self.rng.randf() as f64 * reach.max(0.0);
            self.set_along(if direction > 0.0 { lo - back } else { hi + back });
            self.set_cross(self.centre);
            if self.along() >= clearance && self.along() <= limit - clearance && self.stands_on_a_street(w) {
                break;
            }
        }
        let c = w.street(!self.vertical);
        self.junction = c.street_at(c.coordinate_at(self.along()));
        self.set_along(clamp(self.along(), clearance, limit - clearance));
        if !self.stands_on_a_street(w) {
            self.set_along(clamp(self.along(), 0.0, limit - 1.0));
        }
        self.old = self.at;
    }
    fn stands_on_a_street(&self, w: &World) -> bool {
        let (tx, ty) = w.tile_at(self.at.0, self.at.1);
        w.type_of(tx, ty) == SIDEWALK && self.lanes_that_go_on(w, if self.vertical { ty } else { tx }).contains(&self.lane)
    }

    // ---- the picture
    fn advance_the_picture(&mut self, covered: V) {
        if self.unseen {
            self.unseen_step = covered;
            return;
        }
        self.last_ground = covered.dot(WAYS[self.facing as usize]);
        self.gone += self.last_ground;
    }
    pub fn ground_gone(&self, into: f64) -> f64 { self.gone - self.last_ground * (1.0 - into) }
    fn end_the_frame(&mut self, w: &World) {
        if !w.sees(self.at.0, self.at.1) {
            self.unseen = true;
            return;
        }
        self.end_the_plan();
        if self.unseen_step != NOWHERE {
            self.facing = facing_after(self.facing, self.unseen_step.by(30.0));
            self.unseen_step = NOWHERE;
        }
        let mut way = self.velocity();
        let gap = self.gap();
        if !is_zero(gap) {
            let by = (sign(gap) * STEER_SPEED) as f32;
            way = way.add(if self.vertical { V(by, 0.0) } else { V(0.0, by) });
        }
        self.facing = facing_after(self.facing, way);
        self.unseen = false;
    }

    // ---- at the curb
    fn to_the_curb(&self, w: &World, along: f64) -> f64 { w.ground(self.c.vertical).to_the_curb(w, self.c.road, along, self.direction) }
    fn rests_at(&self, w: &World) -> f64 { w.ground(self.c.vertical).stop_before(self.c.place.max(0)) }
    fn think_again(&mut self, w: &mut World) -> bool {
        if !self.c.set_out || self.to_the_curb(w, self.along()) < 0.0 {
            return false;
        }
        self.c.asks_in = 0;
        self.c.set_out = false;
        self.leave_the_road(w);
        self.stop_steering();
        true
    }
    fn make_room(&mut self, w: &World, along: f64) -> bool {
        if !self.c.is_at_it || self.c.set_out || self.c.keeps_line || !(self.c.stands || self.c.place != NONE) {
            return false;
        }
        let theirs = self.to_the_curb(w, along);
        let rests = self.rests_at(w);
        if (theirs - rests).abs() >= 24.0 {
            return self.c.stands || rests > theirs;
        }
        let nearer = theirs - 24.0;
        let nearest = if w.curbs.has_somebody_before(self.c.curb, self.c.place) { w.ground(self.c.vertical).stop_before(self.c.place - 2) + 14.0 } else { 6.0 };
        let is_free = nearer >= nearest && self.to_the_curb(w, self.along()) < theirs;
        self.c.aside_at = if is_free { nearer } else { theirs + 24.0 };
        self.c.aside_left = 0.8;
        self.c.settled = false;
        self.c.asks_in = 0;
        true
    }
    fn is_quiet_for(&mut self, w: &World) -> i32 {
        if self.c.asks_in > 0 {
            return if self.c.stands || self.c.place != NONE { 0 } else { self.c.asks_in };
        }
        if self.c.is_at_it {
            return 0;
        }
        let place = (self.box_ahead(w), self.corridor, self.lane, self.vertical);
        if !self.c.is_a_road && place == self.c.asked_at { NOTHING_AHEAD } else { 0 }
    }
    fn let_go(&mut self, w: &mut World) {
        self.c.asks_in = 0;
        if !self.c.is_at_it {
            return;
        }
        self.c.is_at_it = false;
        self.give_back(w);
        self.leave_the_road(w);
        self.c.road = -1;
        self.c.stands = false;
        self.c.set_out = false;
        self.c.turns = false;
        self.c.settled = false;
        self.c.aside_left = 0.0;
        self.c.goes = 0.0;
        self.stop_steering();
    }
    fn advance_at_the_curb(&mut self, w: &mut World, may_steer: bool, at_his_pace: bool) {
        if self.c.asks_in > 0 {
            self.c.asks_in -= 1;
            return;
        }
        if may_steer && self.c.settled && self.c.stands && self.c.aside_left <= 0.0 && self.c.place != NONE {
            self.c.turns = false;
            self.counts_his_wait(DELTA * 6.0);
            self.c.asks_in = 5;
            if at_his_pace {
                self.consider_setting_out(w);
            }
            return;
        }
        let along = self.along();
        let road = self.box_ahead(w);
        if self.c.is_at_it && (road != self.c.road || self.vertical != self.c.vertical) {
            self.let_go(w);
        }
        self.c.vertical = self.vertical;
        let ground = w.ground(self.vertical);
        let ahead = ground.to_the_curb(w, road, along, self.direction);
        let side = ground.sidewalk_of(self.lane);
        let far = ahead - ground.reach();
        if far > 0.0 || side < 0 {
            self.let_go(w);
            self.c.asks_in = (far.max(0.0) / 5.0).floor() as i32;
            return;
        }
        let street = self.corridor;
        self.c.road = road;
        let place = (road, street, self.lane, self.vertical);
        if place != self.c.asked_at {
            self.c.asked_at = place;
            self.c.is_a_road = ground.leads_over_a_road(w, road, street, self.lane);
        }
        if !self.c.is_a_road {
            return;
        }
        self.c.is_at_it = true;
        if !self.c.set_out && (self.c.stands || self.c.place != NONE) {
            self.counts_his_wait(DELTA);
        }
        if !may_steer {
            self.c.settled = false;
        }
        let first = ground.first_lane(side);
        let file = self.lane - first;
        let (road_px, stops) = (ground.road_px, ground.stop_before(0));
        self.c.turns = false;
        if ahead < if self.c.stands { -14.0 } else { 0.0 } {
            self.give_back(w);
            self.c.stands = false;
            if -ahead < road_px {
                if !self.c.set_out {
                    self.set_out_from_here(w);
                }
                if may_steer {
                    self.keep_the_line(w);
                    self.c.asks_in = 5;
                }
                return;
            }
            self.c.set_out = false;
            self.leave_the_road(w);
            self.let_go_of_the_line();
            self.go_through(w, curb_key(self.vertical, road, street, -self.direction, first), file, side, may_steer);
            return;
        }
        if self.c.set_out {
            if may_steer {
                self.keep_the_line(w);
                self.c.asks_in = 5;
            }
            return;
        }
        self.let_go_of_the_line();
        let curb = curb_key(self.vertical, road, street, self.direction, first);
        if self.c.place == NONE {
            let is_free = !w.curbs.has_somebody_in(curb, file);
            if ahead > stops + 12.0 && is_free {
                self.c.asks_in = (((ahead - stops) / 5.0).floor() as i32).min(6);
                return;
            }
            if ahead <= stops + 12.0 && at_his_pace && may_steer && is_free {
                self.set_out_from_here(w);
                self.keep_the_line(w);
                return;
            }
            if ahead > stops && is_free {
                return;
            }
            self.c.curb = curb;
            self.c.place = w.curbs.take(self.id, &w.grounds[self.vertical as usize], curb, file, ahead);
        }
        let rests = self.rests_at(w);
        let a_step = (self.speed * DELTA).max(0.1);
        if self.c.place == NONE && ahead >= rests + a_step {
            self.c.stands = false;
            return;
        }
        self.c.aside_left = (self.c.aside_left - DELTA).max(0.0);
        if may_steer && self.c.place != NONE {
            let mut line = w.ground(self.vertical).line(w, street, side, self.c.place % 2) + self.c.apart;
            if self.c.aside_left > 0.0 && self.c.aside_at > rests && w.curbs.has_somebody_behind(self.c.curb, self.c.place) {
                line = toward(line, self.middle_of(w, street, side), 18.0);
            }
            self.steer_to(w, line, side);
        }
        self.c.stands = self.c.aside_left > 0.0 || ahead < rests + a_step;
        let to = if self.c.aside_left > 0.0 { self.c.aside_at } else { rests };
        self.c.goes = if !self.c.stands || (ahead - to).abs() <= 0.1 { 0.0 } else { clamp((ahead - to) / a_step, -1.0, 1.0) };
        if may_steer {
            let settled = self.c.stands && self.c.goes == 0.0 && !self.steers();
            self.c.turns = settled && !self.c.settled;
            self.c.settled = settled;
        }
        let still = may_steer || self.c.goes == 0.0 && !self.steers();
        self.c.looks = (self.c.looks + 1) % 6;
        if self.c.looks == 0 && (self.c.settled || still) && at_his_pace {
            self.consider_setting_out(w);
        }
    }
    fn way_over(&self) -> (i32, i32, bool) {
        if self.vertical { (self.corridor, self.c.road, false) } else { (self.c.road, self.corridor, true) }
    }
    fn counts_his_wait(&mut self, delta: f64) {
        match &mut self.c.way {
            Some(way) => way.1 += delta,
            None => self.c.way = Some((self.way_over(), 0.0)),
        }
    }
    fn consider_setting_out(&mut self, w: &mut World) {
        if self.c.place != NONE && w.curbs.has_somebody_before(self.c.curb, self.c.place) {
            return;
        }
        self.set_out_from_here(w);
        self.keep_the_line(w);
    }
    fn set_out_from_here(&mut self, w: &mut World) {
        self.give_back(w);
        self.c.stands = false;
        self.c.settled = false;
        self.leave_the_road(w);
        self.c.set_out = true;
        let way = self.way_over();
        self.c.way = Some((way, 0.0));
        w.on_the_road.entry(way).or_default().push(self.id);
    }
    fn leave_the_road(&mut self, w: &mut World) {
        let Some((way, _)) = self.c.way.take() else { return };
        if let Some(there) = w.on_the_road.get_mut(&way) {
            if let Some(i) = there.iter().position(|who| *who == self.id) {
                there.remove(i);
            }
            if there.is_empty() {
                w.on_the_road.remove(&way);
            }
        }
    }
    fn go_through(&mut self, w: &World, curb: Curb, file: i32, side: i32, may_steer: bool) {
        if !w.curbs.has_somebody_in(curb, file) {
            self.stop_steering();
            self.c.asks_in = 5;
            return;
        }
        if !may_steer {
            return;
        }
        self.c.asks_in = 5;
        let street = self.corridor;
        let line = if w.curbs.has_somebody_in(curb, 1 - file) { self.middle_of(w, street, side) } else { w.ground(self.vertical).line(w, street, side, 1 - file) };
        self.steer_to(w, line, side);
    }
    fn middle_of(&self, w: &World, street: i32, side: i32) -> f64 {
        let g = w.ground(self.c.vertical);
        (g.line(w, street, side, 0) + g.line(w, street, side, 1)) * 0.5
    }
    fn keep_the_line(&mut self, w: &World) {
        let g = w.ground(self.c.vertical);
        let side = g.sidewalk_of(self.lane);
        if !self.c.keeps_line {
            self.c.keeps_line = true;
            let band = g.band(w, self.corridor, side);
            self.c.line = clamp(self.cross(), band.0 + 7.0, band.1 - 7.0);
        }
        self.steer_to(w, self.c.line, side);
    }
    fn let_go_of_the_line(&mut self) {
        if self.c.keeps_line {
            self.c.keeps_line = false;
            self.look_ahead_afresh();
        }
    }
    fn steer_to(&mut self, w: &World, line: f64, side: i32) {
        let band = w.ground(self.c.vertical).band(w, self.corridor, side);
        self.detour_to_within((line / 0.25 + 0.5).floor() * 0.25, band);
        self.c.steers = true;
    }
    fn stop_steering(&mut self) {
        self.let_go_of_the_line();
        if self.c.steers {
            self.c.steers = false;
            self.keep_off_its_line(0.0);
        }
    }
    fn give_back(&mut self, w: &mut World) {
        if self.c.place != NONE {
            w.curbs.give_back(self.id, self.c.curb, self.c.place);
            self.c.place = NONE;
        }
    }
}
