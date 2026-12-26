//! The props of a day: the parks' things and trees, the monuments of the squares, the posts of the precincts, and what a
//! stretch of an authored scene lists. Replaces `City._dress_blocks()` and what it calls, `Prop`'s park trees, posts and
//! monuments, and `ParkThing`.

use crate::fixed::{ovals, shows};
use crate::park_trees::planted;
use crate::solids::Body;
use crate::thing::{Asked, Look, Thing};
use crate::{StreetThings, park_trees::Planted};
use base::{BlockPurpose, Cell, GroundShape, Rect, TileType, Vec2, tuning};
use facts::{BlockLayout, CityMap, CityNow, CityState, Monument, ParkStanding, Playground};
use paint::{LampLight, Layer, Pictures, Shadow};
use ports::{SolidOf, SolidShape};
use rows::picture_names::MONUMENT_FOOTING_RADIUS;
use rows::{PictureSizes, park_bin, park_seat, park_things, tree_pictures};

pub(crate) const BOLLARD: &str = "props/bollard";
pub(crate) const STATUE: &str = "props/statue";
pub(crate) const FOUNTAIN: &str = "props/fountain";
pub(crate) const POOL: &str = "props/street_lamp_light";
/// Where a statue's or a fountain's picture stands from the footing's center: its bottom edge 2px below the footing's
/// south point.
const MONUMENT_FOOT: Vec2 = Vec2::new(0.0, MONUMENT_FOOTING_RADIUS + 2.0);
/// The corners a round foot of a park's thing has.
const CORNERS: i32 = 16;

impl StreetThings {
    /// Stands the day's props and forgets yesterday's: every block's monument and trees by what it is today, every park's
    /// things, and the precincts' posts; on a stretch, what its recipe lists. The closures, the litter and the sacks of
    /// yesterday go with them. Replaces `City._dress_blocks()`.
    pub fn dress(
        &mut self,
        city: CityNow<'_>,
        state: &CityState,
        sizes: &PictureSizes,
        pictures: &dyn Pictures,
    ) {
        self.day.clear();
        self.closures.clear();
        self.litter.clear();
        self.sacks.clear();
        self.solids.clear();
        self.shut_off.clear();
        self.chaser_stops.clear();
        let mut missing = std::mem::take(&mut self.missing);
        let mut asked = Asked {
            pictures,
            missing: &mut missing,
        };
        let map = city.map;
        if map.has_stretch() {
            self.dress_the_stretch(city, sizes, &mut asked);
        } else {
            for block in map.blocks_with_plans() {
                let purpose = state.purpose_of(map.plans_by_block(), block);
                self.dress_block(city, block, purpose, sizes, &mut asked);
            }
            for at in map.post_positions() {
                self.stand_post(city, at, &mut asked);
            }
        }
        self.missing = missing;
        self.day_solids = self.solids.len();
    }

    /// The fountain, the statue and the slide of every park dressed today go on the map's record of solid bodies, so
    /// that whoever chases her comes round one and does not run across the water. Asked once the day's plan is made,
    /// since the plan begins by clearing that record; asked again it records them once. Replaces
    /// `City._record_the_monuments()`.
    pub fn record_the_monuments(&self, today: &mut facts::Today) {
        for (place, tiles) in self.chaser_stops.iter().enumerate() {
            let owner = facts::BodyOwner::ParkThing(place as u32);
            today.release_obstruction(owner);
            today.obstruct_tiles(owner, tiles, false);
        }
    }

    fn dress_block(
        &mut self,
        city: CityNow<'_>,
        block: Cell,
        purpose: BlockPurpose,
        sizes: &PictureSizes,
        asked: &mut Asked<'_>,
    ) {
        let map = city.map;
        let Some(layout) = map
            .layout_of(block)
            .filter(|layout| layout.has_open_ground())
        else {
            return;
        };
        if purpose == BlockPurpose::Park {
            self.furnish_the_park(city, block, layout, asked);
        }
        if layout.has_monument() {
            let name = match layout.monument() {
                Monument::Fountain => FOUNTAIN,
                Monument::Statue | Monument::None => STATUE,
            };
            let at = map.grid().rect_of(layout.monument_rect()).center();
            self.stand_monument(city, at, name, asked);
        }
        for tree in planted(city, block, purpose, sizes) {
            self.stand_park_tree(city, tree, sizes, asked);
        }
    }

