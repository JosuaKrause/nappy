//! The litter and the sacks of a day, from what `city-dressing` laid: the litter flat on the ground, the sacks and heaps
//! standing with their long shadows. What stops her of a heap is `city-dressing`'s. Replaces `CityDecals`' litter and
//! `Prop`'s sacks.

use crate::StreetThings;
use crate::fixed::shows;
use crate::thing::{Asked, Thing};
use base::{Rect, Vec2};
use facts::CityMap;
use paint::{Drawn, Layer, Pictures, Shape};
use rows::trash_kit;

/// The things of `trash_kit` that stand; every other one that lies is flat.
const STANDING: [&str; 10] = [
    "sack_a",
    "sack_b",
    "sack_torn",
    "sacks_two",
    "heap_small_across",
    "heap_small_up",
    "heap_boards_across",
    "heap_boards_up",
    "heap_large_across",
    "heap_large_up",
];

impl StreetThings {
    /// Takes what lies and stands of the day's garbage from what was laid (`ports::Dressing::laid`), in its order: the
    /// root asks it once the day's garbage is out and again after every heap that gave way. A name is a thing of the
    /// kit (`sack_a`) or its picture (`illustrated/garbage/litter_cup`); any other is not garbage and is passed over.
    pub fn lay(&mut self, map: &CityMap, laid: &[(&str, Vec2)], pictures: &dyn Pictures) {
        self.litter.clear();
        self.sacks.clear();
        let mut missing = std::mem::take(&mut self.missing);
        let mut asked = Asked {
            pictures,
            missing: &mut missing,
        };
        for &(name, at) in laid {
            let thing = name.strip_prefix("illustrated/garbage/").unwrap_or(name);
            if !shows(map, at) {
                continue;
            }
            if thing.starts_with("litter_") {
                self.litter_at(thing, at, &mut asked);
            } else if STANDING.contains(&thing) {
                self.sack_at(thing, at, &mut asked);
            }
        }
        self.missing = missing;
    }

    fn litter_at(&mut self, thing: &str, at: Vec2, asked: &mut Asked<'_>) {
        let Some(picture) = asked.find(&trash_kit::picture(thing)) else {
            return;
        };
        let size = asked.pictures.region(picture).size;
        let on = Rect::at((at - size * 0.5).round(), size);
        let drawn = Drawn::new(Layer::Ground, at.y(), Shape::picture(picture, on));
        self.litter.push(Thing::still(
            at.y(),
            vec![drawn],
            Vec::new(),
            asked.pictures,
        ));
    }

    fn sack_at(&mut self, thing: &str, at: Vec2, asked: &mut Asked<'_>) {
        let drawn = asked.laid(
            Layer::Entities,
            at.y(),
            &trash_kit::picture(thing),
            at - trash_kit::ground_point(thing),
        );
        let shadow = asked.shadow(
            &trash_kit::shadow(thing),
            at - trash_kit::shadow_ground_point(thing),
        );
        self.sacks.push(Thing::still(
            at.y(),
            drawn.into_iter().collect(),
            shadow.into_iter().collect(),
            asked.pictures,
        ));
    }
}

#[cfg(test)]
mod tests;
