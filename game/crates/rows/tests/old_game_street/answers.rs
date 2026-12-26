//! What the new game answers, in the words and numbers of `game/recordings/rows/street_asking.gd`.

use base::{Rect, Vec2};
use std::collections::BTreeMap;

/// The old game's answers, as recorded.
const OLD: &str = include_str!("../street_answers.txt");

/// A value as the old script writes it.
pub trait Said {
    fn said(&self) -> String;
}

impl Said for bool {
    fn said(&self) -> String {
        self.to_string()
    }
}

impl Said for i64 {
    fn said(&self) -> String {
        self.to_string()
    }
}

impl Said for usize {
    fn said(&self) -> String {
        self.to_string()
    }
}

/// A whole number under a billion as it is, and any other as the eight bytes of its bits, low byte first.
impl Said for f64 {
    fn said(&self) -> String {
        if self.is_finite()
            && self.floor() == *self
            && self.abs() < 1e9
            && self.to_bits() != (-0.0_f64).to_bits()
        {
            return (*self as i64).to_string();
        }
        let bytes: String = self
            .to_le_bytes()
            .iter()
            .map(|byte| format!("{byte:02x}"))
            .collect();
        format!("0x{bytes}")
    }
}

impl Said for str {
    fn said(&self) -> String {
        self.to_owned()
    }
}

impl Said for String {
    fn said(&self) -> String {
        self.clone()
    }
}

impl<T: Said + ?Sized> Said for &T {
    fn said(&self) -> String {
        (**self).said()
    }
}

impl Said for Vec2 {
    fn said(&self) -> String {
        format!("({},{})", self.x().said(), self.y().said())
    }
}

impl Said for Rect {
    fn said(&self) -> String {
        format!("[{},{}]", self.position.said(), self.size.said())
    }
}

impl<T: Said> Said for [T] {
    fn said(&self) -> String {
        let parts: Vec<String> = self.iter().map(Said::said).collect();
        format!("{{{}}}", parts.join(";"))
    }
}

impl<T: Said> Said for Vec<T> {
    fn said(&self) -> String {
        self.as_slice().said()
    }
}

impl<T: Said, const N: usize> Said for [T; N] {
    fn said(&self) -> String {
        self.as_slice().said()
    }
}

/// Values of different kinds in one list.
pub fn list(parts: &[&dyn Said]) -> String {
    let parts: Vec<String> = parts.iter().map(|part| part.said()).collect();
    format!("{{{}}}", parts.join(";"))
}

/// A long list of numbered names, by how many there are, the first two, the middle one and the last.
pub fn ends(names: &[String]) -> String {
    if names.len() <= 6 {
        return names.said();
    }
    list(&[
        &names.len(),
        &names[0],
        &names[1],
        &names[names.len() / 2],
        &names[names.len() - 1],
    ])
}

/// Every answer the new game gave, by its question.
#[derive(Default)]
pub struct Answers {
    told: BTreeMap<String, String>,
}

impl Answers {
    pub fn put(&mut self, question: String, answer: impl Said) {
        let held = self.told.insert(question.clone(), answer.said());
        assert!(held.is_none(), "asked twice: {question}");
    }

    /// Fails where an answer about `about`, the first word of a question, differs from the old game's, or one of
    /// the two gave an answer the other did not, naming each. Of the old answers only the questions `asked` takes
    /// are held, so that what waits for another crate's body is a test of its own.
    pub fn hold(&self, about: &str, asked: impl Fn(&str) -> bool) {
        let old: BTreeMap<&str, &str> = OLD
            .lines()
            .filter_map(|line| line.split_once('\t'))
            .filter(|(question, _)| question.split(' ').next() == Some(about) && asked(question))
            .collect();
        assert!(!old.is_empty(), "nothing is recorded about {about}");
        let mut differences = Vec::new();
        for (&question, &answer) in &old {
            match self.told.get(question) {
                None => differences.push(format!("{question}: not answered, old {answer}")),
                Some(new) if new != answer => {
                    differences.push(format!("{question}: old {answer}, new {new}"));
                }
                Some(_) => {}
            }
        }
        for (question, answer) in &self.told {
            if !old.contains_key(question.as_str()) {
                differences.push(format!(
                    "{question}: not asked of the old game, new {answer}"
                ));
            }
        }
        assert!(
            differences.is_empty(),
            "{} of {} answers differ:\n{}",
            differences.len(),
            old.len(),
            differences
                .iter()
                .take(30)
                .cloned()
                .collect::<Vec<_>>()
                .join("\n")
        );
    }
}
