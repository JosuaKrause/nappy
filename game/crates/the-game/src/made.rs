//! What is there once for the page: the table of the pictures, their sizes, and every look.

use base::Json;
use figures::HerLook;
use houses::RoofSilhouettes;
use paint::{Pictures, SheetId};
use painter::Table;
use rows::PictureSizes;
use std::rc::Rc;
use water_and_edge::{EdgeLook, FountainWater};

/// The one kind of fountain whose water moves: the park's, by its name in the parks' table.
pub(crate) const FOUNTAIN: &str = "fountain";

/// The texts the page fetches before there is a game.
#[derive(Clone, Copy, Debug)]
pub struct Files<'a> {
    /// The bake's table of where each picture is.
    pub regions: &'a str,
    /// How large each was drawn, and what of it is on its sheet.
    pub sizes: &'a str,
}

/// All that is made once and read from then on.
pub struct Made {
    pub(crate) pictures: Table,
    pub(crate) sizes: Rc<PictureSizes>,
    pub(crate) outlines: RoofSilhouettes,
    pub(crate) her: HerLook,
    pub(crate) edge: EdgeLook,
    pub(crate) fountain: FountainWater,
    problems: Vec<String>,
}

impl Made {
    /// Reads the tables and looks every picture up. Without them there is no game, so what is wrong with them is the answer.
    pub fn of(files: &Files<'_>) -> Result<Self, String> {
        let pictures = Table::read(files.regions).map_err(|fault| fault.0)?;
        let file = Json::parse(files.sizes).map_err(|_| "the pictures' sizes are no JSON")?;
        let sizes = PictureSizes::read(&file)?;
        let mut problems = Vec::new();
        let outlines = RoofSilhouettes::read(&file, &sizes).unwrap_or_else(|why| {
            problems.push(format!("what stands on the roofs throws no shade: {why}"));
            RoofSilhouettes::default()
        });
        let her = HerLook::new(&pictures);
        let edge = EdgeLook::new(&pictures);
        let lacks = |name: &str| format!("no sheet has the picture {name}");
        problems.extend(her.missing().iter().map(|name| lacks(name)));
        problems.extend(edge.missing().map(lacks));
        Ok(Self {
            fountain: FountainWater::new(FOUNTAIN, &pictures),
            sizes: Rc::new(sizes),
            pictures,
            outlines,
            her,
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
