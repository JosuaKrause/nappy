//! The other half of `game/recordings/base/asking.gd`: the same inputs drawn, and the answers laid beside the old ones.

use base::{Cell, CellRect, Color, Rect, Vec2};
use std::collections::BTreeMap;
use std::path::PathBuf;

const EDGES: [f64; 26] = [
    0.0,
    -0.0,
    1.0,
    -1.0,
    0.5,
    -0.5,
    1.5,
    2.5,
    -2.5,
    0.00001,
    -0.00001,
    0.1,
    0.35,
    32.0,
    -32.0,
    64.0,
    std::f64::consts::PI,
    std::f64::consts::TAU,
    1e9,
    -1e9,
    1e15,
    0.0000099999,
    16777217.0,
    f64::INFINITY,
    f64::NEG_INFINITY,
    f64::NAN,
];

/// The row of inputs of one question, the same as the old game's side draws.
pub struct Inputs {
    state: u64,
}

impl Inputs {
    fn of(name: &str) -> Self {
        let seed = name.chars().fold(5381_u32, |hash, letter| {
            hash.wrapping_mul(33).wrapping_add(u32::from(letter))
        });
        Self {
            state: u64::from(seed),
        }
    }

    pub fn bits(&mut self) -> i64 {
        self.state = self
            .state
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        (self.state >> 33) as i64
    }

    pub fn whole(&mut self, least: i64, most: i64) -> i64 {
        least + self.bits() % (most - least + 1)
    }

    pub fn yes(&mut self) -> bool {
        self.bits() % 2 == 1
    }

    pub fn share(&mut self) -> f64 {
        self.bits() as f64 / 2_147_483_647.0
    }

    pub fn between(&mut self, least: f64, most: f64) -> f64 {
        least + self.share() * (most - least)
    }

    pub fn number(&mut self) -> f64 {
        match self.bits() % 16 {
            0 => EDGES[self.whole(0, EDGES.len() as i64 - 1) as usize],
            1..5 => self.whole(-500, 500) as f64,
            5..8 => self.whole(-8000, 8000) as f64 / 4.0,
            8..13 => self.between(-5000.0, 5000.0),
            13 => self.between(-0.001, 0.001),
            14 => self.between(-1.0, 1.0),
            _ => self.between(-1e12, 1e12),
        }
    }

    pub fn finite(&mut self) -> f64 {
        let value = self.number();
        if value.is_finite() { value } else { 7.25 }
    }

    pub fn place(&mut self) -> Vec2 {
        let x = self.number();
        Vec2::new(x, self.number())
    }

    pub fn ground(&mut self) -> Vec2 {
        let x = self.along();
        Vec2::new(x, self.along())
    }

    fn along(&mut self) -> f64 {
        if self.bits() % 4 == 0 {
            32.0 * self.whole(-8, 260) as f64
        } else {
            self.between(-256.0, 8300.0)
        }
    }

    pub fn cell(&mut self, least: i64, most: i64) -> Cell {
        let x = self.whole(least, most) as i32;
        Cell::new(x, self.whole(least, most) as i32)
    }

    pub fn rect(&mut self) -> Rect {
        let at = self.ground();
        if self.bits() % 4 == 0 {
            return Rect::at(at, 32.0 * self.cell(0, 12).to_vec2());
        }
        let wide = self.between(0.0, 400.0);
        Rect::at(at, Vec2::new(wide, self.between(0.0, 400.0)))
    }

    pub fn one_of<T: Clone>(&mut self, of: &[T]) -> T {
        of[self.whole(0, of.len() as i64 - 1) as usize].clone()
    }
}

/// The answers to one case, in the bytes the old game's side writes.
#[derive(Default)]
pub struct Answers {
    bytes: Vec<u8>,
    /// Where each float stands in the bytes, and whether it has 64 bits.
    floats: Vec<(usize, bool)>,
}

impl Answers {
    pub fn whole(&mut self, value: i64) {
        self.bytes.extend(value.to_le_bytes());
    }

