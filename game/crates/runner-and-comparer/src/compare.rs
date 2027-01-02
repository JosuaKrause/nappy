//! Lays two recorded walks beside each other, step by step: where they first differ, and how far they differ after.

use crate::answers::{Told, WHICH_QUESTION, beside, prints, questions, which_line};
use crate::bounds::{Bounds, apart};
use crate::fault::Fault;
use crate::groups::{ANSWERS_NAME, GROUPS, bytes_before, says_which};
use crate::head::MovedBy;
use crate::left_out::LeftOut;
use crate::owed::{SEAMS, Says, of_group};
use crate::pairing::{Pair, pair_up};
use crate::reader::WalkReader;
use crate::step::{Filled, Kept, Step, bits, bytes_of, thing_of, value_in};
use ports::fingerprint::Value;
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
    /// The events that are left out of theirs, by the name of their row.
    pub left_out: Vec<String>,
}

/// What came out.
#[derive(Clone, Debug, PartialEq)]
pub struct Report {
    /// How many steps the walk has, as both heads say.
    pub walk: u32,
    /// How many steps each file has.
    pub steps: (u32, u32),
    pub first: Option<First>,
    /// The file that ends first, where one does.
    pub ended: Option<Ended>,
    /// One for each group that was compared.
    pub tallies: Vec<Tally>,
    pub is_day_one: bool,
    /// An event is live in a step of the walk, or one of the files does not say.
    pub has_an_event: bool,
    /// In one of the two she and the camera were put where a recording had them.
    pub is_her_place_given: bool,
    /// The events that were left out, as asked for, and how many.
    pub left_out: LeftOut,
    /// The texts of the words that are told of.
    pub words: BTreeMap<u32, String>,
}

/// What a comparison comes to.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Verdict {
    /// Everything that was to be compared was, and nothing differs.
    Same,
    Differs,
    /// Nothing differs, and something was not compared ([`Report::lacks`]).
    NotProven,
}

/// Some of the steps: the first of them, and how many there are.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Steps {
    pub first: u32,
    pub many: u32,
}

impl Steps {
    /// Counts one step more.
    fn add(some: &mut Option<Self>, step: u32) {
        some.get_or_insert(Self {
            first: step,
            many: 0,
        })
        .many += 1;
    }
}

/// What was to be compared and was not. Where something may be missing is in `owed.rs`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Lack {
    /// Both files end before the walk does, after this step.
    TheEnd(u32),
    /// Neither says anything of a group in steps that have something of it.
    AGroupIn { group: usize, steps: Steps },
    /// Neither says anything of a group in any step, and the walk has something of it.
    AGroup(usize),
    /// Something was asked at a seam in these steps, and no question by both: one game asked nothing, or each something
    /// else.
    NothingShared { seam: usize, steps: Steps },
    /// Neither asked anything at a seam in steps in which something is asked there.
    ASeamIn { seam: usize, steps: Steps },
    /// Neither asked anything at a seam in any step, and on this walk something is asked there.
    ASeam(usize),
}

impl Report {
    pub fn verdict(&self) -> Verdict {
        if self.first.is_some() || self.ended.is_some() {
            Verdict::Differs
        } else if self.lacks().is_empty() {
            Verdict::Same
        } else {
            Verdict::NotProven
        }
    }

