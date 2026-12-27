//! One street put together through `paint`'s heads alone, in the old game's order: a house and the shadow it throws, a
//! lamp at dusk, a tree behind her and one before her, the sea's edge, and herself with the stroller. It compiles and
//! nothing here runs: what it asks and does not find is what `paint` misses.
#![allow(dead_code, reason = "calls that have to compile, and no game")]

use base::{Cell, Color, DrawKind, Rect, TileGrid, Vec2, ground_shape, palette, sixteen_direction};
use paint::*;
use ports::HerSeen;
use rows::{fixture_kinds, ground_tiles, picture_sizes::PictureSizes, tree_pictures};

/// The ground as `scenery_ground.gd` lays it: each tile's floor, a curb's edge over it, the water.
struct GroundLook {
    grid: TileGrid,
    tiles: Vec<(Cell, i64, u32)>,
    harbor: Harbor,
}

impl Look<()> for GroundLook {
    fn draw(&self, (): &(), _between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        for (tile, source, which) in &self.tiles {
            let on = self
                .grid
                .rect_of(base::CellRect::at(*tile, Cell::new(1, 1)));
            if !list.shows(on) {
                continue;
            }
            if *source == ground_tiles::WATER {
                self.harbor.lay_water(on, list);
                continue;
            }
            let Some(picture) = pictures.of_the_ground(*source, *which) else {
                continue;
            };
            let period = pictures.region(picture).size;
            for part in cut::parts(on, period, Vec2::default()) {
                let from = cut::offset_of(part.position, period, Vec2::default());
                let what = Shape::Part {
                    picture,
                    part: Rect::at(from, part.size),
                    on: part,
                };
                list.add(Drawn::new(Layer::Ground, on.end().y(), what));
            }
            if *source == ground_tiles::BULKHEAD {
                self.harbor.lay_on_the_wall(on, list);
            }
        }
    }
}

/// A house as `building.gd` draws it, with the city's shade lent for the one picture.
struct HouseNow<'a> {
    roof: &'a Roof,
    foot: Vec2,
    drawn: Rect,
    shades: &'a dyn Shades,
}

struct HouseLook;

impl Look<HouseNow<'_>> for HouseLook {
    fn draw(
        &self,
        seen: &HouseNow<'_>,
        _between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        if !list.shows(seen.drawn) {
            return;
        }
        let feet = seen.foot.y();
        let is_lit = list.now().daylight < 0.4 && list.now().is_powered;
        // The wall, a piece of it cut at the roof, a window lit or not, the roof's shade, and what stands on the roof.
        if let Some(wall) = pictures.find("illustrated/city/brick_wall") {
            let part = Rect::new(0.0, 0.0, pictures.region(wall).size.x(), 40.0);
            let what = Shape::part_in_place(wall, part, seen.drawn.position);
            list.add(Drawn::new(Layer::Entities, feet, what).tinted(palette::OUTLINE));
        }
        let window = if is_lit { "window_lit" } else { "window" };
        if let Some(window) = pictures.find(window) {
            let point = Vec2::new(16.0, 60.0);
            let what = Shape::by_its_point(window, point, seen.foot, pictures);
            list.add(Drawn::new(Layer::Entities, feet, what));
        }
        let shade = seen.shades.on_roof(seen.roof.lot);
        shade.draw(Layer::Entities, feet, list);
        for thing in &seen.roof.things {
            if let Some(picture) = pictures.find(thing.picture) {
                let size = pictures.region(picture).size * thing.scale;
                let mut unit = Drawn::standing(picture, thing.foot, Some(size), false, pictures);
                unit.feet = feet;
                list.add(unit);
            }
        }
    }
}

/// A street lamp as `fixture_sprite.gd` draws it.
struct LampLook {
    row: fixture_kinds::Row,
    faces: Cell,
}

impl Look<Vec2> for LampLook {
    fn draw(&self, at: &Vec2, _between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let strength = list.now().lamps;
        let names = [
            self.row.shadow(self.faces),
            self.row.picture(self.faces, strength > 0.0),
            self.row.glass(self.faces),
            self.row.ground_light().to_owned(),
        ];
        let [Some(shadow), Some(post), Some(glass), Some(pool)] =
            names.map(|name| pictures.find(&name))
        else {
            return;
        };
        let corner = *at - self.row.foot_on_shadow();
        cast(&[Shadow::Rendered(shadow, corner)], *at, pictures, list);
        let foot = self.row.foot_on_picture(self.faces);
        let on = Rect::at(*at - foot, pictures.region(post).size);
        let what = Shape::by_its_point(post, foot, *at, pictures);
        list.add(Drawn::new(Layer::Entities, at.y(), what));
        let size = pictures.region(pool).size;
        let middle = *at + self.row.light_on_ground(self.faces);
        LampLight {
            glass: (glass, on),
            pool: Some((pool, Rect::at(middle - size * 0.5, size))),
        }
        .shine(strength, Layer::Entities, at.y(), list);
    }
}

/// A street tree as `prop.gd` draws it: which tree, and where.
struct TreeLook {
    sizes: PictureSizes,
}