    pub fn short(&mut self, value: i64) {
        self.bytes.extend((value as i16).to_le_bytes());
    }

    pub fn yes(&mut self, value: bool) {
        self.bytes.push(u8::from(value));
    }

    pub fn number(&mut self, value: f64) {
        let value = if value.is_nan() { f64::NAN } else { value };
        self.floats.push((self.bytes.len(), true));
        self.bytes.extend(value.to_le_bytes());
    }

    fn part(&mut self, value: f32) {
        let value = if value.is_nan() { f32::NAN } else { value };
        self.floats.push((self.bytes.len(), false));
        self.bytes.extend(value.to_le_bytes());
    }

    pub fn place(&mut self, value: Vec2) {
        self.part(value.x);
        self.part(value.y);
    }

    pub fn cell(&mut self, value: Cell) {
        self.bytes.extend(value.x.to_le_bytes());
        self.bytes.extend(value.y.to_le_bytes());
    }

    pub fn rect(&mut self, value: Rect) {
        self.place(value.position);
        self.place(value.size);
    }

    pub fn cells(&mut self, value: CellRect) {
        self.rect(value.to_rect());
    }

    pub fn text(&mut self, value: &str) {
        self.bytes.extend((value.len() as u32).to_le_bytes());
        self.bytes.extend(value.as_bytes());
    }

    pub fn color(&mut self, value: Color) {
        for part in [value.r, value.g, value.b, value.a] {
            self.part(part);
        }
    }

    pub fn places(&mut self, values: &[Vec2]) {
        self.bytes.extend((values.len() as u32).to_le_bytes());
        for value in values {
            self.place(*value);
        }
    }
}

impl Answers {
    /// Whether the old game's bytes begin with these but for floats that are each a last digit off.
    fn are_near(&self, old: &[u8]) -> bool {
        if old.len() < self.bytes.len() {
            return false;
        }
        let mut at = 0;
        for &(from, wide) in &self.floats {
            let to = from + if wide { 8 } else { 4 };
            if old[at..from] != self.bytes[at..from]
                || !a_last_digit_apart(&old[from..to], &self.bytes[from..to])
            {
                return false;
            }
            at = to;
        }
        old[at..self.bytes.len()] == self.bytes[at..]
    }
}

/// Whether two floats are the same, or so near that the last digit of a sine can be all that lies between them. That
/// digit is one of 32 bits, since places, turns and what is reckoned from them pass through 32 bits on the way, in a
/// number written with 64 too. The width alone would hide a number reckoned in 32 bits where the old game reckons in
/// 64, so each question also says how many of its cases may need it ([`Asking::ask_by_angles`]). An endless number or
/// none is only ever the same as itself.
fn a_last_digit_apart(old: &[u8], ours: &[u8]) -> bool {
    if old == ours {
        return true;
    }
    let read = |bytes: &[u8]| match *bytes {
        [a, b, c, d] => f64::from(f32::from_le_bytes([a, b, c, d])),
        [a, b, c, d, e, f, g, h] => f64::from_le_bytes([a, b, c, d, e, f, g, h]),
        _ => unreachable!("a float has 4 bytes or 8"),
    };
    let (old, ours) = (read(old), read(ours));
    old.is_finite() && (old - ours).abs() <= 4e-7 * old.abs().max(1.0)
}

struct Told {
    cases: usize,
    bytes: Vec<u8>,
}

/// One file of the old game's answers, and what came out otherwise so far.
pub struct Asking {
    subject: String,
    told: BTreeMap<String, Told>,
    faults: Vec<String>,
    asked: usize,
}

/// A file of the old game's: of the small set, or of the folder that is named.
pub fn told(file: &str) -> Vec<u8> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let path = folder.join(file);
    std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
}

