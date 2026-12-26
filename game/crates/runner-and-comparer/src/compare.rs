//! Lays two recorded walks beside each other, step by step: where they first differ, and how far they differ after.

use crate::bounds::{Bounds, apart};
use crate::fault::Fault;
use crate::groups::{ANSWERS_NAME, GROUPS, bytes_before, says_which};
use crate::pairing::{Pair, pair_up};
use crate::reader::WalkReader;
use crate::step::{Filled, Kept, Step, bits, bytes_of, value_in};
use ports::fingerprint::Value;
use std::cmp::Ordering;
use std::collections::{BTreeMap, VecDeque};
use std::io::Read;

/// What is compared, and how.
#[derive(Clone, Debug, PartialEq)]
pub struct Asked {
    /// Everything to the bit where it is empty.
    pub bounds: Bounds,
    /// How many steps before the first difference are told.
    pub before: usize,
    /// The groups that are compared, by their place in [`GROUPS`].
    pub groups: Vec<usize>,
}

/// What came out.
#[derive(Clone, Debug, PartialEq)]
pub struct Report {
    /// How many steps each file has.
    pub steps: (u32, u32),
    pub first: Option<First>,
    /// The file that ends first, where one does.
    pub ended: Option<Ended>,
    /// One for each group that was compared.
    pub tallies: Vec<Tally>,
    /// The texts of the words that are told of in `first`.
    pub words: BTreeMap<u32, String>,
}

impl Report {
    pub fn is_the_same(&self) -> bool {
        self.first.is_none() && self.ended.is_none()
    }
}

/// One walk goes on where the other has ended.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Ended {
    pub is_the_left: bool,
    /// The last step it has.
    pub after: u32,
}

/// The first step that differs, by the first of its groups that does.
#[derive(Clone, Debug, PartialEq)]
pub struct First {
    pub step: u32,
    pub group: usize,
    /// How many things the group has in each.
    pub things: (u32, u32),
    /// What differs, the first thing first. No more than are read by a person.
    pub findings: Vec<Finding>,
    /// How many things more differ.
    pub more: usize,
    /// The other groups that differ in this step.
    pub also: Vec<usize>,
    pub before: Vec<Before>,
}

/// One thing that differs.
#[derive(Clone, Debug, PartialEq)]
pub enum Finding {
    /// It is in both and says something else: which it is in each, and each quantity that is not the same.
    Changed {
        left: usize,
        right: usize,
        values: Vec<(usize, Value, Value)>,
    },
    /// The right lacks it.
    Missing { left: usize, thing: Vec<Value> },
    /// The left lacks it.
    Extra { right: usize, thing: Vec<Value> },
    /// The same thing, at another place in the order.
    Moved { left: usize, right: usize },
    /// The group is a fingerprint in one of the files at least, so what in it differs they do not say.
    ByFingerprint,
}

impl Finding {
    /// Where it stands in the left, or in the right for what the left lacks.
    fn place(&self) -> usize {
        match self {
            Self::Changed { left, .. } | Self::Missing { left, .. } | Self::Moved { left, .. } => {
                *left
            }
            Self::Extra { right, .. } => *right,
            Self::ByFingerprint => 0,
        }
    }
}

/// What the thing that differs first said in a step before.
#[derive(Clone, Debug, PartialEq)]
pub struct Before {
    pub step: u32,
    pub left: Option<Vec<Value>>,
    pub right: Option<Vec<Value>>,
}

/// How a group fared over the whole walk.
#[derive(Clone, Debug, PartialEq)]
pub struct Tally {
    pub group: usize,
    /// How many steps differ, and the first that does.
    pub differ: u32,
    pub first: Option<u32>,
    /// In how many of them the number of things is not the same.
    pub counts_differ: u32,
    /// In how many of them the fingerprints alone say so.
    pub by_fingerprint: u32,
    /// Answers whose question one game alone asked. They are no difference.
    pub asked_by_one: u64,
    /// For each quantity, over every thing that stands at the same place of a whole group with as many things.
    pub gaps: Vec<Gap>,
}

/// How far a quantity was off.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct Gap {
    /// How many values had other bits, those within their bound too.
    pub values: u64,
    /// The largest distance of two of them and its step, where they are numbers.
    pub largest: f64,
    pub step: u32,
}

