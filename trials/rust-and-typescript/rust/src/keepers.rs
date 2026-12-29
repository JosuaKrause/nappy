//! Who keeps to his course and is walked round: `SeparationPass` and the figures of the slice.
use std::collections::HashMap;

const NOTICE: f64 = 1.044 * 124.2;
pub const NOTICE_SQ: f64 = NOTICE * NOTICE;
const CELL: f64 = 2.0 * NOTICE;
const NEVER_MOVED: i32 = 1 << 30;
const UNDER_WAY: i32 = 10;
pub const BODY: f64 = 7.0;

/// A place or a way of 32 bits, as Godot's Vector2.
#[derive(Clone, Copy, PartialEq, Default, Debug)]
pub struct V(pub f32, pub f32);
impl V {
    pub fn dot(self, o: V) -> f64 { (self.0 * o.0 + self.1 * o.1) as f64 }
    pub fn length(self) -> f64 { (self.0 * self.0 + self.1 * self.1).sqrt() as f64 }
    pub fn sub(self, o: V) -> V { V(self.0 - o.0, self.1 - o.1) }
    pub fn add(self, o: V) -> V { V(self.0 + o.0, self.1 + o.1) }
    pub fn by(self, m: f64) -> V { V(self.0 * m as f32, self.1 * m as f32) }
    pub fn over(self, m: f64) -> V { V(self.0 / m as f32, self.1 / m as f32) }
    pub fn normal(self) -> V {
        let l = (self.0 * self.0 + self.1 * self.1).sqrt();
        if l == 0.0 { V(0.0, 0.0) } else { V(self.0 / l, self.1 / l) }
    }
}

pub struct Figure {
    pub vertical: bool,
    cross: f64,
    from: f64,
    long: f64,
    pace: f64,
    ahead: f64,
    radius: f64,
    pub at: V,
}
impl Figure {
    pub fn new(n: &[f64]) -> Figure {
        let mut figure = Figure { vertical: n[0] != 0.0, cross: n[1], from: n[2], long: n[3] - n[2], pace: n[4], ahead: n[5], radius: n[6], at: V(0.0, 0.0) };
        figure.place_at(0.0);
        figure
    }
    pub fn covered(&self, tick: f64) -> f64 { self.ahead + tick * self.pace }
    fn gone(&self, tick: f64) -> f64 { self.covered(tick) % (2.0 * self.long) }
    pub fn direction(&self, tick: f64) -> f64 { if self.gone(tick) <= self.long { 1.0 } else { -1.0 } }
    pub fn place_at(&mut self, tick: f64) {
        let gone = self.gone(tick);
        let along = self.from + if gone <= self.long { gone } else { 2.0 * self.long - gone };
        self.at = if self.vertical { V(self.cross as f32, along as f32) } else { V(along as f32, self.cross as f32) };
    }
}

#[derive(Clone, Copy)]
pub struct Keeper {
    pub at: V,
    pub step: V,
    still: i32,
    pub radius: f64,
    changed: bool,
}
impl Keeper {
    fn look(&mut self, at: V, radius: f64) {
        self.changed = radius != self.radius || at != self.at;
        self.radius = radius;
        self.step = at.sub(self.at);
        self.at = at;
        if self.step.length() > 32.0 {
            self.step = V(0.0, 0.0);
        }
        if self.step != V(0.0, 0.0) {
            self.still = 0;
        } else if self.still < NEVER_MOVED {
            self.still += 1;
        }
    }
    pub fn is_touched_from(&self, at: V) -> bool {
        let o = at.sub(self.at);
        let r = BODY + self.radius;
        o.dot(o) < r * r
    }
}

#[derive(Default)]
pub struct Separation {
    keepers: Vec<Keeper>,
    all: Vec<usize>,
    cells: HashMap<(i32, i32), Vec<usize>>,
    changed: HashMap<(i32, i32), Vec<usize>>,
    for_cars: usize,
}
fn cell(at: V) -> (i32, i32) { ((at.0 as f64 / CELL).floor() as i32, (at.1 as f64 / CELL).floor() as i32) }

