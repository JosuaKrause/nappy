//! What the part's tests are handed: a table of the ground's pictures, a day's ground that answers from a closure,
//! and hand-drawn streets.

use base::{Cell, CitySizes, OrderedMap, Rect, StreetLattice, Vec2};
use facts::{CityDraft, CityNow, Today};
use paint::{PictureId, Pictures, Region, SheetId};
use ports::{DaysPlans, Dressing, TagNow, WhatComesToStand};
use rows::ground_kit;
use rows::ground_tiles as tiles;
use std::cell::RefCell;

/// A table of the ground's pictures: what number and variant each line is, and how large it is. It records what it was
/// asked for, a number without a picture too.
pub(crate) struct Sheet {
    rows: Vec<(i64, u32, Vec2, String)>,
    pub(crate) asked: RefCell<Vec<(i64, u32)>>,
}

impl Sheet {
    pub(crate) fn new(rows: impl IntoIterator<Item = (i64, u32, Vec2)>) -> Self {
        let rows = rows
            .into_iter()
            .map(|(source, which, size)| (source, which, size, format!("{source}/{which}")))
            .collect();
        Self {
            rows,
            asked: RefCell::default(),
        }
    }

    /// Every number the ground lays, the floors 64 px square, the grass a tile and the family at its own sizes.
    pub(crate) fn of_the_ground_pictures() -> Self {
        let square = |side: f64| Vec2::new(side, side);
        let mut rows: Vec<(i64, u32, Vec2)> = [
            tiles::ROAD,
            tiles::SIDEWALK,
            tiles::PLAY_POURED,
            tiles::PLAY_TILES,
            tiles::ALLEY,
            tiles::PLAZA,
            tiles::QUIET_SQUARE,
            tiles::COURTYARD,
            tiles::SPOILED,
            tiles::PRECINCT,
            tiles::MOUNTAIN,
            tiles::MOUNTAIN_FOOT,
        ]
        .map(|source| (source, 0, square(64.0)))
        .to_vec();
        rows.push((tiles::BULKHEAD, 0, Vec2::new(320.0, 32.0)));
        rows.push((tiles::FENCE, 0, Vec2::new(32.0, 320.0)));
        rows.push((tiles::FENCE_EAST, 0, Vec2::new(32.0, 320.0)));
        for grass in [tiles::GRASS, tiles::FOREST] {
            rows.extend((0..8).map(|which| (grass, which, square(32.0))));
        }
        for name in ground_kit::names() {
            let size = ground_kit::size_of(name);
            rows.push((ground_kit::source_of(name), 0, size));
            if ground_kit::tinted_source_of(name) != ground_kit::source_of(name) {
                rows.push((ground_kit::tinted_source_of(name), 0, size));
            }
        }
        Self::new(rows)
    }

    /// How many pictures the table has.
    pub(crate) fn count(&self) -> u32 {
        u32::try_from(self.rows.len()).expect("a test's pictures")
    }

    /// The number and variant of a picture.
    pub(crate) fn what(&self, picture: PictureId) -> (i64, u32) {
        let row = &self.rows[picture.0 as usize];
        (row.0, row.1)
    }
}

impl Pictures for Sheet {
    fn find(&self, _name: &str) -> Option<PictureId> {
        None
    }
    fn region(&self, picture: PictureId) -> Region {
        let size = self.rows[picture.0 as usize].2;
        Region {
            sheet: SheetId(0),
            rect: Rect::at(Vec2::ZERO, size),
            at: Vec2::ZERO,
            size,
            is_by_number: false,
        }
    }
    fn name(&self, picture: PictureId) -> &str {
        &self.rows[picture.0 as usize].3
    }
    fn of_the_ground(&self, source: i64, which: u32) -> Option<PictureId> {
        self.asked.borrow_mut().push((source, which));
        let line = self
            .rows
            .iter()
            .position(|row| row.0 == source && row.1 == which)?;
        u32::try_from(line).ok().map(PictureId)
    }
}

