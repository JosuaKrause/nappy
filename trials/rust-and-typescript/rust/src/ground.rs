//! The streets, the curbs and the map: `StreetSection`, `TileAxis`, `CurbGround`, `CurbPlaces`, `ClearGround`, `CrowdField`.
use std::collections::HashMap;

pub const SIDEWALK: u8 = 1;
pub const ROAD: u8 = 2;
pub const CROSSING: u8 = 3;
pub const FIELD_RADIUS: f64 = 800.0;
const LAST_CORRIDOR: i32 = 11;
pub const NONE: i32 = -1;

/// Godot's own random numbers (PCG 32), as the game draws them.
#[derive(Clone)]
pub struct Rng(pub u64);
impl Rng {
    pub fn seeded(seed: u64) -> Rng {
        let mut rng = Rng(0);
        rng.next();
        rng.0 = rng.0.wrapping_add(seed);
        rng.next();
        rng
    }
    fn next(&mut self) -> u32 {
        let old = self.0;
        self.0 = old.wrapping_mul(6364136223846793005).wrapping_add(0x280a_f6fd_eecf_029f);
        ((((old >> 18) ^ old) >> 27) as u32).rotate_right((old >> 59) as u32)
    }
    pub fn randf(&mut self) -> f32 {
        let e = self.next();
        if e == 0 {
            return 0.0;
        }
        let bits = (self.next() | 0x8000_0001) as f32;
        // times 2 to the power of -32 less the zeros in front
        bits * f32::from_bits((127 - 32 - e.leading_zeros()) << 23)
    }
    pub fn range(&mut self, a: f32, b: f32) -> f64 {
        (self.randf() * (b - a) + a) as f64
    }
    pub fn below(&mut self, bound: u32) -> usize {
        if bound == 1 {
            return 0;
        }
        let least = bound.wrapping_neg() % bound;
        loop {
            let r = self.next();
            if r >= least {
                return (r % bound) as usize;
            }
        }
    }
}

pub fn godot_hash(text: &str) -> u32 {
    text.bytes().fold(5381u32, |h, c| h.wrapping_mul(33).wrapping_add(c as u32))
}

pub struct Street {
    pub period: i32,
    pub width: i32,
    pub road_start: i32,
    pub road_end: i32,
    pub curb: i32,
    px: i32,
    pub width_px: f64,
    pub period_px: f64,
    pub road_px: f64,
    pub sidewalk_px: f64,
    even: f64,
    pub sidewalks: Vec<i32>,
    pub every: Vec<i32>,
    starts: Vec<i32>,
    of_px: Vec<i32>,
}
impl Street {
    pub fn new(d: &[f64]) -> Street {
        let (period, width, road_start, road_end) = (d[0] as i32, d[1] as i32, d[2] as i32, d[3] as i32);
        let sizes = &d[5..5 + period as usize];
        let (mut starts, mut of_px) = (vec![0], vec![]);
        for (i, size) in sizes.iter().enumerate() {
            of_px.extend(std::iter::repeat(i as i32).take(*size as usize));
            starts.push(starts[i] + *size as i32);
        }
        let at = |i: i32| starts[i as usize] as f64;
        Street {
            period, width, road_start, road_end,
            curb: d[4] as i32,
            px: starts[period as usize],
            width_px: at(width),
            period_px: at(period),
            road_px: at(road_end) - at(road_start),
            sidewalk_px: at(road_start),
            even: if sizes.iter().all(|s| *s == sizes[0]) { sizes[0] } else { 0.0 },
            sidewalks: (0..width).filter(|o| *o < road_start || *o >= road_end).collect(),
            every: (0..width).collect(),
            starts, of_px,
        }
    }
    pub fn is_road(&self, o: i32) -> bool { o >= self.road_start && o < self.road_end }
    pub fn start_px(&self, i: i32) -> f64 { i as f64 * self.period_px }
    pub fn end_px(&self, i: i32) -> f64 { i as f64 * self.period_px + self.width_px }
    fn middle_px(&self, i: i32) -> f64 { (self.start_px(i) + self.end_px(i)) * 0.5 }
    pub fn offset_at(&self, c: i32) -> i32 {
        let o = c.rem_euclid(self.period);
        if o < self.width { o } else { -1 }
    }
    pub fn index_at(&self, c: i32) -> i32 { c.div_euclid(self.period) }
    pub fn street_at(&self, c: i32) -> i32 { if c.rem_euclid(self.period) < self.width { c.div_euclid(self.period) } else { -1 } }
    pub fn index_at_px(&self, p: f64) -> i32 { (p / self.period_px).floor() as i32 }
    pub fn coordinate_at(&self, p: f64) -> i32 {
        if self.even > 0.0 {
            return (p / self.even).floor() as i32;
        }
        let n = (p / self.px as f64).floor();
        let within = ((p - n * self.px as f64) as i32).clamp(0, self.px - 1);
        n as i32 * self.period + self.of_px[within as usize]
    }
    pub fn px_of(&self, c: i32) -> f64 { (c.div_euclid(self.period) * self.px + self.starts[c.rem_euclid(self.period) as usize]) as f64 }
    pub fn size_of(&self, o: i32) -> f64 { (self.starts[o as usize + 1] - self.starts[o as usize]) as f64 }
    fn lane_centre(&self, i: i32, o: i32) -> f64 {
        self.start_px(i) + (self.starts[o as usize] + self.starts[o as usize + 1]) as f64 * 0.5
    }
    pub fn walker_lane_centre(&self, i: i32, o: i32, lanes: usize) -> f64 {
        if lanes != self.sidewalks.len() {
            return self.start_px(i) + (self.starts[o as usize] as f64 + self.size_of(o) * 0.5);
        }
        let low = o < self.road_start;
        let side = if low { 1.0 } else { -1.0 };
        let inner = o == if low { self.road_start - 1 } else { self.road_end };
        self.lane_centre(i, o) + 8.0 * if inner { side } else { -side }
    }
    pub fn nearest_sidewalk(&self, i: i32, p: f64) -> i32 {
        let (mut best, mut least) = (self.sidewalks[0], f64::INFINITY);
        for &o in &self.sidewalks {
            let d = (self.lane_centre(i, o) - p).abs();
            if d < least {
                least = d;
                best = o;
            }
        }
        best
    }
    /// The first and the last lane of the footway `lane` is on, of the lanes walked there.
    pub fn footway(&self, offsets: &[i32], lane: i32) -> (i32, i32) {
        if offsets.len() != self.sidewalks.len() {
            return (offsets[0], offsets[offsets.len() - 1]);
        }
        if lane < self.road_start { (0, self.road_start - 1) } else { (self.road_end, self.width - 1) }
    }
}

