//! What is written on the list of a picture: of everything in view, what it looks like now. Nothing is made anew here:
//! every picture was worked out when its thing was stood.

use crate::StreetThings;
use crate::thing::{Look, Thing};
use base::Vec2;
use base::floats::fposmod;
use facts::TrafficSignals;
use paint::{DrawList, Layer, Pictures};
use rows::crane_load;

/// The numbers of a signal head's lamps, in the order of its pictures.
const RED: usize = 0;
const AMBER: usize = 1;
const GREEN: usize = 2;
const DARK_HEAD: usize = 3;
/// The dark post of a light for people on foot, after its two figures.
const DARK_WALK: usize = 2;

impl paint::Look<TrafficSignals> for StreetThings {
    /// Litter and tree beds flat first, then what is fixed, the day's props, what shuts the streets and the sacks, each
    /// in the order it was stood, which is the order of the old game's children where two stand level.
    fn draw(
        &self,
        signals: &TrafficSignals,
        _between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let flat = self
            .litter
            .iter()
            .chain(self.pits.iter().map(|(_, pit)| pit));
        let standing = self
            .ground_marks
            .iter()
            .chain(&self.fixed)
            .chain(&self.day)
            .chain(&self.closures)
            .chain(&self.sacks);
        for thing in flat.chain(standing) {
            if !thing.is_hidden && list.shows(thing.bounds) {
                thing.draw(signals, pictures, list);
            }
        }
    }
}

impl Thing {
    fn draw(&self, signals: &TrafficSignals, pictures: &dyn Pictures, list: &mut DrawList) {
        let feet = Vec2::new(0.0, self.feet);
        if !self.shadows.is_empty() {
            paint::cast(&self.shadows, feet, pictures, list);
        }
        match &self.look {
            Look::Still(all) => all.iter().for_each(|drawn| list.add(drawn.clone())),
            Look::Lamp { unlit, lit, light } => {
                let strength = list.now().lamps;
                list.add(if strength > 0.0 {
                    lit.clone()
                } else {
                    unlit.clone()
                });
                light.shine(strength, Layer::Entities, self.feet, list);
            }
            Look::Head {
                junction,
                arm_is_vertical,
                by_lamp,
                ..
            } => {
                let lamp = if !signals.is_powered() {
                    DARK_HEAD
                } else if signals.green_for(*junction, *arm_is_vertical) {
                    GREEN
                } else if signals.amber_for(*junction, *arm_is_vertical) {
                    AMBER
                } else {
                    RED
                };
                if let Some(head) = &by_lamp[lamp] {
                    list.add(head.clone());
                }
            }
            Look::Walk {
                junction,
                post,
                glow,
            } => {
                let figure = if !signals.is_powered() {
                    DARK_WALK
                } else {
                    usize::from(signals.walk_is_open(*junction))
                };
                if let Some(post) = &post[figure] {
                    list.add(post.clone());
                }
                if let Some(Some(glow)) = glow.get(figure) {
                    list.add(glow.clone());
                }
            }
            Look::Load {
                turns,
                frames,
                begins_at,
            } => {
                let now = fposmod(begins_at + list.now().seconds, crane_load::lasts());
                if let Some(frame) = frames.get(turns.number_at(now) as usize) {
                    list.add(frame.clone());
                }
            }
            Look::Seat {
                free,
                free_shadows,
                taken,
                taken_shadows,
                is_taken,
                ..
            } => {
                let (shown, shadows) = if *is_taken {
                    (taken, taken_shadows)
                } else {
                    (free, free_shadows)
                };
                paint::cast(shadows, feet, pictures, list);
                shown.iter().for_each(|drawn| list.add(drawn.clone()));
            }
        }
    }
}

#[cfg(test)]
mod tests;
