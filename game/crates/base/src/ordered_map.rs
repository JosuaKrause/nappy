//! A map and a set that keep the order things were put in, as Godot's `Dictionary` does.
//!
//! The old game walks its dictionaries and draws as it goes, so the order is part of what it plays. `HashMap` has none
//! and is banned. Where a key's own order is meant, a `BTreeMap` is right; everywhere else this is.

use std::hash::Hash;
use std::ops::Index;

/// Keys in the order they were first put in. A key put in again keeps its place and takes the new value; a key taken
/// out leaves the others in their order, and comes last when it is put in again.
#[derive(Clone, Debug)]
pub struct OrderedMap<K: Hash + Eq, V> {
    entries: indexmap::IndexMap<K, V>,
}

impl<K: Hash + Eq, V> OrderedMap<K, V> {
    pub fn new() -> Self {
        Self {
            entries: indexmap::IndexMap::new(),
        }
    }

    /// Puts `value` under `key` and gives back what stood there.
    pub fn insert(&mut self, key: K, value: V) -> Option<V> {
        self.entries.insert(key, value)
    }

    pub fn get(&self, key: &K) -> Option<&V> {
        self.entries.get(key)
    }

    pub fn get_mut(&mut self, key: &K) -> Option<&mut V> {
        self.entries.get_mut(key)
    }

    /// What stands under `key`, put there by `made` first where nothing does: `Dictionary.get_or_add()`.
    pub fn get_or_insert_with(&mut self, key: K, made: impl FnOnce() -> V) -> &mut V {
        self.entries.entry(key).or_insert_with(made)
    }

    pub fn has(&self, key: &K) -> bool {
        self.entries.contains_key(key)
    }

    /// Takes `key` out and leaves the rest in order: `Dictionary.erase()`. It costs as much as the map is long.
    pub fn erase(&mut self, key: &K) -> Option<V> {
        self.entries.shift_remove(key)
    }

    pub fn len(&self) -> usize {
        self.entries.len()
    }

    pub fn is_empty(&self) -> bool {
        self.entries.is_empty()
    }

    pub fn clear(&mut self) {
        self.entries.clear();
    }

    pub fn iter(&self) -> impl ExactSizeIterator<Item = (&K, &V)> {
        self.entries.iter()
    }

    pub fn iter_mut(&mut self) -> impl ExactSizeIterator<Item = (&K, &mut V)> {
        self.entries.iter_mut()
    }

    pub fn keys(&self) -> impl ExactSizeIterator<Item = &K> {
        self.entries.keys()
    }

    pub fn values(&self) -> impl ExactSizeIterator<Item = &V> {
        self.entries.values()
    }
}

impl<K: Hash + Eq, V> Default for OrderedMap<K, V> {
    fn default() -> Self {
        Self::new()
    }
}

impl<K: Hash + Eq, V> FromIterator<(K, V)> for OrderedMap<K, V> {
    fn from_iter<I: IntoIterator<Item = (K, V)>>(entries: I) -> Self {
        Self {
            entries: entries.into_iter().collect(),
        }
    }
}

/// The value under a key that has to be there; it stops the program where it is not.
impl<K: Hash + Eq, V> Index<&K> for OrderedMap<K, V> {
    type Output = V;
    fn index(&self, key: &K) -> &V {
        &self.entries[key]
    }
}

/// The same keys with the same values in the same order.
impl<K: Hash + Eq, V: PartialEq> PartialEq for OrderedMap<K, V> {
    fn eq(&self, other: &Self) -> bool {
        self.len() == other.len() && self.iter().eq(other.iter())
    }
}

/// Values in the order they were first put in: what the old code keeps as a dictionary of `true`.
#[derive(Clone, Debug)]
pub struct OrderedSet<T: Hash + Eq> {
    values: indexmap::IndexSet<T>,
}

impl<T: Hash + Eq> OrderedSet<T> {
    pub fn new() -> Self {
        Self {
            values: indexmap::IndexSet::new(),
        }
    }

    /// Puts `value` in and says whether it was not there.
    pub fn insert(&mut self, value: T) -> bool {
        self.values.insert(value)
    }

    pub fn has(&self, value: &T) -> bool {
        self.values.contains(value)
    }

    /// Takes `value` out, leaves the rest in order, and says whether it was there.
    pub fn erase(&mut self, value: &T) -> bool {
        self.values.shift_remove(value)
    }

    pub fn len(&self) -> usize {
        self.values.len()
    }

    pub fn is_empty(&self) -> bool {
        self.values.is_empty()
    }

    pub fn clear(&mut self) {
        self.values.clear();
    }

    pub fn iter(&self) -> impl ExactSizeIterator<Item = &T> {
        self.values.iter()
    }
}

impl<T: Hash + Eq> Default for OrderedSet<T> {
    fn default() -> Self {
        Self::new()
    }
}

impl<T: Hash + Eq> FromIterator<T> for OrderedSet<T> {
    fn from_iter<I: IntoIterator<Item = T>>(values: I) -> Self {
        Self {
            values: values.into_iter().collect(),
        }
    }
}

/// The same values in the same order.
impl<T: Hash + Eq> PartialEq for OrderedSet<T> {
    fn eq(&self, other: &Self) -> bool {
        self.len() == other.len() && self.iter().eq(other.iter())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn keys(map: &OrderedMap<&'static str, i64>) -> Vec<&'static str> {
        map.keys().copied().collect()
    }

    #[test]
    fn a_key_keeps_its_place_until_it_is_taken_out() {
        let mut map: OrderedMap<_, _> = [("north", 1), ("east", 2), ("south", 3)]
            .into_iter()
            .collect();
        map.insert("north", 4);
        assert_eq!(keys(&map), ["north", "east", "south"]);
        map.erase(&"north");
        assert_eq!(keys(&map), ["east", "south"]);
        map.insert("north", 5);
        assert_eq!(keys(&map), ["east", "south", "north"]);
    }
}
