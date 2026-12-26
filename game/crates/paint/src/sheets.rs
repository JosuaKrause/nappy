//! The sheets of pictures, and the table that says where on them each picture is.

use base::{Rect, Vec2};

/// A sheet, by its line in the table. A page and a building's sheet are the same to this crate.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct SheetId(pub u16);

/// A picture, by its line in the table. A look asks for it once by its name and keeps the number.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct PictureId(pub u32);

/// Where a picture is.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Region {
    pub sheet: SheetId,
    /// The part of the picture the sheet holds, on the sheet, in px. **What is empty round a picture is cut away**, so this
    /// is less than the picture; one px of it is one px of the picture.
    pub rect: Rect,
    /// Where on the whole picture that part begins.
    pub at: Vec2,
    /// The whole picture's size, the empty part round it included: what a look measures by, and how large it is drawn
    /// where nobody says otherwise.
    pub size: Vec2,
    /// The picture's colors are numbers, looked up in a row of colors ([`crate::Shine::ByNumber`]).
    pub is_by_number: bool,
}

impl Region {
    /// Where to take `part` of the picture from the sheet, and where to lay that when all of `part` is laid into `on`:
    /// smaller than `on` by what was cut away. `None` where nothing of it is on the sheet. The one place that knows of the
    /// cutting: a look names parts of the whole picture.
    pub fn cut(&self, part: Rect, on: Rect) -> Option<(Rect, Rect)> {
        let shown = part.intersection(Rect::at(self.at, self.rect.size));
        if !shown.has_area() {
            return None;
        }
        let (across, down) = (on.size.x() / part.size.x(), on.size.y() / part.size.y());
        let into = shown.position - part.position;
        Some((
            Rect::at(self.rect.position + (shown.position - self.at), shown.size),
            Rect::new(
                on.position.x() + into.x() * across,
                on.position.y() + into.y() * down,
                shown.size.x() * across,
                shown.size.y() * down,
            ),
        ))
    }
}

/// The table of every picture. The painter holds the one read from the baked table (`regions.json`, version 1); a look
/// is handed it to find its pictures. Replaces what looks ask of `AtlasLibrary` and `AtlasTable`; what loads a sheet and
/// lets go of it is the shell's, which reads the list of a step for the sheets it names ([`crate::DrawList::sheets`]).
pub trait Pictures {
    /// The picture of this name, `None` where the table has none: a look then draws nothing and says so in the log,
    /// since a missing picture stops no day.
    fn find(&self, name: &str) -> Option<PictureId>;
    fn region(&self, picture: PictureId) -> Region;
    fn name(&self, picture: PictureId) -> &str;
    /// The picture a piece of ground is laid with: its number in [`rows::ground_tiles`] or in the ground's kit, and for
    /// the grass which of its eight. The grass with its clumps and the curbs in the route's yellow are put together when the
    /// sheets are baked, so that the game composes no picture. `None` and a line in the log for a number without one.
    /// Replaces `src/visuals/ground_layers.gd` and `src/city/ground_sheet.gd`.
    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId>;
}

/// A table with the pictures it is given, each alone on a sheet.
#[derive(Clone, Debug, Default)]
pub struct FakePictures(pub Vec<(String, Vec2)>);

impl Pictures for FakePictures {
    fn find(&self, name: &str) -> Option<PictureId> {
        let line = self.0.iter().position(|(here, _)| here == name)?;
        u32::try_from(line).ok().map(PictureId)
    }
    fn region(&self, picture: PictureId) -> Region {
        let size = self.0[picture.0 as usize].1;
        let sheet = SheetId(u16::try_from(picture.0).expect("a test's few pictures"));
        Region {
            sheet,
            rect: Rect::at(Vec2::default(), size),
            at: Vec2::default(),
            size,
            is_by_number: false,
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.0[picture.0 as usize].0
    }
    /// Answers with the picture named `ground/<source>/<which>`.
    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId> {
        self.find(&format!("ground/{source}/{which}"))
    }
}

#[cfg(test)]
mod tests;
