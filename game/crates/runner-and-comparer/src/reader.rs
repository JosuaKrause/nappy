//! Reads a recorded walk step by step, and refuses a file that is not whole and sound with what is wrong and where.

use crate::answers::{A_PRINT, questions};
use crate::fault::Fault;
use crate::groups::{ANSWERS_NAME, GROUPS, says_which};
use crate::head::Head;
use crate::md5::Md5;
use crate::owed::SEAMS;
use crate::step::{Filled, Kept, Step};
use crate::writer::{
    A_FINGERPRINT, A_STEP, A_WHOLE, A_WORD, BY_QUESTION, FORM, MARK, THE_END, UNSAID, words_in,
};
use base::hash::hash_text;
use std::collections::BTreeMap;
use std::io::{ErrorKind, Read};

/// More things than any group of a step has: a count above it was never written.
const TOO_MANY: u32 = 1_000_000;
/// A head is a few thousand bytes, and more where the run it began from stands in it.
const LONGEST_HEAD: u32 = 16 << 20;

/// A walk that is being read. It holds the head and the words, never a step.
#[derive(Debug)]
pub struct WalkReader<R: Read> {
    name: String,
    from: Summed<R>,
    head: Head,
    words: BTreeMap<u32, String>,
    steps: u32,
    is_at_the_end: bool,
}

impl<R: Read> WalkReader<R> {
    /// Reads the head. `name` stands before every fault of the file.
    pub fn open(name: &str, from: R) -> Result<Self, Fault> {
        let mut from = Summed {
            from,
            sum: Md5::default(),
        };
        let head = read_head(&mut from).map_err(|fault| fault.of_file(name))?;
        Ok(Self {
            name: name.to_string(),
            from,
            head,
            words: BTreeMap::new(),
            steps: 0,
            is_at_the_end: false,
        })
    }

    pub fn name(&self) -> &str {
        &self.name
    }

    pub fn head(&self) -> &Head {
        &self.head
    }

    /// How many steps were read so far.
    pub fn steps(&self) -> u32 {
        self.steps
    }

    /// The text of a word that stood before the steps read so far.
    pub fn word(&self, number: u32) -> Option<&str> {
        self.words.get(&number).map(String::as_str)
    }

    /// Every word that stood before the steps read so far, by its number.
    pub(crate) fn words(&self) -> &BTreeMap<u32, String> {
        &self.words
    }

    /// Reads the next step into `step`. False at the end of a file that is whole; one that is not is a fault, and what was
    /// read of it before is worth nothing.
    pub fn next(&mut self, step: &mut Step) -> Result<bool, Fault> {
        if self.is_at_the_end {
            return Ok(false);
        }
        let read = self.read_records(step);
        read.map_err(|fault| fault.of_file(&self.name))
    }

    fn read_records(&mut self, step: &mut Step) -> Result<bool, Fault> {
        loop {
            let after = match self.steps {
                0 => "after its head".to_string(),
                last => format!("after step {last}"),
            };
            match self.from.byte(&after)? {
                A_WORD => self.read_word(&after)?,
                A_STEP => {
                    self.read_step(step)?;
                    return Ok(true);
                }
                THE_END => {
                    self.read_end(&after)?;
                    self.is_at_the_end = true;
                    return Ok(false);
                }
                other => {
                    return Err(Fault::new(format!(
                        "{after} stands the byte {other}, which begins no record"
                    )));
                }
            }
        }
    }

    fn read_word(&mut self, after: &str) -> Result<(), Fault> {
        let number = self.from.u32(after)?;
        let long = u16::from_le_bytes(self.from.bytes(after)?);
        let mut text = vec![0; usize::from(long)];
        self.from.fill(&mut text, after)?;
        let text = String::from_utf8(text)
            .map_err(|_| Fault::new(format!("{after} stands a word that is no text")))?;
        if hash_text(&text) != i64::from(number) {
            return Err(Fault::new(format!(
                "{after} the word {text:?} has the number {number}, and its own is {}",
                hash_text(&text)
            )));
        }
        if let Some(known) = self.words.insert(number, text.clone()) {
            return Err(Fault::new(format!(
                "{after} the word {text:?} is said again, after {known:?} of the same number"
            )));
        }
        Ok(())
    }

    fn read_step(&mut self, step: &mut Step) -> Result<(), Fault> {
        let number = self.from.u32("at a step's number")?;
        if number != self.steps + 1 {
            return Err(Fault::new(match self.steps {
                0 => format!("its first step is {number}, and a walk begins with step 1"),
                last => format!("step {last} is followed by {number}"),
            }));
        }
        if number > self.head.steps {
            return Err(Fault::new(format!(
                "it has a step {number}, and its head says that the walk has {}",
                self.head.steps
            )));
        }
        step.number = number;
        for (group, filled) in step.groups.iter_mut().enumerate() {
            let is_answers = GROUPS[group].name == ANSWERS_NAME;
            let place = format!("in {:?} of step {number}", GROUPS[group].name);
            filled.things = 0;
            filled.bytes.clear();
            filled.kept = match self.from.byte(&place)? {
                A_FINGERPRINT if !is_answers => Kept::Fingerprint,
                BY_QUESTION if is_answers => Kept::ByQuestion,
                A_WHOLE => Kept::Whole,
                UNSAID => Kept::Unsaid,
                other => {
                    return Err(Fault::new(format!(
                        "{place} stands the byte {other}, which is no way to keep a group"
                    )));
                }
            };
            if filled.kept == Kept::Unsaid {
                continue;
            }
            filled.things = self.from.u32(&place)?;
            if filled.things > TOO_MANY {
                return Err(Fault::new(format!(
                    "{place} there are {} things, which no step has",
                    filled.things
                )));
            }
            if filled.kept == Kept::Fingerprint {
                filled.print = self.from.bytes(&place)?;
            } else {
                self.read_things(group, filled, &place)?;
            }
        }
        self.steps = number;
        Ok(())
    }

