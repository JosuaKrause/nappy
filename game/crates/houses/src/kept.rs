//! What a house has on the draw list, written once and kept until something of the house changes. Replaces the retained
//! drawing of `src/city/building.gd`.

use crate::house::{Dressed, House, Light, Piece, VENT_ROTOR, VENT_ROTOR_B};
use base::{Rect, Vec2, front_grid::TILE};
use paint::{DrawList, Drawn, Layer, PictureId, Pictures, Shades, Shape, Turn};
use rows::{PictureSizes, event_pictures};

/// How long a vent's rotor shows one of its two pictures, in seconds.
const ROTOR_TURNS_EVERY: f64 = 1.4;

/// One house's pictures, where they lie in the world.
#[derive(Clone, Debug)]
pub(crate) struct Kept {
    /// The ground they lie in, whatever of the house changes.
    bounds: Rect,
    drawn: Vec<Drawn>,
    /// Which of them are a vent's rotor, whose picture is changed in its place.
    rotors: Vec<usize>,
    rotor: [Option<PictureId>; 2],
    shows_the_second: bool,
    /// The light it was laid in, and how many of its windows were lit then; `None` once something else of it changed.
    laid_in: Option<(Light, usize)>,
}

impl Kept {
    pub(crate) fn of(house: &House, sizes: &PictureSizes) -> Self {
        Self {
            bounds: bounds_of(house, sizes),
            drawn: Vec::new(),
            rotors: Vec::new(),
            rotor: [None; 2],
            shows_the_second: false,
            laid_in: None,
        }
    }

    pub(crate) fn bounds(&self) -> Rect {
        self.bounds
    }

    /// Something of the house changed: it is laid anew when it is next seen.
    pub(crate) fn let_go(&mut self) {
        self.laid_in = None;
    }

    /// Lays the house anew where it is not as it was laid, and says whether it was. A light that went on in no window of it
    /// changes nothing.
    pub(crate) fn bring_up_to_date(
        &mut self,
        house: &House,
        light: Light,
        shades: &dyn Shades,
        pictures: &dyn Pictures,
    ) -> bool {
        if let Some((in_light, _)) = self.laid_in
            && in_light == light
        {
            return false;
        }
        let lit = house.lit_at(light.share);
        if let Some((in_light, were_lit)) = self.laid_in
            && in_light.has_power == light.has_power
            && were_lit == lit
        {
            self.laid_in = Some((light, lit));
            return false;
        }
        self.laid_in = Some((light, lit));
        self.lay(house, light, shades, pictures);
        true
    }

    fn lay(&mut self, house: &House, light: Light, shades: &dyn Shades, pictures: &dyn Pictures) {
        let size_of = |name: &str| {
            let picture = pictures.find(name);
            picture.map_or(Vec2::ZERO, |picture| pictures.region(picture).size)
        };
        let Dressed {
            yard,
            roof,
            front,
            units,
        } = house.dressed(light, &size_of);
        self.drawn.clear();
        self.rotors.clear();
        self.rotor = [VENT_ROTOR, VENT_ROTOR_B].map(|name| pictures.find(name));
        self.shows_the_second = false;
        self.write(&yard, Layer::Buildings, house.place, pictures);
        self.write(&roof, Layer::Entities, house.place, pictures);
        if !house.is_a_yard() {
            let mut shade = DrawList::default();
            let feet = house.place.y();
            shades
                .on_roof(house.lot)
                .draw(Layer::Entities, feet, &mut shade);
            self.drawn.extend_from_slice(shade.drawn());
        }
        self.write(&front, Layer::Entities, house.place, pictures);
        self.write(&units, Layer::Entities, house.place, pictures);
    }

    /// Every piece whose picture there is, from the house's own space into the world.
    fn write(&mut self, pieces: &[Piece], layer: Layer, place: Vec2, pictures: &dyn Pictures) {
        for piece in pieces {
            let Some(picture) = pictures.find(&piece.picture) else {
                continue;
            };
            if piece.picture == VENT_ROTOR {
                self.rotors.push(self.drawn.len());
            }
            let on = Rect::at(place + piece.on.position, piece.on.size);
            let what = match piece.part {
                Some(part) => Shape::Part { picture, part, on },
                None => Shape::Picture {
                    picture,
                    on,
                    turn: Turn {
                        angle: 0.0,
                        is_mirrored: piece.is_mirrored,
                    },
                },
            };
            self.drawn
                .push(Drawn::new(layer, place.y(), what).tinted(piece.tint));
        }
    }

    /// Its pictures at this second of the scenery's clock, by which the rotors turn.
    pub(crate) fn drawn_at(&mut self, seconds: f64) -> &[Drawn] {
        let is_second = (seconds / ROTOR_TURNS_EVERY) as i64 % 2 == 1;
        if is_second != self.shows_the_second {
            self.shows_the_second = is_second;
            let now = self.rotor[usize::from(is_second)];
            for line in &self.rotors {
                if let (Shape::Picture { picture, .. }, Some(now)) =
                    (&mut self.drawn[*line].what, now)
                {
                    *picture = now;
                }
            }
        }
        &self.drawn
    }
}

/// The ground a house's pictures lie in: its lot with the roof that goes on north of it, two tiles over that for what stands on
/// a roof, one round it, and the power station's stacks, which stand higher than all of it.
fn bounds_of(house: &House, sizes: &PictureSizes) -> Rect {
    let goes_on = house.covers.goes_on.iter().copied().max().unwrap_or(0);
    let past = goes_on.max(0) as f64 * TILE;
    let size = house.size();
    let lot = Rect::at(house.place - Vec2::new(size.x() * 0.5, size.y()), size);
    let mut bounds = lot.grow_individual(TILE, past + TILE * 2.0, TILE, TILE);
    for thing in house.as_a_roof(None).things {
        let size = event_pictures::native_size(sizes, thing.picture) * thing.scale;
        let corner = thing.foot - Vec2::new(size.x() * 0.5, size.y());
        bounds = bounds.merge(Rect::at(corner, size));
    }
    bounds
}

#[cfg(test)]
mod tests;