    /// Everything that keeps two walks in which nothing differs from being the same.
    pub fn lacks(&self) -> Vec<Lack> {
        let mut lacks = Vec::new();
        let last = self.steps.0.min(self.steps.1);
        if self.ended.is_none() && last < self.walk {
            lacks.push(Lack::TheEnd(last));
        }
        for tally in &self.tallies {
            let group = tally.group;
            if let Some(steps) = tally.lacks_in {
                lacks.push(Lack::AGroupIn { group, steps });
            } else if tally.seams.is_empty()
                && tally.steps == 0
                && tally.differ == 0
                && of_group(group).is_owed_in_a_walk(self.is_day_one, self.has_an_event)
            {
                lacks.push(Lack::AGroup(group));
            }
            for (seam, asked) in tally.seams.iter().enumerate() {
                if let Some(steps) = asked.unshared {
                    lacks.push(Lack::NothingShared { seam, steps });
                }
                if let Some(steps) = asked.lacks_in {
                    lacks.push(Lack::ASeamIn { seam, steps });
                } else if asked.is_silent()
                    && SEAMS[seam].is_owed_in_a_walk(self.is_day_one, self.has_an_event)
                {
                    lacks.push(Lack::ASeam(seam));
                }
            }
        }
        lacks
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
    /// How many things the group has in each; of the answers, how many questions.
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
    /// The group is not whole in one of the files at least, so what in it differs they do not say.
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
    /// How many things of the one were laid beside one of the other, the answers by their questions, and in how many
    /// steps there was any.
    pub things: u64,
    pub steps: u32,
    /// The steps in which neither has a thing and there has to be one.
    pub lacks_in: Option<Steps>,
    /// How many steps differ, and the first that does.
    pub differ: u32,
    pub first: Option<u32>,
    /// In how many of them the number of things is not the same.
    pub counts_differ: u32,
    /// In how many of them the fingerprints alone say so.
    pub by_fingerprint: u32,
    /// Who asked at each seam, of the answers; empty for every other group.
    pub seams: Vec<AskedAt>,
    /// The questions one game alone asked, where there are any. They are no difference, and nothing was compared of them.
    pub alone: Option<Alone>,
    /// For each quantity, over every thing that stands at the same place of a whole group with as many things.
    pub gaps: Vec<Gap>,
}

/// How many questions were asked at a seam, each counted in every step that asks it.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct AskedAt {
    pub both: u64,
    pub only_left: u64,
    pub only_right: u64,
    /// In how many steps one was asked by both.
    pub steps: u32,
    /// The steps in which something was asked, and nothing by both.
    pub unshared: Option<Steps>,
    /// The steps in which nobody asked and somebody has to.
    pub lacks_in: Option<Steps>,
}

impl AskedAt {
    /// Whether neither game asked anything there in the whole walk.
    pub fn is_silent(&self) -> bool {
        self.both + self.only_left + self.only_right == 0
    }

    /// Counts a step in which it was asked as often as it is now, and `before` as often as it was.
    fn end_the_step(&mut self, before: Self, step: u32, is_owed: bool) {
        if self.both > before.both {
            self.steps += 1;
        } else if (self.only_left, self.only_right) != (before.only_left, before.only_right) {
            Steps::add(&mut self.unshared, step);
        } else if is_owed {
            Steps::add(&mut self.lacks_in, step);
        }
    }
}