    fn read_things(&mut self, group: usize, filled: &mut Filled, place: &str) -> Result<(), Fault> {
        let a_thing = if filled.kept == Kept::ByQuestion {
            A_PRINT
        } else {
            GROUPS[group].bytes()
        };
        let long = filled.things as usize * a_thing;
        // Piece by piece, so that a count that was never written asks for no memory before the file ends.
        while filled.bytes.len() < long {
            let from = filled.bytes.len();
            filled.bytes.resize(long.min(from + (1 << 16)), 0);
            self.from.fill(&mut filled.bytes[from..], place)?;
        }
        if filled.kept == Kept::Whole
            && let Some(number) =
                words_in(group, &filled.bytes).find(|number| !self.words.contains_key(number))
        {
            return Err(Fault::new(format!(
                "{place} stands the word {number}, whose text was not said before"
            )));
        }
        if GROUPS[group].name == ANSWERS_NAME {
            let key = if filled.kept == Kept::ByQuestion {
                A_PRINT
            } else {
                crate::groups::bytes_before(group, says_which(group))
            };
            let mut before: &[u8] = &[];
            for (thing, bytes) in filled.bytes.chunks_exact(a_thing).enumerate() {
                if usize::from(bytes[0]) >= SEAMS.len() {
                    return Err(Fault::new(format!(
                        "{place} an answer is of seam {}, and the last is {}",
                        bytes[0],
                        SEAMS.len() - 1
                    )));
                }
                if before >= &bytes[..key] {
                    return Err(Fault::new(format!(
                        "{place} the number {thing} is not behind the one before it: each stands once, in the order of \
                         its bytes"
                    )));
                }
                before = &bytes[..key];
            }
        }
        if GROUPS[group].name == ANSWERS_NAME && filled.kept == Kept::Whole {
            for told in questions(&filled.bytes) {
                told.is_spelled_right()
                    .map_err(|what| Fault::new(format!("{place} {what}")))?;
            }
        }
        Ok(())
    }

    fn read_end(&mut self, after: &str) -> Result<(), Fault> {
        let steps = self.from.u32(after)?;
        let own = self.from.sum.sum();
        let written: [u8; 16] = self.from.bytes(after)?;
        if steps != self.steps {
            return Err(Fault::new(format!(
                "it says that it has {steps} steps, and has {}",
                self.steps
            )));
        }
        if steps == 0 {
            return Err(Fault::new("it has no step"));
        }
        if own != written {
            return Err(Fault::new(
                "its sum is not the one at its end: something in it was changed after it was written",
            ));
        }
        if self.from.has_more()? {
            return Err(Fault::new("something follows its end"));
        }
        Ok(())
    }
}

fn read_head<R: Read>(from: &mut Summed<R>) -> Result<Head, Fault> {
    let place = "in its head";
    let mark: [u8; 4] = from
        .bytes(place)
        .map_err(|_| Fault::new("no recorded walk: it is shorter than the head of one"))?;
    if &mark != MARK {
        return Err(Fault::new(
            "no recorded walk: it does not begin with `NWLK`",
        ));
    }
    let form = from.u32(place)?;
    if form != FORM {
        return Err(Fault::new(format!(
            "it is written in form {form}, and this comparer reads form {FORM}"
        )));
    }
    let long = from.u32(place)?;
    if long > LONGEST_HEAD {
        return Err(Fault::new(format!(
            "its head is said to have {long} bytes, which none has"
        )));
    }
    let mut text = vec![0; long as usize];
    from.fill(&mut text, place)?;
    let text = String::from_utf8(text).map_err(|_| Fault::new("its head is no text"))?;
    Head::read(&text)
}

/// What is read, with the sum over it.
#[derive(Debug)]
struct Summed<R> {
    from: R,
    sum: Md5,
}

impl<R: Read> Summed<R> {
    fn fill(&mut self, bytes: &mut [u8], place: &str) -> Result<(), Fault> {
        self.from
            .read_exact(bytes)
            .map_err(|error| match error.kind() {
                ErrorKind::UnexpectedEof => Fault::new(format!("cut short: it ends {place}")),
                _ => Fault::from(error),
            })?;
        self.sum.add(bytes);
        Ok(())
    }

    fn bytes<const N: usize>(&mut self, place: &str) -> Result<[u8; N], Fault> {
        let mut bytes = [0; N];
        self.fill(&mut bytes, place)?;
        Ok(bytes)
    }

    fn byte(&mut self, place: &str) -> Result<u8, Fault> {
        Ok(self.bytes::<1>(place)?[0])
    }

    fn u32(&mut self, place: &str) -> Result<u32, Fault> {
        Ok(u32::from_le_bytes(self.bytes(place)?))
    }

    fn has_more(&mut self) -> Result<bool, Fault> {
        let mut one = [0];
        loop {
            match self.from.read(&mut one) {
                Ok(read) => return Ok(read > 0),
                Err(error) if error.kind() == ErrorKind::Interrupted => {}
                Err(error) => return Err(error.into()),
            }
        }
    }
}

#[cfg(test)]
mod tests;
