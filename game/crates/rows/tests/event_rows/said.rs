//! How an answer is written down, the same as `game/recordings/rows/event_rows.gd` does it, and how the two are laid
//! side by side.

use base::{Cell, Color, GroundShape, Rect, TileType, Vec2, VehicleFootprint};
use rows::{BodyPiece, EventDef, TakeSpec};
use std::rc::Rc;

/// What has a written form.
pub trait Say {
    fn say(&self) -> String;
}

impl<T: Say + ?Sized> Say for &T {
    fn say(&self) -> String {
        (**self).say()
    }
}

impl<T: Say> Say for Option<T> {
    fn say(&self) -> String {
        self.as_ref().map_or_else(|| "none".to_owned(), Say::say)
    }
}

impl<T: Say> Say for [T] {
    fn say(&self) -> String {
        let said: Vec<String> = self.iter().map(Say::say).collect();
        format!("[{}]", said.join(", "))
    }
}

impl<T: Say> Say for Vec<T> {
    fn say(&self) -> String {
        self.as_slice().say()
    }
}

impl<T: Say, const N: usize> Say for [T; N] {
    fn say(&self) -> String {
        self.as_slice().say()
    }
}

impl<A: Say, B: Say> Say for (A, B) {
    fn say(&self) -> String {
        format!("({}, {})", self.0.say(), self.1.say())
    }
}

impl Say for bool {
    fn say(&self) -> String {
        if *self { "yes" } else { "no" }.to_owned()
    }
}

impl Say for i64 {
    fn say(&self) -> String {
        self.to_string()
    }
}

/// A whole number as it is, any other as the 16 digits of its 64 bits.
impl Say for f64 {
    fn say(&self) -> String {
        if self.is_nan() {
            "nan".to_owned()
        } else if self.is_infinite() {
            if *self > 0.0 { "inf" } else { "-inf" }.to_owned()
        } else if *self == self.floor() && self.abs() < 1e15 {
            if *self == 0.0 && self.is_sign_negative() {
                "-0".to_owned()
            } else {
                (*self as i64).to_string()
            }
        } else {
            format!("x{:016x}", self.to_bits())
        }
    }
}

impl Say for str {
    fn say(&self) -> String {
        format!("'{self}'")
    }
}

impl Say for String {
    fn say(&self) -> String {
        self.as_str().say()
    }
}

impl Say for Vec2 {
    fn say(&self) -> String {
        (self.x(), self.y()).say()
    }
}

impl Say for Cell {
    fn say(&self) -> String {
        (i64::from(self.x), i64::from(self.y)).say()
    }
}

impl Say for Rect {
    fn say(&self) -> String {
        (self.position, self.size).say()
    }
}

impl Say for Color {
    fn say(&self) -> String {
        [self.r, self.g, self.b, self.a].map(f64::from).say()
    }
}

impl Say for Rc<EventDef> {
    fn say(&self) -> String {
        self.id().to_owned()
    }
}

impl Say for GroundShape {
    fn say(&self) -> String {
        [
            self.is_rect().say(),
            self.is_segment().say(),
            self.spine_half_length().say(),
            self.rounding_radius().say(),
            self.rect_half_extents().say(),
            self.reach().say(),
        ]
        .map(Said)
        .say()
    }
}

impl Say for BodyPiece {
    fn say(&self) -> String {
        [
            self.lies_as_its_street().say(),
            self.reach().say(),
            self.middle_on(false).say(),
            self.middle_on(true).say(),
            self.shape_on(false).say(),
            self.shape_on(true).say(),
        ]
        .map(Said)
        .say()
    }
}

impl Say for VehicleFootprint {
    fn say(&self) -> String {
        [
            self.on_the_ground().say(),
            self.high().say(),
            self.high_as_seen().say(),
            self.rounding().say(),
            self.reach().say(),
        ]
        .map(Said)
        .say()
    }
}

impl Say for TakeSpec {
    fn say(&self) -> String {
        [
            self.stops_within(),
            self.grabs_within(),
            self.runs_at(),
            self.contact(),
            self.gives_up_after(),
        ]
        .say()
    }
}

/// What is written down already, as one of a list of things of several kinds.
#[derive(Clone)]
pub struct Said(pub String);

impl Say for Said {
    fn say(&self) -> String {
        self.0.clone()
    }
}

/// An enum is written as its number.
macro_rules! by_number {
    ($($kind:ty),* $(,)?) => {
        $(impl Say for $kind {
            fn say(&self) -> String {
                (*self as i64).to_string()
            }
        })*
    };
}