/// How many findings are kept of the first step.
const TOLD: usize = 8;

/// Compares two walks to their ends. **A fault in either, also behind the first difference, is all that comes back**:
/// a file that was cut or changed says nothing certain about its steps before.
pub fn compare<L: Read, R: Read>(
    left: &mut WalkReader<L>,
    right: &mut WalkReader<R>,
    asked: &Asked,
) -> Result<Report, Fault> {
    left.head().is_the_same_walk(right.head())?;
    let mut tallies: Vec<Tally> = asked.groups.iter().map(|group| Tally::of(*group)).collect();
    let mut first = None;
    let mut words = BTreeMap::new();
    let mut ended = None;
    // The last steps, the newest behind; the one that is read next takes the room of the oldest.
    let mut held: VecDeque<(Step, Step)> = vec![Default::default(); asked.before + 1].into();
    let mut held_steps = 0;
    loop {
        let mut now = held.pop_front().unwrap_or_default();
        let last = left.last_step();
        let goes_on = (left.next(&mut now.0)?, right.next(&mut now.1)?);
        match goes_on {
            (true, true) => {}
            (false, false) => break,
            (is_left_there, _) => {
                ended = last.map(|after| Ended {
                    is_the_left: !is_left_there,
                    after,
                });
                // To their ends, since only there a file says that it is whole.
                while left.next(&mut now.0)? {}
                while right.next(&mut now.1)? {}
                break;
            }
        }
        if now.0.number != now.1.number {
            return Err(Fault::new(format!(
                "the left begins at step {} and the right at step {}",
                now.0.number, now.1.number
            )));
        }
        let mut differ = Vec::new();
        for tally in &mut tallies {
            if !tally.judge(&now.0, &now.1, &asked.bounds)? {
                differ.push(tally.group);
            }
        }
        held.push_back(now);
        if let (None, Some((group, also))) = (&first, differ.split_first()) {
            let from = held.len() - 1 - held_steps.min(asked.before);
            let found = First::of(held.range(from..), *group, also, &asked.bounds);
            for number in found.words() {
                if let Some(text) = left.word(number).or_else(|| right.word(number)) {
                    words.insert(number, text.to_string());
                }
            }
            first = Some(found);
        }
        held_steps += 1;
    }
    Ok(Report {
        steps: (left.steps(), right.steps()),
        first,
        ended,
        tallies,
        words,
    })
}

impl Tally {
    fn of(group: usize) -> Self {
        Self {
            group,
            differ: 0,
            first: None,
            counts_differ: 0,
            by_fingerprint: 0,
            asked_by_one: 0,
            gaps: vec![Gap::default(); GROUPS[group].quantities.len()],
        }
    }

    /// Whether the group is the same in both, counted on.
    fn judge(&mut self, left: &Step, right: &Step, bounds: &Bounds) -> Result<bool, Fault> {
        let (one, two) = (&left.groups[self.group], &right.groups[self.group]);
        for (filled, side) in [(one, "left"), (two, "right")] {
            if filled.kept == Kept::Unsaid {
                return Err(Fault::new(format!(
                    "the {side} does not say {name:?} in step {step}: leave it out with --without {name:?}",
                    name = GROUPS[self.group].name,
                    step = left.number
                )));
            }
        }
        let is_the_same = if one.kept == Kept::Whole && two.kept == Kept::Whole {
            self.judge_whole(one, two, bounds, left.number)
        } else {
            let same = one.things == two.things && one.fingerprint() == two.fingerprint();
            self.by_fingerprint += u32::from(!same);
            same
        };
        if !is_the_same {
            self.differ += 1;
            self.first = self.first.or(Some(left.number));
            // How many numbers the answers have hangs on who asked what, which is no difference.
            if one.things != two.things && GROUPS[self.group].name != ANSWERS_NAME {
                self.counts_differ += 1;
            }
        }
        Ok(is_the_same)
    }