impl Asking {
    pub fn of(subject: &str) -> Self {
        let bytes = self::told(&format!("{subject}.answers"));
        let mut rest = bytes.as_slice();
        let mut told = BTreeMap::new();
        while !rest.is_empty() {
            let len = length(&mut rest);
            let name = String::from_utf8(taken(&mut rest, len).to_vec()).expect("a name is text");
            let cases = length(&mut rest);
            let len = length(&mut rest);
            let bytes = taken(&mut rest, len).to_vec();
            told.insert(name, Told { cases, bytes });
        }
        Self {
            subject: subject.to_owned(),
            told,
            faults: Vec::new(),
            asked: 0,
        }
    }

    /// Puts the question `name` to `base` as often as the old game was asked, and notes the first case that differs in
    /// any bit. What goes through an angle is asked so too where `libm` gives the recording's answer in every case.
    pub fn ask(&mut self, name: &str, question: impl FnMut(&mut Inputs, &mut Answers)) {
        self.put(name, 0, question);
    }

    /// The same for what goes through an angle where the two libraries differ. A build with the old game's angles is
    /// held to its answers bit for bit. Any other has another library's sine, so there `may_differ` cases, the number
    /// that do with `libm` on the small set, may have floats a last digit off, with every other byte of them the same.
    /// One case more is a fault.
    pub fn ask_by_angles(
        &mut self,
        name: &str,
        may_differ: usize,
        question: impl FnMut(&mut Inputs, &mut Answers),
    ) {
        let may_differ = if cfg!(feature = "old-game-angles") {
            0
        } else {
            may_differ
        };
        self.put(name, may_differ, question);
    }

    fn put(
        &mut self,
        name: &str,
        may_differ: usize,
        mut question: impl FnMut(&mut Inputs, &mut Answers),
    ) {
        let told = self
            .told
            .remove(name)
            .unwrap_or_else(|| panic!("the old game was not asked about {name:?}"));
        let mut inputs = Inputs::of(name);
        let mut rest = told.bytes.as_slice();
        let mut differed = 0;
        for case in 0..told.cases {
            let mut answers = Answers::default();
            question(&mut inputs, &mut answers);
            let same = rest.starts_with(&answers.bytes);
            let near = !same && may_differ > 0 && answers.are_near(rest);
            differed += usize::from(near);
            if !same && !near {
                let pairs = rest.iter().zip(&answers.bytes);
                let at = pairs.take_while(|(old, new)| old == new).count();
                let shown = |bytes: &[u8]| {
                    let from = at / 8 * 8;
                    let end = bytes.len().min(from + 40);
                    String::from_utf8_lossy(&bytes[from..end]).into_owned()
                        + &format!(" {:02x?}", &bytes[from..end])
                };
                self.faults.push(format!(
                    "{name}, case {case} of {}, from byte {at} of {}:\n  the old game {}\n  base         {}",
                    told.cases,
                    answers.bytes.len(),
                    shown(rest),
                    shown(&answers.bytes)
                ));
                return;
            }
            rest = &rest[answers.bytes.len()..];
            self.asked += 1;
        }
        if !rest.is_empty() {
            self.faults.push(format!("{name}: the old game said more"));
        }
        if differed > may_differ {
            self.faults.push(format!(
                "{name}: {differed} cases are a last digit off, where {may_differ} may be"
            ));
        }
    }

    pub fn finish(self) {
        let unasked: Vec<_> = self.told.keys().collect();
        assert!(unasked.is_empty(), "nobody asked `base` about {unasked:?}");
        assert!(self.asked > 0, "no case was asked");
        assert!(self.faults.is_empty(), "\n{}", self.faults.join("\n"));
        println!("{}: {} cases are the same", self.subject, self.asked);
    }
}

fn length(rest: &mut &[u8]) -> usize {
    let bytes = taken(rest, 4);
    u32::from_le_bytes([bytes[0], bytes[1], bytes[2], bytes[3]]) as usize
}

fn taken<'a>(rest: &mut &'a [u8], len: usize) -> &'a [u8] {
    let (front, back) = rest.split_at(len);
    *rest = back;
    front
}
