// The slice of the crowd's step in TypeScript: the game's walkers (LaneMover with WalkerStrategy, LanePlan,
// WaitAtTheCurb, CurbPlaces, CrowdField, ClearGround, SeparationPass) as src/crowd and src/world have them, function by
// function under their names there. What only a car, an event, a closure, a body on the street or she can bring about is
// left out. A place is 32 bits wide as Godot's Vector2 is (f() rounds to it), every other number 64.
const f = Math.fround;
const DELTA = 1 / 30;
const TILE = 32, FIELD_RADIUS = 800, STEER_SPEED = 90, NOTHING_AHEAD = 1 << 20;
const WALK_SPEED = 124.2, NOTICE = 1.044 * WALK_SPEED, NOTICE_SQ = NOTICE * NOTICE, CELL = 2 * NOTICE;
const WIDEST_REACH = 64, A_HAIR = 0.05, NEVER_MOVED = 1 << 30, UNDER_WAY = 10;
const BODY = 7, STEP_ASIDE = 32, STEP_ASIDE_TIME = 2.5, BUMP_CLEAR = 19;
const SPEED_LOW = 46, SPEED_HIGH = 74, STRIDE = Math.PI / 0.09, ENTRY_SPREAD = 420, STANDS_BY_A_PLAN_FOR = 90;
const LAST_CORRIDOR = 11, NONE = -1;
const SIDEWALK = 1, ROAD = 2, CROSSING = 3;
const isZero = (v: number) => Math.abs(v) < 0.00001;
const clamp = (v: number, a: number, b: number) => (v < a ? a : v > b ? b : v);
const posmod = (a: number, b: number) => ((a % b) + b) % b;
const toward = (from: number, to: number, by: number) =>
  Math.abs(to - from) <= by ? to : from + Math.sign(to - from) * by;

class Rng {
  private hi = 0; private lo = 0;
  private static readonly IH = 0x280af6fd; private static readonly IL = 0xeecf029f;
  set(hi: number, lo: number) { this.hi = hi >>> 0; this.lo = lo >>> 0; return this; }
  seed(value: number) { // a seed of 32 bits, as every one here is
    this.set(0, 0); this.next();
    const lo = this.lo + value; this.hi = (this.hi + (lo > 0xffffffff ? 1 : 0)) >>> 0; this.lo = lo >>> 0;
    this.next(); return this;
  }
  next(): number {
    const hi = this.hi, lo = this.lo;
    // state * 6364136223846793005 + the increment, in halves
    const ml = 0x4c957f2d, mh = 0x5851f42d;
    const a = lo & 0xffff, b = lo >>> 16, c = ml & 0xffff, d = ml >>> 16;
    const ac = a * c, bc = b * c, ad = a * d;
    const mid = (ac >>> 16) + (bc & 0xffff) + (ad & 0xffff);
    const low = ((mid << 16) | (ac & 0xffff)) >>> 0;
    const high = b * d + (bc >>> 16) + (ad >>> 16) + (mid >>> 16);
    const nl = low + Rng.IL;
    this.hi = (high + Math.imul(lo, mh) + Math.imul(hi, ml) + Rng.IH + (nl > 0xffffffff ? 1 : 0)) >>> 0;
    this.lo = nl >>> 0;
    // ((old >> 18) ^ old) >> 27, turned right by old >> 59
    const xh = (hi >>> 18) ^ hi, xl = ((lo >>> 18) | (hi << 14)) ^ lo;
    const x = ((xl >>> 27) | (xh << 5)) >>> 0, r = hi >>> 27;
    return ((x >>> r) | (x << (-r & 31))) >>> 0;
  }
  randf(): number {
    const e = this.next();
    if (e === 0) return 0;
    return f(f((this.next() | 0x80000001) >>> 0) * Math.pow(2, -32 - Math.clz32(e)));
  }
  range(a: number, b: number): number { return f(f(this.randf() * f(b - a)) + a); }
  int(a: number, b: number): number {
    if (a === b) return a;
    const bound = b - a + 1, least = (4294967296 - bound) % bound;
    for (;;) { const r = this.next(); if (r >= least) return (r % bound) + a; }
  }
}

function godotHash(text: string): number {
  let h = 5381;
  for (let i = 0; i < text.length; i++) h = (Math.imul(h, 33) + text.charCodeAt(i)) >>> 0;
  return h;
}

class Street {
  period: number; width: number; roadStart: number; roadEnd: number; curb: number;
  px: number; widthPx: number; periodPx: number; roadPx: number; sidewalkPx: number; even = 0;
  sidewalks: number[] = []; every: number[] = [];
  private starts: number[] = [0]; private ofPx: number[] = [];
  constructor(data: Float64Array, at: number) {
    [this.period, this.width, this.roadStart, this.roadEnd, this.curb] = data.subarray(at, at + 5);
    const sizes = data.subarray(at + 5, at + 5 + this.period);
    for (let i = 0; i < this.period; i++) {
      for (let p = 0; p < sizes[i]; p++) this.ofPx.push(i);
      this.starts.push(this.starts[i] + sizes[i]);
    }
    if (sizes.every((s) => s === sizes[0])) this.even = sizes[0];
    this.px = this.starts[this.period];
    this.periodPx = this.px; this.widthPx = this.starts[this.width];
    this.sidewalkPx = this.starts[this.roadStart]; this.roadPx = this.starts[this.roadEnd] - this.starts[this.roadStart];
    for (let i = 0; i < this.width; i++) { this.every.push(i); if (!this.isRoad(i)) this.sidewalks.push(i); }
  }
  isRoad(o: number) { return o >= this.roadStart && o < this.roadEnd; }
  startPx(i: number) { return i * this.periodPx; }
  endPx(i: number) { return i * this.periodPx + this.widthPx; }
  middlePx(i: number) { return (this.startPx(i) + this.endPx(i)) * 0.5; }
  offsetAt(c: number) { const o = posmod(c, this.period); return o < this.width ? o : -1; }
  indexAt(c: number) { return Math.floor(c / this.period); }
  streetAt(c: number) { return posmod(c, this.period) < this.width ? Math.floor(c / this.period) : -1; }
  indexAtPx(p: number) { return Math.floor(p / this.periodPx); }
  coordinateAt(p: number) {
    if (this.even > 0) return Math.floor(p / this.even);
    const n = Math.floor(p / this.px);
    return n * this.period + this.ofPx[clamp(Math.trunc(p - n * this.px), 0, this.px - 1)];
  }
  pxOf(c: number) { return Math.floor(c / this.period) * this.px + this.starts[posmod(c, this.period)]; }
  sizeOf(o: number) { return this.starts[o + 1] - this.starts[o]; }
  laneCentre(i: number, o: number) { return this.startPx(i) + (this.starts[o] + this.starts[o + 1]) * 0.5; }
  walkerLaneCentre(i: number, o: number, offsets: number[]) {
    if (offsets.length !== this.sidewalks.length) return this.startPx(i) + (this.starts[o] + this.sizeOf(o) * 0.5);
    const low = o < this.roadStart, side = low ? 1 : -1, inner = o === (low ? this.roadStart - 1 : this.roadEnd);
    return this.laneCentre(i, o) + 8 * (inner ? side : -side);
  }
  nearestSidewalk(i: number, p: number) {
    let best = this.sidewalks[0], least = Infinity;
    for (const o of this.sidewalks) {
      const d = Math.abs(this.laneCentre(i, o) - p);
      if (d < least) { least = d; best = o; }
    }
    return best;
  }
  footway(offsets: number[], o: number) {
    if (offsets.length !== this.sidewalks.length) return offsets;
    return o < this.roadStart ? offsets.slice(0, this.roadStart) : offsets.slice(this.roadStart);
  }
}

