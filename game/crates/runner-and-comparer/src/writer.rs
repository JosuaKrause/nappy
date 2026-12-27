//! Writes a recorded walk: a game tells each step into a [`StepBook`], and [`WalkWriter`] puts it into the file.

use crate::answers::{Question, prints};
use crate::fault::Fault;
use crate::groups::{
    A_QUESTION, AN_ANSWER, ANSWERS_NAME, GROUPS, NUMBERS_OF_A_QUESTION, kept_unasked, place_of,
};
use crate::head::Head;
use crate::md5::Md5;
use crate::recorded::recorded;
use crate::step::{Kept, Step, put, value_in};
use base::hash::{Hashed, hash_list, hash_text};
use ports::fingerprint::{Value, Width};
use std::collections::{BTreeMap, BTreeSet};
use std::io::Write;
use std::ops::RangeInclusive;

/// The four bytes a recorded walk begins with, and the number of the form.
pub(crate) const MARK: &[u8; 4] = b"NWLK";
pub(crate) const FORM: u32 = 1;
/// The bytes a record and a group begin with.
pub(crate) const A_WORD: u8 = b'W';
pub(crate) const A_STEP: u8 = b'S';
pub(crate) const THE_END: u8 = b'E';
pub(crate) const A_FINGERPRINT: u8 = 0;
pub(crate) const A_WHOLE: u8 = 1;
pub(crate) const UNSAID: u8 = 2;
pub(crate) const BY_QUESTION: u8 = 3;

/// What a game tells of one step. Each group is begun once, in any order, and its things follow in the order the game
/// walks them.
#[derive(Clone, Debug)]
pub struct StepBook {
    step: Step,
    is_told: Vec<bool>,
    /// The group that was begun last.
    telling: usize,
    words: BTreeMap<u32, String>,
    /// The questions of this step, by their bytes: which turn the last answer was, and its numbers.
    asked: BTreeMap<[u8; A_QUESTION], (u8, Vec<f64>)>,
    /// The things of the answers, which are put in order once all are there.
    answers: Vec<[u8; AN_ANSWER]>,
}

impl StepBook {
    fn new() -> Self {
        Self {
            step: Step::default(),
            is_told: Vec::new(),
            telling: 0,
            words: BTreeMap::new(),
            asked: BTreeMap::new(),
            answers: Vec::new(),
        }
    }

    /// The things that are told from here on are of this group.
    ///
    /// # Panics
    /// Where there is no such group or it was begun before: a step that is told wrongly is worse than none.
    pub fn begin(&mut self, group: &str) {
        self.telling = place_of(group);
        assert!(!self.is_told[self.telling], "{group:?} is told twice");
        self.is_told[self.telling] = true;
        self.step.groups[self.telling].kept = Kept::Whole;
    }

    /// The next thing of the group.
    ///
    /// # Panics
    /// Where the values are not the group's quantities, or none was begun.
    pub fn thing(&mut self, values: &[Value]) {
        let group = &GROUPS[self.telling];
        let filled = &mut self.step.groups[self.telling];
        assert!(filled.kept == Kept::Whole, "no group was begun");
        assert_eq!(
            values.len(),
            group.quantities.len(),
            "how many quantities a thing of {:?} has",
            group.name
        );
        for (value, (name, width)) in values.iter().zip(group.quantities) {
            let put = put(*value, &mut filled.bytes);
            assert_eq!(put, *width, "{name:?} of {:?}", group.name);
        }
        filled.things += 1;
    }

    /// A word for a thing: its number, and its text for whoever reads the file.
    ///
    /// # Panics
    /// Where another word has the same number.
    pub fn word(&mut self, text: &str) -> Value {
        Value::Word(self.number_of(text))
    }

    fn number_of(&mut self, text: &str) -> u32 {
        let number = u32::try_from(hash_text(text)).expect("a hash has 32 bits");
        let known = self.words.entry(number).or_insert_with(|| text.to_string());
        assert_eq!(known, text, "two words with the number {number}");
        number
    }

