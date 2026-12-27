//! What is fixed for the run: the street trees with their beds, the lamps, the signal heads, the lights for people on
//! foot and the shadow of her yards. Replaces `City._spawn_street_trees()`, `_spawn_street_lamps()`,
//! `_spawn_signal_heads()`, `_lay_the_shadow_of_her_yards()`, `Prop`'s street tree, `FixtureSprite`, `TrafficLight` and
//! `WalkLight`.

use crate::StreetThings;
use crate::thing::{Asked, Look, Thing, unshaded};
use base::{GroundShape, Rect, Vec2, hash, palette};
use facts::{CityMap, TrafficSignals};
use paint::{LampLight, Layer, Pictures, Shadow};
use rows::{PictureSizes, city_kit, fixture, fixture_kinds, tree_pictures};

/// The picture of a street tree's bed, a flat mark on the ground.
pub(crate) const TREE_PIT: &str = "props/tree_pit";

/// Where the foot of each signal head's picture lies on it, by the way it faces.
const HEAD_FEET: [(&str, Vec2); 4] = [
    ("south", Vec2::new(10.0, 74.0)),
    ("east", Vec2::new(7.0, 80.0)),
    ("north", Vec2::new(10.0, 79.0)),
    ("west", Vec2::new(12.0, 80.0)),
];
const HEAD_SHADOW_FOOT: Vec2 = Vec2::new(56.0, 4.0);
/// The word of each lamp in a picture's name, in the order of the numbers of a head's lamps; dark is the fourth.
const HEAD_LAMPS: [&str; 4] = ["red", "amber", "green", "dark"];
const WALK_FEET: [(&str, Vec2); 2] = [
    ("east", Vec2::new(7.0, 60.0)),
    ("west", Vec2::new(11.0, 60.0)),
];
const WALK_SHADOW_FOOT: Vec2 = Vec2::new(43.0, 4.0);
const WALK_FIGURES: [&str; 3] = ["stop", "walk", "dark"];

fn foot_in(table: &[(&str, Vec2)], way: &str) -> Vec2 {
    table
        .iter()
        .find(|(of, _)| *of == way)
        .map_or(Vec2::ZERO, |&(_, at)| at)
}

/// Whether what stands at `at` is shown at all: everywhere in a city, only in the window or on the stretch of an authored
/// scene. Replaces `City._recipe_contains()`.
pub(crate) fn shows(map: &CityMap, at: Vec2) -> bool {
    let tile = map.grid().tile_at(at);
    if map.has_stretch() {
        return map.in_stretch(tile);
    }
    let window = map
        .scene()
        .filter(|scene| scene.has_exterior && map.shows_a_part())
        .map(|scene| scene.window);
    window.is_none_or(|window| window.has_cell(tile))
}

impl StreetThings {
    /// What stands on the city's streets for the whole run.
    pub fn new(
        map: &CityMap,
        signals: &TrafficSignals,
        sizes: &PictureSizes,
        pictures: &dyn Pictures,
    ) -> Self {
        let mut things = Self::default();
        let mut missing = Vec::new();
        let mut asked = Asked {
            pictures,
            missing: &mut missing,
        };
        things.stand_the_yards_shadow(map, &mut asked);
        things.plant_the_street_trees(map, sizes, &mut asked);
        things.stand_the_lamps(map, &mut asked);
        things.stand_the_lights(map, signals, &mut asked);
        things.missing = missing;
        things
    }

    fn stand_the_yards_shadow(&mut self, map: &CityMap, asked: &mut Asked<'_>) {
        if map.front_yard_lots().is_empty() || !shows(map, map.home_world_position()) {
            return;
        }
        let stoop = map.grid().rect_of(map.home_tile_rect());
        let part = city_kit::her_gardens_shadow();
        let corner = Vec2::new(stoop.center().x() - city_kit::BAY * 2.5, stoop.end().y())
            - part.ground_point();
        if let Some(drawn) = asked.laid(Layer::GroundMarks, corner.y(), part.picture(), corner) {
            self.ground_marks.push(Thing::still(
                drawn.feet,
                vec![drawn.tinted(palette::SHADOW)],
                Vec::new(),
                asked.pictures,
            ));
        }
    }

    fn plant_the_street_trees(
        &mut self,
        map: &CityMap,
        sizes: &PictureSizes,
        asked: &mut Asked<'_>,
    ) {
        let has_stretch = map.has_stretch();
        for tree in map.fixtures().of_kind(fixture::Kind::StreetTree) {
            let at = tree.place();
            let shown = shows(map, at);
            // A stretch shows only its own trees' beds: one out in the void is ground.
            if !has_stretch || shown {
                let half = asked.size(TREE_PIT) * 0.5;
                if let Some(pit) = asked.laid(Layer::Ground, at.y(), TREE_PIT, at - half) {
                    let pit = Thing::still(at.y(), vec![pit], Vec::new(), asked.pictures);
                    self.pits.push((tree.tile(), pit));
                }
            }
            if !shown {
                continue;
            }
            let variant = hash::hash_vec2(at);
            let size = tree_pictures::street_tree_size(sizes, variant);
            let shape = tree_pictures::street_tree_shape(sizes, variant);
            let picture = tree_pictures::region(variant);
            let drawn = asked.standing(
                at.y(),
                picture,
                at,
                Some(size),
                variant.unsigned_abs() % 4 < 2,
            );
            let mut thing = Thing::still(
                at.y(),
                drawn.into_iter().collect(),
                ovals(&shape, at),
                asked.pictures,
            );
            thing.pit = Some(tree.tile());
            self.fixed.push(thing);
        }
    }