class CurbGround {
  private rows: number[] = []; private lines: number[][] = []; private far: number;
  constructor(private w: World, private vertical: boolean, private walked: Street, private crossed: Street) {
    const low = this.lowEdge(0), beside = crossed.sidewalks;
    const curb = low - crossed.walkerLaneCentre(0, crossed.curb, beside), wall = low - crossed.walkerLaneCentre(0, beside[0], beside);
    for (let r = 0; r < 2; r++) this.rows.push(f(curb + (wall - curb) * ((r + 0.5) / 2)));
    this.far = walked.roadEnd;
    for (const first of [0, this.far]) {
      this.lines.push([f(walked.walkerLaneCentre(0, first, walked.sidewalks)), f(walked.walkerLaneCentre(0, first + 1, walked.sidewalks))]);
    }
  }
  private lowEdge(road: number) { return this.crossed.middlePx(road) - this.crossed.roadPx * 0.5; }
  toTheCurb(road: number, along: number, dir: number) {
    const low = this.lowEdge(road);
    return dir > 0 ? low - along : along - low - this.crossed.roadPx;
  }
  roadPx() { return this.crossed.roadPx; }
  leadsOverARoad(road: number, street: number, lane: number) {
    const along = this.crossed.middlePx(road), across = this.walked.laneCentre(street, lane);
    return isRoadType(this.vertical ? this.w.typeAt(f(across), f(along)) : this.w.typeAt(f(along), f(across)));
  }
  sidewalkOf(lane: number) { return lane === 0 || lane === 1 ? 0 : lane === this.far || lane === this.far + 1 ? 1 : -1; }
  firstLane(side: number) { return side === 0 ? 0 : this.far; }
  line(street: number, side: number, file: number) { return this.walked.startPx(street) + this.lines[side][file]; }
  band(street: number, side: number): [number, number] {
    const s = this.walked.startPx(street), a = this.firstLane(side);
    return [s + this.walked.pxOf(a), s + this.walked.pxOf(a + 2)];
  }
  stopBefore(place: number) {
    const row = Math.floor(place / 2);
    return row < 2 ? this.rows[row] : this.crossed.sidewalkPx + 14 + 22 * (row - 2);
  }
  reach() { return this.stopBefore(8) + 22; }
  cornerPx() { return this.crossed.sidewalkPx; }
}
const isRoadType = (t: number) => t === ROAD || t === CROSSING;

class CurbPlaces {
  private taken = new Map<number, Float64Array>();
  static key(vertical: boolean, road: number, street: number, dir: number, first: number) {
    return ((road + 64) * 256 + street + 64) * 64 + (Math.sign(dir) * (vertical ? 2 : 1) + 2) * 8 + first;
  }
  take(who: number, g: CurbGround, curb: number, file: number, within: number): number {
    const places = this.taken.get(curb) ?? new Float64Array(10);
    let full = true;
    for (let row = 0; row < 5; row++) {
      if (row === 2 && !full) return NONE;
      for (const place of [row * 2 + file, row * 2 + 1 - file]) {
        if (places[place] !== 0) continue;
        if (row < 2) { full = false; if (within > g.cornerPx()) continue; }
        if (row === 0 || g.stopBefore(place) <= within) { places[place] = who; this.taken.set(curb, places); return place; }
      }
    }
    return NONE;
  }
  giveBack(who: number, curb: number, place: number) {
    const places = this.taken.get(curb);
    if (places && places[place] === who) places[place] = 0;
  }
  hasSomebodyIn(curb: number, file: number) { return this.between(curb, file, 0, 2); }
  hasSomebodyBefore(curb: number, place: number) { return this.between(curb, Math.max(place, 0) % 2, 0, Math.floor(place / 2)); }
  hasSomebodyBehind(curb: number, place: number) {
    const row = Math.floor(place / 2);
    return this.between(curb, place % 2, row + 1, Math.min(row + 2, 2));
  }
  private between(curb: number, file: number, from: number, to: number) {
    const places = this.taken.get(curb);
    if (!places) return false;
    for (let row = from; row < to; row++) if (places[row * 2 + file] !== 0) return true;
    return false;
  }
}

class Keeper {
  x = 0; y = 0; sx = 0; sy = 0; still = NEVER_MOVED; radius = 0; changed = false;
  constructor(readonly of: Figure) { this.x = of.x; this.y = of.y; }
  look() {
    const m = this.of;
    this.changed = m.radius !== this.radius || m.x !== this.x || m.y !== this.y;
    this.radius = m.radius;
    this.sx = f(m.x - this.x); this.sy = f(m.y - this.y); this.x = m.x; this.y = m.y;
    if (length(this.sx, this.sy) > 32) this.sx = this.sy = 0;
    if (this.sx !== 0 || this.sy !== 0) this.still = 0;
    else if (this.still < NEVER_MOVED) this.still++;
  }
}
const dot = (ax: number, ay: number, bx: number, by: number) => f(f(ax * bx) + f(ay * by));
const length = (x: number, y: number) => f(Math.sqrt(dot(x, y, x, y)));

class Separation {
  all: Keeper[] = []; private cells = new Map<number, Keeper[]>(); private changed = new Map<number, Keeper[]>();
  private forCars = 0; private keepers: Keeper[] = [];
  constructor(private figures: Figure[]) {}
  gather() {
    this.all = []; this.forCars = 0; this.cells.clear(); this.changed.clear();
    if (this.keepers.length === 0) this.keepers = this.figures.map((g) => new Keeper(g)); // as they stand on the first tick
    for (const k of this.keepers) {
      k.look();
      if (k.still <= UNDER_WAY) { this.all.push(k); this.file(k, this.cells); if (k.changed) this.file(k, this.changed); }
      if (k.still !== NEVER_MOVED) this.forCars++;
    }
  }
  private static cell(x: number, y: number) { return Math.floor(x / CELL) * 4096 + Math.floor(y / CELL); }
  private file(k: Keeper, cells: Map<number, Keeper[]>) {
    const n = f(NOTICE);
    const x0 = Math.floor(f(k.x - n) / CELL), x1 = Math.floor(f(k.x + n) / CELL);
    const y0 = Math.floor(f(k.y - n) / CELL), y1 = Math.floor(f(k.y + n) / CELL);
    for (let x = x0; x <= x1; x++) for (let y = y0; y <= y1; y++) {
      const key = x * 4096 + y, there = cells.get(key);
      if (there) there.push(k); else cells.set(key, [k]);
    }
  }
  near(x: number, y: number): Keeper[] | undefined { return this.cells.get(Separation.cell(x, y)); }
  hasAChangedOneNear(x: number, y: number) {
    const there = this.changed.get(Separation.cell(x, y));
    if (!there) return false;
    for (const k of there) { const dx = f(x - k.x), dy = f(y - k.y); if (dot(dx, dy, dx, dy) <= NOTICE_SQ) return true; }
    return false;
  }
  hasAny() { return this.all.length > 0 || this.forCars > 0; }
  stepsBeforeATouch(x: number, y: number, sx: number, sy: number, most: number) {
    let steps = most;
    const pace = dot(sx, sy, sx, sy);
    if (pace > 0) steps = Math.min(steps, Math.floor((NOTICE - WIDEST_REACH - BODY) / Math.sqrt(pace)));
    for (const k of this.near(x, y) ?? []) {
      const reach = BODY + k.radius + A_HAIR, ox = f(x - k.x), oy = f(y - k.y), room = dot(ox, oy, ox, oy) - reach * reach;
      if (room < 0) return 0;
      const nearing = -dot(ox, oy, sx, sy);
      if (nearing <= 0) continue;
      const beside = nearing * nearing - pace * room;
      if (beside >= 0) steps = Math.min(steps, Math.floor((nearing - Math.sqrt(beside)) / pace));
    }
    return steps;
  }
}