impl Separation {
    pub fn gather(&mut self, figures: &[Figure]) {
        if self.keepers.is_empty() {
            self.keepers = figures.iter().map(|g| Keeper { at: g.at, step: V(0.0, 0.0), still: NEVER_MOVED, radius: 0.0, changed: false }).collect();
        }
        self.all.clear();
        self.cells.clear();
        self.changed.clear();
        self.for_cars = 0;
        for (i, figure) in figures.iter().enumerate() {
            let k = &mut self.keepers[i];
            k.look(figure.at, figure.radius);
            let k = *k;
            if k.still <= UNDER_WAY {
                self.all.push(i);
                let n = V(NOTICE as f32, NOTICE as f32);
                let (low, high) = (cell(k.at.sub(n)), cell(k.at.add(n)));
                for x in low.0..=high.0 {
                    for y in low.1..=high.1 {
                        self.cells.entry((x, y)).or_default().push(i);
                        if k.changed {
                            self.changed.entry((x, y)).or_default().push(i);
                        }
                    }
                }
            }
            if k.still != NEVER_MOVED {
                self.for_cars += 1;
            }
        }
    }
    /// How many there are near `at`, and one of them.
    pub fn count_near(&self, at: V) -> usize { self.cells.get(&cell(at)).map_or(0, |there| there.len()) }
    pub fn one_near(&self, at: V, which: usize) -> Keeper { self.keepers[self.cells[&cell(at)][which]] }
    fn near(&self, at: V) -> impl Iterator<Item = &Keeper> {
        self.cells.get(&cell(at)).into_iter().flatten().map(|i| &self.keepers[*i])
    }
    pub fn has_a_changed_one_near(&self, at: V) -> bool {
        self.changed.get(&cell(at)).is_some_and(|there| there.iter().any(|i| {
            let o = at.sub(self.keepers[*i].at);
            o.dot(o) <= NOTICE_SQ
        }))
    }
    pub fn has_any(&self) -> bool { !self.all.is_empty() || self.for_cars > 0 }
    pub fn steps_before_a_touch(&self, at: V, step: V, most: i32) -> i32 {
        let mut steps = most;
        let pace = step.dot(step);
        if pace > 0.0 {
            steps = steps.min(((NOTICE - 64.0 - BODY) / pace.sqrt()).floor() as i32);
        }
        for k in self.near(at) {
            let reach = BODY + k.radius + 0.05;
            let o = at.sub(k.at);
            let room = o.dot(o) - reach * reach;
            if room < 0.0 {
                return 0;
            }
            let nearing = -o.dot(step);
            if nearing <= 0.0 {
                continue;
            }
            let beside = nearing * nearing - pace * room;
            if beside >= 0.0 {
                steps = steps.min(((nearing - beside.sqrt()) / pace).floor() as i32);
            }
        }
        steps
    }
    pub fn is_touched(&self, near: V, to: V) -> bool { self.near(near).any(|k| k.is_touched_from(to)) }
    pub fn overlaps_one_standing(&self, to: V) -> bool {
        self.all.iter().map(|i| &self.keepers[*i]).any(|k| k.still > UNDER_WAY && k.is_touched_from(to))
    }
    pub fn clear_of_the_keepers(&self, to: V, side: V) -> V {
        let mut at = to;
        for i in &self.all {
            let k = &self.keepers[*i];
            let reach = BODY + k.radius;
            let o = at.sub(k.at);
            let sq = o.dot(o);
            if sq >= reach * reach {
                continue;
            }
            let d = sq.sqrt();
            at = k.at.add((if d > 0.01 { o.over(d) } else { side }).by(reach));
        }
        at
    }
    pub fn clear_along(&self, to: V, axis: V) -> V {
        let mut at = to;
        for i in &self.all {
            let k = &self.keepers[*i];
            let reach = BODY + k.radius;
            let o = at.sub(k.at);
            if o.dot(o) >= reach * reach {
                continue;
            }
            let along = o.dot(axis);
            let across = o.sub(axis.by(along));
            let needed = (reach * reach - across.dot(across)).max(0.0).sqrt();
            at = k.at.add(across).add(axis.by(if along >= 0.0 { needed } else { -needed }));
        }
        at
    }
}
