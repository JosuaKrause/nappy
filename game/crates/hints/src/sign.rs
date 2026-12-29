//! What a thought says to do about its thing: the second sign of the bubble.
//!
//! Replaces `src/player/hints/hint_sign.gd` and `src/player/hints/hint_signs.gd`.

use crate::{HintKind, way::Manner, way::Way};
use ports::ActionSign;

/// **The sign beside the thing's when the thought of `kind` names `way`**: the arrow of the way's manner. The chalk mark
/// says to go and look and names none. With no way there is none, and the thing's sign stands alone: a red rim says keep
/// away by itself.
pub(crate) fn action_of(kind: HintKind, way: Way) -> Option<ActionSign> {
    match way.manner() {
        Manner::Walk => Some(ActionSign::GoOn(way.direction())),
        Manner::Back => Some(ActionSign::TurnBack(way.direction())),
        Manner::Turn => Some(ActionSign::TakeTheTurn {
            came: way.came(),
            way_on: way.direction(),
        }),
        Manner::None => (kind == HintKind::ChalkMark).then_some(ActionSign::Look),
    }
}

#[cfg(test)]
mod tests;
