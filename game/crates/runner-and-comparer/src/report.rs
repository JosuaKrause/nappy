//! A comparison in words.

use crate::bounds::apart;
use crate::compare::{Finding, First, Report, Tally};
use crate::groups::GROUPS;
use crate::step::bits;
use ports::fingerprint::Value;
use std::fmt;

impl fmt::Display for Report {
    fn fmt(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let (left, right) = self.steps;
        if self.is_the_same() {
            let groups: Vec<&str> = self
                .tallies
                .iter()
                .map(|tally| GROUPS[tally.group].name)
                .collect();
            writeln!(to, "The same in all {left} steps: {}.", groups.join(", "))?;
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
        self.tell_the_rest(to)
    }
}

impl Report {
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
                        "  One of the files has it as a fingerprint, which does not say what in it differs. Write both \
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

    /// How each group fared, those that say something alone.
    fn tell_the_rest(&self, to: &mut fmt::Formatter<'_>) -> fmt::Result {
        let compared = self.steps.0.min(self.steps.1);
        for tally in &self.tallies {
            let says_nothing = tally.differ == 0
                && tally.asked_by_one == 0
                && tally.gaps.iter().all(|gap| gap.values == 0);
            if says_nothing {
                continue;
            }
            write!(
                to,
                "{:?}: {} of {compared} steps differ",
                GROUPS[tally.group].name, tally.differ
            )?;
            if let Some(first) = tally.first {
                write!(to, ", the first is {first}")?;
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
            if tally.asked_by_one > 0 {
                write!(
                    to,
                    "; {} numbers of answers only one game asked for",
                    tally.asked_by_one
                )?;
            }
            writeln!(to)?;
            self.tell_gaps(tally, to)?;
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