/// The questions that one game alone asked.
#[derive(Clone, Debug, PartialEq)]
pub struct Alone {
    /// The first step that has one.
    pub first: u32,
    /// Those of the first step that both files have whole, no more than are read by a person: whether the left asked it,
    /// and the first line of its answer.
    pub named: Vec<(bool, Vec<Value>)>,
    /// The step of `named`.
    pub named_in: Option<u32>,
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
    let mut ended = None;
    // The last steps, the newest behind; the one that is read next takes the room of the oldest.
    // One before it is always held, for what came up since.
    let mut held: VecDeque<(Step, Step)> = vec![Default::default(); asked.before.max(1) + 1].into();
    let mut held_steps = 0;
    let mut has_an_event = false;
    let mut left_out = LeftOut::of(&asked.left_out);
    loop {
        let mut now = held.pop_front().unwrap_or_default();
        let last = left.steps();
        let goes_on = (left.next(&mut now.0)?, right.next(&mut now.1)?);
        match goes_on {
            (true, true) => {}
            (false, false) => break,
            (is_left_there, _) => {
                ended = Some(Ended {
                    is_the_left: !is_left_there,
                    after: last,
                });
                // To their ends, since only there a file says that it is whole.
                while left.next(&mut now.0)? {}
                while right.next(&mut now.1)? {}
                break;
            }
        }
        let before = held.back().filter(|_| held_steps > 0);
        let says = Says::of(&now, before, left.head().day, left.head().steps);
        has_an_event |= says.has_an_event;
        left_out.take_out(&mut now);
        let mut differ = Vec::new();
        for tally in &mut tallies {
            if !tally.judge(&now.0, &now.1, says, &asked.bounds)? {
                differ.push(tally.group);
            }
        }
        held.push_back(now);
        if let (None, Some((group, also))) = (&first, differ.split_first()) {
            let from = held.len() - 1 - held_steps.min(asked.before);
            first = Some(First::of(held.range(from..), *group, also, &asked.bounds));
        }
        held_steps += 1;
    }
    for (number, one) in left.words() {
        if let Some(two) = right.word(*number)
            && one != two
        {
            return Err(Fault::new(format!(
                "the word {number} is {one:?} in the left and {two:?} in the right, so what one of them says is taken for \
                 the other"
            )));
        }
    }
    let told = first.iter().flat_map(First::words).chain(
        tallies
            .iter()
            .flat_map(|tally| &tally.alone)
            .flat_map(Alone::words),
    );
    let words = told
        .filter_map(|number| {
            let text = left.word(number).or_else(|| right.word(number))?;
            Some((number, text.to_string()))
        })
        .collect();
    Ok(Report {
        walk: left.head().steps,
        steps: (left.steps(), right.steps()),
        first,
        ended,
        tallies,
        is_day_one: left.head().day == 1,
        has_an_event,
        is_her_place_given: [left.head(), right.head()]
            .iter()
            .any(|head| head.moved_by == MovedBy::Places),
        left_out,
        words,
    })
}

impl Tally {
    fn of(group: usize) -> Self {
        Self {
            group,
            things: 0,
            steps: 0,
            lacks_in: None,
            differ: 0,
            first: None,
            counts_differ: 0,
            by_fingerprint: 0,
            seams: if GROUPS[group].name == ANSWERS_NAME {
                vec![AskedAt::default(); SEAMS.len()]
            } else {
                Vec::new()
            },
            alone: None,
            gaps: vec![Gap::default(); GROUPS[group].quantities.len()],
        }
    }

    /// Whether the group is the same in both, counted on. `says` is what the step says of itself, by which something of the
    /// group or at a seam has to be there or not.
    fn judge(
        &mut self,
        left: &Step,
        right: &Step,
        says: Says,
        bounds: &Bounds,
    ) -> Result<bool, Fault> {
        let (one, two) = (&left.groups[self.group], &right.groups[self.group]);
        let name = GROUPS[self.group].name;
        for (filled, side) in [(one, "left"), (two, "right")] {
            if filled.kept == Kept::Unsaid {
                return Err(Fault::new(format!(
                    "the {side} does not say {name:?} in step {step}: leave it out with --without {name:?}",
                    step = left.number
                )));
            }
        }
        let is_whole = one.kept == Kept::Whole && two.kept == Kept::Whole;
        let compared_before = self.things;
        let asked_before = self.seams.clone();
        let is_the_same = if name == ANSWERS_NAME {
            if is_whole {
                self.judge_questions(one, two, bounds, left.number)
            } else {
                self.judge_prints(one, two, left.number)
            }
        } else {
            self.things += u64::from(one.things.min(two.things));
            if is_whole {
                self.judge_whole(one, two, bounds, left.number)
            } else {
                one.things == two.things && one.fingerprint() == two.fingerprint()
            }
        };
        if self.things > compared_before {
            self.steps += 1;
        }
        if name == ANSWERS_NAME {
            for ((asked, before), seam) in self.seams.iter_mut().zip(asked_before).zip(&SEAMS) {
                asked.end_the_step(before, left.number, seam.is_owed_in(says));
            }
        } else if one.things == 0 && two.things == 0 && of_group(self.group).is_owed_in(says) {
            Steps::add(&mut self.lacks_in, left.number);
        }
        if !is_the_same {
            self.differ += 1;
            self.first = self.first.or(Some(left.number));
            self.by_fingerprint += u32::from(!is_whole);
            // How many numbers the answers have hangs on who asked what, which is no difference.
            if one.things != two.things && name != ANSWERS_NAME {
                self.counts_differ += 1;
            }
        }
        Ok(is_the_same)
    }

