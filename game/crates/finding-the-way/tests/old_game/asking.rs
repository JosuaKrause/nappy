//! The other half of `game/recordings/base/asking.gd`, as far as `finding-the-way` asks: the same inputs drawn, and the
//! answers laid beside the old ones. A crate's tests name no file of another's.

use crate::ground;
use base::{Cell, Vec2};
use std::collections::BTreeMap;

/// The row of inputs of one question.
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

    /// A place in a list of `len`.
    pub fn index(&mut self, len: usize) -> usize {
        self.whole(0, len as i64 - 1) as usize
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

    /// Two numbers between the same ends, the first drawn first, as a place.
    pub fn offset(&mut self, least: f64, most: f64) -> Vec2 {
        let x = self.between(least, most);
        Vec2::new(x, self.between(least, most))
    }

    pub fn cell(&mut self, least: i64, most: i64) -> Cell {
        let x = self.whole(least, most) as i32;
        Cell::new(x, self.whole(least, most) as i32)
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
        let bytes = ground::bytes(&format!("{subject}.answers"));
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

    /// Puts the question `name` to the part as often as the old game was asked, and notes the first case that differs.
    /// Every case is put, also after one differs, since a question may change the ground and give it back.
    pub fn ask(&mut self, name: &str, mut question: impl FnMut(&mut Inputs, &mut Answers)) {
        let told = self
            .told
            .remove(name)
            .unwrap_or_else(|| panic!("the old game was not asked about {name:?}"));
        let mut inputs = Inputs::of(name);
        let mut rest = Some(told.bytes.as_slice());
        for case in 0..told.cases {
            let mut answers = Answers::default();
            question(&mut inputs, &mut answers);
            let Some(old) = rest else {
                continue;
            };
            if !old.starts_with(&answers.bytes) {
                let same = old.iter().zip(&answers.bytes);
                let at = same.take_while(|(old, new)| old == new).count();
                let near = |bytes: &[u8]| {
                    let from = at.saturating_sub(at % 4).min(bytes.len());
                    let end = bytes.len().min(from + 24);
                    format!("{:02x?}", &bytes[from..end])
                };
                self.faults.push(format!(
                    "{name}, case {case} of {}, from byte {at} of {}:\n  the old game {}\n  the new game {}",
                    told.cases,
                    answers.bytes.len(),
                    near(old),
                    near(&answers.bytes)
                ));
                rest = None;
                continue;
            }
            rest = Some(&old[answers.bytes.len()..]);
            self.asked += 1;
        }
        if rest.is_some_and(|rest| !rest.is_empty()) {
            self.faults.push(format!("{name}: the old game said more"));
        }
    }

    pub fn finish(self) {
        let unasked: Vec<_> = self.told.keys().collect();
        assert!(
            unasked.is_empty(),
            "nobody asked the part about {unasked:?}"
        );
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