    /// What one of the seven seams was asked in this step, and its answer. The group `answers` has to be begun.
    ///
    /// # Panics
    /// Where it was not, or the question or the answer is not spelled as `answers.tsv` says: one the other game spells
    /// otherwise is compared with nothing.
    pub fn answer(&mut self, question: &Question<'_>, answer: &[f64]) {
        assert_eq!(
            GROUPS[self.telling].name, ANSWERS_NAME,
            "the answers were not begun"
        );
        let asked = self.number_of(question.asked);
        let function = recorded(asked)
            .unwrap_or_else(|| panic!("{:?} is not written down by answers.tsv", question.asked));
        assert!(
            function.is_asked_with(question.numbers),
            "{:?} is not asked with {:?}",
            question.asked,
            question.numbers
        );
        assert!(
            function.answers_with(answer),
            "{:?} does not answer with {answer:?}",
            question.asked
        );
        // The two zeros are one place, so they are one question. An answer is held to its bits.
        let said: Vec<f64> = question.numbers.iter().map(|one| one + 0.0).collect();
        let mut numbers = [0.0; NUMBERS_OF_A_QUESTION];
        if said.len() <= NUMBERS_OF_A_QUESTION {
            numbers[..said.len()].copy_from_slice(&said);
        } else {
            let (first, rest) = said.split_at(NUMBERS_OF_A_QUESTION - 1);
            let rest: Vec<Hashed> = rest.iter().map(|number| Hashed::Float(*number)).collect();
            numbers[..first.len()].copy_from_slice(first);
            numbers[first.len()] = hash_list(&rest) as f64;
        }
        let mut key = [0; A_QUESTION];
        key[0] = function.seam;
        let words = [
            self.number_of(&format!("{:?}", question.asked_in)),
            self.number_of(question.asker),
            question.which,
            asked,
        ];
        let (fours, eights) = key[1..].split_at_mut(4 * words.len());
        for (four, word) in fours.as_chunks_mut::<4>().0.iter_mut().zip(words) {
            *four = word.to_le_bytes();
        }
        for (eight, number) in eights.as_chunks_mut::<8>().0.iter_mut().zip(numbers) {
            *eight = number.to_le_bytes();
        }
        let is_the_same = |last: &[f64]| {
            last.len() == answer.len()
                && last
                    .iter()
                    .zip(answer)
                    .all(|(one, two)| one.to_bits() == two.to_bits())
        };
        let turn = match self.asked.get(&key) {
            Some((_, last)) if is_the_same(last) => return,
            Some((turn, _)) => turn
                .checked_add(1)
                .expect("no answer changes 256 times in a step"),
            None => 0,
        };
        let count = answer.len() as f64;
        for (line, number) in (0u32..).zip([count].iter().chain(answer)) {
            let mut thing = [0; AN_ANSWER];
            let (question, rest) = thing.split_at_mut(A_QUESTION);
            question.copy_from_slice(&key);
            rest[0] = turn;
            rest[1..5].copy_from_slice(&line.to_le_bytes());
            rest[5..].copy_from_slice(&number.to_le_bytes());
            self.answers.push(thing);
        }
        self.asked.insert(key, (turn, answer.to_vec()));
    }

    /// This game cannot say the group. A comparison then has to leave it out by name.
    pub fn does_not_say(&mut self, group: &str) {
        self.begin(group);
        self.step.groups[self.telling].kept = Kept::Unsaid;
    }

    fn start(&mut self, number: u32) {
        self.step.number = number;
        for filled in &mut self.step.groups {
            filled.kept = Kept::Unsaid;
            filled.things = 0;
            filled.bytes.clear();
        }
        self.is_told.clear();
        self.is_told.resize(GROUPS.len(), false);
        self.telling = 0;
        self.asked.clear();
        self.answers.clear();
    }

    fn finish(&mut self) -> &Step {
        for (group, is_told) in GROUPS.iter().zip(&self.is_told) {
            assert!(
                is_told,
                "step {} does not tell {:?}",
                self.step.number, group.name
            );
        }
        self.answers.sort_unstable();
        let filled = &mut self.step.groups[place_of(ANSWERS_NAME)];
        for thing in &self.answers {
            filled.bytes.extend(thing);
            filled.things += 1;
        }
        &self.step
    }
}

/// Writes a walk step by step. Without [`WalkWriter::end`] the file is one that was cut short.
#[derive(Debug)]
pub struct WalkWriter<W: Write> {
    to: W,
    sum: Md5,
    book: StepBook,
    /// The steps that are written whole.
    whole: Vec<RangeInclusive<u32>>,
    written_words: BTreeSet<u32>,
    steps: u32,
    /// The record that is being put together, kept for its room.
    record: Vec<u8>,
}