pub type Curb = (i32, i32, i32, i32);

pub struct CurbGround {
    rows: [f64; 2],
    lines: [[f64; 2]; 2],
    far: i32,
    half_road: f64,
    pub road_px: f64,
    corner_px: f64,
    vertical: bool,
}
impl CurbGround {
    fn new(vertical: bool, walked: &Street, crossed: &Street) -> CurbGround {
        let low = crossed.middle_px(0) - crossed.road_px * 0.5;
        let n = crossed.sidewalks.len();
        let curb = low - crossed.walker_lane_centre(0, crossed.curb, n);
        let wall = low - crossed.walker_lane_centre(0, crossed.sidewalks[0], n);
        let row = |r: f64| (curb + (wall - curb) * ((r + 0.5) / 2.0)) as f32 as f64;
        let line = |lane: i32| walked.walker_lane_centre(0, lane, walked.sidewalks.len()) as f32 as f64;
        let far = walked.road_end;
        CurbGround {
            rows: [row(0.0), row(1.0)],
            lines: [[line(0), line(1)], [line(far), line(far + 1)]],
            far,
            half_road: crossed.road_px * 0.5,
            road_px: crossed.road_px,
            corner_px: crossed.sidewalk_px,
            vertical,
        }
    }
    pub fn to_the_curb(&self, w: &World, road: i32, along: f64, dir: f64) -> f64 {
        let low = w.street(!self.vertical).middle_px(road) - self.half_road;
        if dir > 0.0 { low - along } else { along - low - self.road_px }
    }
    pub fn leads_over_a_road(&self, w: &World, road: i32, street: i32, lane: i32) -> bool {
        let along = w.street(!self.vertical).middle_px(road) as f32;
        let across = w.street(self.vertical).lane_centre(street, lane) as f32;
        let kind = if self.vertical { w.type_at(across, along) } else { w.type_at(along, across) };
        kind == ROAD || kind == CROSSING
    }
    pub fn sidewalk_of(&self, lane: i32) -> i32 {
        if lane == 0 || lane == 1 { 0 } else if lane == self.far || lane == self.far + 1 { 1 } else { -1 }
    }
    pub fn first_lane(&self, side: i32) -> i32 { if side == 0 { 0 } else { self.far } }
    pub fn line(&self, w: &World, street: i32, side: i32, file: i32) -> f64 {
        w.street(self.vertical).start_px(street) + self.lines[side as usize][file as usize]
    }
    pub fn band(&self, w: &World, street: i32, side: i32) -> (f64, f64) {
        let s = w.street(self.vertical);
        let a = self.first_lane(side);
        (s.start_px(street) + s.px_of(a), s.start_px(street) + s.px_of(a + 2))
    }
    pub fn stop_before(&self, place: i32) -> f64 {
        let row = place.div_euclid(2);
        if row < 2 { self.rows[row as usize] } else { self.corner_px + 14.0 + 22.0 * (row - 2) as f64 }
    }
    pub fn reach(&self) -> f64 { self.stop_before(8) + 22.0 }
}