export class Figure {
  x = 0; y = 0; readonly vertical: boolean; readonly radius: number;
  constructor(private n: Float64Array) { this.vertical = n[0] !== 0; this.radius = n[6]; this.placeAt(0); }
  private gone(tick: number) { return (this.n[5] + tick * this.n[4]) % (2 * (this.n[3] - this.n[2])); }
  covered(tick: number) { return this.n[5] + tick * this.n[4]; }
  direction(tick: number) { return this.gone(tick) <= this.n[3] - this.n[2] ? 1 : -1; }
  placeAt(tick: number) {
    const long = this.n[3] - this.n[2], gone = this.gone(tick), along = this.n[2] + (gone <= long ? gone : 2 * long - gone);
    this.x = f(this.vertical ? this.n[1] : along); this.y = f(this.vertical ? along : this.n[1]);
  }
}

export class World {
  readonly up: Street; readonly across: Street; readonly w: number; readonly h: number;
  readonly worldW: number; readonly worldH: number; readonly walkers: Walker[] = []; readonly figures: Figure[] = [];
  readonly curbs = new CurbPlaces(); readonly grounds: CurbGround[]; readonly keepers: Separation;
  readonly lookTiles: number; readonly lookPx: number;
  herX = 0; herY = 0; oldHerX = 0; oldHerY = 0; ticks = 0; private way: number[] = []; private pace: number; private round = 0;
  centreX = 0; centreY = 0; radius = FIELD_RADIUS; private in0x = 0; private in0y = 0; private in1x = 0; private in1y = 0;
  private boxX = 0; private boxY = 0; private boxW = 0; private boxH = 0; private shownW = 640; private shownH = 360;
  readonly onTheRoad = new Map<number, Walker[]>();
  private spans: number[][] = []; private main: number; private city: number;
  private clearBits: Uint8Array; readonly types: Uint8Array;
  constructor(bytes: ArrayBuffer, count: number, readonly usesPlans = true) {
    const n = new DataView(bytes).getUint32(4, true), d = new Float64Array(bytes, 8, n);
    [this.w, this.h, this.main, this.city] = d;
    this.types = new Uint8Array(bytes, 8 + n * 8, this.w * this.h);
    this.clearBits = new Uint8Array(this.w * this.h);
    this.up = new Street(d, d[8]); this.across = new Street(d, d[9]);
    this.worldW = this.up.pxOf(this.w); this.worldH = this.across.pxOf(this.h);
    this.lookTiles = Math.max(this.up.width, this.across.width) + 1;
    this.lookPx = Math.max(this.up.widthPx, this.across.widthPx) + TILE;
    for (let i = 0; i < d[d[4]]; i++) this.spans.push([...d.subarray(d[4] + 1 + i * 4, d[4] + 5 + i * 4)]);
    this.pace = d[d[5] + 1];
    this.way = [...d.subarray(d[5] + 2, d[5] + 2 + d[d[5]] * 2)].map(f);
    for (let i = 0; i < this.way.length; i += 2) this.round += this.leg(i);
    for (let i = 0; i < d[d[6]]; i++) this.figures.push(new Figure(d.slice(d[6] + 1 + i * 7, d[6] + 8 + i * 7)));
    this.grounds = [new CurbGround(this, false, this.across, this.up), new CurbGround(this, true, this.up, this.across)];
    this.keepers = new Separation(this.figures);
    this.moveTheOthers(); this.centreOn(this.herX, this.herY);
    this.oldHerX = this.herX; this.oldHerY = this.herY;
    for (let i = 0; i < count; i++) this.walkers.push(new Walker(this, d.subarray(d[7] + i * 18, d[7] + i * 18 + 18), i + 1));
  }
  private leg(i: number) {
    const j = (i + 2) % this.way.length;
    return length(f(this.way[i] - this.way[j]), f(this.way[i + 1] - this.way[j + 1]));
  }
  private moveTheOthers() {
    let gone = (this.ticks * this.pace) % this.round;
    for (let i = 0; i < this.way.length; i += 2) {
      const leg = this.leg(i), j = (i + 2) % this.way.length;
      if (gone <= leg) {
        this.herX = f(this.way[i] + (this.way[j] - this.way[i]) * (gone / leg));
        this.herY = f(this.way[i + 1] + (this.way[j + 1] - this.way[i + 1]) * (gone / leg));
        break;
      }
      gone -= leg;
    }
    this.boxX = f(f(this.herX - this.shownW / 2) - 64); this.boxY = f(f(this.herY - this.shownH / 2) - 64);
    this.boxW = this.shownW + 128; this.boxH = this.shownH + 128;
    for (const g of this.figures) g.placeAt(this.ticks);
  }
  turnTheView(upright: boolean) { this.shownW = upright ? 360 : 640; this.shownH = upright ? 640 : 360; }
  sees(x: number, y: number) {
    const px = f(x - 64), py = f(y - 96.75);
    return this.boxX < f(px + 128) && f(this.boxX + this.boxW) > px && this.boxY < f(py + 160.75) && f(this.boxY + this.boxH) > py;
  }
  step() {
    this.ticks++;
    this.oldHerX = this.herX; this.oldHerY = this.herY;
    this.moveTheOthers();
    this.keepers.gather();
    this.centreOn(this.herX, this.herY);
    for (const w of this.walkers) if (!w.goesOnQuietly()) w.step();
  }
  // ---- the field
  private area(x: number, y: number, half: number) {
    const a = Math.min(this.worldW, x + half) - Math.max(0, x - half), b = Math.min(this.worldH, y + half) - Math.max(0, y - half);
    return Math.max(0, a) * Math.max(0, b);
  }
  private centreOn(x: number, y: number) {
    const want = (FIELD_RADIUS * 2) ** 2;
    let grown = FIELD_RADIUS;
    for (let i = 0; i < 3; i++) {
      const area = this.area(x, y, grown);
      if (area <= 0 || area >= want) break;
      grown *= Math.sqrt(want / area);
    }
    this.centreX = x; this.centreY = y; this.radius = grown;
    const r = f(grown), bx = f(x - r), by = f(y - r);
    const px = Math.max(bx, 0), py = Math.max(by, 0);
    const sx = f(Math.min(f(bx + f(r * 2)), this.worldW) - px), sy = f(Math.min(f(by + f(r * 2)), this.worldH) - py);
    this.in0x = f(px + 1); this.in0y = f(py + 1); this.in1x = f(this.in0x + f(sx - 2)); this.in1y = f(this.in0y + f(sy - 2));
  }
  isWellInside(x: number, y: number) { return x >= this.in0x && y >= this.in0y && x < this.in1x && y < this.in1y; }
  // ---- the map
  typeOf(tx: number, ty: number) { return tx < 0 || ty < 0 || tx >= this.w || ty >= this.h ? 0 : this.types[ty * this.w + tx]; }
  typeAt(x: number, y: number) { return this.typeOf(this.up.coordinateAt(x), this.across.coordinateAt(y)); }
  isStreet(tx: number, ty: number) { const t = this.typeOf(tx, ty); return t === SIDEWALK || t === ROAD || t === CROSSING; }
  clearRun(tx: number, ty: number, dx: number, dy: number, limit: number) {
    for (let i = 0; i < limit; i++) {
      tx += dx; ty += dy;
      if (tx < 0 || ty < 0 || tx >= this.w || ty >= this.h) return i;
      const at = ty * this.w + tx;
      let bits = this.clearBits[at];
      if (bits === 0) bits = this.clearBits[at] = 128 | (this.isStreet(tx, ty) ? 1 : 0);
      if ((bits & 1) === 0) return i;
    }
    return limit;
  }
  offsets(vertical: boolean, corridor: number, along: number) {
    const s = vertical ? this.up : this.across;
    if (!(vertical && corridor === this.main)) {
      for (const p of this.spans) {
        if ((p[0] === 1) !== vertical || p[1] !== corridor) continue;
        const c = vertical ? this.across : this.up;
        if (along >= p[2] * c.period + c.roadEnd && along < (p[3] + 1) * c.period + c.roadStart) return s.every;
      }
    }
    return s.sidewalks;
  }
  private busyness(vertical: boolean, corridor: number) {
    for (const p of this.spans) if ((p[0] === 1) === vertical && p[1] === corridor) return 3.6;
    if (vertical && corridor === this.main) return 5;
    return new Rng().seed(godotHash(`busy:${this.city}:${vertical ? "v" : "h"}:${corridor}`)).range(0.5, f(1.7));
  }
  pickCorridor(rng: Rng, vertical: boolean) {
    const s = vertical ? this.up : this.across, here = vertical ? this.centreX : this.centreY;
    const lo = clamp(s.indexAtPx(here - this.radius), 0, LAST_CORRIDOR);
    const hi = Math.max(lo, clamp(s.indexAtPx(here + this.radius), 0, LAST_CORRIDOR));
    let total = 0;
    for (let i = lo; i <= hi; i++) total += this.busyness(vertical, i);
    let target = rng.randf() * total;
    for (let i = lo; i <= hi; i++) { target -= this.busyness(vertical, i); if (target <= 0) return i; }
    return hi;
  }
}

