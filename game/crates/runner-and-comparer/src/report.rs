//! A comparison in words.

use crate::bounds::apart;
use crate::compare::{Finding, First, Lack, Report, Steps, Tally, Verdict};
use crate::groups::GROUPS;
use crate::owed::{SEAMS, of_group};
use crate::step::bits;
use ports::fingerprint::Value;
use std::fmt;

impl fmt::Display for Report {
    fn fmt(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let (left, right) = self.steps;
        match self.verdict() {
            Verdict::Same if self.is_within_bounds() => {
                writeln!(to, "The same within the bounds, in all {left} steps.")?;
            }
            Verdict::Same => writeln!(to, "The same in all {left} steps.")?,
            Verdict::NotProven => writeln!(
                to,
                "Not proven: nothing that was compared differs, and not everything was compared."
            )?,
            Verdict::Differs => {}
        }
        if self.verdict() != Verdict::Differs {
            self.tell_what_the_answer_leaves_out(to)?;
        }
        if let Some(first) = &self.first {
            self.tell_first(first, to)?;
        }
        if let Some(ended) = self.ended {
            let (short, long, last) = if ended.is_the_left {
                ("left", "right", right)
            } else {
                ("right", "left", left)
            };
            writeln!(
                to,
                "The {short} ends after step {}, and the {long} goes on for {} more.",
                ended.after,
                last - left.min(right)
            )?;
        }
        self.tell_the_lacks(to)?;
        self.tell_what_was_compared(to)
    }
}

impl fmt::Display for Steps {
    fn fmt(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(to, "in {} steps from step {} on", self.many, self.first)
    }
}

impl Report {
    /// Whether anything had other bits and was let pass.
    fn is_within_bounds(&self) -> bool {
        let mut gaps = self.tallies.iter().flat_map(|tally| &tally.gaps);
        gaps.any(|gap| gap.values > 0)
    }

    /// Under an answer that names no difference: for each seam, how many questions one game alone asked, which that answer
    /// says nothing of.
    fn tell_what_the_answer_leaves_out(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        for tally in &self.tallies {
            for (asked, seam) in tally.seams.iter().zip(&SEAMS) {
                let alone = asked.only_left + asked.only_right;
                if alone == 0 {
                    continue;
                }
                write!(
                    to,
                    "  Not in that answer, at {}: questions asked by one game alone {alone}, by both {}.",
                    seam.name, asked.both
                )?;
                if alone > asked.both {
                    write!(
                        to,
                        " So it proves little there: a person reads them before a part is called the old game's equal."
                    )?;
                }
                writeln!(to)?;
            }
        }
        Ok(())
    }

    /// What keeps the two from being the same though nothing differs. It is told beside a difference too.
    fn tell_the_lacks(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        for lack in self.lacks() {
            match lack {
                Lack::TheEnd(after) => writeln!(
                    to,
                    "  Not compared: the walk has {} steps, and both files end after step {after}.",
                    self.walk
                )?,
                Lack::AGroupIn { group, steps } => writeln!(
                    to,
                    "  Not compared: {:?} is empty in both {steps}, and has to have something there.",
                    GROUPS[group].name
                )?,
                Lack::AGroup(group) => writeln!(
                    to,
                    "  Not compared: {:?} is empty in both in every step, and this walk has something of it.",
                    GROUPS[group].name
                )?,
                Lack::NothingShared { seam, steps } => writeln!(
                    to,
                    "  Not compared: {}, a seam where the games asked {steps} and no question was asked by both.",
                    SEAMS[seam].name
                )?,
                Lack::ASeamIn { seam, steps } => writeln!(
                    to,
                    "  Not compared: {}, a seam where neither game asked anything {steps}, and somebody has to.",
                    SEAMS[seam].name
                )?,
                Lack::ASeam(seam) => writeln!(
                    to,
                    "  Not compared: {}, a seam where neither game asked anything in any step, and on this walk \
                     somebody has to.",
                    SEAMS[seam].name
                )?,
            }
        }
        Ok(())
    }