impl<W: Write> WalkWriter<W> {
    /// Writes the head. The steps of `whole` are written whole, of the others only the small groups are.
    pub fn new(to: W, head: &Head, whole: Vec<RangeInclusive<u32>>) -> Result<Self, Fault> {
        let mut writer = Self {
            to,
            sum: Md5::default(),
            book: StepBook::new(),
            whole,
            written_words: BTreeSet::new(),
            steps: 0,
            record: Vec::new(),
        };
        let text = head.text()?;
        writer.record.extend(MARK);
        writer.record.extend(FORM.to_le_bytes());
        writer.record.extend(length(text.len())?.to_le_bytes());
        writer.record.extend(text.as_bytes());
        writer.put_record()?;
        Ok(writer)
    }

    /// Writes one step, which `tell` tells.
    ///
    /// # Panics
    /// Where `tell` leaves a group out, or a step is not the one after the last, the first being step 1.
    pub fn step(&mut self, number: u32, tell: impl FnOnce(&mut StepBook)) -> Result<(), Fault> {
        assert_eq!(number, self.steps + 1, "the step after {}", self.steps);
        self.steps = number;
        self.book.start(number);
        tell(&mut self.book);
        self.book.finish();
        let is_asked_for = self.whole.iter().any(|steps| steps.contains(&number));
        self.put_words(is_asked_for)?;
        self.record.push(A_STEP);
        self.record.extend(number.to_le_bytes());
        for (group, filled) in self.book.step.groups.iter().enumerate() {
            let kept = match filled.kept {
                Kept::Unsaid => Kept::Unsaid,
                _ if is_asked_for => Kept::Whole,
                _ => kept_unasked(group),
            };
            match kept {
                Kept::Unsaid => self.record.push(UNSAID),
                Kept::Whole => {
                    self.record.push(A_WHOLE);
                    self.record.extend(filled.things.to_le_bytes());
                    self.record.extend(&filled.bytes);
                }
                Kept::Fingerprint => {
                    self.record.push(A_FINGERPRINT);
                    self.record.extend(filled.things.to_le_bytes());
                    self.record.extend(filled.fingerprint());
                }
                Kept::ByQuestion => {
                    let prints = prints(filled);
                    self.record.push(BY_QUESTION);
                    self.record.extend(length(prints.len())?.to_le_bytes());
                    self.record.extend(prints.as_flattened());
                }
            }
        }
        self.put_record()
    }

    /// Writes the end, and hands the place it was written to back.
    pub fn end(mut self) -> Result<W, Fault> {
        self.record.push(THE_END);
        self.record.extend(self.steps.to_le_bytes());
        self.put_record()?;
        self.to.write_all(&self.sum.sum())?;
        self.to.flush()?;
        Ok(self.to)
    }

    /// The words that stand in what is about to be written whole, each before its first step.
    fn put_words(&mut self, is_asked_for: bool) -> Result<(), Fault> {
        for (group, filled) in self.book.step.groups.iter().enumerate() {
            let is_whole =
                filled.kept == Kept::Whole && (is_asked_for || kept_unasked(group) == Kept::Whole);
            for number in words_in(group, if is_whole { &filled.bytes } else { &[] }) {
                if !self.written_words.insert(number) {
                    continue;
                }
                let text = self.book.words.get(&number).unwrap_or_else(|| {
                    panic!(
                        "the word {number} of {:?} was never said",
                        GROUPS[group].name
                    )
                });
                let long = u16::try_from(text.len()).map_err(|_| {
                    Fault::new(format!("a word of {} bytes is too long", text.len()))
                })?;
                self.record.push(A_WORD);
                self.record.extend(number.to_le_bytes());
                self.record.extend(long.to_le_bytes());
                self.record.extend(text.as_bytes());
            }
        }
        Ok(())
    }

    fn put_record(&mut self) -> Result<(), Fault> {
        self.sum.add(&self.record);
        self.to.write_all(&self.record)?;
        self.record.clear();
        Ok(())
    }
}

/// The number of every word among the things of a group.
pub(crate) fn words_in(group: usize, bytes: &[u8]) -> impl Iterator<Item = u32> {
    let quantities = GROUPS[group].quantities;
    bytes
        .chunks_exact(GROUPS[group].bytes())
        .flat_map(move |thing| {
            quantities
                .iter()
                .enumerate()
                .filter(|(_, (_, width))| *width == Width::Word)
                .filter_map(
                    move |(quantity, _)| match value_in(group, thing, quantity) {
                        Value::Word(number) => Some(number),
                        _ => None,
                    },
                )
        })
}

fn length(many: usize) -> Result<u32, Fault> {
    u32::try_from(many).map_err(|_| Fault::new("there is too much to write"))
}

#[cfg(test)]
mod tests;