class WalkOver {
  waited = 0; readonly key: number;
  constructor(m: Walker, road: number) {
    this.key = m.vertical ? (m.corridor * 256 + road) * 2 : (road * 256 + m.corridor) * 2 + 1;
  }
}

/** WaitAtTheCurb: no car and no red light here, so a gap is there whenever he looks. */
class AtTheCurb {
  private road = -1; private way: WalkOver | null = null; private isARoad = false; private askedAt = -1;
  asksIn = 0; private isAtIt = false; private curb = 0; private place = NONE;
  stands = false; private setOut = false; private steers = false; private settled = false; private turns = false;
  private theLine = 0; keepsLine = false; private asideAt = 0; private asideLeft = 0; private goes_ = 0;
  private ground: CurbGround;
  constructor(private m: Walker, private world: World, private apart: number, private looks: number) { this.ground = world.grounds[0]; }
  rests() { return this.settled && this.stands && this.asksIn % 3 !== 0; }
  goes() { return this.stands ? this.goes_ : 0; }
  isOver() { return this.setOut; }
  turnsToTheRoad() { return this.turns; }
  private toCurb(along: number) { return this.ground.toTheCurb(this.road, along, this.m.direction); }
  private restsAt() { return this.ground.stopBefore(Math.max(this.place, 0)); }
  thinkAgain() {
    if (!this.setOut || this.toCurb(this.m.along()) < 0) return false;
    this.asksIn = 0; this.setOut = false; this.leaveTheRoad(); this.stopSteering();
    return true;
  }
  makeRoom(along: number) {
    if (!this.isAtIt || this.setOut || this.keepsLine || !(this.stands || this.place !== NONE)) return false;
    const theirs = this.toCurb(along), rests = this.restsAt();
    if (Math.abs(theirs - rests) >= 24) return this.stands || rests > theirs;
    const nearer = theirs - 24;
    const nearest = this.world.curbs.hasSomebodyBefore(this.curb, this.place) ? this.ground.stopBefore(this.place - 2) + 14 : 6;
    this.asideAt = nearer >= nearest && this.toCurb(this.m.along()) < theirs ? nearer : theirs + 24;
    this.asideLeft = 0.8; this.settled = false; this.asksIn = 0;
    return true;
  }
  private where(road: number) { const m = this.m; return ((road + 8) * 64 + m.corridor) * 128 + m.lane * 2 + (m.vertical ? 1 : 0); }
  isQuietFor() {
    if (this.asksIn > 0) return this.stands || this.place !== NONE ? 0 : this.asksIn;
    if (this.isAtIt) return 0;
    return !this.isARoad && this.where(this.m.boxAhead()) === this.askedAt ? NOTHING_AHEAD : 0;
  }
  letGo() {
    this.asksIn = 0;
    if (!this.isAtIt) return;
    this.isAtIt = false; this.giveBack(); this.leaveTheRoad(); this.road = -1;
    this.stands = this.setOut = this.turns = this.settled = false;
    this.asideLeft = 0; this.goes_ = 0; this.stopSteering();
  }
  advance(maySteer: boolean, atHisPace: boolean) {
    if (this.asksIn > 0) { this.asksIn--; return; }
    const m = this.m, curbs = this.world.curbs;
    if (maySteer && this.settled && this.stands && this.asideLeft <= 0 && this.place !== NONE) {
      this.turns = false; this.countsHisWait(DELTA * 6); this.asksIn = 5;
      if (atHisPace) this.considerSettingOut();
      return;
    }
    const along = m.along(), ground = this.world.grounds[m.vertical ? 1 : 0], road = m.boxAhead();
    if (this.isAtIt && (road !== this.road || ground !== this.ground)) this.letGo();
    this.ground = ground;
    const ahead = ground.toTheCurb(road, along, m.direction), side = ground.sidewalkOf(m.lane), far = ahead - ground.reach();
    if (far > 0 || side < 0) { this.letGo(); this.asksIn = Math.floor(Math.max(0, far) / 5); return; }
    const street = m.corridor;
    this.road = road;
    const where = this.where(road);
    if (where !== this.askedAt) { this.askedAt = where; this.isARoad = ground.leadsOverARoad(road, street, m.lane); }
    if (!this.isARoad) return;
    this.isAtIt = true;
    if (!this.setOut && (this.stands || this.place !== NONE)) this.countsHisWait(DELTA);
    if (!maySteer) this.settled = false;
    const file = m.lane - ground.firstLane(side);
    this.turns = false;
    if (ahead < (this.stands ? -14 : 0)) {
      this.giveBack(); this.stands = false;
      if (-ahead < ground.roadPx()) {
        if (!this.setOut) this.setOutFromHere();
        if (maySteer) { this.keepTheLine(); this.asksIn = 5; }
        return;
      }
      this.setOut = false; this.leaveTheRoad(); this.letGoOfTheLine();
      this.goThrough(CurbPlaces.key(m.vertical, road, street, -m.direction, ground.firstLane(side)), file, side, maySteer);
      return;
    }
    if (this.setOut) { if (maySteer) { this.keepTheLine(); this.asksIn = 5; } return; }
    this.letGoOfTheLine();
    const curb = CurbPlaces.key(m.vertical, road, street, m.direction, ground.firstLane(side));
    if (this.place === NONE) {
      const stops = ground.stopBefore(0);
      if (ahead > stops + 12 && !curbs.hasSomebodyIn(curb, file)) { this.asksIn = Math.min(Math.floor((ahead - stops) / 5), 6); return; }
      if (ahead <= stops + 12 && atHisPace && maySteer && !curbs.hasSomebodyIn(curb, file)) {
        this.setOutFromHere(); this.keepTheLine(); return;
      }
      if (ahead > stops && !curbs.hasSomebodyIn(curb, file)) return;
      this.curb = curb;
      this.place = curbs.take(m.id, ground, curb, file, ahead);
    }
    const rests = this.restsAt(), aStep = Math.max(m.speed * DELTA, 0.1);
    if (this.place === NONE && ahead >= rests + aStep) { this.stands = false; return; }
    this.asideLeft = Math.max(0, this.asideLeft - DELTA);
    if (maySteer && this.place !== NONE) {
      let line = ground.line(street, side, this.place % 2) + this.apart;
      if (this.asideLeft > 0 && this.asideAt > rests && curbs.hasSomebodyBehind(this.curb, this.place)) line = toward(line, this.middleOf(street, side), 18);
      this.steerTo(line, side);
    }
    this.stands = this.asideLeft > 0 || ahead < rests + aStep;
    this.goes_ = this.stands ? AtTheCurb.wayTo(this.asideLeft > 0 ? this.asideAt : rests, ahead, aStep) : 0;
    if (maySteer) {
      const settled = this.stands && this.goes_ === 0 && !m.steers();
      this.turns = settled && !this.settled; this.settled = settled;
    }
    const still = maySteer || (this.goes_ === 0 && !m.steers());
    this.looks = (this.looks + 1) % 6;
    if (this.looks === 0 && (this.settled || still) && atHisPace) this.considerSettingOut();
  }
  private static wayTo(at: number, ahead: number, aStep: number) { return Math.abs(ahead - at) <= 0.1 ? 0 : clamp((ahead - at) / aStep, -1, 1); }
  private countsHisWait(delta: number) { if (this.way) this.way.waited += delta; else this.way = new WalkOver(this.m, this.road); }
  private considerSettingOut() {
    if (this.place !== NONE && this.world.curbs.hasSomebodyBefore(this.curb, this.place)) return;
    this.setOutFromHere(); this.keepTheLine();
  }
  private setOutFromHere() {
    this.giveBack(); this.stands = this.settled = false; this.leaveTheRoad(); this.setOut = true;
    this.way = new WalkOver(this.m, this.road);
    const there = this.world.onTheRoad.get(this.way.key);
    if (there) there.push(this.m); else this.world.onTheRoad.set(this.way.key, [this.m]);
  }
  private leaveTheRoad() {
    if (!this.way) return;
    const there = this.world.onTheRoad.get(this.way.key), at = there ? there.indexOf(this.m) : -1;
    if (there && at >= 0) { there.splice(at, 1); if (there.length === 0) this.world.onTheRoad.delete(this.way.key); }
    this.way = null;
  }
  private goThrough(curb: number, file: number, side: number, maySteer: boolean) {
    const curbs = this.world.curbs;
    if (!curbs.hasSomebodyIn(curb, file)) { this.stopSteering(); this.asksIn = 5; return; }
    if (!maySteer) return;
    this.asksIn = 5;
    const street = this.m.corridor;
    this.steerTo(curbs.hasSomebodyIn(curb, 1 - file) ? this.middleOf(street, side) : this.ground.line(street, side, 1 - file), side);
  }
  private middleOf(street: number, side: number) { return (this.ground.line(street, side, 0) + this.ground.line(street, side, 1)) * 0.5; }
  private keepTheLine() {
    const side = this.ground.sidewalkOf(this.m.lane);
    if (!this.keepsLine) {
      this.keepsLine = true;
      const band = this.ground.band(this.m.corridor, side);
      this.theLine = clamp(this.m.cross(), band[0] + 7, band[1] - 7);
    }
    this.steerTo(this.theLine, side);
  }
  private letGoOfTheLine() { if (this.keepsLine) { this.keepsLine = false; this.m.lookAheadAfresh(); } }
  private steerTo(line: number, side: number) {
    this.m.detourToWithin(Math.floor(line / 0.25 + 0.5) * 0.25, this.ground.band(this.m.corridor, side));
    this.steers = true;
  }
  private stopSteering() { this.letGoOfTheLine(); if (this.steers) { this.steers = false; this.m.keepOffItsLine(0); } }
  private giveBack() { if (this.place !== NONE) { this.world.curbs.giveBack(this.m.id, this.curb, this.place); this.place = NONE; } }
}

