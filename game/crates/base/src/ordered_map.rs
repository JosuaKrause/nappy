//! A map and a set that keep the order things were put in, as Godot's `Dictionary` does.
//!
//! The old game walks its dictionaries and draws as it goes, so the order is part of what it plays. `HashMap` has none
//! and is banned. Where a key's own order is meant, a `BTreeMap` is right; everywhere else this is.

mod lines;

use lines::Lines;
use std::fmt;
use std::hash::Hash;
use std::ops::Index;

/// Keys in the order they were first put in. A key put in again keeps its place and takes the new value; a key taken
/// out leaves the others in their order, and comes last when it is put in again.
#[derive(Clone)]
pub struct OrderedMap<K: Hash + Eq, V> {
    entries: Lines<K, V>,
}

impl<K: Hash + Eq, V> OrderedMap<K, V> {
    pub fn new() -> Self {
        Self {
            entries: Lines::new(),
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
        if !self.has(&key) {
            return self.entries.add(key, made());
        }
        self.get_mut(&key).expect("it is there")
    }

    pub fn has(&self, key: &K) -> bool {
        self.entries.get(key).is_some()
    }

    /// Takes `key` out and leaves the rest in order: `Dictionary.erase()`.
    pub fn erase(&mut self, key: &K) -> Option<V> {
        self.entries.erase(key)
    }

    pub fn len(&self) -> usize {
        self.entries.len()
    }

    pub fn is_empty(&self) -> bool {
        self.len() == 0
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
        self.iter().map(|(key, _)| key)
    }

    pub fn values(&self) -> impl ExactSizeIterator<Item = &V> {
        self.iter().map(|(_, value)| value)
    }
}

impl<K: Hash + Eq, V> Default for OrderedMap<K, V> {
    fn default() -> Self {
        Self::new()
    }
}

impl<K: Hash + Eq, V> FromIterator<(K, V)> for OrderedMap<K, V> {
    fn from_iter<I: IntoIterator<Item = (K, V)>>(entries: I) -> Self {
        let mut map = Self::new();
        for (key, value) in entries {
            map.insert(key, value);
        }
        map
    }
}

/// The value under a key that has to be there; it stops the program where it is not.
impl<K: Hash + Eq, V> Index<&K> for OrderedMap<K, V> {
    type Output = V;
    fn index(&self, key: &K) -> &V {
        self.get(key).expect("the key has to be there")
    }
}

/// The same keys with the same values in the same order.
impl<K: Hash + Eq, V: PartialEq> PartialEq for OrderedMap<K, V> {
    fn eq(&self, other: &Self) -> bool {
        self.len() == other.len() && self.iter().eq(other.iter())
    }
}

impl<K: Hash + Eq + fmt::Debug, V: fmt::Debug> fmt::Debug for OrderedMap<K, V> {
    fn fmt(&self, out: &mut fmt::Formatter<'_>) -> fmt::Result {
        out.debug_map().entries(self.iter()).finish()
    }
}

/// Values in the order they were first put in: what the old code keeps as a dictionary of `true`.
#[derive(Clone)]
pub struct OrderedSet<T: Hash + Eq> {
    values: OrderedMap<T, ()>,
}

impl<T: Hash + Eq> OrderedSet<T> {
    pub fn new() -> Self {
        Self {
            values: OrderedMap::new(),
        }
    }

    /// Puts `value` in and says whether it was not there.
    pub fn insert(&mut self, value: T) -> bool {
        self.values.insert(value, ()).is_none()
    }

    pub fn has(&self, value: &T) -> bool {
        self.values.has(value)
    }

    /// Takes `value` out, leaves the rest in order, and says whether it was there.
    pub fn erase(&mut self, value: &T) -> bool {
        self.values.erase(value).is_some()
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
        self.values.keys()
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
            values: values.into_iter().map(|value| (value, ())).collect(),
        }
    }
}

/// The same values in the same order.
impl<T: Hash + Eq> PartialEq for OrderedSet<T> {
    fn eq(&self, other: &Self) -> bool {
        self.len() == other.len() && self.iter().eq(other.iter())
    }
}

impl<T: Hash + Eq + fmt::Debug> fmt::Debug for OrderedSet<T> {
    fn fmt(&self, out: &mut fmt::Formatter<'_>) -> fmt::Result {
        out.debug_set().entries(self.iter()).finish()
    }
}

#[cfg(test)]
mod tests;
