//! Replaces `src/events/data/parts/flock_spec.gd`.

/// **How many creatures a row is and how far they spread**, as one value: a row that is several bodies rather
/// than one thing drawn several times. A row holds one (`EventDef::flock()`); nothing changes it once it exists
/// (a refinement returns a new value). `none()` is a row that is one body.
///
/// **A flock is not one sprite drawn seven times at fixed offsets**: offsets derived from the instance's
/// position are right for a *static* picture and wrong for a moving one, where the birds could only move
/// together. With a flock, `EventInstance` gives every bird its own position, heading, speed, height and
/// wingbeat, and steps them one at a time (`EventFlock`).
#[derive(Clone, Debug)]
pub struct FlockSpec {
    /// How many individual creatures it is. 0 for everything that is one body. Starts as `0`.
    count: i64,
    /// How far from the middle a flock spreads, in px. The row's `heard_within()` is the field it emits over;
    /// this is the ground it stands on and the air it wheels in, much smaller, so a flock she can see the shape
    /// of is a flock she can walk round. Starts as `0.0`.
    spread: f64,
    /// Whether its creatures keep to the ground (`on_the_ground()`): animals that never lift, which stand
    /// through the beat a flock of birds spends up and wheeling, and run off in a loose file behind the group's
    /// middle rather than each flying a heading of its own. Starts as `false`.
    on_the_ground: bool,
}

impl FlockSpec {
    /// A row that is one body.
    pub fn none() -> Self {
        Self {
            count: 0,
            spread: 0.0,
            on_the_ground: false,
        }
    }

    /// `count` creatures wheeling inside `spread` px of the row's middle.
    pub fn of(count: i64, spread: f64) -> Self {
        debug_assert!(
            count > 0 && spread > 0.0,
            "a flock is bodies and a spread; one body is none()"
        );
        Self {
            count,
            spread,
            on_the_ground: false,
        }
    }

    /// **The same flock kept to the ground**: animals that run rather than fly (the squirrels). A new value;
    /// this one is unchanged.
    pub fn on_the_ground(self) -> Self {
        let mut next = self;
        next.on_the_ground = true;
        next
    }

    /// Whether its creatures keep to the ground (`on_the_ground()`): no lift, no climb, standing through the
    /// event's beat and leaving in a file behind the group's middle.
    pub fn keeps_to_the_ground(&self) -> bool {
        self.on_the_ground
    }

    /// Whether it is a flock of bodies wheeling over one place.
    pub fn is_a_flock(&self) -> bool {
        self.count > 0
    }

    /// How many creatures it is, or 0 for a row that is one body.
    pub fn count(&self) -> i64 {
        self.count
    }

    /// How far from the middle the creatures spread, in px.
    pub fn spread(&self) -> f64 {
        self.spread
    }
}