    fn tell_first(&self, first: &First, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let name = GROUPS[first.group].name;
        writeln!(
            to,
            "The first difference is in step {}, in {name:?}: the left has {} there and the right {}.",
            first.step, first.things.0, first.things.1
        )?;
        for finding in &first.findings {
            match finding {
                Finding::Changed {
                    left,
                    right,
                    values,
                } => {
                    writeln!(to, "  {}", self.both(name, *left, *right))?;
                    for (quantity, one, two) in values {
                        writeln!(
                            to,
                            "    {}: left {}, right {}{}",
                            GROUPS[first.group].quantities[*quantity].0,
                            self.value(*one),
                            self.value(*two),
                            how_far(*one, *two)
                        )?;
                    }
                }
                Finding::Missing { left, thing } => {
                    writeln!(to, "  {name}[{left}] of the left is missing in the right:")?;
                    writeln!(to, "    {}", self.thing(first.group, thing))?;
                }
                Finding::Extra { right, thing } => {
                    writeln!(
                        to,
                        "  {name}[{right}] of the right is extra, the left lacks it:"
                    )?;
                    writeln!(to, "    {}", self.thing(first.group, thing))?;
                }
                Finding::Moved { left, right } => writeln!(
                    to,
                    "  {name}[{left}] of the left stands in the right as {name}[{right}], in another order"
                )?,
                Finding::ByFingerprint => {
                    let from = first.step.saturating_sub(3);
                    writeln!(
                        to,
                        "  One of the files does not have it whole, so what in it differs is not said. Write both \
                         again with\n  --whole {from}-{} and compare them.",
                        first.step.saturating_add(2)
                    )?;
                }
            }
        }
        if first.more > 0 {
            writeln!(to, "  and {} more of them", first.more)?;
        }
        if !first.also.is_empty() {
            let also: Vec<&str> = first.also.iter().map(|group| GROUPS[*group].name).collect();
            writeln!(to, "  In this step differ too: {}.", also.join(", "))?;
        }
        for before in &first.before {
            let is_the_same =
                before
                    .left
                    .as_ref()
                    .zip(before.right.as_ref())
                    .is_some_and(|(one, two)| {
                        one.iter()
                            .zip(two)
                            .all(|(one, two)| bits(*one) == bits(*two))
                    });
            let say = |thing: &Option<Vec<Value>>| match thing {
                Some(thing) => self.thing(first.group, thing),
                None => "not said, or not there".to_string(),
            };
            if is_the_same {
                writeln!(to, "  step {}, both: {}", before.step, say(&before.left))?;
            } else {
                writeln!(to, "  step {}, left: {}", before.step, say(&before.left))?;
                writeln!(to, "  step {}, right: {}", before.step, say(&before.right))?;
            }
        }
        Ok(())
    }

    fn both(&self, name: &str, left: usize, right: usize) -> String {
        if left == right {
            format!("{name}[{left}]")
        } else {
            format!("{name}[{left}] of the left, {name}[{right}] of the right")
        }
    }

    /// How much of each group was compared and how it fared, every group by its name.
    fn tell_what_was_compared(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let compared = self.steps.0.min(self.steps.1);
        writeln!(to, "Compared, of the {} steps the walk has:", self.walk)?;
        for tally in &self.tallies {
            let things = if tally.seams.is_empty() {
                "things"
            } else {
                "questions both asked"
            };
            write!(
                to,
                "  {:?}: {} {things} in {} steps",
                GROUPS[tally.group].name, tally.things, tally.steps
            )?;
            if tally.things == 0 && tally.differ == 0 && tally.seams.is_empty() {
                write!(to, " (may be empty {})", of_group(tally.group).may_be_empty)?;
            }
            if let Some(first) = tally.first {
                write!(
                    to,
                    "; {} of {compared} steps differ, the first is {first}",
                    tally.differ
                )?;
            }
            if tally.counts_differ > 0 {
                write!(
                    to,
                    "; {} of them have not as many things",
                    tally.counts_differ
                )?;
            }
            if tally.by_fingerprint > 0 {
                write!(to, "; {} by the fingerprint alone", tally.by_fingerprint)?;
            }
            writeln!(to)?;
            self.tell_gaps(tally, to)?;
            self.tell_who_asked(tally, to)?;
        }
        let left_out: Vec<&str> = (0..GROUPS.len())
            .filter(|group| !self.tallies.iter().any(|tally| tally.group == *group))
            .map(|group| GROUPS[group].name)
            .collect();
        if !left_out.is_empty() {
            writeln!(to, "Left out, as asked for: {}.", left_out.join(", "))?;
        }
        for (row, (left, right)) in self.left_out.said() {
            writeln!(
                to,
                "Left out of \"events\", as asked for: {row}, {left} of the left and {right} of the right, each in every step \
                 that has it."
            )?;
        }
        if self.is_her_place_given {
            writeln!(
                to,
                "She and the camera were put where a recording has them: that \"given\", \"camera\" and her place, way, pace \
                 and stride\nin \"her\" are the same proves nothing."
            )?;
        }
        Ok(())
    }

