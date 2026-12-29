//! The hints by name, so that a watcher names its hint and the ledger counts it by the same id.
//!
//! Replaces `src/player/hints/hint_kind.gd`.

/// **The thought-bubble hints.** Which sign each one shows is [`crate::pictures`]'s.
///
/// `WalkWide` is a thing to avoid that she has just seen. `HeadHome` is the walk home once the baby sleeps.
/// Three pairs share a sign: the wrong way on day 1 and the way to the park both show the park, the thing she is
/// headed for, using the crosswalk and crossing the street both show the crosswalk, and turning back and turning here
/// both show a shut street.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum HintKind {
    BackToRoute,
    UseZebra,
    TurnBack,
    CrossStreet,
    WalkWide,
    WayToPark,
    ChalkMark,
    WalkThroughHut,
    TurnHere,
    HeadHome,
}

impl HintKind {
    /// The hint's id, as the ledger counts it and the run log names it.
    pub fn id(self) -> &'static str {
        match self {
            Self::BackToRoute => "back_to_route",
            Self::UseZebra => "use_zebra",
            Self::TurnBack => "turn_back",
            Self::CrossStreet => "cross_street",
            Self::WalkWide => "walk_wide",
            Self::WayToPark => "way_to_park",
            Self::ChalkMark => "chalk_mark",
            Self::WalkThroughHut => "walk_through_hut",
            Self::TurnHere => "turn_here",
            Self::HeadHome => "head_home",
        }
    }
}
