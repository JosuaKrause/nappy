//! The table of every baked picture, read once from `pictures.txt`, which the bake writes
//! (`tools/bake-without-godot/src/table.rs` says its form). Replaces `src/visuals/atlas_table.gd`.
//!
//! **A line a picture and no tree built of it**, since the table is read before anything is drawn and a
//! phone reads it several times more slowly than a desktop computer.

use base::{Rect, Vec2};
use paint::{PictureId, Pictures, Region, SheetId};
use rows::{ground_kit, ground_tiles};
use std::collections::BTreeMap;

/// The first line of the table this reads.
const HEAD: &str = "pictures 1";

/// The ground the authored set of tiles names, by its number there. The numbers of the ground's kit are
/// [`ground_kit::source_of`]'s.
const GROUND: [(i64, &str); 17] = [
    (ground_tiles::ROAD, "illustrated/ground/asphalt"),
    (ground_tiles::SIDEWALK, "illustrated/ground/sidewalk"),
    (ground_tiles::GRASS, "tiles/grass"),
    (ground_tiles::PLAY_POURED, "illustrated/ground/play_poured"),
    (ground_tiles::ALLEY, "illustrated/ground/alley"),
    (ground_tiles::PLAZA, "illustrated/ground/square"),
    (ground_tiles::FOREST, "tiles/forest"),
    (
        ground_tiles::QUIET_SQUARE,
        "illustrated/ground/quiet_square",
    ),
    (ground_tiles::COURTYARD, "illustrated/ground/courtyard"),
    (ground_tiles::SPOILED, "tiles/spoiled"),
    (ground_tiles::PRECINCT, "illustrated/ground/precinct"),
    (ground_tiles::BULKHEAD, "illustrated/city-edge/sea_wall"),
    (ground_tiles::FENCE, "illustrated/city-edge/fence_west"),
    (
        ground_tiles::MOUNTAIN,
        "illustrated/city-edge/mountain_upper",
    ),
    (
        ground_tiles::MOUNTAIN_FOOT,
        "illustrated/city-edge/mountain",
    ),
    (ground_tiles::PLAY_TILES, "illustrated/ground/play_tiles"),
    (ground_tiles::FENCE_EAST, "illustrated/city-edge/fence_east"),
];

/// Every picture, in the order of the names, and where each is.
#[derive(Clone, Debug, Default)]
pub struct Table {
    sheets: Vec<String>,
    names: Vec<String>,
    regions: Vec<Region>,
    ground: BTreeMap<(i64, u32), PictureId>,
}

/// Why a table cannot be read: the page says so, and no day begins without it.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct TableFault(pub String);

