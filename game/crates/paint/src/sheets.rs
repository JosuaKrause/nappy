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
    /// On the sheet, in its px.
    pub rect: Rect,
    /// How large the picture is in the world, in px: the sheet may hold it at another size.
    pub size: Vec2,
    /// The picture's colors are numbers, looked up in a row of colors ([`crate::Shine::ByNumber`]).
    pub is_by_number: bool,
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
            size,
            is_by_number: false,
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.0[picture.0 as usize].0
    }
}