    fn judge_whole(&mut self, one: &Filled, two: &Filled, bounds: &Bounds, step: u32) -> bool {
        if one.things != two.things {
            return false;
        }
        if one.bytes == two.bytes {
            return true;
        }
        let mut is_the_same = true;
        for thing in 0..one.things as usize {
            is_the_same &= self.judge_thing(one, two, (thing, thing), bounds, step);
        }
        is_the_same
    }

    /// The answers of two whole steps, question by question.
    fn judge_questions(&mut self, one: &Filled, two: &Filled, bounds: &Bounds, step: u32) -> bool {
        let (left, right) = (questions(&one.bytes), questions(&two.bytes));
        let mut is_the_same = true;
        let mut alone = Vec::new();
        for pair in beside(&left, &right, |one, two| one.question().cmp(two.question())) {
            match pair {
                Pair::Both(at, other) => {
                    let (at, other) = (left[at], right[other]);
                    self.ask(at.question()[0], pair, step);
                    for line in lines_beside(at, other) {
                        is_the_same &= match line {
                            Pair::Both(at, other) => {
                                self.judge_thing(one, two, (at, other), bounds, step)
                            }
                            Pair::OnlyLeft(_) | Pair::OnlyRight(_) => false,
                        };
                    }
                }
                Pair::OnlyLeft(at) => {
                    self.ask(left[at].question()[0], pair, step);
                    alone.push((true, thing_of(self.group, one, left[at].from)));
                }
                Pair::OnlyRight(at) => {
                    self.ask(right[at].question()[0], pair, step);
                    alone.push((false, thing_of(self.group, two, right[at].from)));
                }
            }
        }
        if let Some(all) = &mut self.alone
            && all.named_in.is_none()
            && !alone.is_empty()
        {
            alone.truncate(TOLD);
            (all.named, all.named_in) = (alone, Some(step));
        }
        is_the_same
    }

    /// The same by the prints, one of the two not being whole.
    fn judge_prints(&mut self, one: &Filled, two: &Filled, step: u32) -> bool {
        let (left, right) = (prints(one), prints(two));
        let mut is_the_same = true;
        for pair in beside(&left, &right, |one, two| {
            one[..WHICH_QUESTION].cmp(&two[..WHICH_QUESTION])
        }) {
            match pair {
                Pair::Both(at, other) => {
                    is_the_same &= left[at] == right[other];
                    self.ask(left[at][0], pair, step);
                }
                Pair::OnlyLeft(at) => self.ask(left[at][0], pair, step),
                Pair::OnlyRight(at) => self.ask(right[at][0], pair, step),
            }
        }
        is_the_same
    }