/// A day's ground that answers from what the test says for a tile, and records what it was asked.
pub(crate) struct Floors {
    answer: Box<dyn Fn(Cell) -> i64>,
    pub(crate) asked: RefCell<Vec<(Cell, u32)>>,
}

impl Floors {
    pub(crate) fn new(answer: impl Fn(Cell) -> i64 + 'static) -> Self {
        Self {
            answer: Box::new(answer),
            asked: RefCell::new(Vec::new()),
        }
    }
}

impl Dressing for Floors {
    fn ground_of(&self, _city: CityNow<'_>, tile: Cell, day: u32) -> i64 {
        self.asked.borrow_mut().push((tile, day));
        (self.answer)(tile)
    }
    fn alley_piles(&self, _city: CityNow<'_>, _day: u32) -> Vec<Cell> {
        unimplemented!("the ground asks only which ground a tile is")
    }
    fn laid(&self) -> &[(&'static str, Vec2)] {
        unimplemented!("the ground asks only which ground a tile is")
    }
    fn make_way_for(
        &mut self,
        _what: WhatComesToStand<'_>,
        _plans: &dyn DaysPlans,
        _today: &mut Today,
    ) {
        unimplemented!("the ground asks only which ground a tile is")
    }
    fn tag_at(&self, _tile: Cell) -> Option<TagNow> {
        unimplemented!("the ground asks only which ground a tile is")
    }
    fn keeps_bare(&self, _tile: Cell) -> bool {
        unimplemented!("the ground asks only which ground a tile is")
    }
    fn has_a_tag_place(&self, _tile: Cell) -> bool {
        false
    }
}

/// The streets as the game lays them.
pub(crate) fn game_lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// The sizes a run may be started on, each as the words say: block, tile and the two streets' widths.
pub(crate) fn lattice_of(said: &[(&str, &str)]) -> StreetLattice {
    let asked: OrderedMap<String, String> = said
        .iter()
        .map(|(name, size)| (name.to_string(), size.to_string()))
        .collect();
    StreetLattice::new(&CitySizes::read(&asked), None)
}

/// The streets of the game, of nine tiles up and eight across, and of tiles that are not 32 px.
pub(crate) fn lattices() -> [StreetLattice; 3] {
    [
        game_lattice(),
        lattice_of(&[("streets-up", "96,192"), ("streets-across", "64,128")]),
        lattice_of(&[
            ("block", "11x12"),
            ("tile", "40x28"),
            ("streets-up", "96,176"),
            ("streets-across", "64,80"),
        ]),
    ]
}

/// Tiles across and down of three streets' width each way, so that the junction and the block numbered (1, 1) have
/// streets all round them.
pub(crate) fn three_streets(lattice: &StreetLattice) -> Cell {
    let size = |section: &base::StreetSection| (section.start_of(2) + section.width()) as i32;
    Cell::new(size(lattice.up()), size(lattice.across()))
}

/// The letter of the tile of a city of streets and buildings: a sidewalk, a road, a junction box with its crossings,
/// or a building.
fn street_letter(lattice: &StreetLattice, tile: Cell) -> char {
    let (up, across) = (lattice.up(), lattice.across());
    let (x, y) = (up.offset_at(tile.x.into()), across.offset_at(tile.y.into()));
    let (road_up, road_across) = (up.is_road(x), across.is_road(y));
    match (x >= 0, y >= 0) {
        (false, false) => '#',
        (true, false) => {
            if road_up {
                '='
            } else {
                '.'
            }
        }
        (false, true) => {
            if road_across {
                '='
            } else {
                '.'
            }
        }
        (true, true) => match (road_up, road_across) {
            (true, true) => '=',
            (false, false) => '.',
            _ => 'x',
        },
    }
}

/// A city of streets and buildings, `size` tiles, its letters changed by `painted`.
pub(crate) fn streets(
    lattice: &StreetLattice,
    size: Cell,
    painted: impl Fn(Cell) -> Option<char>,
) -> CityDraft {
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let tile = Cell::new(x, y);
                    painted(tile).unwrap_or_else(|| street_letter(lattice, tile))
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    CityDraft::drawn(lattice, &rows).expect("it is well drawn")
}
