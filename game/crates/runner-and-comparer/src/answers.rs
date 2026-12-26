//! The answers at the seven seams, looked up one by one: which question it is, and what both games were told.

use crate::groups::{A_QUESTION, AN_ANSWER};
use crate::md5::Md5;
use crate::pairing::Pair;
use crate::step::{Filled, Kept};
use ports::StepPart;
use std::borrow::Cow;
use std::cmp::Ordering;

/// One question at a seam. Two are the same where all of it is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Question<'a> {
    /// The seam's line in the table of `ports`, from 0.
    pub seam: u8,
    /// The part of the step in which it is asked.
    pub asked_in: StepPart,
    /// Who asks: `walker`, `car` or `event`, `""` for the part itself.
    pub asker: &'a str,
    /// Its place among those of its kind as the game walks them, 0 for the part itself.
    pub which: u32,
    /// The function's name.
    pub asked: &'a str,
    /// What it is asked about.
    pub numbers: &'a [f64],
}

/// A question's print: its seam, five bytes of the sum over the question and four of the sum over its answers.
pub(crate) const A_PRINT: usize = 1 + 5 + 4;
/// So many of them say which question it is.
pub(crate) const WHICH_QUESTION: usize = 1 + 5;

/// The lines of one question in a whole group, which stand together: how many answers it had one after the other
/// (`turn`), and each number of each.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Told<'a> {
    /// Where the first of them stands in the group.
    pub from: usize,
    pub lines: &'a [[u8; AN_ANSWER]],
}

impl<'a> Told<'a> {
    pub fn question(&self) -> &'a [u8] {
        &self.lines[0][..A_QUESTION]
    }

    fn print(&self) -> [u8; A_PRINT] {
        let question = self.question();
        let mut of_question = Md5::default();
        of_question.add(question);
        let mut of_answers = Md5::default();
        for line in self.lines {
            of_answers.add(&line[A_QUESTION..]);
        }
        let mut print = [question[0]; A_PRINT];
        print[1..WHICH_QUESTION].copy_from_slice(&of_question.sum()[..WHICH_QUESTION - 1]);
        print[WHICH_QUESTION..].copy_from_slice(&of_answers.sum()[..A_PRINT - WHICH_QUESTION]);
        print
    }
}

/// Which line of a question's a line is: its turn and its line.
pub(crate) fn which_line(line: &[u8; AN_ANSWER]) -> &[u8] {
    &line[A_QUESTION..A_QUESTION + 5]
}

/// The questions of a whole group, in the order of their bytes.
pub(crate) fn questions(bytes: &[u8]) -> Vec<Told<'_>> {
    let mut from = 0;
    bytes
        .as_chunks::<AN_ANSWER>()
        .0
        .chunk_by(|one, two| one[..A_QUESTION] == two[..A_QUESTION])
        .map(|lines| {
            let told = Told { from, lines };
            from += lines.len();
            told
        })
        .collect()
}

/// The prints of a group's questions in the order of their bytes, reckoned where it is whole.
pub(crate) fn prints(filled: &Filled) -> Cow<'_, [[u8; A_PRINT]]> {
    if filled.kept != Kept::Whole {
        return Cow::Borrowed(filled.bytes.as_chunks::<A_PRINT>().0);
    }
    let mut prints: Vec<_> = questions(&filled.bytes).iter().map(Told::print).collect();
    prints.sort_unstable();
    Cow::Owned(prints)
}

/// Two lists that stand in one order, each thing beside the one it is `order`'s equal of.
pub(crate) fn beside<T>(left: &[T], right: &[T], order: impl Fn(&T, &T) -> Ordering) -> Vec<Pair> {
    let (mut one, mut two) = (0, 0);
    let mut pairs = Vec::new();
    while one < left.len() || two < right.len() {
        let order = match (left.get(one), right.get(two)) {
            (Some(left), Some(right)) => order(left, right),
            (Some(_), None) => Ordering::Less,
            (None, _) => Ordering::Greater,
        };
        pairs.push(match order {
            Ordering::Equal => Pair::Both(one, two),
            Ordering::Less => Pair::OnlyLeft(one),
            Ordering::Greater => Pair::OnlyRight(two),
        });
        one += usize::from(order != Ordering::Greater);
        two += usize::from(order != Ordering::Less);
    }
    pairs
}

#[cfg(test)]
mod tests;