const WAYS_X = [1, Math.SQRT1_2, 0, -Math.SQRT1_2, -1, -Math.SQRT1_2, 0, Math.SQRT1_2].map(f);
const WAYS_Y = [0, Math.SQRT1_2, 1, Math.SQRT1_2, 0, -Math.SQRT1_2, -1, -Math.SQRT1_2].map(f);
function facingAfter(current: number, x: number, y: number) {
  if (length(x, y) <= 5) return current;
  const angle = posmod((Math.atan2(y, x) * 180) / Math.PI, 360), candidate = Math.floor((angle + 22.5) / 45) % 8;
  if (candidate === current) return current;
  return Math.abs(posmod(angle - current * 45 + 180, 360) - 180) > 27.5 ? candidate : current;
}

export class Walker {
  x: number; y: number; oldX: number; oldY: number; vertical: boolean; corridor: number; lane: number; direction: number; speed: number;
  private cruise: number; private centre: number; private junction: number; private detour = 0;
  private toX = 0; private toY = 0; private turnBackHold = 0; private detourLeft = 0; private yieldLeft = 0; private hurry = false;
  private street!: Street; private crossing!: Street;
  private tx = 0; private ty = 0; private g0x = 0; private g0y = 0; private g1x = 0; private g1y = 0;
  private crossed = -1; private crossedFrom = Infinity; private crossedTo = -Infinity;
  private box = -1; private boxFrom = Infinity; private boxTo = -Infinity; private boxDir = 0;
  private scanX = -9999; private scanY = -9999; private scanVertical = false; private scanDir = 0;
  private heldByABody = false; private blockedIn = NOTHING_AHEAD;
  private planCovered = 0; private planTicks = 0; private planX = 0; private planY = 0; private quiet = 0; private wentQuietly = 0;
  private rng = new Rng(); private curb: AtTheCurb;
  readonly coat: number; readonly walk: number; unseen = false; facing = 2;
  private gone = 0; private lastGround = 0; private unseenX = 0; private unseenY = 0;
  constructor(private world: World, r: Float64Array, readonly id: number) {
    this.rng.set(r[2], r[3]);
    this.vertical = r[4] !== 0; this.corridor = r[5]; this.lane = r[6]; this.direction = r[7]; this.speed = this.cruise = r[8];
    this.centre = r[9]; this.x = this.oldX = f(r[10]); this.y = this.oldY = f(r[11]); this.junction = r[12];
    this.coat = r[16]; this.walk = r[17];
    this.face(this.vertical);
    this.curb = new AtTheCurb(this, world, r[14], r[15]);
  }
  along() { return this.vertical ? this.y : this.x; }
  cross() { return this.vertical ? this.x : this.y; }
  private hx() { return this.vertical ? 0 : this.direction; }
  private hy() { return this.vertical ? this.direction : 0; }
  private setAlong(v: number) { if (this.vertical) this.y = f(v); else this.x = f(v); this.endThePlan(); }
  private setCross(v: number) { if (this.vertical) this.x = f(v); else this.y = f(v); this.endThePlan(); }
  private face(vertical: boolean) {
    this.vertical = vertical;
    this.street = vertical ? this.world.up : this.world.across; this.crossing = vertical ? this.world.across : this.world.up;
    this.crossedTo = this.boxTo = -Infinity; this.endThePlan();
  }
  private offsetsAt(along: number) { return this.world.offsets(this.vertical, this.corridor, along); }
  private laneCentreHere() { return this.street.walkerLaneCentre(this.corridor, this.lane, this.offsetsAt(this.crossing.coordinateAt(this.along()))); }
  steers() { return !isZero(this.centre + this.detour - this.cross()); }
  boxAhead() {
    const along = this.along(), c = this.crossing;
    if (along <= this.boxFrom || along >= this.boxTo || this.direction !== this.boxDir) {
      const tile = c.coordinateAt(along);
      this.boxFrom = c.pxOf(tile); this.boxTo = c.pxOf(tile + 1); this.boxDir = this.direction;
      this.box = c.indexAt(tile) + (c.offsetAt(tile) < 0 && this.direction > 0 ? 1 : 0);
    }
    return this.box;
  }
  private corridorCrossed() {
    const along = this.along(), c = this.crossing;
    if (along < this.crossedFrom || along >= this.crossedTo) {
      const i = c.indexAtPx(along);
      if (along < c.endPx(i)) { this.crossed = i; this.crossedFrom = c.startPx(i); this.crossedTo = c.endPx(i); }
      else { this.crossed = -1; this.crossedFrom = c.endPx(i); this.crossedTo = c.startPx(i + 1); }
    }
    return this.crossed;
  }
  // ---- the plan
  goesOnQuietly(): boolean {
    this.oldX = this.x; this.oldY = this.y;
    if (this.quiet <= 0) return false;
    if (this.world.keepers.hasAChangedOneNear(this.x, this.y)) return false;
    this.quiet--; this.planTicks--; this.wentQuietly++;
    if (this.turnBackHold > 0) this.turnBackHold = Math.max(0, this.turnBackHold - DELTA);
    this.x = this.toX = f(this.x + this.planX); this.y = this.toY = f(this.y + this.planY);
    if (!this.world.isWellInside(this.x, this.y) && this.hasLeftTheField()) { this.recycle(); this.endTheFrame(); }
    else if (this.world.sees(this.x, this.y)) this.endTheFrame();
    return true;
  }
  private catchUp() {
    const gone = this.wentQuietly;
    this.wentQuietly = 0;
    if (gone > 0) { this.curb.asksIn = Math.max(0, this.curb.asksIn - gone); this.advanceThePicture(f(this.planX), f(this.planY)); }
  }
  endThePlan() { this.catchUp(); this.planTicks = 0; this.quiet = 0; }
  private goOnByThePlan() {
    const x = this.x, y = this.y;
    this.x = this.toX; this.y = this.toY;
    this.advanceThePicture(f(this.x - x), f(this.y - y));
    this.planTicks = Math.max(this.planTicks - 1, 0);
    this.quiet = Math.min(this.curb.isQuietFor(), this.planTicks);
    if (!this.world.isWellInside(this.x, this.y) && this.hasLeftTheField()) this.recycle();
    this.endTheFrame();
  }
  private layAPlan() {
    if (!this.world.usesPlans || !this.unseen || this.heldByABody || this.blockedIn <= 1) return;
    this.layIt();
    this.quiet = Math.min(this.curb.isQuietFor(), this.planTicks);
  }
  private layIt() {
    if (this.detourLeft > 0 || this.yieldLeft > 0 || this.corridorCrossed() !== this.junction || this.steers()) return;
    const pace = this.paced();
    if (pace < 0) return;
    const covered = pace * DELTA, c = f(covered);
    let ticks = covered === 0 ? STANDS_BY_A_PLAN_FOR : this.ticksOnThisGround(covered);
    if (ticks > 0) ticks = this.world.keepers.stepsBeforeATouch(this.x, this.y, f(this.hx() * c), f(this.hy() * c), ticks);
    this.planCovered = covered; this.planX = covered * this.hx(); this.planY = covered * this.hy();
    this.planTicks = Math.max(ticks, 0); this.quiet = 0;
  }
  private ticksOnThisGround(covered: number) {
    if (!this.isOnTheTile(this.x, this.y) || this.scanX !== this.tx || this.scanY !== this.ty || this.scanVertical !== this.vertical || this.scanDir !== this.direction) return 0;
    const along = this.along();
    const room = this.direction > 0 ? Math.min(this.vertical ? this.g1y : this.g1x, this.crossedTo) - along
      : along - Math.max(this.vertical ? this.g0y : this.g0x, this.crossedFrom);
    return Math.max(0, Math.floor((room - A_HAIR) / covered));
  }
  // ---- the whole step
  step() {
    this.catchUp();
    this.turnBackHold = Math.max(0, this.turnBackHold - DELTA);
    if (this.beginFrame()) { this.endTheFrame(); return; }
    const covered = this.paced() * DELTA, keepers = this.world.keepers;
    const along = this.along() + covered * this.direction, cross = toward(this.cross(), this.centre + this.detour, STEER_SPEED * DELTA);
    this.toX = f(this.vertical ? cross : along); this.toY = f(this.vertical ? along : cross);
    if (this.planTicks > 0 && covered !== this.planCovered) this.endThePlan();
    if (this.planTicks > 0 && !keepers.hasAChangedOneNear(this.x, this.y)) { this.goOnByThePlan(); return; }
    if (keepers.hasAny()) this.giveWayOnTheStep();
    if (this.planTicks > 0) {
      this.goOnByThePlan();
      const c = f(covered);
      this.planTicks = clamp(keepers.stepsBeforeATouch(this.x, this.y, f(this.hx() * c), f(this.hy() * c), NOTHING_AHEAD), 0, this.planTicks);
      this.quiet = Math.min(this.quiet, this.planTicks);
      return;
    }
    if (!this.isOnTheTile(this.x, this.y)) this.holdTheTileOf(this.x, this.y);
    this.heldByABody = false;
    if (!this.isOnTheTile(this.toX, this.toY)) this.keepOutOfABody();
    const x = this.x, y = this.y;
    this.x = this.toX; this.y = this.toY;
    this.considerTurning();
    this.advanceThePicture(f(this.x - x), f(this.y - y));
    this.lookAhead();
    if (this.blockedIn <= 1) this.divert();
    if (!this.world.isWellInside(this.x, this.y) && this.hasLeftTheField()) this.recycle();
    this.endTheFrame();
    this.layAPlan();
  }
  private beginFrame() {
    if (this.detourLeft > 0) { this.detourLeft = Math.max(0, this.detourLeft - DELTA); if (this.detourLeft <= 0) this.keepOffItsLine(0); }
    this.yieldLeft = Math.max(0, this.yieldLeft - DELTA);
    this.curb.advance(this.detourLeft <= 0, this.yieldLeft <= 0);
    return this.detourLeft <= 0 && this.yieldLeft <= 0 && this.curb.rests();
  }
  private yieldFactor() { return this.yieldLeft <= 0 ? 1 : this.hurry ? 1.7 : 0; }
  private paced() { return this.curb.stands ? this.speed * this.curb.goes() : this.speed * this.yieldFactor(); }
  private velocity(): [number, number] {
    const s = f(this.speed), by = this.curb.stands ? (this.curb.turnsToTheRoad() ? 1 : f(this.curb.goes())) : f(this.yieldFactor());
    return [f(f(this.hx() * s) * by), f(f(this.hy() * s) * by)];
  }
  private isOnTheTile(x: number, y: number) { return x >= this.g0x && y >= this.g0y && x < this.g1x && y < this.g1y; }
  private holdTheTileOf(x: number, y: number) {
    const w = this.world;
    this.tx = w.up.coordinateAt(x); this.ty = w.across.coordinateAt(y);
    this.g0x = w.up.pxOf(this.tx); this.g1x = w.up.pxOf(this.tx + 1); this.g0y = w.across.pxOf(this.ty); this.g1y = w.across.pxOf(this.ty + 1);
  }
  private mayStandAt(x: number, y: number) { return this.world.isStreet(this.world.up.coordinateAt(x), this.world.across.coordinateAt(y)); }
  private keepOutOfABody() {
    if (this.mayStandAt(this.toX, this.toY) || !this.world.isStreet(this.tx, this.ty)) return;
    this.holdInsideTheTile(false);
    if (this.mayStandAt(this.toX, this.toY)) return;
    this.holdInsideTheTile(true);
    this.heldByABody = true;
  }
  private holdInsideTheTile(alongAxis: boolean) {
    if (this.vertical === alongAxis) this.toY = f(clamp(this.toY, this.g0y, this.g1y - 1)); else this.toX = f(clamp(this.toX, this.g0x, this.g1x - 1));
  }
  private considerTurning() {
    const crossing = this.corridorCrossed();
    if (crossing < 0) { this.junction = -1; return; }
    if (crossing === this.junction) return;
    this.junction = crossing;
    if (this.rng.randf() >= 0.35) return;
    let turning = this.rng.randf() < 0.5 ? 1 : -1;
    if (this.noStreetAhead(turning)) { turning = -turning; if (this.noStreetAhead(turning)) return; }
    this.turnInto(crossing, turning);
  }
  private noStreetAhead(turning: number) {
    const by = f(turning * this.world.lookPx);
    return this.vertical ? !this.mayStandAt(f(this.x + by), this.y) : !this.mayStandAt(this.x, f(this.y + by));
  }
  private turnInto(crossing: number, turning: number) {
    const kept = this.corridor, street = this.crossing;
    const lane = street.nearestSidewalk(crossing, this.vertical ? this.y : this.x);
    this.face(!this.vertical);
    this.corridor = crossing; this.direction = turning; this.lane = lane; this.centre = this.laneCentreHere();
    this.forgetTheDetour(); this.junction = kept;
  }
  private forgetTheDetour() { this.detour = 0; this.detourLeft = 0; this.yieldLeft = 0; this.curb.asksIn = 0; }
  private lookAhead() {
    if (!this.isOnTheTile(this.x, this.y)) this.holdTheTileOf(this.x, this.y);
    if (this.tx === this.scanX && this.ty === this.scanY && this.vertical === this.scanVertical && this.direction === this.scanDir) return;
    this.scanX = this.tx; this.scanY = this.ty; this.scanVertical = this.vertical; this.scanDir = this.direction;
    this.leaveThePrecinctByASidewalk();
    this.blockedIn = NOTHING_AHEAD;
    const w = this.world, reach = w.lookTiles, dx = this.vertical ? 0 : Math.sign(this.direction), dy = this.vertical ? Math.sign(this.direction) : 0;
    const clear = w.clearRun(this.tx, this.ty, dx, dy, reach);
    for (let i = clear + 1; i <= reach; i++) if (!w.isStreet(this.tx + dx * i, this.ty + dy * i)) { this.blockedIn = i; return; }
  }
  private lanesThatGoOn(along: number) {
    const here = this.offsetsAt(along);
    return here.length === this.street.sidewalks.length ? here : this.offsetsAt(along + 4 * Math.sign(this.direction));
  }
  private leaveThePrecinctByASidewalk() {
    const along = this.vertical ? this.ty : this.tx, s = this.street, walks = s.sidewalks, onOne = walks.includes(this.lane);
    if (onOne && this.offsetsAt(along).length === walks.length) return;
    if (this.lanesThatGoOn(along).length !== walks.length) return;
    const aims = this.centre + this.detour, aside = this.detour !== 0;
    this.lane = onOne ? this.lane : s.nearestSidewalk(this.corridor, aims);
    this.centre = s.walkerLaneCentre(this.corridor, this.lane, walks);
    this.endThePlan();
    if (aside) this.detourToWithin(aims, this.bandToStepAsideIn());
  }
  private divert() {
    const c = this.crossing, tile = c.coordinateAt(this.along()), crossing = c.streetAt(tile);
    if (crossing < 0) { this.turnRound(); return; }
    const offset = c.offsetAt(tile);
    if (offset < 0 || c.isRoad(offset)) { if (this.blockedIn <= 1) this.turnRound(); return; }
    const first = this.rng.randf() < 0.5 ? 1 : -1;
    const turning = !this.noStreetAhead(first) ? first : !this.noStreetAhead(-first) ? -first : 0;
    if (turning === 0) this.turnRound(); else this.turnInto(crossing, turning);
  }
  private turnRound() {
    if (this.turnBackHold > 0) return;
    this.endThePlan();
    this.turnBackHold = STRIDE / Math.max(this.cruise, 1); this.direction = -this.direction; this.forgetTheDetour();
  }
  lookAheadAfresh() { this.scanX = this.scanY = -9999; this.endThePlan(); }
  keepOffItsLine(by: number) { if (by !== this.detour) { this.detour = by; this.endThePlan(); } }
  detourToWithin(target: number, band: [number, number]) { this.keepOffItsLine(clamp(target, band[0], band[1]) - this.centre); }
  // ---- making way
  private bandToStepAsideIn(): [number, number] {
    const s = this.street, way = s.footway(this.lanesThatGoOn(this.crossing.coordinateAt(this.along())), this.lane), from = s.startPx(this.corridor);
    return [f(from + s.pxOf(way[0])), f(from + s.pxOf(way[way.length - 1] + 1))];
  }
  private stepAside(ax: number, ay: number) {
    let across = this.vertical ? ax : ay, along = this.vertical ? ay : ax;
    const isOver = this.curb.isOver() && !this.curb.thinkAgain();
    if (Math.abs(across) < Math.abs(along) && this.curb.stands) {
      [ax, ay] = this.sideToStepTo(ax, ay); across = this.vertical ? ax : ay; along = 0;
    }
    if (Math.abs(across) >= Math.abs(along)) {
      this.detourToWithin(this.centre + this.detour + Math.sign(across) * STEP_ASIDE, this.bandToStepAsideIn());
      this.detourLeft = Math.max(this.detourLeft, STEP_ASIDE_TIME); this.endThePlan(); this.curb.asksIn = 0;
      return;
    }
    if (isOver) return;
    this.hurry = Math.sign(along) === Math.sign(this.direction); this.yieldLeft = Math.max(this.yieldLeft, STEP_ASIDE_TIME); this.endThePlan();
  }
  private sideToStepTo(ax: number, ay: number): [number, number] {
    let sx = -this.hy(), sy = this.hx();
    const band = this.bandToStepAsideIn(), cross = this.cross(), high = (this.vertical ? sx : sy) > 0;
    let room = high ? band[1] - cross : cross - band[0], other = high ? cross - band[0] : band[1] - cross;
    const lean = dot(ax, ay, sx, sy);
    if (Math.abs(lean) < 0.01) return room >= other ? [sx, sy] : [-sx, -sy];
    if (lean < 0) { sx = -sx; sy = -sy; [room, other] = [other, room]; }
    return room < this.street.sizeOf(this.lane) * 0.5 && other > room ? [-sx, -sy] : [sx, sy];
  }
  private makeWayFor(k: Keeper) {
    const d = f(DELTA), vx = f(k.sx / d), vy = f(k.sy / d);
    if (vx === 0 && vy === 0) return;
    const ox = f(this.x - k.x), oy = f(this.y - k.y), l = length(vx, vy), gx = f(vx / l), gy = f(vy / l);
    if (dot(ox, oy, gx, gy) <= 0 || length(ox, oy) > NOTICE) return;
    const mine = this.velocity(), rx = f(mine[0] - vx), ry = f(mine[1] - vy), speed = dot(rx, ry, rx, ry);
    if (speed < 1) return;
    const closest = clamp(-dot(ox, oy, rx, ry) / speed, 0, 1.4), c = f(closest);
    if (length(f(ox + f(rx * c)), f(oy + f(ry * c))) > 30) return;
    if ((Math.abs(gy) >= Math.abs(gx)) !== this.vertical && this.curb.makeRoom(this.vertical ? k.y + vy * closest : k.x + vx * closest)) return;
    const sx = -gy, sy = gx, lateral = dot(ox, oy, sx, sy);
    if (Math.abs(lateral) < BUMP_CLEAR) this.stepAside(this.hx(), this.hy()); else if (lateral >= 0) this.stepAside(sx, sy); else this.stepAside(-sx, -sy);
  }
  private giveWayOnTheStep() {
    const there = this.world.keepers.near(this.x, this.y);
    if (!there) return;
    let near = false;
    for (const k of there) {
      const dx = f(k.x - this.x), dy = f(k.y - this.y);
      if (dot(dx, dy, dx, dy) > NOTICE_SQ) continue;
      near = true; this.makeWayFor(k);
    }
    if (!near || !there.some((k) => { const dx = f(this.toX - k.x), dy = f(this.toY - k.y), r = BODY + k.radius; return dot(dx, dy, dx, dy) < r * r; })) return;
    const hx = this.hx(), hy = this.hy();
    let [cx, cy] = this.clearOfTheKeepers();
    if (cx === this.toX && cy === this.toY) return;
    let [ax, ay] = normal(f(cx - this.toX), f(cy - this.toY));
    if (this.mayStandAt(cx, cy)) { if (Math.abs(dot(ax, ay, hx, hy)) > 0.5) [ax, ay] = this.sideToStepTo(ax, ay); }
    else {
      [cx, cy] = this.clearAlong();
      [ax, ay] = normal(f(cx - this.toX), f(cy - this.toY));
      if (dot(ax, ay, hx, hy) <= 0 && !this.overlapsOneStanding()) return;
    }
    this.toX = cx; this.toY = cy; this.endThePlan();
    if (ax !== 0 || ay !== 0) this.stepAside(ax, ay);
  }
  private clearOfTheKeepers(): [number, number] {
    let x = this.toX, y = this.toY;
    const side = this.sideToStepTo(0, 0);
    for (const k of this.world.keepers.all) {
      const reach = BODY + k.radius, ox = f(x - k.x), oy = f(y - k.y), sq = dot(ox, oy, ox, oy);
      if (sq >= reach * reach) continue;
      const d = Math.sqrt(sq), e = f(d), ux = d > 0.01 ? f(ox / e) : side[0], uy = d > 0.01 ? f(oy / e) : side[1];
      x = f(k.x + f(ux * reach)); y = f(k.y + f(uy * reach));
    }
    return [x, y];
  }
  private clearAlong(): [number, number] {
    let x = this.toX, y = this.toY;
    const hx = this.hx(), hy = this.hy();
    for (const k of this.world.keepers.all) {
      const reach = BODY + k.radius, ox = f(x - k.x), oy = f(y - k.y);
      if (dot(ox, oy, ox, oy) >= reach * reach) continue;
      const along = dot(ox, oy, hx, hy), px = f(ox - f(hx * along)), py = f(oy - f(hy * along));
      const needed = Math.sqrt(Math.max(0, reach * reach - dot(px, py, px, py))), by = f(along >= 0 ? needed : -needed);
      x = f(f(k.x + px) + f(hx * by)); y = f(f(k.y + py) + f(hy * by));
    }
    return [x, y];
  }
  private overlapsOneStanding() {
    return this.world.keepers.all.some((k) => { const dx = f(this.toX - k.x), dy = f(this.toY - k.y), r = BODY + k.radius; return k.still > UNDER_WAY && dot(dx, dy, dx, dy) < r * r; });
  }
  // ---- leaving the field and coming in anew
  private hasLeftTheField() {
    const w = this.world, limit = this.vertical ? w.worldH : w.worldW, at = this.along();
    if (at < -TILE || at > limit + TILE) return true;
    if (Math.abs(this.cross() - (this.vertical ? w.centreX : w.centreY)) > w.radius + this.street.widthPx) return true;
    if (at < 0 || at > limit) return false;
    const here = this.vertical ? w.centreY : w.centreX, lo = f(Math.max(0, here - w.radius)), hi = f(Math.min(limit, here + w.radius));
    return this.direction > 0 ? at > hi || at < lo - ENTRY_SPREAD : at < lo || at > hi + ENTRY_SPREAD;
  }
  private recycle() {
    const w = this.world;
    this.endThePlan(); this.gone = this.lastGround = this.unseenX = this.unseenY = 0;
    this.lookAheadAfresh(); this.curb.letGo(); this.rng.randf();
    let limit = 0, clearance = 0;
    for (let attempt = 0; attempt < 24; attempt++) {
      const vertical = this.rng.randf() < 0.5, corridor = w.pickCorridor(this.rng, vertical);
      const offsets = w.offsets(vertical, corridor, (vertical ? w.across : w.up).coordinateAt(vertical ? this.y : this.x));
      const lane = offsets[this.rng.int(0, offsets.length - 1)], direction = this.rng.randf() < 0.5 ? 1 : -1;
      const speed = this.rng.range(SPEED_LOW, SPEED_HIGH);
      this.face(vertical); this.corridor = corridor; this.lane = lane; this.direction = direction; this.speed = this.cruise = speed;
      this.centre = this.laneCentreHere(); this.junction = -1; this.turnBackHold = 0; this.forgetTheDetour();
      limit = vertical ? w.worldH : w.worldW; clearance = vertical ? 38 : 9;
      const here = vertical ? w.centreY : w.centreX, lo = f(Math.max(0, here - w.radius)), hi = f(Math.min(limit, here + w.radius));
      const reach = Math.min(ENTRY_SPREAD, direction > 0 ? lo : limit - hi), back = this.rng.randf() * Math.max(reach, 0);
      this.setAlong(direction > 0 ? lo - back : hi + back); this.setCross(this.centre);
      if (this.along() >= clearance && this.along() <= limit - clearance && this.standsOnAStreet()) break;
    }
    this.junction = this.crossing.streetAt(this.crossing.coordinateAt(this.along()));
    this.setAlong(clamp(this.along(), clearance, limit - clearance));
    if (!this.standsOnAStreet()) this.setAlong(clamp(this.along(), 0, limit - 1));
    this.oldX = this.x; this.oldY = this.y;
  }
  private standsOnAStreet() {
    const w = this.world, tx = w.up.coordinateAt(this.x), ty = w.across.coordinateAt(this.y);
    return w.typeOf(tx, ty) === SIDEWALK && this.lanesThatGoOn(this.vertical ? ty : tx).includes(this.lane);
  }
  // ---- the picture
  private advanceThePicture(cx: number, cy: number) {
    if (this.unseen) { this.unseenX = cx; this.unseenY = cy; return; }
    this.lastGround = dot(cx, cy, WAYS_X[this.facing], WAYS_Y[this.facing]); this.gone += this.lastGround;
  }
  groundGone(into: number) { return this.gone - this.lastGround * (1 - into); }
  private endTheFrame() {
    if (!this.world.sees(this.x, this.y)) { this.unseen = true; return; }
    this.endThePlan();
    if (this.unseenX !== 0 || this.unseenY !== 0) { this.facing = facingAfter(this.facing, f(this.unseenX * 30), f(this.unseenY * 30)); this.unseenX = this.unseenY = 0; }
    let [vx, vy] = this.velocity();
    const gap = this.centre + this.detour - this.cross();
    if (!isZero(gap)) { if (this.vertical) vx = f(vx + Math.sign(gap) * STEER_SPEED); else vy = f(vy + Math.sign(gap) * STEER_SPEED); }
    this.facing = facingAfter(this.facing, vx, vy);
    this.unseen = false;
  }
}
function normal(x: number, y: number): [number, number] {
  const l = length(x, y);
  return l === 0 ? [0, 0] : [f(x / l), f(y / l)];
}
