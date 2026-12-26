//! The other half of `game/recordings/base/asking.gd`, as far as `facts` asks: the same inputs drawn, and the answers laid
//! beside the old ones. `base` has a reader of its own beside its tests, since a crate's tests name no file of another's.

use base::{Cell, Rect, Vec2};
use std::collections::BTreeMap;
use std::path::PathBuf;

/// The row of inputs of one question, the same as the old game's side draws.
pub struct Inputs {
    state: u64,
}

impl Inputs {
    pub fn of(name: &str) -> Self {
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

    /// A place on a city's ground or a little outside it, one part in four on the edge of a tile.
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

    pub fn one_of<T: Clone>(&mut self, of: &[T]) -> T {
        of[self.whole(0, of.len() as i64 - 1) as usize].clone()
    }
}

/// The answers to one case, in the bytes the old game's side writes.
#[derive(Default)]
pub struct Answers {
    bytes: Vec<u8>,
}

impl Answers {
    pub fn whole(&mut self, value: i64) {
        self.bytes.extend(value.to_le_bytes());
    }

    pub fn yes(&mut self, value: bool) {
        self.bytes.push(u8::from(value));
    }

    pub fn number(&mut self, value: f64) {
        let value = if value.is_nan() { f64::NAN } else { value };
        self.bytes.extend(value.to_le_bytes());
    }

    fn part(&mut self, value: f32) {
        let value = if value.is_nan() { f32::NAN } else { value };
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

    pub fn text(&mut self, value: &str) {
        self.bytes.extend((value.len() as u32).to_le_bytes());
        self.bytes.extend(value.as_bytes());
    }

    pub fn places(&mut self, values: &[Vec2]) {
        self.bytes.extend((values.len() as u32).to_le_bytes());
        for value in values {
            self.place(*value);
        }
    }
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

impl Asking {
    pub fn of(subject: &str) -> Self {
        let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
            || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
            PathBuf::from,
        );
        let path = folder.join(format!("{subject}.answers"));
        let bytes = std::fs::read(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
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

    /// Puts the question `name` to `facts` as often as the old game was asked, and notes the first case that differs.
    pub fn ask(&mut self, name: &str, mut question: impl FnMut(&mut Inputs, &mut Answers)) {
        let told = self
            .told
            .remove(name)
            .unwrap_or_else(|| panic!("the old game was not asked about {name:?}"));
        let mut inputs = Inputs::of(name);
        let mut rest = told.bytes.as_slice();
        for case in 0..told.cases {
            let mut answers = Answers::default();
            question(&mut inputs, &mut answers);
            if !rest.starts_with(&answers.bytes) {
                let same = rest.iter().zip(&answers.bytes);
                let at = same.take_while(|(old, new)| old == new).count();
                let near = |bytes: &[u8]| {
                    let from = at / 8 * 8;
                    let end = bytes.len().min(from + 40);
                    String::from_utf8_lossy(&bytes[from..end]).into_owned()
                        + &format!(" {:02x?}", &bytes[from..end])
                };
                self.faults.push(format!(
                    "{name}, case {case} of {}, from byte {at} of {}:\n  the old game {}\n  the new game {}",
                    told.cases,
                    answers.bytes.len(),
                    near(rest),
                    near(&answers.bytes)
                ));
                return;
            }
            rest = &rest[answers.bytes.len()..];
            self.asked += 1;
        }
        if !rest.is_empty() {
            self.faults.push(format!("{name}: the old game said more"));
        }
    }

    pub fn finish(self) {
        let unasked: Vec<_> = self.told.keys().collect();
        assert!(unasked.is_empty(), "nobody asked `facts` about {unasked:?}");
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