    fn dress_the_stretch(
        &mut self,
        city: CityNow<'_>,
        sizes: &PictureSizes,
        asked: &mut Asked<'_>,
    ) {
        let map = city.map;
        let Some(stretch) = map.stretch() else {
            return;
        };
        for listed in &stretch.props {
            let number = |key: &str, otherwise: f64| {
                listed
                    .get(key)
                    .and_then(|value| value.as_f64())
                    .unwrap_or(otherwise)
            };
            let Some(at) = listed.get("at").and_then(|at| at.as_list()) else {
                continue;
            };
            let [x, y] = at else { continue };
            let at = Vec2::new(x.as_f64().unwrap_or(0.0), y.as_f64().unwrap_or(0.0));
            let variant = number("variant", 0.0) as i64;
            let scale = number("scale", 1.0);
            match listed.get("kind").and_then(|kind| kind.as_str()) {
                Some("tree") => {
                    self.stand_park_tree(city, Planted { at, variant, scale }, sizes, asked);
                }
                Some("street_tree") => {
                    let size = tree_pictures::street_tree_size(sizes, variant);
                    let shape = tree_pictures::street_tree_shape(sizes, variant);
                    self.stand_tree(city, at, variant, size, &shape, asked);
                }
                Some("bollard") => self.stand_post(city, at, asked),
                Some("statue") => self.stand_monument(city, at, STATUE, asked),
                Some("fountain") => self.stand_monument(city, at, FOUNTAIN, asked),
                // The sacks are `city-dressing`'s, with the litter.
                _ => {}
            }
        }
        for block in map.blocks_with_plans() {
            let has_playground = map
                .layout_of(block)
                .is_some_and(BlockLayout::has_playground)
                && city.tile_type_at_world(map.swing_position(block)) == TileType::Playground;
            if !has_playground {
                continue;
            }
            if let Some(furniture) = map.park_furniture(block) {
                for piece in furniture.pieces() {
                    self.stand_in_the_park(city, piece, asked);
                }
            }
        }
    }

    fn stand_park_tree(
        &mut self,
        city: CityNow<'_>,
        tree: Planted,
        sizes: &PictureSizes,
        asked: &mut Asked<'_>,
    ) {
        let size = tree_pictures::drawn_size(sizes, tree.variant, tree.scale);
        let shape = tree_pictures::shape(sizes, tree.variant, tree.scale);
        self.stand_tree(city, tree.at, tree.variant, size, &shape, asked);
    }

    fn stand_tree(
        &mut self,
        city: CityNow<'_>,
        at: Vec2,
        variant: i64,
        size: Vec2,
        shape: &GroundShape,
        asked: &mut Asked<'_>,
    ) {
        if !shows(city.map, at) {
            return;
        }
        let drawn = asked.standing(
            at.y(),
            tree_pictures::region(variant),
            at,
            Some(size),
            variant.unsigned_abs() % 4 < 2,
        );
        self.day.push(Thing::still(
            at.y(),
            drawn.into_iter().collect(),
            ovals(shape, at),
            asked.pictures,
        ));
    }

    fn stand_post(&mut self, city: CityNow<'_>, at: Vec2, asked: &mut Asked<'_>) {
        if !shows(city.map, at) {
            return;
        }
        // A point of 0.4 of the 12px picture: its body and its shadow are this one shape.
        let radius = asked.size(BOLLARD).x() * 0.4;
        let drawn = asked.standing(at.y(), BOLLARD, at, None, false);
        self.day.push(Thing::still(
            at.y(),
            drawn.into_iter().collect(),
            ovals(&GroundShape::point(radius), at),
            asked.pictures,
        ));
        self.solids.push(Body::new(
            at,
            SolidShape::Disc(radius),
            SolidOf::StreetThing,
        ));
    }

    fn stand_monument(&mut self, city: CityNow<'_>, at: Vec2, name: &str, asked: &mut Asked<'_>) {
        if !shows(city.map, at) {
            return;
        }
        // Its own picture draws its shadow round its base.
        let drawn = asked.standing(at.y(), name, at + MONUMENT_FOOT, None, false);
        self.day.push(Thing::still(
            at.y(),
            drawn.into_iter().collect(),
            Vec::new(),
            asked.pictures,
        ));
        self.solids.push(Body::new(
            at,
            SolidShape::Disc(MONUMENT_FOOTING_RADIUS),
            SolidOf::StreetThing,
        ));
    }