pub fn curb_key(vertical: bool, road: i32, street: i32, dir: f64, first: i32) -> Curb {
    (road, street, if dir > 0.0 { 1 } else { -1 } * if vertical { 2 } else { 1 }, first)
}

#[derive(Default)]
pub struct CurbPlaces {
    taken: HashMap<Curb, [u32; 10]>,
}
impl CurbPlaces {
    pub fn take(&mut self, who: u32, g: &CurbGround, curb: Curb, file: i32, within: f64) -> i32 {
        let mut places = self.taken.get(&curb).copied().unwrap_or([0; 10]);
        let mut full = true;
        for row in 0..5 {
            if row == 2 && !full {
                return NONE;
            }
            for place in [row * 2 + file, row * 2 + 1 - file] {
                if places[place as usize] != 0 {
                    continue;
                }
                if row < 2 {
                    full = false;
                    if within > g.corner_px {
                        continue;
                    }
                }
                if row == 0 || g.stop_before(place) <= within {
                    places[place as usize] = who;
                    self.taken.insert(curb, places);
                    return place;
                }
            }
        }
        NONE
    }
    pub fn give_back(&mut self, who: u32, curb: Curb, place: i32) {
        if let Some(places) = self.taken.get_mut(&curb) {
            if places[place as usize] == who {
                places[place as usize] = 0;
            }
        }
    }
    pub fn has_somebody_in(&self, curb: Curb, file: i32) -> bool { self.between(curb, file, 0, 2) }
    pub fn has_somebody_before(&self, curb: Curb, place: i32) -> bool { self.between(curb, place.max(0) % 2, 0, place.div_euclid(2)) }
    pub fn has_somebody_behind(&self, curb: Curb, place: i32) -> bool {
        let row = place.div_euclid(2);
        self.between(curb, place.rem_euclid(2), row + 1, (row + 2).min(2))
    }
    fn between(&self, curb: Curb, file: i32, from: i32, to: i32) -> bool {
        match self.taken.get(&curb) {
            Some(places) => (from..to).any(|row| places[(row * 2 + file) as usize] != 0),
            None => false,
        }
    }
}