    fn judge_whole(&mut self, one: &Filled, two: &Filled, bounds: &Bounds, step: u32) -> bool {
        if one.things == two.things && one.bytes == two.bytes {
            return true;
        }
        if GROUPS[self.group].name == ANSWERS_NAME {
            let laid = answers_beside(self.group, one, two);
            let mut is_the_same = true;
            for pair in laid {
                match pair {
                    Pair::Both(left, right) => {
                        is_the_same &= self.judge_thing(one, two, (left, right), bounds, step);
                    }
                    Pair::OnlyLeft(_) | Pair::OnlyRight(_) => self.asked_by_one += 1,
                }
            }
            return is_the_same;
        }
        if one.things != two.things {
            return false;
        }
        let mut is_the_same = true;
        for thing in 0..one.things as usize {
            is_the_same &= self.judge_thing(one, two, (thing, thing), bounds, step);
        }
        is_the_same
    }

    fn judge_thing(
        &mut self,
        one: &Filled,
        two: &Filled,
        (left, right): (usize, usize),
        bounds: &Bounds,
        step: u32,
    ) -> bool {
        let (one, two) = (
            bytes_of(self.group, &one.bytes, left),
            bytes_of(self.group, &two.bytes, right),
        );
        if one == two {
            return true;
        }
        let mut is_the_same = true;
        for (quantity, gap) in self.gaps.iter_mut().enumerate() {
            let (one, two) = (
                value_in(self.group, one, quantity),
                value_in(self.group, two, quantity),
            );
            if bits(one) == bits(two) {
                continue;
            }
            gap.values += 1;
            if let Some(apart) = apart(one, two)
                && apart > gap.largest
            {
                (gap.largest, gap.step) = (apart, step);
            }
            is_the_same &= bounds.lets_pass(self.group, quantity, one, two);
        }
        is_the_same
    }
}

impl First {
    /// What differs in the last of `steps`, of which the others are those before it.
    fn of<'a>(
        steps: impl DoubleEndedIterator<Item = &'a (Step, Step)>,
        group: usize,
        also: &[usize],
        bounds: &Bounds,
    ) -> Self {
        let mut steps: Vec<_> = steps.collect();
        let (left, right) = steps.pop().expect("the step that differs is the last");
        let (one, two) = (&left.groups[group], &right.groups[group]);
        let mut findings = if one.kept == Kept::Whole && two.kept == Kept::Whole {
            findings(group, one, two, bounds)
        } else {
            vec![Finding::ByFingerprint]
        };
        let which = match findings.first() {
            Some(Finding::Changed { left, right, .. } | Finding::Moved { left, right }) => {
                (Some(*left), Some(*right))
            }
            Some(Finding::Missing { left, .. }) => (Some(*left), Some(*left)),
            Some(Finding::Extra { right, .. }) => (Some(*right), Some(*right)),
            Some(Finding::ByFingerprint) | None => (None, None),
        };
        let before = match which {
            (Some(one), Some(two)) => steps
                .iter()
                .map(|(left, right)| Before {
                    step: left.number,
                    left: left.thing_of(group, one),
                    right: right.thing_of(group, two),
                })
                .collect(),
            _ => Vec::new(),
        };
        let more = findings.len().saturating_sub(TOLD);
        findings.truncate(TOLD);
        Self {
            step: left.number,
            group,
            things: (one.things, two.things),
            findings,
            more,
            also: also.to_vec(),
            before,
        }
    }

    /// The number of every word it tells of.
    fn words(&self) -> Vec<u32> {
        let mut values: Vec<Value> = Vec::new();
        for finding in &self.findings {
            match finding {
                Finding::Changed { values: other, .. } => {
                    values.extend(other.iter().flat_map(|(_, one, two)| [*one, *two]));
                }
                Finding::Missing { thing, .. } | Finding::Extra { thing, .. } => {
                    values.extend(thing);
                }
                Finding::Moved { .. } | Finding::ByFingerprint => {}
            }
        }
        for before in &self.before {
            values.extend(before.left.iter().chain(&before.right).flatten());
        }
        values
            .into_iter()
            .filter_map(|value| match value {
                Value::Word(number) => Some(number),
                _ => None,
            })
            .collect()
    }
}