    /// Stands the park's benches and everything else of it where `facts::ParkFurniture` has them; in the park this run
    /// fences, only the trees clear of the fence.
    fn furnish_the_park(
        &mut self,
        city: CityNow<'_>,
        block: Cell,
        layout: &BlockLayout,
        asked: &mut Asked<'_>,
    ) {
        let map = city.map;
        let Some(furniture) = map.park_furniture(block) else {
            return;
        };
        for bench in furniture.benches() {
            if shows(map, bench.at()) {
                self.stand_bench(bench, asked);
            }
        }
        for standing in furniture.others() {
            self.stand_in_the_park(city, &standing, asked);
        }
        let is_fenced = city.today.fenced_park_block() == Some(block)
            && map.calm_area_rect(block) == layout.open_ground();
        let fenced;
        let trees = if is_fenced {
            fenced = furniture.trees_within_a_fence(tuning::CLOSURE_BARRIER_DEPTH);
            &fenced[..]
        } else {
            furniture.trees()
        };
        for tree in trees {
            self.stand_in_the_park(city, tree, asked);
        }
        for thing in furniture.solids() {
            if thing.stops_a_chaser() && shows(map, thing.at()) {
                self.chaser_stops.push(thing.tiles_under(map.grid()));
            }
        }
    }

    fn stand_bench(&mut self, bench: &ParkStanding, asked: &mut Asked<'_>) {
        let at = bench.at();
        let way = bench.way().unwrap_or(park_seat::SOUTH);
        let foot = park_seat::foot(way);
        let free = asked.laid(
            Layer::Entities,
            at.y(),
            &park_seat::bench_picture(way),
            at - park_seat::BENCH_GROUND,
        );
        let shadow = asked.shadow(
            &park_seat::bench_shadow(way),
            at - park_seat::BENCH_SHADOW_GROUND,
        );
        self.day.push(Thing::new(
            at.y(),
            Look::Seat {
                free: free.into_iter().collect(),
                free_shadows: shadow.into_iter().collect(),
                taken: Vec::new(),
                taken_shadows: Vec::new(),
                at,
                is_taken: false,
            },
            Vec::new(),
            asked.pictures,
        ));
        self.add_foot(at, foot, false);
    }

    /// Stands one thing of a park: a lamp has its light, the swings the picture with their western seat taken, and the
    /// sandbox its front plank apart, sorted by its near edge so that whoever plays in it is between them.
    fn stand_in_the_park(
        &mut self,
        city: CityNow<'_>,
        standing: &ParkStanding,
        asked: &mut Asked<'_>,
    ) {
        let at = standing.at();
        let named = standing.thing();
        let thing = if named == "bin" {
            self.bin(at, asked)
        } else {
            self.other_of_a_park(at, named, asked)
        };
        // Nothing of a thing outside the authored scene is stood, and the scene is asked where the thing sorts: the
        // sandbox's box at its far edge and its front plank at its near one, so a window's edge can part the two.
        if let Some((thing, foot, is_round)) = thing
            && shows(city.map, Vec2::new(at.x(), thing.feet))
        {
            self.day.push(thing);
            if let Some(foot) = foot {
                self.add_foot(at, foot, is_round);
            }
        }
        if named == "sandbox" {
            self.front_of_the_sandbox(city.map, at, asked);
        }
    }

    fn bin(&mut self, at: Vec2, asked: &mut Asked<'_>) -> Option<(Thing, Option<Rect>, bool)> {
        let drawn = asked.laid(
            Layer::Entities,
            at.y(),
            park_bin::PICTURE,
            at - park_bin::GROUND,
        );
        let shadow = asked.shadow(park_bin::SHADOW, at - park_bin::SHADOW_GROUND);
        let thing = Thing::still(
            at.y(),
            drawn.into_iter().collect(),
            shadow.into_iter().collect(),
            asked.pictures,
        );
        Some((thing, Some(park_bin::FOOT), false))
    }