/// What the walkers ask of the city and of each other's places.
pub struct World {
    pub up: Street,
    pub across: Street,
    pub w: i32,
    pub h: i32,
    pub world_w: f64,
    pub world_h: f64,
    pub types: Vec<u8>,
    clear_bits: Vec<u8>,
    spans: Vec<[i32; 4]>,
    main: i32,
    city: i64,
    pub look_tiles: i32,
    pub look_px: f64,
    pub grounds: [CurbGround; 2],
    pub curbs: CurbPlaces,
    pub on_the_road: HashMap<(i32, i32, bool), Vec<u32>>,
    pub keepers: crate::keepers::Separation,
    pub centre: (f64, f64),
    pub radius: f64,
    inside: [f32; 4],
    pub drawn: [f32; 4],
    pub uses_plans: bool,
}
impl World {
    pub fn new(d: &[f64], types: &[u8], uses_plans: bool) -> World {
        let (up, across) = (Street::new(&d[d[8] as usize..]), Street::new(&d[d[9] as usize..]));
        let (w, h) = (d[0] as i32, d[1] as i32);
        let spans = d[4] as usize;
        World {
            world_w: up.px_of(w),
            world_h: across.px_of(h),
            types: types[..(w * h) as usize].to_vec(),
            clear_bits: vec![0; (w * h) as usize],
            spans: (0..d[spans] as usize).map(|i| std::array::from_fn(|j| d[spans + 1 + i * 4 + j] as i32)).collect(),
            main: d[2] as i32,
            city: d[3] as i64,
            look_tiles: up.width.max(across.width) + 1,
            look_px: up.width_px.max(across.width_px) + 32.0,
            grounds: [CurbGround::new(false, &across, &up), CurbGround::new(true, &up, &across)],
            curbs: CurbPlaces::default(),
            on_the_road: HashMap::new(),
            keepers: Default::default(),
            centre: (0.0, 0.0),
            radius: FIELD_RADIUS,
            inside: [0.0; 4],
            drawn: [0.0; 4],
            uses_plans, up, across, w, h,
        }
    }
    pub fn street(&self, vertical: bool) -> &Street { if vertical { &self.up } else { &self.across } }
    pub fn ground(&self, vertical: bool) -> &CurbGround { &self.grounds[vertical as usize] }
    pub fn sees(&self, x: f32, y: f32) -> bool {
        let (px, py, b) = (x - 64.0, y - 96.75, &self.drawn);
        b[0] < px + 128.0 && b[0] + b[2] > px && b[1] < py + 160.75 && b[1] + b[3] > py
    }
    fn area(&self, x: f64, y: f64, half: f64) -> f64 {
        let a = self.world_w.min(x + half) - (x - half).max(0.0);
        let b = self.world_h.min(y + half) - (y - half).max(0.0);
        a.max(0.0) * b.max(0.0)
    }
    pub fn centre_on(&mut self, x: f32, y: f32) {
        let want = (FIELD_RADIUS * 2.0) * (FIELD_RADIUS * 2.0);
        let mut grown = FIELD_RADIUS;
        for _ in 0..3 {
            let area = self.area(x as f64, y as f64, grown);
            if area <= 0.0 || area >= want {
                break;
            }
            grown *= (want / area).sqrt();
        }
        self.centre = (x as f64, y as f64);
        self.radius = grown;
        let r = grown as f32;
        let (bx, by) = (x - r, y - r);
        let (px, py) = (bx.max(0.0), by.max(0.0));
        let sx = (bx + r * 2.0).min(self.world_w as f32) - px;
        let sy = (by + r * 2.0).min(self.world_h as f32) - py;
        self.inside = [px + 1.0, py + 1.0, px + 1.0 + (sx - 2.0), py + 1.0 + (sy - 2.0)];
    }
    pub fn is_well_inside(&self, x: f32, y: f32) -> bool {
        let b = &self.inside;
        x >= b[0] && y >= b[1] && x < b[2] && y < b[3]
    }
    pub fn type_of(&self, tx: i32, ty: i32) -> u8 {
        if tx < 0 || ty < 0 || tx >= self.w || ty >= self.h { 0 } else { self.types[(ty * self.w + tx) as usize] }
    }
    pub fn tile_at(&self, x: f32, y: f32) -> (i32, i32) { (self.up.coordinate_at(x as f64), self.across.coordinate_at(y as f64)) }
    fn type_at(&self, x: f32, y: f32) -> u8 {
        let (tx, ty) = self.tile_at(x, y);
        self.type_of(tx, ty)
    }
    pub fn is_street(&self, tx: i32, ty: i32) -> bool { matches!(self.type_of(tx, ty), SIDEWALK | ROAD | CROSSING) }
    pub fn clear_run(&mut self, mut tx: i32, mut ty: i32, dx: i32, dy: i32, limit: i32) -> i32 {
        for i in 0..limit {
            tx += dx;
            ty += dy;
            if tx < 0 || ty < 0 || tx >= self.w || ty >= self.h {
                return i;
            }
            let at = (ty * self.w + tx) as usize;
            if self.clear_bits[at] == 0 {
                self.clear_bits[at] = 128 | self.is_street(tx, ty) as u8;
            }
            if self.clear_bits[at] & 1 == 0 {
                return i;
            }
        }
        limit
    }
    pub fn offsets(&self, vertical: bool, corridor: i32, along: i32) -> &[i32] {
        let s = self.street(vertical);
        if !(vertical && corridor == self.main) {
            for p in &self.spans {
                if (p[0] == 1) != vertical || p[1] != corridor {
                    continue;
                }
                let c = self.street(!vertical);
                if along >= p[2] * c.period + c.road_end && along < (p[3] + 1) * c.period + c.road_start {
                    return &s.every;
                }
            }
        }
        &s.sidewalks
    }
    fn busyness(&self, vertical: bool, corridor: i32) -> f64 {
        if self.spans.iter().any(|p| (p[0] == 1) == vertical && p[1] == corridor) {
            return 3.6;
        }
        if vertical && corridor == self.main {
            return 5.0;
        }
        let name = format!("busy:{}:{}:{}", self.city, if vertical { "v" } else { "h" }, corridor);
        Rng::seeded(godot_hash(&name) as u64).range(0.5, 1.7)
    }
    pub fn pick_corridor(&self, rng: &mut Rng, vertical: bool) -> i32 {
        let s = self.street(vertical);
        let here = if vertical { self.centre.0 } else { self.centre.1 };
        let lo = s.index_at_px(here - self.radius).clamp(0, LAST_CORRIDOR);
        let hi = s.index_at_px(here + self.radius).clamp(0, LAST_CORRIDOR).max(lo);
        let total: f64 = (lo..=hi).map(|i| self.busyness(vertical, i)).sum();
        let mut target = rng.randf() as f64 * total;
        for i in lo..=hi {
            target -= self.busyness(vertical, i);
            if target <= 0.0 {
                return i;
            }
        }
        hi
    }
}