impl Table {
    /// # Errors
    /// Says which line is not what the bake writes, a table of another version, one that was cut short and
    /// one whose names are out of order. The bake ends every line with a newline, so a text that does not
    /// end with one was cut inside its last line, where what is left of it may still read as a picture.
    pub fn read(text: &str) -> Result<Self, TableFault> {
        let fault = |what: &str| TableFault(format!("the table of pictures: {what}"));
        let mut lines = text.lines();
        if lines.next() != Some(HEAD) {
            return Err(fault("is of another version"));
        }
        if !text.ends_with('\n') {
            return Err(fault("was cut short"));
        }
        let (sheet_count, count) = lines
            .next()
            .and_then(|line| line.split_once(' '))
            .and_then(|(sheets, pictures)| Some((sheets.parse().ok()?, pictures.parse().ok()?)))
            .ok_or_else(|| fault("does not say what it holds"))?;
        let mut sheets = Vec::new();
        let mut of_numbers = Vec::new();
        for line in lines.by_ref().take(sheet_count) {
            let (name, flag) = match line.split_once(' ') {
                Some((name, "0")) => (name, false),
                Some((name, "1")) => (name, true),
                Some(_) | None => return Err(fault(&format!("has no sheet in {line}"))),
            };
            sheets.push(name.to_owned());
            of_numbers.push(flag);
        }
        let mut names: Vec<String> = Vec::new();
        let mut regions = Vec::new();
        for line in lines {
            let bad = || fault(&format!("has a line it should not: {line}"));
            let (name, rest) = line.split_once(' ').ok_or_else(bad)?;
            let mut numbers = [0_u16; 9];
            let mut said = 0;
            for word in rest.split(' ') {
                *numbers.get_mut(said).ok_or_else(bad)? = word.parse().map_err(|_| bad())?;
                said += 1;
            }
            // A picture that is its whole canvas says its rectangle alone.
            let [sheet, x, y, wide, high, at_x, at_y, across, down] = match said {
                5 => {
                    let [sheet, x, y, wide, high, ..] = numbers;
                    [sheet, x, y, wide, high, 0, 0, wide, high]
                }
                9 => numbers,
                _ => return Err(bad()),
            };
            if names.last().is_some_and(|last| last.as_str() >= name) {
                return Err(fault(&format!("has {name} out of order")));
            }
            names.push(name.to_owned());
            regions.push(Region {
                sheet: SheetId(sheet),
                rect: Rect::new(f64::from(x), f64::from(y), f64::from(wide), f64::from(high)),
                at: Vec2::new(f64::from(at_x), f64::from(at_y)),
                size: Vec2::new(f64::from(across), f64::from(down)),
                is_by_number: *of_numbers.get(usize::from(sheet)).ok_or_else(bad)?,
            });
        }
        if sheets.len() != sheet_count || names.len() != count {
            return Err(fault("was cut short, or holds more than it says"));
        }
        let mut table = Self {
            sheets,
            names,
            regions,
            ground: BTreeMap::new(),
        };
        table.ground = table.ground_pictures();
        Ok(table)
    }

    /// Every picture with its name, in the order of the names.
    pub fn pictures(&self) -> impl Iterator<Item = (&str, &Region)> {
        self.names.iter().map(String::as_str).zip(&self.regions)
    }

    /// The name of a sheet, which is its file's without the ending.
    pub fn sheet(&self, sheet: SheetId) -> Option<&str> {
        self.sheets.get(usize::from(sheet.0)).map(String::as_str)
    }

    /// Every number of ground with the picture the sheet has for it. What the old game puts together as it starts (the
    /// grass with its clumps, a curb in the route's yellow) is looked for under a name of its own beside the picture it is
    /// made from: `tiles/grass_3`, `illustrated/ground/curb_n_on_the_route`.
    fn ground_pictures(&self) -> BTreeMap<(i64, u32), PictureId> {
        let mut ground = BTreeMap::new();
        let mut lay = |source: i64, which: u32, name: &str| {
            if let Some(picture) = self.find(name) {
                ground.insert((source, which), picture);
            }
        };
        for (source, name) in GROUND {
            lay(source, 0, name);
            for which in 0..8 {
                lay(source, which, &format!("{name}_{which}"));
            }
        }
        for picture in ground_kit::names() {
            let name = format!("{}{picture}", ground_kit::FOLDER);
            let source = ground_kit::source_of(picture);
            lay(source, 0, &name);
            let tinted = ground_kit::tinted_source_of(picture);
            if tinted != source {
                lay(tinted, 0, &format!("{name}_on_the_route"));
            }
        }
        ground
    }
}

impl Pictures for Table {
    fn find(&self, name: &str) -> Option<PictureId> {
        let line = self
            .names
            .binary_search_by(|here| here.as_str().cmp(name))
            .ok()?;
        u32::try_from(line).ok().map(PictureId)
    }
    fn region(&self, picture: PictureId) -> Region {
        self.regions[picture.0 as usize]
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.names[picture.0 as usize]
    }
    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId> {
        self.ground.get(&(source, which)).copied()
    }
}

#[cfg(test)]
mod tests;
