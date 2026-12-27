//! The one sign a thought bubble holds beside its picture, and which hint carries which.
//!
//! Replaces `src/player/hints/hint_sign.gd` and `src/player/hints/hint_signs.gd`.

use crate::{HintKind, way::Manner, way::Way};
use base::Cell;
use ports::SignSeen;

/// A question mark in the cloud's near-black: an invitation to go and look.
pub(crate) const QUESTION: &str = "ui/hint_sign_question";
/// The three amber open arcs of the loudspeaker's sound pulse: a noise to keep off.
pub(crate) const NOISE: &str = "ui/hint_sign_noise";
/// A slim blue arrow, drawn pointing right, laid on the crosswalk from her sidewalk to the far one.
pub(crate) const MOVE: &str = "ui/hint_sign_move";
/// A U-turn blue arrow, drawn with its large head pointing left: the way back.
pub(crate) const TURN: &str = "ui/hint_sign_turn";

/// The four screen directions in the order a clockwise quarter turn takes one to the next.
const CLOCKWISE: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

/// **The sign hint `kind` carries when its thought names `way`**: the arrow of the way's manner, laid on the
/// picture for the crosswalk's thought and beside it for any other; with no way, the sign the hint stands with,
/// `None` for a hint that has none. The picture says what, the sign says what about it.
pub(crate) fn sign_of(kind: HintKind, way: Way) -> Option<SignSeen> {
    if !way.is_none() {
        return Some(arrow(way, kind == HintKind::CrossStreet));
    }
    match kind {
        HintKind::ChalkMark => Some(alone(QUESTION)),
        HintKind::WalkWide => Some(alone(NOISE)),
        HintKind::BackToRoute
        | HintKind::UseZebra
        | HintKind::TurnBack
        | HintKind::CrossStreet
        | HintKind::WayToPark
        | HintKind::WalkThroughHut
        | HintKind::TurnHere
        | HintKind::HeadHome => None,
    }
}

fn alone(picture: &'static str) -> SignSeen {
    SignSeen {
        picture,
        quarter_turns: 0,
        sits_left: false,
        is_on_the_picture: false,
    }
}

/// The slim arrow for a way she walks on, the U-turn one for a way back, turned from the way its picture points at
/// rest to the way the thought names. An arrow that points left stands to the left of the picture.
fn arrow(way: Way, is_on_the_picture: bool) -> SignSeen {
    let (picture, at_rest) = if way.manner() == Manner::Walk {
        (MOVE, Cell::RIGHT)
    } else {
        (TURN, Cell::LEFT)
    };
    SignSeen {
        picture,
        quarter_turns: (clockwise_place(way.direction()) + 4 - clockwise_place(at_rest)) % 4,
        sits_left: !is_on_the_picture && way.direction() == Cell::LEFT,
        is_on_the_picture,
    }
}

fn clockwise_place(direction: Cell) -> u8 {
    CLOCKWISE
        .iter()
        .position(|step| *step == direction)
        .and_then(|place| u8::try_from(place).ok())
        .expect("a way holds one of the four screen steps")
}

#[cfg(test)]
mod tests;
