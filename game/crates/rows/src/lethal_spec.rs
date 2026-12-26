//! Replaces `src/events/data/parts/lethal_spec.gd`.

/// **Whether a row's catch ends the day, and the distance it is measured from**, as one value. A row holds one
/// (`EventDef::lethal()`); nothing changes it once it exists (a factory makes each, and a row's copies share it
/// by reference).
///
/// Two kinds:
///
/// - **A catch that is nothing** (`none()`): contact costs points and no more; a pursuer whose catch is a stop
///   (`PursuitSpec::stopping_her_for()`) holds it.
/// - **A place that ends the day** (`at_its_core()`, `within()`): walking into its reach is the end of her day.
///   `at_its_core()` catches where its field's core ends; `within()` at a reach of its own, which is a man's
///   arms rather than a barrier's core (the roadblock's guard, the masked man).
///
/// **One value holds the catch, so a catch reach on a row and another on its pursuit cannot be written at
/// once**: the row's `lethal_reach()` is this reach where it sets one, its field's core otherwise. A car's
/// strike is its driving's (`EventCarDriving`), never this.
#[derive(Clone, Debug)]
pub struct LethalSpec {
    /// Whether walking into its reach ends her day. Starts as `false`.
    ends_the_day: bool,
    /// How close she has to come to be caught, in px, or 0 for the row's field's own core. Starts as `0.0`.
    reach: f64,
}

impl LethalSpec {
    /// A catch that is nothing: the row cannot end her day, and its catch is measured from its core.
    pub fn none() -> Self {
        Self {
            ends_the_day: false,
            reach: 0.0,
        }
    }

    /// A place that ends her day at the core of its own field.
    pub fn at_its_core() -> Self {
        Self {
            ends_the_day: true,
            reach: 0.0,
        }
    }

    /// A place that ends her day within `reach`, in px, where that is not its field's own core.
    pub fn within(reach: f64) -> Self {
        debug_assert!(
            reach > 0.0,
            "a catch that has a reach of its own has a distance"
        );
        let mut next = Self::at_its_core();
        next.reach = reach;
        next
    }

    /// Whether walking into its reach ends her day.
    pub fn ends_the_day(&self) -> bool {
        self.ends_the_day
    }

    /// The distance its catch is measured from, given the `core` of the field it stands in: its own reach where
    /// it sets one, the core otherwise.
    pub fn reach_from(&self, core: f64) -> f64 {
        if self.reach > 0.0 { self.reach } else { core }
    }
}
