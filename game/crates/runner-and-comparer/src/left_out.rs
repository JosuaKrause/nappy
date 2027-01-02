//! Events that a comparison leaves out by the name of their row: where the new game moves one on purpose, so that every other
//! event is still held to the bit. Which they are is said by whoever asks, and how many it were by the report.

use crate::groups::place_of;
use crate::step::{Filled, Kept, Step, bytes_of, value_in};
use base::hash::hash_text;
use ports::fingerprint::Value;

/// The rows of events that are left out, with how many of each were.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct LeftOut(Vec<Row>);

#[derive(Clone, Debug, PartialEq, Eq)]
struct Row {
    name: String,
    /// The number the name has as a word of a file.
    word: u32,
    /// How many of it were taken out of the left and of the right, each counted in every step that has it.
    taken: (u64, u64),
}

impl LeftOut {
    /// Nothing is taken out yet.
    pub(crate) fn of(rows: &[String]) -> Self {
        let row = |name: &String| Row {
            name: name.clone(),
            word: u32::try_from(hash_text(name)).expect("a hash has 32 bits"),
            taken: (0, 0),
        };
        Self(rows.iter().map(row).collect())
    }

    /// The name of each row, and how many of it were taken out of the left and of the right.
    pub(crate) fn said(&self) -> impl Iterator<Item = (&str, (u64, u64))> {
        self.0.iter().map(|row| (row.name.as_str(), row.taken))
    }

    /// Takes them out of the events of both, where those are whole. **A fingerprint stays as it was made**: it is the same
    /// as the other side's only where it was made without them.
    pub(crate) fn take_out(&mut self, (left, right): &mut (Step, Step)) {
        let events = place_of("events");
        for row in &mut self.0 {
            row.taken.0 += take(row.word, events, &mut left.groups[events]);
            row.taken.1 += take(row.word, events, &mut right.groups[events]);
        }
    }
}

/// How many things of a whole group begin with this word, all of which are gone from it.
fn take(word: u32, group: usize, from: &mut Filled) -> u64 {
    if from.kept != Kept::Whole {
        return 0;
    }
    let things = from.things as usize;
    let others: Vec<usize> = (0..things)
        .filter(|at| value_in(group, bytes_of(group, &from.bytes, *at), 0) != Value::Word(word))
        .collect();
    if others.len() == things {
        return 0;
    }
    from.bytes = others
        .iter()
        .flat_map(|at| bytes_of(group, &from.bytes, *at).to_vec())
        .collect();
    let gone = things - others.len();
    from.things -= u32::try_from(gone).expect("no more than there were");
    gone as u64
}
