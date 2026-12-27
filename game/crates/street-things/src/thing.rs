//! One thing that stands: what it looks like, where it is, and what of it changes.

use base::{Cell, Rect, Vec2};
use paint::{Drawn, LampLight, Layer, PictureId, Pictures, Shadow, Shape, Shine};
use rows::crane_load;

/// A thing as it is drawn. Its pictures, their places and their feet are worked out when it is made.
#[derive(Debug, Clone)]
pub(crate) struct Thing {
    /// Everything its pictures and shadows cover: what the view is asked.
    pub bounds: Rect,
    /// Where it stands, by which it sorts.
    pub feet: f64,
    pub look: Look,
    pub shadows: Vec<Shadow>,
    /// The street tree's pit, for a tree that falls.
    pub pit: Option<Cell>,
    pub is_hidden: bool,
}

/// What of a thing is drawn.
#[derive(Debug, Clone)]
pub(crate) enum Look {
    /// The same for the whole day.
    Still(Vec<Drawn>),
    /// A lamp, a street's or a park's: its own picture lit or not, and its light.
    Lamp {
        unlit: Drawn,
        lit: Drawn,
        light: LampLight,
    },
    /// A signal head: red, amber, green, dark.
    Head {
        /// Where it stands, which a day's region wall takes down.
        place: Vec2,
        junction: Cell,
        arm_is_vertical: bool,
        by_lamp: [Option<Drawn>; 4],
    },
    /// A light for people on foot: its post with the red figure, the green one, dark; and the glows of the two figures.
    Walk {
        junction: Cell,
        post: [Option<Drawn>; 3],
        glow: [Option<Drawn>; 2],
    },
    /// The load of a crane, or its shadow: a loop of pictures that goes round by the scenery's clock.
    Load {
        turns: crane_load::Loop,
        frames: Vec<Drawn>,
        begins_at: f64,
    },
    /// A bench or the swings, which somebody may have: drawn free, or as they are with the seat taken.
    Seat {
        free: Vec<Drawn>,
        free_shadows: Vec<Shadow>,
        taken: Vec<Drawn>,
        taken_shadows: Vec<Shadow>,
        at: Vec2,
        is_taken: bool,
    },
}

impl Thing {
    /// A thing of these pictures and shadows that sorts at `feet`; its bounds are what they cover.
    pub fn new(feet: f64, look: Look, shadows: Vec<Shadow>, pictures: &dyn Pictures) -> Self {
        let mut thing = Self {
            bounds: Rect::default(),
            feet,
            look,
            shadows,
            pit: None,
            is_hidden: false,
        };
        thing.bounds = thing.cover(pictures);
        thing
    }

    /// The same, never changing.
    pub fn still(
        feet: f64,
        drawn: Vec<Drawn>,
        shadows: Vec<Shadow>,
        pictures: &dyn Pictures,
    ) -> Self {
        Self::new(feet, Look::Still(drawn), shadows, pictures)
    }

    /// Takes or frees a seat, where this is one and its place is among `seats`.
    pub fn seat(&mut self, seats: &[Vec2]) {
        if let Look::Seat { at, is_taken, .. } = &mut self.look {
            *is_taken = seats.contains(at);
        }
    }

    fn cover(&self, pictures: &dyn Pictures) -> Rect {
        let mut found: Option<Rect> = None;
        let mut add = |rect: Rect| {
            found = Some(found.map_or(rect, |so_far| so_far.merge(rect)));
        };
        let mut drawn = |one: &Drawn| {
            if let Some(rect) = rect_of(&one.what) {
                add(rect);
            }
        };
        match &self.look {
            Look::Still(all) => all.iter().for_each(&mut drawn),
            Look::Lamp { unlit, lit, light } => {
                drawn(unlit);
                drawn(lit);
                add(light.glass.1);
                if let Some((_, pool)) = light.pool {
                    add(pool);
                }
            }
            Look::Head { by_lamp, .. } => by_lamp.iter().flatten().for_each(&mut drawn),
            Look::Walk { post, glow, .. } => {
                post.iter().flatten().for_each(&mut drawn);
                glow.iter().flatten().for_each(&mut drawn);
            }
            Look::Load { frames, .. } => frames.iter().for_each(&mut drawn),
            Look::Seat {
                free,
                free_shadows,
                taken,
                taken_shadows,
                ..
            } => {
                free.iter().chain(taken).for_each(&mut drawn);
                for shadow in free_shadows.iter().chain(taken_shadows) {
                    add(shadow_rect(shadow, pictures));
                }
            }
        }
        for shadow in &self.shadows {
            add(shadow_rect(shadow, pictures));
        }
        found.unwrap_or_default()
    }
}

fn shadow_rect(shadow: &Shadow, pictures: &dyn Pictures) -> Rect {
    match *shadow {
        Shadow::Oval(on) => on,
        Shadow::Rendered(picture, at) => Rect::at(at, pictures.region(picture).size),
    }
}

fn rect_of(shape: &Shape) -> Option<Rect> {
    match shape {
        Shape::Picture { on, .. } | Shape::Part { on, .. } | Shape::Tiled { on, .. } => Some(*on),
        Shape::Filled(on) => Some(*on),
        Shape::Faded { whole, .. } => Some(*whole),
        Shape::Outline(corners) => corners.first().map(|&first| {
            corners
                .iter()
                .fold(Rect::at(first, Vec2::ZERO), |so_far, &corner| {
                    so_far.expand(corner)
                })
        }),
        Shape::Line(..) | Shape::Slanted { .. } | Shape::Harbor { .. } | Shape::Text { .. } => None,
    }
}

/// The table, and the names it did not have: what a thing is made with.
pub(crate) struct Asked<'a> {
    pub pictures: &'a dyn Pictures,
    pub missing: &'a mut Vec<String>,
}

impl Asked<'_> {
    /// The number of the picture of this name, `None` and a line in the log where the table has none.
    pub fn find(&mut self, name: &str) -> Option<PictureId> {
        let found = self.pictures.find(name);
        if found.is_none() && !self.missing.iter().any(|one| one == name) {
            self.missing.push(name.to_string());
        }
        found
    }

    /// The whole size of the picture of this name, none where the table has none.
    pub fn size(&mut self, name: &str) -> Vec2 {
        self.find(name)
            .map_or(Vec2::ZERO, |picture| self.pictures.region(picture).size)
    }

    /// The picture at its own size with its top left corner at `corner`.
    pub fn laid(&mut self, layer: Layer, feet: f64, name: &str, corner: Vec2) -> Option<Drawn> {
        let picture = self.find(name)?;
        let on = Rect::at(corner, self.pictures.region(picture).size);
        Some(Drawn::new(layer, feet, Shape::picture(picture, on)))
    }

    /// The picture standing with the middle of its bottom edge at `foot`, at its own size or at `size`.
    pub fn standing(
        &mut self,
        feet: f64,
        name: &str,
        foot: Vec2,
        size: Option<Vec2>,
        is_mirrored: bool,
    ) -> Option<Drawn> {
        let picture = self.find(name)?;
        let mut drawn = Drawn::standing(picture, foot, size, is_mirrored, self.pictures);
        drawn.feet = feet;
        Some(drawn)
    }

    /// A rendered shadow with its top left corner at `corner`.
    pub fn shadow(&mut self, name: &str, corner: Vec2) -> Option<Shadow> {
        self.find(name)
            .map(|picture| Shadow::Rendered(picture, corner))
    }
}

/// Lays a picture over what is under it in its own color, whatever the light of the day.
pub(crate) fn unshaded(drawn: Drawn) -> Drawn {
    drawn.shining(Shine::InItsOwnColor)
}
