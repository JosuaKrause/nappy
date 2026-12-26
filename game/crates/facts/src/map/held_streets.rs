//! Why a street is kept from the crowd today.
//!
//! Replaces `src/city/held_streets.gd`.

use crate::below::*;

/// Why a segment is held.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum HeldFor {
    /// A road closure's segment.
    Closure,
    /// A region wall's segment: shut outright.
    Wall,
    /// A region door's segment: a crossing the day keeps open, a car queues for its gate.
    Door,
    /// A street bordering the home block: held for the catalogue only, shut to the crowd only where a closure, a
    /// wall or a hard seal also stands on it.
    Home,
    /// A hard seal's segment.
    Seal,
    /// A hard seal's segment that the seal shuts by its noise and not by its bodies
    /// (`EventDef.shuts_a_street_by_its_noise()`), beside `SEAL`: the ground she could walk past it on is free, and
    /// the noise over it is what shuts the street to her.
    Noise,
}

/// Which street segments are held today, and why, worked out once when the day is dawned and asked by everyone
/// after: the catalogue's siting (`CityMap.is_held_at()`), the crowd's lanes (`LaneMover`), the crowd's pockets
/// (`CrowdPockets`).
///
/// A reason is a bit, so a segment's record is the mask of the reasons it was held for. A segment held for several
/// reasons answers every one of them.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct HeldStreets {
    /// Segment key (`StreetNetwork.Segment.key()`) -> the mask of the `Why`s it is held for.
    reasons: OrderedMap<StreetId, i64>,
}

impl HeldFor {
    /// The bit of the reason in a segment's record: the old `HeldStreets.Why`, which the files of the ground today
    /// hold as they are.
    const fn bit(self) -> i64 {
        match self {
            Self::Closure => 1,
            Self::Wall => 2,
            Self::Door => 4,
            Self::Home => 8,
            Self::Seal => 16,
            Self::Noise => 32,
        }
    }
}

impl HeldStreets {
    /// Holds the segment `key` for `why`, beside whatever it is already held for.
    pub fn hold(&mut self, key: StreetId, why: HeldFor) {
        *self.reasons.get_or_insert_with(key, || 0) |= why.bit();
    }

    /// Forgets every hold.
    pub fn clear(&mut self) {
        self.reasons.clear();
    }

    /// Whether the segment `key` is held for any reason.
    pub fn has(&self, key: StreetId) -> bool {
        self.reasons.has(&key)
    }

    /// Whether the segment `key` is held for `why` (among others, perhaps).
    pub fn is_for(&self, key: StreetId, why: HeldFor) -> bool {
        self.reasons.get(&key).copied().unwrap_or(0) & why.bit() != 0
    }

    /// Whether a body stands across the held segment `key`: it is held for a closure, a region wall or a hard seal,
    /// whatever else it is held for. A wall on a street bordering the home block is held for the home block too,
    /// and its body still stands across the street.
    pub fn has_a_body_across(&self, key: StreetId) -> bool {
        self.is_for(key, HeldFor::Closure)
            || self.is_for(key, HeldFor::Wall)
            || self.is_for(key, HeldFor::Seal)
    }

    /// Whether a hard seal shuts the segment `key` by its noise, the ground beside its bodies being free
    /// (`Why.NOISE`).
    pub fn is_shut_by_noise(&self, key: StreetId) -> bool {
        self.is_for(key, HeldFor::Noise)
    }

    /// Whether the crowd may cross the held segment `key` anyway: it is a region door or borders the home block,
    /// held so that no catalogue row lands on it, and no body stands across it (`has_a_body_across()`): a closure,
    /// a wall or a hard seal on such a street shuts it to the crowd whatever else holds it. A crossable segment is
    /// no wall of a pocket, and a car does not turn away from one.
    pub fn is_crossable(&self, key: StreetId) -> bool {
        !self.has_a_body_across(key)
            && (self.is_for(key, HeldFor::Door) || self.is_for(key, HeldFor::Home))
    }

    /// Every held segment's key.
    pub fn keys(&self) -> Vec<StreetId> {
        self.reasons.keys().copied().collect()
    }

    /// How many segments are held.
    pub fn size(&self) -> i64 {
        self.reasons.len() as i64
    }

    /// A copy that holds the same segments for the same reasons.
    pub fn duplicate(&self) -> Self {
        self.clone()
    }
}

#[cfg(test)]
mod tests;
