//! What is there once for the page: the table of the pictures, their sizes, and every look.

mod table_file;

use figures::{CrowdLook, HerLook};
use houses::RoofSilhouettes;
use paint::{Pictures, SheetId};
use painter::Table;
use rows::PictureSizes;
use std::rc::Rc;
use water_and_edge::{EdgeLook, FountainWater};

/// The one kind of fountain whose water moves: the park's, by its name in the parks' table.
pub(crate) const FOUNTAIN: &str = "fountain";

/// All that is made once and read from then on.
pub struct Made {
    pub(crate) pictures: Table,
    pub(crate) sizes: Rc<PictureSizes>,
    pub(crate) outlines: RoofSilhouettes,
    pub(crate) her: HerLook,
    pub(crate) crowd: CrowdLook,
    pub(crate) edge: EdgeLook,
    pub(crate) fountain: FountainWater,
    problems: Vec<String>,
}

impl Made {
    /// Reads the table and looks every picture up. Without it there is no game, so what is wrong with it is the answer.
    pub fn of(table: &str) -> Result<Self, String> {
        let (pictures, sizes, rest) = table_file::read(table)?;
        let mut problems = Vec::new();
        let outlines = RoofSilhouettes::read(&rest, &sizes).unwrap_or_else(|why| {
            problems.push(format!("what stands on the roofs throws no shade: {why}"));
            RoofSilhouettes::default()
        });
        let her = HerLook::new(&pictures);
        let crowd = CrowdLook::new(&pictures);
        let edge = EdgeLook::new(&pictures);
        let lacks = |name: &str| format!("no sheet has the picture {name}");
        problems.extend(her.missing().iter().map(|name| lacks(name)));
        problems.extend(crowd.missing().iter().map(|name| lacks(name)));
        problems.extend(edge.missing().map(lacks));
        Ok(Self {
            fountain: FountainWater::new(FOUNTAIN, &pictures),
            sizes: Rc::new(sizes),
            pictures,
            outlines,
            her,
            crowd,
            edge,
            problems,
        })
    }

    pub fn pictures(&self) -> &dyn Pictures {
        &self.pictures
    }

    /// The name of a sheet, `None` past the last.
    pub fn sheet(&self, sheet: SheetId) -> Option<&str> {
        self.pictures.sheet(sheet)
    }

    /// What is not as it should be, a line each, for the log.
    pub fn problems(&self) -> &[String] {
        &self.problems
    }
}

#[cfg(test)]
mod tests;
