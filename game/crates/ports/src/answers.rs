//! The table every fake of this crate answers from, which is also the form of a recorded answer.

use std::cell::{Cell, RefCell};
use std::fmt::Debug;

/// Answers looked up by the step and the question, never by the order they are asked in: new code may ask once where
/// the old asked twice, or in another order, and still gets the old game's answer.
///
/// An answer set with [`Answers::say`] holds on every step; one set with [`Answers::say_at`] holds on its own step and
/// goes before the other. A question nobody set stops the test and names itself, unless [`Answers::otherwise`] gave an
/// answer for the rest.
///
/// A question holds places of 32-bit floats, which have no order and no hash, so the table is a list that is searched.
/// It is for tests and recordings alone.
#[derive(Clone, Debug)]
pub struct Answers<Q, A> {
    said: Vec<(Option<u32>, Q, A)>,
    rest: Option<A>,
    step: Cell<u32>,
    asked: RefCell<Vec<Q>>,
}

impl<Q, A> Default for Answers<Q, A> {
    fn default() -> Self {
        Self {
            said: Vec::new(),
            rest: None,
            step: Cell::new(0),
            asked: RefCell::new(Vec::new()),
        }
    }
}

impl<Q: PartialEq + Debug, A: Clone> Answers<Q, A> {
    /// Answers `question` with `answer` on every step.
    pub fn say(&mut self, question: Q, answer: A) {
        self.put(None, question, answer);
    }

    /// Answers `question` with `answer` on `step` alone.
    pub fn say_at(&mut self, step: u32, question: Q, answer: A) {
        self.put(Some(step), question, answer);
    }

    /// Answers whatever no other line answers.
    pub fn otherwise(&mut self, answer: A) {
        self.rest = Some(answer);
    }

    /// Goes to `step`: what was set for that step holds from here.
    pub fn go_to(&self, step: u32) {
        self.step.set(step);
    }

    /// The answer to `question` on the step the table stands at.
    ///
    /// # Panics
    /// Where nothing answers it, since a test that meets a question it did not foresee is wrong about its subject.
    pub fn of(&self, question: Q) -> A {
        let now = self.step.get();
        let found = self
            .said
            .iter()
            .find(|(step, asked, _)| *step == Some(now) && *asked == question)
            .or_else(|| {
                self.said
                    .iter()
                    .find(|(step, asked, _)| step.is_none() && *asked == question)
            })
            .map(|(_, _, answer)| answer.clone())
            .or_else(|| self.rest.clone());
        let Some(answer) = found else {
            panic!("nobody set an answer to {question:?} on step {now}")
        };
        self.asked.borrow_mut().push(question);
        answer
    }

    /// Every question asked so far, oldest first. A test reads which places were asked about, never how often one was.
    pub fn asked(&self) -> std::cell::Ref<'_, Vec<Q>> {
        self.asked.borrow()
    }

    fn put(&mut self, step: Option<u32>, question: Q, answer: A) {
        self.said
            .retain(|(at, asked, _)| *at != step || *asked != question);
        self.said.push((step, question, answer));
    }
}

#[cfg(test)]
mod tests;
