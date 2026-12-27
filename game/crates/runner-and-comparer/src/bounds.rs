//! How far each quantity may be off, for a comparison that is not to the bit.

use crate::fault::Fault;
use crate::groups::{GROUPS, group_named};
use crate::step::{as_number, bits};
use ports::fingerprint::{Value, Width};

/// A bound for each quantity that has one. **What has none is held to the bit**, so that a bound says all it lets pass.
#[derive(Clone, Debug, PartialEq)]
pub struct Bounds(Vec<Vec<Option<f64>>>);

impl Default for Bounds {
    /// Everything to the bit.
    fn default() -> Self {
        Self(
            GROUPS
                .iter()
                .map(|group| vec![None; group.quantities.len()])
                .collect(),
        )
    }
}

impl Bounds {
    /// Reads a list with a line for each bound: the group, the quantity and the most it may be off, a tab between. An
    /// empty line and one that begins with `#` say nothing.
    pub fn read(text: &str) -> Result<Self, Fault> {
        let mut bounds = Self::default();
        for (line, number) in text.lines().zip(1..) {
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            let wrong = |what: String| Fault::new(format!("line {number}: {what}"));
            let cells: Vec<&str> = line.split('\t').collect();
            let [group, quantity, most] = cells[..] else {
                return Err(wrong(format!(
                    "{line:?} is not a group, a quantity and a bound with tabs between"
                )));
            };
            let place = group_named(group).ok_or_else(|| wrong(format!("no group {group:?}")))?;
            let found = GROUPS[place]
                .quantities
                .iter()
                .position(|(name, _)| *name == quantity)
                .ok_or_else(|| wrong(format!("{group:?} has no quantity {quantity:?}")))?;
            if GROUPS[place].quantities[found].1 == Width::Word {
                return Err(wrong(format!(
                    "{quantity:?} of {group:?} is a word, and one word is not near another"
                )));
            }
            let most: f64 = most
                .parse()
                .ok()
                .filter(|most: &f64| most.is_finite() && *most >= 0.0)
                .ok_or_else(|| wrong(format!("{most:?} is no bound: it is a number from 0 on")))?;
            if bounds.0[place][found].replace(most).is_some() {
                return Err(wrong(format!("{quantity:?} of {group:?} has two bounds")));
            }
        }
        Ok(bounds)
    }

    /// Whether two values are the same as far as this list says.
    pub(crate) fn lets_pass(&self, group: usize, quantity: usize, one: Value, two: Value) -> bool {
        bits(one) == bits(two)
            || self.0[group][quantity]
                .zip(apart(one, two))
                .is_some_and(|(most, apart)| apart <= most)
    }
}

/// How far two values are apart; `None` where that is no number: two words, or two of which one is none or infinite.
pub(crate) fn apart(one: Value, two: Value) -> Option<f64> {
    let apart = (as_number(one)? - as_number(two)?).abs();
    apart.is_finite().then_some(apart)
}

#[cfg(test)]
mod tests;