    /// Counts a question by who asked it.
    fn ask(&mut self, seam: u8, pair: Pair, step: u32) {
        let seam = &mut self.seams[usize::from(seam)];
        match pair {
            Pair::Both(..) => {
                seam.both += 1;
                self.things += 1;
                return;
            }
            Pair::OnlyLeft(_) => seam.only_left += 1,
            Pair::OnlyRight(_) => seam.only_right += 1,
        }
        self.alone.get_or_insert(Alone {
            first: step,
            named: Vec::new(),
            named_in: None,
        });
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
        let is_answers = GROUPS[group].name == ANSWERS_NAME;
        let before = match (which, findings.first()) {
            // An answer is found again by its question, everything else by its place.
            ((Some(at), _), Some(finding)) if is_answers => {
                let has_it = if matches!(finding, Finding::Extra { .. }) {
                    two
                } else {
                    one
                };
                let line = which_answer(group, has_it, at);
                steps
                    .iter()
                    .map(|(left, right)| Before {
                        step: left.number,
                        left: answer_of(group, left, line),
                        right: answer_of(group, right, line),
                    })
                    .collect()
            }
            ((Some(at), Some(other)), _) => steps
                .iter()
                .map(|(left, right)| Before {
                    step: left.number,
                    left: left.thing_of(group, at),
                    right: right.thing_of(group, other),
                })
                .collect(),
            _ => Vec::new(),
        };
        let more = findings.len().saturating_sub(TOLD);
        findings.truncate(TOLD);
        Self {
            step: left.number,
            group,
            things: if is_answers {
                (prints(one).len() as u32, prints(two).len() as u32)
            } else {
                (one.things, two.things)
            },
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
        words_among(values)
    }
}

impl Alone {
    /// The number of every word it tells of.
    fn words(&self) -> Vec<u32> {
        words_among(self.named.iter().flat_map(|(_, thing)| thing).copied())
    }
}

fn words_among(values: impl IntoIterator<Item = Value>) -> Vec<u32> {
    values
        .into_iter()
        .filter_map(|value| match value {
            Value::Word(number) => Some(number),
            _ => None,
        })
        .collect()
}

/// Which line of which question stands at a place among the answers.
fn which_answer(group: usize, answers: &Filled, at: usize) -> &[u8] {
    &bytes_of(group, &answers.bytes, at)[..bytes_before(group, says_which(group))]
}

/// What a step has at a line of a question, `None` where it is not whole or nobody asked.
fn answer_of(group: usize, step: &Step, line: &[u8]) -> Option<Vec<Value>> {
    let answers = &step.groups[group];
    let lines = if answers.kept == Kept::Whole {
        answers.things as usize
    } else {
        0
    };
    (0..lines)
        .find(|at| which_answer(group, answers, *at) == line)
        .map(|at| thing_of(group, answers, at))
}

/// Every thing that differs between two whole groups.
fn findings(group: usize, one: &Filled, two: &Filled, bounds: &Bounds) -> Vec<Finding> {
    let quantities = GROUPS[group].quantities.len();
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
        answers_beside(one, two)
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
            thing: thing_of(group, one, left),
        }),
        (None, Some(right)) => Some(Finding::Extra {
            right,
            thing: thing_of(group, two, right),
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

/// The lines of the questions that both asked, each beside the same line of the other. What one alone asked is left out.
fn answers_beside(one: &Filled, two: &Filled) -> Vec<Pair> {
    let (left, right) = (questions(&one.bytes), questions(&two.bytes));
    beside(&left, &right, |one, two| one.question().cmp(two.question()))
        .into_iter()
        .flat_map(|pair| match pair {
            Pair::Both(at, other) => lines_beside(left[at], right[other]),
            Pair::OnlyLeft(_) | Pair::OnlyRight(_) => Vec::new(),
        })
        .collect()
}

/// The lines of one question in both, by their places in the group.
fn lines_beside(left: Told<'_>, right: Told<'_>) -> Vec<Pair> {
    beside(left.lines, right.lines, |one, two| {
        which_line(one).cmp(which_line(two))
    })
    .into_iter()
    .map(|pair| match pair {
        Pair::Both(one, two) => Pair::Both(left.from + one, right.from + two),
        Pair::OnlyLeft(one) => Pair::OnlyLeft(left.from + one),
        Pair::OnlyRight(two) => Pair::OnlyRight(right.from + two),
    })
    .collect()
}

#[cfg(test)]
mod tests;