by_number!(
    TileType,
    base::BlockerRole,
    rows::body_spec::Lie,
    rows::body_spec::SolidWhen,
    rows::body_spec::Span,
    rows::event_def::AmbientSource,
    rows::event_def::Look,
    rows::event_def::Pavement,
    rows::event_def::SpawnMode,
    rows::event_def::StreetShare,
    rows::look_spec::WarningPicture,
    rows::pursuit_spec::Start,
    rows::route_spec::Kind,
    rows::sidewalk_filling::Place,
);

/// `question` answered for each of `asked`.
pub fn all<A: Copy, B: Say>(asked: &[A], question: impl Fn(A) -> B) -> String {
    asked
        .iter()
        .map(|&one| question(one))
        .collect::<Vec<_>>()
        .say()
}

/// What this side answers, in the form of the old game's file.
#[derive(Default)]
pub struct Tables {
    lines: Vec<(String, Vec<String>)>,
}

impl Tables {
    pub fn begin(&mut self, named: &str, columns: &[&str]) {
        let columns = columns.iter().map(|&column| column.to_owned()).collect();
        self.lines.push((format!("# {named}"), columns));
    }

    pub fn line(&mut self, question: &str, answers: Vec<String>) {
        self.lines.push((question.to_owned(), answers));
    }

    pub fn answer(&mut self, question: &str, answer: impl Say) {
        self.line(question, vec![answer.say()]);
    }

    /// Lays this side's answers beside the old game's in `written` and names every answer that is another. The answer
    /// to a question that begins with one of `near` is one number, held to 1e-12. Each question of `changed` has another
    /// answer on purpose, and has to have one.
    pub fn hold_to(&self, written: &str, near: &[&str], changed: &[&str]) {
        let mut faults = Vec::new();
        let old = in_tables(written.lines().map(|line| {
            let mut cells = line.split('\t').map(str::to_owned);
            let question = cells.next().expect("a line begins with its question");
            (question, cells.collect())
        }));
        let ours = in_tables(self.lines.iter().cloned());
        assert!(!old.is_empty(), "the old game's answers are there");
        let is_near = |question: &str| {
            near.iter()
                .any(|begins| question.contains(&format!(" / {begins}")))
        };
        for (question, answer) in &old {
            match ours.get(question) {
                None => faults.push(format!("{question}: not asked here, there {answer}")),
                Some(here) if changed.contains(&question.as_str()) => {
                    if here == answer {
                        faults.push(format!(
                            "{question}: changed on purpose, and is the old one"
                        ));
                    }
                }
                Some(here) if here != answer && !(is_near(question) && are_near(here, answer)) => {
                    faults.push(format!(
                        "{question}:\n  there {}\n  here  {}",
                        read(answer),
                        read(here)
                    ));
                }
                Some(_) => {}
            }
        }
        for question in ours.keys().filter(|question| !old.contains_key(*question)) {
            faults.push(format!("{question}: not asked there"));
        }
        assert!(
            faults.is_empty(),
            "{} of {} answers are others:\n{}",
            faults.len(),
            old.len(),
            faults[..faults.len().min(60)].join("\n")
        );
    }
}

/// Every single answer under its table, its question and its column.
fn in_tables(
    lines: impl Iterator<Item = (String, Vec<String>)>,
) -> std::collections::BTreeMap<String, String> {
    let mut found = std::collections::BTreeMap::new();
    let mut table = String::new();
    let mut columns = Vec::new();
    for (question, answers) in lines {
        if question.starts_with("# ") {
            table = question;
            columns = answers;
            continue;
        }
        assert_eq!(answers.len(), columns.len(), "{table}, {question}");
        for (column, answer) in columns.iter().zip(answers) {
            found.insert(format!("{table} / {question} / {column}"), answer);
        }
    }
    found
}

/// Whether two answers are each one number and within 1e-12 of each other.
fn are_near(one: &str, other: &str) -> bool {
    let number = |answer: &str| match answer.strip_prefix('x') {
        Some(digits) => u64::from_str_radix(digits, 16).ok().map(f64::from_bits),
        None => answer.parse().ok(),
    };
    number(one)
        .zip(number(other))
        .is_some_and(|(one, other)| (one - other).abs() <= 1e-12)
}

/// An answer with its long numbers written as people read them.
fn read(answer: &str) -> String {
    let mut parts = answer.split('x');
    let mut said = parts.next().unwrap_or_default().to_owned();
    for part in parts {
        let bits = part
            .get(..16)
            .and_then(|digits| u64::from_str_radix(digits, 16).ok());
        match bits {
            Some(bits) => said += &format!("{:?}{}", f64::from_bits(bits), &part[16..]),
            None => said += &format!("x{part}"),
        }
    }
    said
}
