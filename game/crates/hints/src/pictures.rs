//! What each hint's bubble shows its thing as.
//!
//! Replaces `src/player/hints/hint_picture.gd` and `src/player/hints/hint_pictures.gd`.

use crate::{Around, HintKind};
use ports::ThingSeen;
use rows::{
    EventDef, ThingSign, barrier_kit::Force, event_def::Look, event_pictures, picture_sizes,
};
use std::sync::LazyLock;

/// The pictures of every look's badge, back to front, held once for the game's life, since what composes them answers
/// with a new text each time. Whose roadblocks stand changes the roadblocks' alone, and no thought shows one of those.
static FROM_THE_STREET: LazyLock<Vec<(Look, Vec<String>)>> = LazyLock::new(|| {
    let looks = picture_sizes::LOOKS.iter();
    looks
        .map(|look| (*look, event_pictures::silhouette_of(*look, Force::Police)))
        .collect()
});

/// **What the bubble of `kind` shows**, over the thing of `row` where the hint is about one she has seen. `None` where
/// there is nothing to show, and no bubble goes up: a hint about a thing with no thing, or one the sheets have no
/// picture of.
pub(crate) fn thing_of(
    around: &Around<'_>,
    kind: HintKind,
    row: Option<&EventDef>,
) -> Option<ThingSeen> {
    let sign = match kind {
        HintKind::WayToPark | HintKind::BackToRoute => ThingSign::Park,
        HintKind::UseZebra | HintKind::CrossStreet => ThingSign::Crosswalk,
        // One sign, whatever it is that shuts the street.
        HintKind::TurnBack | HintKind::TurnHere => ThingSign::ShutStreet,
        HintKind::ChalkMark => ThingSign::ChalkMark,
        HintKind::HeadHome => ThingSign::Home,
        HintKind::WalkThroughHut => ThingSign::Guardhouse,
        HintKind::WalkWide => {
            let row = row?;
            match row.thought().sign() {
                Some(sign) => sign,
                None => return from_the_street(around, row.picture()),
            }
        }
    };
    Some(ThingSeen::Sign(sign))
}

/// A thing as the street draws it, by the picture its badge has.
fn from_the_street(around: &Around<'_>, look: Look) -> Option<ThingSeen> {
    let (_, layers) = FROM_THE_STREET.iter().find(|(one, _)| *one == look)?;
    let body = layers.first()?;
    let is_there = |name: &String| around.pictures.find(name).is_some();
    layers
        .iter()
        .all(is_there)
        .then(|| ThingSeen::FromTheStreet {
            layers,
            size: event_pictures::native_size(around.sizes, body),
        })
}

#[cfg(test)]
mod tests;