impl Look<(i64, Vec2)> for TreeLook {
    fn draw(
        &self,
        (variant, at): &(i64, Vec2),
        _between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let shape = tree_pictures::street_tree_shape(&self.sizes, *variant);
        let ovals: Vec<Shadow> = shape
            .shadow_ovals(*at)
            .into_iter()
            .map(Shadow::Oval)
            .collect();
        cast(&ovals, *at, pictures, list);
        if let Some(tree) = pictures.find(tree_pictures::region(*variant)) {
            let size = tree_pictures::street_tree_size(&self.sizes, *variant);
            let is_mirrored = variant.abs() % 4 < 2;
            list.add(Drawn::standing(
                tree,
                *at,
                Some(size),
                is_mirrored,
                pictures,
            ));
        }
    }
}

/// She and the stroller, as `pushing_figure.gd` draws them.
struct HerLook;

impl Look<HerSeen> for HerLook {
    fn draw(&self, her: &HerSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        if !her.is_shown {
            return;
        }
        let at = her.place_before + (her.place - her.place_before) * between;
        let stride = base::DrawnStep::between_ticks(her.stride, her.covered_last_step, between);
        let way = sixteen_direction::WAYS[usize::from(her.way)];
        let number = (stride * 32.0) as i64 % 32;
        let shine = her.doorway.map_or(Shine::Plain, Shine::Doorway);
        for (word, layer) in [("shadow", Layer::Shadows), ("body", Layer::Entities)] {
            let Some(picture) = pictures.find(&format!("illustrated/her/{word}_{way}_{number}"))
            else {
                continue;
            };
            let point = Vec2::new(60.0, 100.0);
            if layer == Layer::Shadows {
                cast(&[Shadow::Rendered(picture, at - point)], at, pictures, list);
                continue;
            }
            let what = Shape::by_its_point(picture, point, at, pictures);
            list.add(Drawn::new(layer, at.y(), what).shining(shine));
        }
    }
}

/// What the root holds of this street.
struct Street {
    ground: GroundLook,
    roofs: Vec<(Roof, Vec2, Rect)>,
    lamp: (LampLook, Vec2),
    trees: [(i64, Vec2); 2],
    look_of_trees: TreeLook,
}

/// The root's drawing of one picture, from what changed since the one before to the list the painter reads.
fn draw_the_street(
    street: &Street,
    shades: &dyn Shades,
    her: &HerSeen,
    (view, seconds, left_of_the_day): (Rect, f64, f64),
    pictures: &dyn Pictures,
    list: &mut DrawList,
) {
    let is_powered = true;
    list.begin(PictureNow {
        view,
        seconds,
        light: lit_by_a_blast(light_of_the_day(left_of_the_day, 2), 0.0),
        daylight: left_of_the_day,
        lamps: street_lamps_strength(left_of_the_day, is_powered),
        is_powered,
    });
    list.count_as(DrawKind::Scenery);
    street.ground.draw(&(), 1.0, pictures, list);
    shades.on_the_ground(view).draw(Layer::Ground, 0.0, list);
    for (roof, foot, drawn) in &street.roofs {
        let seen = HouseNow {
            roof,
            foot: *foot,
            drawn: *drawn,
            shades,
        };
        HouseLook.draw(&seen, 1.0, pictures, list);
    }
    let (lamp, at) = &street.lamp;
    lamp.draw(at, 1.0, pictures, list);
    for tree in &street.trees {
        street.look_of_trees.draw(tree, 1.0, pictures, list);
    }
    list.count_as(DrawKind::Player);
    let from = list.drawn().len();
    HerLook.draw(her, 0.5, pictures, list);
    let glow = HaloNow {
        color: Color::WHITE,
        strength: 0.75,
    };
    trace_halo(glow, 0, from, list);
    let _record = list.counts();
    list.sort();
    let _to_load = list.sheets(pictures);
}

/// What the painter reads: which px of a sheet go where, what is cut away round a picture known nowhere else.
fn what_the_painter_takes(list: &DrawList, pictures: &dyn Pictures) -> Vec<(SheetId, Rect, Rect)> {
    let mut taken = Vec::new();
    for thing in list.drawn() {
        let (picture, part, on) = match &thing.what {
            Shape::Picture { picture, on, .. } => {
                let whole = Rect::at(Vec2::default(), pictures.region(*picture).size);
                (*picture, whole, *on)
            }
            Shape::Part { picture, part, on } => (*picture, *part, *on),
            Shape::Tiled { .. }
            | Shape::Filled(_)
            | Shape::Outline(_)
            | Shape::Line(..)
            | Shape::Slanted { .. }
            | Shape::Faded { .. }
            | Shape::Harbor { .. }
            | Shape::Text { .. } => continue,
        };
        let region = pictures.region(picture);
        if let Some((from, to)) = region.cut(part, on) {
            taken.push((region.sheet, from, to));
        }
    }
    taken
}

/// What the ring round the ground a debug view draws is made of.
fn outline_of_an_oval(oval: Rect, list: &mut DrawList) {
    let outline = ground_shape::GroundShape::oval_outline(oval);
    list.add(Drawn::new(
        Layer::Debug,
        oval.end().y(),
        Shape::Line(outline, 1.0),
    ));
}