    fn stand_the_lamps(&mut self, map: &CityMap, asked: &mut Asked<'_>) {
        for standing in map.fixtures().of_kind(fixture::Kind::StreetLamp) {
            let at = standing.place();
            if !shows(map, at) {
                continue;
            }
            let Some(row) = fixture_kinds::of(standing.kind()) else {
                continue;
            };
            let way = standing.faces();
            let foot = row.foot_on_picture(way);
            let size = asked.size(&row.picture(way, false));
            let picture_at = Rect::at(at - foot, size);
            let unlit = asked.laid(Layer::Entities, at.y(), &row.picture(way, false), at - foot);
            let lit = asked.laid(Layer::Entities, at.y(), &row.picture(way, true), at - foot);
            let shadow = asked.shadow(&row.shadow(way), at - row.foot_on_shadow());
            let pool_size = asked.size(row.ground_light());
            let pool_at = Rect::at(at + (row.light_on_ground(way) - pool_size * 0.5), pool_size);
            let glass = asked.find(&row.glass(way));
            let pool = asked.find(row.ground_light());
            let (Some(unlit), Some(lit), Some(glass), Some(pool)) = (unlit, lit, glass, pool)
            else {
                continue;
            };
            // The lit picture is laid into the unlit one's place.
            let lit = paint::Drawn {
                what: paint::Shape::picture(picture_of(&lit), picture_at),
                ..lit
            };
            let light = LampLight {
                glass: (glass, picture_at),
                pool: Some((pool, pool_at)),
            };
            self.fixed.push(Thing::new(
                at.y(),
                Look::Lamp { unlit, lit, light },
                shadow.into_iter().collect(),
                asked.pictures,
            ));
        }
    }

    fn stand_the_lights(&mut self, map: &CityMap, signals: &TrafficSignals, asked: &mut Asked<'_>) {
        for head in signals.heads() {
            let at = head.place();
            if !shows(map, at) {
                continue;
            }
            let heading = head.heading();
            let arm_is_vertical = heading.y().abs() > 0.0;
            let faces_away = heading.y() > 0.0;
            let way = match (arm_is_vertical, faces_away, heading.x() > 0.0) {
                (true, true, _) => "north",
                (true, false, _) => "south",
                (false, _, true) => "west",
                (false, _, false) => "east",
            };
            let foot = foot_in(&HEAD_FEET, way);
            let mut by_lamp = [None, None, None, None];
            for (lamp, place) in HEAD_LAMPS.iter().zip(&mut by_lamp) {
                // The back of a head is one picture in every state.
                let lamp = if faces_away { "dark" } else { lamp };
                let name = format!("illustrated/street-fixtures/signal_{way}_{lamp}");
                *place = asked.laid(Layer::Entities, at.y(), &name, at - foot);
            }
            let shadow = asked.shadow(
                &format!("illustrated/long-shadows/signal_{way}"),
                at - HEAD_SHADOW_FOOT,
            );
            self.fixed.push(Thing::new(
                at.y(),
                Look::Head {
                    place: at,
                    junction: head.junction(),
                    arm_is_vertical,
                    by_lamp,
                },
                shadow.into_iter().collect(),
                asked.pictures,
            ));
        }
        for standing in map.fixtures().of_kind(fixture::Kind::WalkLight) {
            let at = standing.place();
            if !shows(map, at) {
                continue;
            }
            let Some((_, way)) = fixture_kinds::WORDS
                .iter()
                .find(|(of, _)| *of == standing.faces())
            else {
                continue;
            };
            let foot = foot_in(&WALK_FEET, way);
            let mut post = [None, None, None];
            for (figure, place) in WALK_FIGURES.iter().zip(&mut post) {
                let name = format!("illustrated/street-fixtures/walk_{way}_{figure}");
                *place = asked.laid(Layer::Entities, at.y(), &name, at - foot);
            }
            let mut glow = [None, None];
            for (figure, place) in WALK_FIGURES.iter().zip(&mut glow) {
                let name = format!("illustrated/street-fixtures/walk_{way}_{figure}_glow");
                *place = asked
                    .laid(Layer::Entities, at.y(), &name, at - foot)
                    .map(unshaded);
            }
            let shadow = asked.shadow(
                &format!("illustrated/long-shadows/walk_{way}"),
                at - WALK_SHADOW_FOOT,
            );
            self.fixed.push(Thing::new(
                at.y(),
                Look::Walk {
                    junction: map.lattice().junction_at(standing.tile()),
                    post,
                    glow,
                },
                shadow.into_iter().collect(),
                asked.pictures,
            ));
        }
    }
}

/// The level ovals of a thing's shadow standing at `at`.
pub(crate) fn ovals(shape: &GroundShape, at: Vec2) -> Vec<Shadow> {
    shape
        .shadow_ovals(at)
        .into_iter()
        .map(Shadow::Oval)
        .collect()
}

fn picture_of(drawn: &paint::Drawn) -> paint::PictureId {
    match drawn.what {
        paint::Shape::Picture { picture, .. } => picture,
        _ => unreachable!("a lamp's picture is laid as one"),
    }
}

#[cfg(test)]
mod tests;
