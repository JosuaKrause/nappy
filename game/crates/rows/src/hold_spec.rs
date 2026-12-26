//! Replaces `src/events/data/parts/hold_spec.gd`.

/// **Whether a row holds her when she comes to it, and how**, as one value: how many seconds it takes her
/// controls, how far past its own solid edge she has to come, and whether it takes her again. A row holds one
/// (`EventDef::hold()`); nothing changes it once it exists (a refinement returns a new value). `none()` is a
/// row that holds nobody.
///
/// **The one mechanic in the catalogue that takes the controls away rather than costing a meter**:
/// `chatting_mother`'s conversation and a door's hut. Everything else that stops her is a choice, which is why
/// `EventDef::validate()` refuses a hold on a row that ends the day or pursues: the hold spans parts, so the
/// check stays on the row.
#[derive(Clone, Debug)]
pub struct HoldSpec {
    /// Seconds her movement input is locked for, on first contact. 0 holds nobody. Starts as `0.0`.
    seconds: f64,
    /// How close she has to come **to the row's own solid edge** before a hold starts, in px. Stated over the
    /// body rather than over her: a radius from the middle has to be bigger than whatever she pushes in front
    /// of her, so it silently switches the mechanic off the day that changes. Starts as `0.0`.
    past_its_edge: f64,
    /// Whether an instance is armed again once she has been released and has moved outside its reach, rather
    /// than spent for good after its first conversation. A toll she can pass again, with the same cost each
    /// time, is the one that wants it. Starts as `false`.
    again: bool,
}

impl HoldSpec {
    /// A row that holds nobody.
    pub fn none() -> Self {
        Self {
            seconds: 0.0,
            past_its_edge: 0.0,
            again: false,
        }
    }

    /// A hold of `seconds`, from no distance past the row's edge yet (`from()` sets it).
    pub fn for_seconds(seconds: f64) -> Self {
        debug_assert!(
            seconds > 0.0,
            "a hold lasts; a row that holds nobody is none()"
        );
        let mut next = Self::none();
        next.seconds = seconds;
        next
    }

    /// The same hold, starting when she is within `past_its_edge` px of the row's solid edge.
    pub fn from(&self, past_its_edge: f64) -> Self {
        let mut next = self.clone();
        next.past_its_edge = past_its_edge;
        next
    }

    /// The same hold, armed again once she has been let out and has walked away.
    pub fn again(self) -> Self {
        let mut next = self;
        next.again = true;
        next
    }

    /// Whether it holds her at all.
    pub fn detains_her(&self) -> bool {
        self.seconds > 0.0
    }

    /// How long a hold lasts, in seconds, or 0 for a row that holds nobody.
    pub fn detains_for(&self) -> f64 {
        self.seconds
    }

    /// How far past the row's solid edge she has to come for a hold to start, in px.
    pub fn past_its_edge(&self) -> f64 {
        self.past_its_edge
    }

    /// Whether it is armed again once she has been let out and has walked away.
    pub fn detains_again(&self) -> bool {
        self.again
    }
}
