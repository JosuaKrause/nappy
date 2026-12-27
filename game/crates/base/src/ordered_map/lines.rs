//! What both the ordered map and the ordered set are made of: entries in one list, and a table that finds an entry's line.
//!
//! **A key taken out leaves an empty line behind**, so that taking one out costs the same however long the list is, and
//! the others keep their order. The empty lines go when the table is laid anew.

use std::hash::{Hash, Hasher};

/// Up to this many lines are looked through one by one, with no table.
const FEW: usize = 8;

/// Entries in the order they came in.
#[derive(Clone)]
pub(super) struct Lines<K, V> {
    /// `None` where an entry was taken out.
    entries: Vec<Option<(K, V)>>,
    /// How many of them are not empty.
    count: usize,
    /// Empty while there are few lines, else a power of two long and at least twice as long as the list. 0 where nobody
    /// is, else a line's number and one: looked for from the place a key's hash names, onward to the first 0.
    table: Vec<u32>,
}

impl<K: Hash + Eq, V> Lines<K, V> {
    pub fn new() -> Self {
        Self {
            entries: Vec::new(),
            count: 0,
            table: Vec::new(),
        }
    }

    pub fn len(&self) -> usize {
        self.count
    }

    pub fn clear(&mut self) {
        self.entries.clear();
        self.table.clear();
        self.count = 0;
    }

    /// The line `key` stands on.
    fn line_of(&self, key: &K) -> Option<usize> {
        let is_it = |entry: &Option<(K, V)>| entry.as_ref().is_some_and(|(other, _)| other == key);
        if self.table.is_empty() {
            return self.entries.iter().position(is_it);
        }
        let last = self.table.len() - 1;
        let mut at = place_in(self.table.len(), key);
        loop {
            // At most every second place is taken, so a 0 is met.
            let line = (self.table[at] as usize).checked_sub(1)?;
            if is_it(&self.entries[line]) {
                return Some(line);
            }
            at = (at + 1) & last;
        }
    }

    pub fn get(&self, key: &K) -> Option<&V> {
        if self.count == 0 {
            return None;
        }
        let line = self.line_of(key)?;
        self.entries[line].as_ref().map(|(_, value)| value)
    }

    pub fn get_mut(&mut self, key: &K) -> Option<&mut V> {
        let line = self.line_of(key)?;
        self.entries[line].as_mut().map(|(_, value)| value)
    }

    /// Puts `value` under `key`: where it stands, or last. Gives back what stood there.
    pub fn insert(&mut self, key: K, value: V) -> Option<V> {
        match self.get_mut(&key) {
            Some(there) => Some(std::mem::replace(there, value)),
            None => {
                self.add(key, value);
                None
            }
        }
    }

    /// Puts an entry last whose key is not there yet.
    pub fn add(&mut self, key: K, value: V) -> &mut V {
        let line = self.make_room();
        if !self.table.is_empty() {
            point_at(&mut self.table, &key, line);
        }
        self.count += 1;
        self.entries.push(Some((key, value)));
        let last = self.entries.last_mut().and_then(Option::as_mut);
        &mut last.expect("it was just put there").1
    }

    pub fn erase(&mut self, key: &K) -> Option<V> {
        let line = self.line_of(key)?;
        let (_, value) = self.entries[line].take()?;
        self.count -= 1;
        if self.count == 0 {
            self.clear();
        }
        Some(value)
    }

    /// Makes room for one line more and says which it will be. Where the table is full, the empty lines go and it is laid
    /// anew.
    fn make_room(&mut self) -> usize {
        let full = FEW.max(self.table.len() / 2);
        if self.entries.len() >= full {
            self.entries.retain(Option::is_some);
            self.table.clear();
            if self.count >= FEW {
                self.table.resize((self.count * 4).next_power_of_two(), 0);
                for (line, (key, _)) in self.entries.iter().flatten().enumerate() {
                    point_at(&mut self.table, key, line);
                }
            }
        }
        self.entries.len()
    }

    pub fn iter(&self) -> impl ExactSizeIterator<Item = (&K, &V)> {
        Counted {
            left: self.count,
            entries: self
                .entries
                .iter()
                .flatten()
                .map(|(key, value)| (key, value)),
        }
    }

    pub fn iter_mut(&mut self) -> impl ExactSizeIterator<Item = (&K, &mut V)> {
        let entries = self.entries.iter_mut().flatten();
        Counted {
            left: self.count,
            entries: entries.map(|(key, value)| (&*key, value)),
        }
    }
}

/// Writes into the first free place from the one its hash names that `key` stands on `line`.
fn point_at<K: Hash>(table: &mut [u32], key: &K, line: usize) {
    let last = table.len() - 1;
    let mut at = place_in(table.len(), key);
    while table[at] != 0 {
        at = (at + 1) & last;
    }
    table[at] = u32::try_from(line + 1).expect("no list of the game is that long");
}

/// Where in a table of `long` places, a power of two above 1, the search for `key` begins.
fn place_in<K: Hash>(long: usize, key: &K) -> usize {
    let mut mixed = Mixed(0);
    key.hash(&mut mixed);
    // The upper bits, which all of the key has a part in.
    (mixed.finish() >> (64 - long.trailing_zeros())) as usize
}

/// **The hash of a key, the same in every run.** It decides how soon a key is found and nothing else, the order least of
/// all, so it is a quick one: a turn and a product for each number of the key.
struct Mixed(u64);

impl Mixed {
    fn mix(&mut self, number: u64) {
        // An odd number with no pattern in its bits: 2^64 by the golden ratio.
        self.0 = (self.0.rotate_left(29) ^ number).wrapping_mul(0x9e37_79b9_7f4a_7c15);
    }
}

impl Hasher for Mixed {
    fn finish(&self) -> u64 {
        self.0
    }
    fn write(&mut self, bytes: &[u8]) {
        for part in bytes.chunks(8) {
            let mut eight = [0; 8];
            eight[..part.len()].copy_from_slice(part);
            self.mix(u64::from_le_bytes(eight));
        }
    }
    fn write_u8(&mut self, number: u8) {
        self.mix(u64::from(number));
    }
    fn write_u32(&mut self, number: u32) {
        self.mix(u64::from(number));
    }
    fn write_u64(&mut self, number: u64) {
        self.mix(number);
    }
    fn write_usize(&mut self, number: usize) {
        self.mix(number as u64);
    }
}

/// Entries of which it is known how many are to come.
struct Counted<I> {
    left: usize,
    entries: I,
}

impl<I: Iterator> Iterator for Counted<I> {
    type Item = I::Item;
    fn next(&mut self) -> Option<I::Item> {
        let next = self.entries.next()?;
        self.left -= 1;
        Some(next)
    }
    fn size_hint(&self) -> (usize, Option<usize>) {
        (self.left, Some(self.left))
    }
}

impl<I: Iterator> ExactSizeIterator for Counted<I> {}

#[cfg(test)]
mod tests;
