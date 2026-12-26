//! What she may have seen and be thinking of, as a kind.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/player/hints/seen_case.gd`.

#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Kind {
    /// Loud, reaches her way, a walk past it on the far sidewalk leaves her no higher than she began, that
    /// sidewalk is open and a crosswalk is near.
    Cross,
    /// Loud, reaches her way, and none of the above.
    KeepAway,
    /// Named by no case.
    None,
}

/// The case's id, as the run log names it and `EventBus::thought_put_up` carries it; empty for none.
pub fn id_of(kind: Kind) -> &'static str {
    match kind {
        Kind::Cross => "cross",
        Kind::KeepAway => "keep_away",
        Kind::None => "",
    }
}
