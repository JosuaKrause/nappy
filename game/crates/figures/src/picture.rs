//! One picture of a look, found once.

use base::{Rect, Vec2};
use paint::{PictureId, Pictures, Region};

/// A picture by its number, with where its part lies, which the question whether a figure covers a place needs.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Picture {
    pub(crate) id: PictureId,
    pub(crate) region: Region,
}

impl Picture {
    /// The ground that has anything on it when the picture stands with the middle of its lower edge at `foot`: what is
    /// empty round it is left out.
    pub(crate) fn inked(&self, foot: Vec2) -> Rect {
        let size = self.region.size;
        let corner = foot - Vec2::new(size.x() * 0.5, size.y());
        Rect::at(corner + self.region.at, self.region.rect.size)
    }
}

/// Finds a look's pictures and keeps the names the table has none for, which the root writes into the log.
pub(crate) struct Finder<'a> {
    pictures: &'a dyn Pictures,
    missing: Vec<String>,
}

impl<'a> Finder<'a> {
    pub(crate) fn new(pictures: &'a dyn Pictures) -> Self {
        Self {
            pictures,
            missing: Vec::new(),
        }
    }

    pub(crate) fn find(&mut self, name: &str) -> Option<Picture> {
        let Some(id) = self.pictures.find(name) else {
            self.missing.push(name.to_owned());
            return None;
        };
        let region = self.pictures.region(id);
        Some(Picture { id, region })
    }

    /// Each name once, however often it was asked: a mirrored way asks for the pictures of another.
    pub(crate) fn missing(mut self) -> Vec<String> {
        self.missing.sort_unstable();
        self.missing.dedup();
        self.missing
    }
}

#[cfg(test)]
mod tests;
