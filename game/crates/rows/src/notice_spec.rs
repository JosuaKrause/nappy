//! Replaces `src/events/data/parts/notice_spec.gd`.

/// **How a row that waits for her notices her**: a place until she comes within `within` of it along a clear
/// line, then a moment. Its wait emits at full strength, is not lethal and does not move; once it notices her,
/// its telegraph, its duration and, for a pursuer, its warning and charge are all measured from the notice
/// rather than from the row's birth.
///
/// Carried by every row that waits — the alley robber, the alley mouse, the pigeon flock, the hunting and
/// investigating copies `EventDef::at_heat()` makes, and `charging_dog` once it is placed on the map
/// (`EventDef::spawn_mode_on()`). A row with no `NoticeSpec` has no wait: its clock starts when it exists.
///
/// For a pursuer `within` is its **one radius** (inbox #788 in minty-lemur): inside it the pursuer warns for
/// its `PursuitSpec::warns_for()`, and charges if she is still inside once that has run.
#[derive(Clone, Debug)]
pub struct NoticeSpec {
    /// How close she has to come, in px, before it notices her. Starts as `0.0`.
    within: f64,
    /// Whether the wait and the notice emit `EventInstance::TELEGRAPH_INTENSITY_FRACTION` of the row's
    /// intensity, as an ordinary telegraph does: birds pecking on a pavement are nearly nothing until they go
    /// up (`pigeon_flock`). Off for a row whose waiting state is itself the threat. Starts as `false`.
    quiet: bool,
}

impl NoticeSpec {
    /// A notice at `radius`, the shape most rows carry.
    pub fn at(radius: f64) -> Self {
        Self {
            within: radius,
            quiet: false,
        }
    }

    /// The same notice whose wait and notice emit only a telegraph's share of the row's intensity.
    pub fn quietly(&self) -> Self {
        let mut next = self.clone();
        next.quiet = true;
        next
    }

    /// How close she has to come, in px, before it notices her.
    pub fn within(&self) -> f64 {
        self.within
    }

    /// Whether its wait and its notice emit only a telegraph's share of the row's intensity.
    pub fn is_quiet(&self) -> bool {
        self.quiet
    }
}