/// Every thing that differs between two whole groups.
fn findings(group: usize, one: &Filled, two: &Filled, bounds: &Bounds) -> Vec<Finding> {
    let quantities = GROUPS[group].quantities.len();
    let thing_of = |filled: &Filled, thing: usize| -> Vec<Value> {
        let bytes = bytes_of(group, &filled.bytes, thing);
        (0..quantities)
            .map(|quantity| value_in(group, bytes, quantity))
            .collect()
    };
    let changed = |left: usize, right: usize| -> Vec<(usize, Value, Value)> {
        let (left, right) = (
            bytes_of(group, &one.bytes, left),
            bytes_of(group, &two.bytes, right),
        );
        if left == right {
            return Vec::new();
        }
        (0..quantities)
            .map(|quantity| {
                let one = value_in(group, left, quantity);
                (quantity, one, value_in(group, right, quantity))
            })
            .filter(|(quantity, one, two)| !bounds.lets_pass(group, *quantity, *one, *two))
            .collect()
    };
    let is_answers = GROUPS[group].name == ANSWERS_NAME;
    let pairs = if is_answers {
        answers_beside(group, one, two)
    } else {
        let name = bytes_before(group, says_which(group));
        pair_up(
            one.things as usize,
            two.things as usize,
            u32::try_from(quantities).expect("few"),
            |left, right| {
                let is_one_thing = bytes_of(group, &one.bytes, left)[..name]
                    == bytes_of(group, &two.bytes, right)[..name];
                is_one_thing.then(|| u32::try_from(changed(left, right).len()).expect("few"))
            },
        )
    };
    let mut differ: Vec<(Option<usize>, Option<usize>)> = Vec::new();
    for pair in pairs {
        match pair {
            Pair::Both(left, right) if changed(left, right).is_empty() => {}
            Pair::Both(left, right) => differ.push((Some(left), Some(right))),
            Pair::OnlyLeft(_) | Pair::OnlyRight(_) if is_answers => {}
            Pair::OnlyLeft(left) => differ.push((Some(left), None)),
            Pair::OnlyRight(right) => differ.push((None, Some(right))),
        }
    }
    let moved = if is_answers {
        Vec::new()
    } else {
        moved_among(&mut differ, |left, right| {
            bytes_of(group, &one.bytes, left) == bytes_of(group, &two.bytes, right)
        })
    };
    let others = differ.into_iter().filter_map(|pair| match pair {
        (Some(left), Some(right)) => Some(Finding::Changed {
            left,
            right,
            values: changed(left, right),
        }),
        (Some(left), None) => Some(Finding::Missing {
            left,
            thing: thing_of(one, left),
        }),
        (None, Some(right)) => Some(Finding::Extra {
            right,
            thing: thing_of(two, right),
        }),
        (None, None) => None,
    });
    let mut found: Vec<Finding> = moved.into_iter().chain(others).collect();
    found.sort_by_key(Finding::place);
    found
}

/// Takes out of `differ` what is in both, only at another place of the order: the very same thing on either side.
fn moved_among(
    differ: &mut [(Option<usize>, Option<usize>)],
    is_the_same: impl Fn(usize, usize) -> bool,
) -> Vec<Finding> {
    let mut moved = Vec::new();
    for at in 0..differ.len() {
        let Some(left) = differ[at].0 else {
            continue;
        };
        let partner = differ
            .iter()
            .position(|(_, right)| right.is_some_and(|right| is_the_same(left, right)));
        if let Some(partner) = partner
            && let Some(right) = differ[partner].1.take()
        {
            differ[at].0 = None;
            moved.push(Finding::Moved { left, right });
        }
    }
    moved
}

/// The answers of both, each beside the one to the same question. Both lists stand in the order of those bytes.
fn answers_beside(group: usize, one: &Filled, two: &Filled) -> Vec<Pair> {
    let key = bytes_before(group, says_which(group));
    let (mut left, mut right) = (0, 0);
    let mut pairs = Vec::new();
    while left < one.things as usize || right < two.things as usize {
        let of_left =
            (left < one.things as usize).then(|| &bytes_of(group, &one.bytes, left)[..key]);
        let of_right =
            (right < two.things as usize).then(|| &bytes_of(group, &two.bytes, right)[..key]);
        let order = match (of_left, of_right) {
            (Some(one), Some(two)) => one.cmp(two),
            (Some(_), None) => Ordering::Less,
            (None, _) => Ordering::Greater,
        };
        match order {
            Ordering::Equal => pairs.push(Pair::Both(left, right)),
            Ordering::Less => pairs.push(Pair::OnlyLeft(left)),
            Ordering::Greater => pairs.push(Pair::OnlyRight(right)),
        }
        left += usize::from(order != Ordering::Greater);
        right += usize::from(order != Ordering::Less);
    }
    pairs
}

#[cfg(test)]
mod tests;
