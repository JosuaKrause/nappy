//! **Who in an event's picture is drawn from a model**, and how much each of them can cover.
//!
//! Replaces `EventPictures.modelled()` and, for the figures' boxes, `ModelledFigure.box()` and `shadow_box()` as the
//! sizes of the pictures are made into one table ([`rows::PictureSizes`]).

use base::OrderedMap;
use ports::ModelledFigure;
use rows::PictureSizes;
use rows::event_def::Look;
use rows::picture_sizes::FigureBoxes;

/// The looks that are drawn from models, each with its figures in the order they are drawn: the first stands at the
/// event's own place, or where `rows::event_boxes::wherever_he_stands()` says. Every other look is drawn by hand.
const MODELLED: &[(&[Look], &[ModelledFigure])] = &[
    (&[Look::PolicemanGivingChase], &[ModelledFigure::Policeman]),
    (
        &[Look::Robber, Look::RobberGivingChase],
        &[ModelledFigure::Robber],
    ),
    (
        &[Look::StreetChase],
        &[ModelledFigure::Robber, ModelledFigure::Policeman],
    ),
    (&[Look::Yeller], &[ModelledFigure::Shouter]),
    (
        &[Look::DogWalker],
        &[ModelledFigure::DogWalker, ModelledFigure::WalkedDog],
    ),
    (&[Look::LooseDog], &[ModelledFigure::LooseDog]),
    (&[Look::ChargingDog], &[ModelledFigure::ChargingDog]),
    (
        &[
            Look::MaskedPursuer,
            Look::DoorGuard,
            Look::VanGuardGivingChase,
            Look::GuardsmanGivingChase,
            Look::CheckpointHut,
        ],
        &[ModelledFigure::Guard],
    ),
    // Whichever of the two stands at it, by the day.
    (
        &[Look::Roadblock, Look::ClosingRoadblock],
        &[ModelledFigure::Guard, ModelledFigure::Policeman],
    ),
];

/// Who in `look`'s picture is drawn from a model, nobody for a look drawn by hand. They are drawn with no bob, since
/// their legs carry them.
pub fn modelled(look: Look) -> &'static [ModelledFigure] {
    MODELLED
        .iter()
        .find(|(looks, _)| looks.contains(&look))
        .map_or(&[], |(_, figures)| figures)
}

/// Who stands at a roadblock: a guardsman once the guards walk the city, a policeman before.
pub fn roadblock_man(guards_walk: bool) -> ModelledFigure {
    if guards_walk {
        ModelledFigure::Guard
    } else {
        ModelledFigure::Policeman
    }
}

/// The boxes of every look's modelled figures, worked out from the sizes of their pictures, for the table of sizes
/// ([`PictureSizes::new`]).
pub fn figure_boxes(sizes: &PictureSizes) -> OrderedMap<Look, Vec<FigureBoxes>> {
    let mut boxes = OrderedMap::new();
    for &(looks, figures) in MODELLED {
        for &look in looks {
            let of_each = figures.iter().map(|figure| FigureBoxes {
                body: figure.box_about(sizes),
                shadow: figure.shadow_box_about(sizes),
            });
            boxes.insert(look, of_each.collect());
        }
    }
    boxes
}

#[cfg(test)]
mod tests;
