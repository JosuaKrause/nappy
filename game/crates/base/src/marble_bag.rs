//! Replaces `src/city/marble_bag.gd`.

use crate::{OrderedMap, Random};

/// A random outcome drawn from a bag of marbles rather than rolled (PLAYTEST-125).
///
/// A bag holds a fixed set of marbles and each draw takes one at random and removes it, so over any one bag the share
/// is exact where a roll at the same odds can run long streaks. A marble is any value: `true` for a torn poster that
/// brings a pursuer, a row's name for what she meets on her route. A bag is a list of them, the same marble as often as
/// its share asks.
///
/// **It is a queue of bags** (inbox #505 in quiet-yak). Ordinarily there is one, the *ordinary* set, filled again
/// whenever it runs empty. [`MarbleBag::rig`] puts a special bag ahead of it; the bag it interrupts keeps the marbles it
/// had left and is drawn from again once the special one is empty. A *pre-bag* is the first such bag, put in front
/// before the first draw: the tears' one "no pursuit" marble, so the run's first tear is always safe.
///
/// **A run's draws are reproducible from its seed**: the stream is the bag's own, and the marble a draw takes is chosen
/// the first time it is asked about ([`MarbleBag::peek`]), so asking first and drawing later takes the same marble as
/// drawing at once. With nothing put in front after the start, the whole state of a bag is how many marbles have been
/// drawn from it, so [`MarbleBag::skip`] rebuilds a bag that a save or a lost day put back to an earlier draw.
///
/// The old bag could also hold a bag as a marble. No caller puts one in, so this one cannot; the pelican's *shared*
/// bag is drawn from by itself, which an ordinary bag answers the same.
#[derive(Clone, Debug)]
pub struct MarbleBag<T> {
    ordinary: Vec<T>,
    /// The bags waiting to be drawn from, the one being drawn from first. Empty until the first draw asks for the
    /// ordinary set, and again whenever the last bag has run empty.
    queue: Vec<Vec<T>>,
    random: Random,
    /// Where in the bag being drawn from the next draw takes its marble, once `peek()` has chosen it.
    picked: Option<usize>,
    /// Marbles drawn so far.
    drawn: i64,
}

impl<T: Clone + PartialEq> MarbleBag<T> {
    /// `ordinary` fills every bag that is not put in front, and `pre_bag`, when it holds any marble, is drawn from
    /// first. `seed` is the bag's own stream.
    pub fn new(pre_bag: &[T], ordinary: &[T], seed: i64) -> Self {
        todo!()
    }

    /// The marble the next draw takes, or `None` where there is no ordinary set to fill a bag with. The bag stays as it
    /// is but for the choice, which the next draw keeps.
    pub fn peek(&mut self) -> Option<T> {
        todo!()
    }

    /// The next marble, taken out of its bag, or `None` where there is none (which counts as no draw).
    pub fn draw(&mut self) -> Option<T> {
        todo!()
    }

    /// Marbles drawn so far.
    pub fn draws_made(&self) -> i64 {
        self.drawn
    }

    /// Whether the last draw took the last marble of the last bag waiting.
    pub fn ran_empty(&self) -> bool {
        todo!()
    }

    /// Puts a bag of `size` in front: the `ensured` marbles, and the rest taken at random out of the bags that wait, the
    /// one being drawn from first and the ordinary set after it. Each marble taken leaves its bag for good, so what a
    /// rig brings forward is not met a second time.
    pub fn rig(&mut self, ensured: &[T], size: usize) {
        todo!()
    }

    /// The marbles in the bag being drawn from.
    pub fn bag_in_front(&self) -> &[T] {
        self.queue.first().map_or(&[], Vec::as_slice)
    }

    /// Draws `count` marbles and throws them away: how a bag is brought back to where a run left it.
    pub fn skip(&mut self, count: i64) {
        todo!()
    }

    /// Marbles still in the bag being drawn from.
    pub fn left(&self) -> usize {
        self.bag_in_front().len()
    }
}

/// The marbles of a bag whose kinds come up in proportion to `weights`, `marbles_per_weight` for a weight of 1, at
/// least one of each. `counts` gives a kind its number of marbles outright.
///
/// They stand in the order of `weights`, which a draw picks by place, so that order is part of the answer.
pub fn in_proportion<T: Clone + Eq + std::hash::Hash>(
    weights: &OrderedMap<T, f64>,
    marbles_per_weight: f64,
    counts: &OrderedMap<T, i64>,
) -> Vec<T> {
    todo!()
}