    fn other_of_a_park(
        &mut self,
        at: Vec2,
        named: &str,
        asked: &mut Asked<'_>,
    ) -> Option<(Thing, Option<Rect>, bool)> {
        let picture = park_things::picture(named);
        let shadow_name = park_things::shadow(named);
        let corner = at - park_things::ground(&picture);
        let shadow_corner = at - park_things::shadow_ground(&shadow_name);
        if named == "park_lamp" {
            let drawn = asked.laid(Layer::Entities, at.y(), &picture, corner)?;
            let lit_name = park_things::picture("park_lamp_lit");
            let lit = asked.laid(Layer::Entities, at.y(), &lit_name, corner)?;
            let glass = asked.find(&park_things::picture("park_lamp_glass"))?;
            let pool = asked.find(POOL)?;
            let size = asked.size(POOL);
            let glass_on = park_things::drawn(named);
            let light = LampLight {
                glass: (glass, Rect::at(at + glass_on.position, glass_on.size)),
                pool: Some((pool, Rect::at(at - size * 0.5, size))),
            };
            let shadow = asked.shadow(&shadow_name, shadow_corner);
            let thing = Thing::new(
                at.y(),
                Look::Lamp {
                    unlit: drawn,
                    lit,
                    light,
                },
                shadow.into_iter().collect(),
                asked.pictures,
            );
            return Some((thing, None, false));
        }
        let foot = park_things::FEET
            .iter()
            .find(|(of, _)| *of == named)
            .map(|&(_, foot)| foot);
        let is_round = matches!(named, "fountain" | "statue" | "round_bed")
            || park_things::TREES.contains(&named);
        // The sandbox is sorted by its far edge, so that whoever plays in it is before it.
        let feet = match (named, foot) {
            ("sandbox", Some(foot)) => sorted_at(at, foot.position.y()),
            _ => at.y(),
        };
        let drawn = asked.laid(Layer::Entities, feet, &picture, corner);
        let shadow: Vec<Shadow> = asked
            .shadow(&shadow_name, shadow_corner)
            .into_iter()
            .collect();
        let thing = if named == "swing" {
            let taken = asked.laid(Layer::Entities, feet, park_things::SWINGS_TAKEN, corner);
            let taken_shadow = asked.shadow(park_things::SWINGS_TAKEN_SHADOW, shadow_corner);
            Thing::new(
                feet,
                Look::Seat {
                    free: drawn.into_iter().collect(),
                    free_shadows: shadow,
                    taken: taken.into_iter().collect(),
                    taken_shadows: taken_shadow.into_iter().collect(),
                    at: Playground::seat_at(at),
                    is_taken: false,
                },
                Vec::new(),
                asked.pictures,
            )
        } else {
            Thing::still(feet, drawn.into_iter().collect(), shadow, asked.pictures)
        };
        Some((thing, foot, is_round))
    }

    fn front_of_the_sandbox(&mut self, map: &CityMap, at: Vec2, asked: &mut Asked<'_>) {
        let picture = park_things::picture("sandbox_front");
        let near = park_things::FEET
            .iter()
            .find(|(of, _)| *of == "sandbox")
            .map_or(0.0, |(_, foot)| foot.end().y());
        let feet = sorted_at(at, near);
        if !shows(map, Vec2::new(at.x(), feet)) {
            return;
        }
        let drawn = asked.laid(
            Layer::Entities,
            feet,
            &picture,
            at - park_things::ground(&picture),
        );
        self.day.push(Thing::still(
            feet,
            drawn.into_iter().collect(),
            Vec::new(),
            asked.pictures,
        ));
    }

    /// The body of a park's thing: its foot, round for what stands on a round one.
    fn add_foot(&mut self, at: Vec2, foot: Rect, is_round: bool) {
        if !foot.has_area() {
            return;
        }
        let center = at + foot.center();
        let shape = if is_round {
            let corners = (0..CORNERS)
                .map(|corner| {
                    let angle = base::angles::TAU * f64::from(corner) / f64::from(CORNERS);
                    Vec2::from_angle(angle) * foot.size * 0.5
                })
                .collect();
            SolidShape::Outline(corners)
        } else {
            SolidShape::Rectangle(foot.size * 0.5)
        };
        self.solids.push(Body::new(center, shape, SolidOf::Park));
    }
}

/// The height a thing sorts at that stands `down` below `at`: of a place, so narrowed to 32 bits as the place of the
/// old node is.
fn sorted_at(at: Vec2, down: f64) -> f64 {
    Vec2::new(at.x(), at.y() + down).y()
}

#[cfg(test)]
mod tests;
