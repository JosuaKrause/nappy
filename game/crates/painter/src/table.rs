//! The table of every baked picture, read once from `regions.json`. Replaces `src/visuals/atlas_table.gd`.

use base::{Json, Rect, Vec2};
use paint::{PictureId, Pictures, Region, SheetId};
use rows::{ground_kit, ground_tiles};
use std::collections::BTreeMap;

/// The form of the table this reads.
const VERSION: i64 = 1;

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
    (ground_tiles::MOUNTAIN, "illustrated/city-edge/mountain"),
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
    pub fn read(text: &str) -> Result<Self, TableFault> {
        let fault = |what: &str| TableFault(format!("the table of pictures: {what}"));
        let json = Json::parse(text).map_err(|_| fault("is no JSON"))?;
        if json.get("version").and_then(Json::as_i64) != Some(VERSION) {
            return Err(fault("is of another version"));
        }
        let record = |key: &str| {
            json.get(key)
                .and_then(Json::as_record)
                .ok_or_else(|| fault(&format!("has no {key}")))
        };
        let sheets: Vec<String> = record("pages")?
            .iter()
            .map(|(name, _)| name.clone())
            .collect();
        let numbers: BTreeMap<&str, u16> = sheets.iter().map(String::as_str).zip(0..).collect();
        let mut found = BTreeMap::new();
        for (name, line) in record("regions")?.iter() {
            let bad = || fault(&format!("has a line it should not: {name}"));
            let part = |key: &str, count: usize| -> Option<Vec<f64>> {
                let part: Vec<f64> = line
                    .get(key)?
                    .as_list()?
                    .iter()
                    .filter_map(Json::as_f64)
                    .collect();
                (part.len() == count).then_some(part)
            };
            let group = line.get("group").and_then(Json::as_str).ok_or_else(bad)?;
            let rect = part("rect", 4).ok_or_else(bad)?;
            let size = part("size", 2).ok_or_else(bad)?;
            let at = part("at", 2).unwrap_or_else(|| vec![0.0, 0.0]);
            let region = Region {
                sheet: SheetId(*numbers.get(group).ok_or_else(bad)?),
                rect: Rect::new(rect[0], rect[1], rect[2], rect[3]),
                at: Vec2::new(at[0], at[1]),
                size: Vec2::new(size[0], size[1]),
                is_by_number: false,
            };
            found.insert(name.clone(), region);
        }
        Ok(Self::of(sheets, found.into_iter().collect()))
    }

    /// The table of these sheets and these pictures, which are in the order of their names. Which sheets hold numbers in
    /// place of colors shows by the pictures that are there.
    pub fn of(sheets: Vec<String>, mut pictures: Vec<(String, Region)>) -> Self {
        let of_numbers: Vec<bool> = sheets
            .iter()
            .map(|sheet| {
                let colors = colors_of(sheet);
                let found = pictures.binary_search_by(|(name, _)| name.as_str().cmp(&colors));
                found.is_ok()
            })
            .collect();
        for (_, region) in &mut pictures {
            region.is_by_number = of_numbers[usize::from(region.sheet.0)];
        }
        let (names, regions) = pictures.into_iter().unzip();
        let mut table = Self {
            sheets,
            names,
            regions,
            ground: BTreeMap::new(),
        };
        table.ground = table.ground_pictures();
        table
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

/// The name of the rows of colors on a sheet that holds numbers.
fn colors_of(sheet: &str) -> String {
    format!("{sheet}_colors")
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