    /// Who asked at each seam, and what one game alone asked.
    fn tell_who_asked(&self, tally: &Tally, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        for (asked, seam) in tally.seams.iter().zip(&SEAMS) {
            if asked.is_silent() {
                writeln!(
                    to,
                    "    {}: nobody asked (may be so {})",
                    seam.name, seam.may_be_empty
                )?;
            } else {
                writeln!(
                    to,
                    "    {}: {} by both in {} steps, {} by the left alone, {} by the right alone",
                    seam.name, asked.both, asked.steps, asked.only_left, asked.only_right
                )?;
            }
        }
        let Some(alone) = &tally.alone else {
            return Ok(());
        };
        writeln!(
            to,
            "    What one game alone asked is no difference and was compared with nothing. The first is in step {}.",
            alone.first
        )?;
        let Some(step) = alone.named_in else {
            return writeln!(
                to,
                "    Which it is stands in a step both have whole: --whole {0}-{0}",
                alone.first
            );
        };
        for (is_the_left, thing) in &alone.named {
            writeln!(
                to,
                "    step {step}, the {} alone: {}",
                if *is_the_left { "left" } else { "right" },
                self.thing(tally.group, thing)
            )?;
        }
        Ok(())
    }

    fn tell_gaps(&self, tally: &Tally, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        for (gap, (name, _)) in tally.gaps.iter().zip(GROUPS[tally.group].quantities) {
            if gap.values == 0 {
                continue;
            }
            write!(to, "    {name}: {} values with other bits", gap.values)?;
            if gap.largest > 0.0 {
                write!(to, ", at most {} apart, in step {}", gap.largest, gap.step)?;
            }
            writeln!(to)?;
        }
        Ok(())
    }

    fn thing(&self, group: usize, thing: &[Value]) -> String {
        let said: Vec<String> = GROUPS[group]
            .quantities
            .iter()
            .zip(thing)
            .map(|((name, _), value)| format!("{name} {}", self.plain(*value)))
            .collect();
        said.join(", ")
    }

    fn plain(&self, value: Value) -> String {
        match value {
            Value::F32(value) => value.to_string(),
            Value::F64(value) => value.to_string(),
            Value::I32(value) => value.to_string(),
            Value::U32(value) => value.to_string(),
            Value::U8(value) => value.to_string(),
            Value::Word(number) => match self.words.get(&number) {
                Some(text) => format!("{text:?}"),
                None => format!("the word {number}"),
            },
        }
    }

    /// A value as a number and as its bits.
    fn value(&self, value: Value) -> String {
        let bits = bits(value);
        let bits = match value {
            Value::F64(_) => format!("{bits:016x}"),
            Value::F32(_) | Value::I32(_) | Value::U32(_) | Value::Word(_) => format!("{bits:08x}"),
            Value::U8(_) => format!("{bits:08b}"),
        };
        format!("{} ({bits})", self.plain(value))
    }
}

/// How far two values are apart, in floats also in steps of the last digit they can hold.
fn how_far(one: Value, two: Value) -> String {
    let Some(apart) = apart(one, two) else {
        return String::new();
    };
    // Two floats of one sign stand as far apart as their bits do, read as whole numbers.
    let digits = match (one, two) {
        (Value::F32(a), Value::F32(b)) if a.is_sign_negative() == b.is_sign_negative() => {
            Some(u64::from(a.to_bits().abs_diff(b.to_bits())))
        }
        (Value::F64(a), Value::F64(b)) if a.is_sign_negative() == b.is_sign_negative() => {
            Some(a.to_bits().abs_diff(b.to_bits()))
        }
        _ => None,
    };
    match digits {
        // Beyond that it is a number nobody reads.
        Some(digits) if digits < 1_000_000 => {
            format!(", {apart} apart, {digits} of the last digit")
        }
        _ => format!(", {apart} apart"),
    }
}

#[cfg(test)]
mod tests;
