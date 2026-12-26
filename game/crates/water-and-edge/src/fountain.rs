//! The water of a fountain in a park, over the still picture of its stone. Replaces `src/city/fountain_water.gd`.

use base::{Rect, Vec2, floats};
use paint::{DrawList, Drawn, Layer, Look, PictureId, Pictures, Shape};
use rows::park_things::{self, PICTURE_SECONDS, WATER_FRAMES};

/// The water of one kind of fountain: `WATER_FRAMES` pictures that go round, each standing `PICTURE_SECONDS`. Which
/// shows is told by the scenery's clock alone, which stands while the game is stopped, so nothing is kept or stepped.
/// Seen by the place its fountain stands at, the middle of its footing.
#[derive(Clone, Debug)]
pub struct FountainWater {
    /// Each frame's picture and the point of its ground on it.
    frames: [Option<(PictureId, Vec2)>; WATER_FRAMES as usize],
}

impl FountainWater {
    /// The water of `fountain`, by its name in the parks' table, its pictures found once.
    pub fn new(fountain: &str, pictures: &dyn Pictures) -> Self {
        let frames = std::array::from_fn(|frame| {
            let region = park_things::water(fountain, frame as i64);
            let picture = pictures.find(&region)?;
            Some((picture, park_things::ground(&region)))
        });
        Self { frames }
    }
}

/// Which picture shows at this second of the scenery's clock.
fn frame_at(seconds: f64) -> usize {
    let round = PICTURE_SECONDS * WATER_FRAMES as f64;
    let ran = floats::fmod(floats::maxf(seconds, 0.0), round);
    (floats::floori(ran / PICTURE_SECONDS) % WATER_FRAMES) as usize
}

impl Look<Vec2> for FountainWater {
    fn draw(&self, seen: &Vec2, _between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some((picture, ground)) = self.frames[frame_at(list.now().seconds)] else {
            return;
        };
        let on = Rect::at(*seen - ground, pictures.region(picture).size);
        if list.shows(on) {
            list.add(Drawn::new(
                Layer::Entities,
                seen.y(),
                Shape::picture(picture, on),
            ));
        }
    }
}

#[cfg(test)]
mod tests;
