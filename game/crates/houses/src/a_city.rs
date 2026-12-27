//! A small city laid by hand, for the tests of this crate: blocks of the game's size with a sidewalk all round each, and the
//! lots a test puts on them.

use crate::Houses;
use crate::house::{House, Light, Plot};
use crate::roof_units::TILE;
use base::{
    BlockPurpose, Cell, CellRect, CitySizes, FrontGrid, GroundRule, Json, OrderedMap, Random, Rect,
    StreetLattice, TileType, Vec2,
};
use facts::map::city_draft::{AuthoredScene, CityDraft, Stretch};
use facts::map::city_map::CityFacts;
use facts::{BlockPlan, CityMap};
use paint::{PictureId, Pictures, Region};
use ports::{Windows, WindowsAsk};
use rows::PictureSizes;
use rows::city_kit::{Cage, WindowLook};
use rows::room_moves::{Kind, Piece};
use std::cell::{Cell as Counter, RefCell};
use std::rc::Rc;

/// The block her home is in, and one apart from it.
pub(crate) const HOME: Cell = Cell { x: 3, y: 3 };
pub(crate) const BLOCK: Cell = Cell { x: 1, y: 1 };

pub(crate) struct ACity {
    pub(crate) facts: CityFacts,
    pub(crate) lattice: StreetLattice,
}

impl ACity {
    /// Sidewalk everywhere between the blocks, no lot yet, her door's notch in the south of her block.
    pub(crate) fn new(seed: i64) -> Self {
        Self::sized(seed, &OrderedMap::new())
    }

    /// The same on streets and blocks of the sizes a run was started on.
    pub(crate) fn sized(seed: i64, asked: &OrderedMap<String, String>) -> Self {
        let lattice = StreetLattice::new(&CitySizes::read(asked), None);
        let mut facts = CityFacts::nothing_laid(lattice.map_tiles());
        facts.seed = seed;
        facts.tiles.fill(TileType::Sidewalk as u8);
        facts.home_block = HOME;
        let mut city = Self { facts, lattice };
        let home = city.block(HOME);
        city.facts.home_rect = CellRect::new(home.position.x + 4, home.end().y - 1, 2, 1);
        for x in 1..5 {
            for y in 1..5 {
                city.lay(city.block(Cell::new(x, y)), TileType::Building);
            }
        }
        city
    }

    pub(crate) fn block(&self, which: Cell) -> CellRect {
        self.lattice.block_rect(which)
    }

    pub(crate) fn lay(&mut self, on: CellRect, what: TileType) {
        for cell in on.cells() {
            let line = cell.y * self.facts.size.x + cell.x;
            self.facts.tiles[line as usize] = what as u8;
        }
    }

    /// A lot `wide` tiles wide and `deep` deep, this far from the block's north-west corner.
    pub(crate) fn lot(
        &mut self,
        block: Cell,
        at: (i32, i32),
        (wide, deep): (i32, i32),
    ) -> CellRect {
        let corner = self.block(block).position;
        let lot = CellRect::new(corner.x + at.0, corner.y + at.1, wide, deep);
        self.facts.building_lots.push(lot);
        lot
    }

    pub(crate) fn is_a(&mut self, block: Cell, purpose: BlockPurpose) {
        self.facts.block_plans.insert(block, BlockPlan::of(purpose));
    }

    /// Makes a scene of it that shows this ground alone, with this house on it as its file lists it.
    pub(crate) fn show_alone(&mut self, ground: CellRect, lot: CellRect, listed: &str) {
        let tiles = ground.cells().map(|cell| (cell, TileType::Sidewalk));
        let listed = Json::parse(listed).expect("the test's own words");
        self.facts.scene = Some(AuthoredScene {
            window: ground,
            has_exterior: true,
            dawn_tiles: Vec::new(),
            closures: Vec::new(),
            trees: Vec::new(),
            tree_moves: OrderedMap::new(),
            stretch: Some(Stretch {
                tiles: tiles.collect(),
                buildings: vec![(lot, listed)],
                ..Stretch::default()
            }),
        });
    }

    /// Makes a scene of it that shows this window of the city and nothing round it.
    pub(crate) fn show_a_window(&mut self, window: CellRect) {
        self.facts.scene = Some(AuthoredScene {
            window,
            has_exterior: true,
            dawn_tiles: Vec::new(),
            closures: Vec::new(),
            trees: Vec::new(),
            tree_moves: OrderedMap::new(),
            stretch: None,
        });
    }

    pub(crate) fn map(self) -> CityMap {
        let rule = GroundRule::new(1.0, 1.0);
        CityDraft::of_facts(self.facts, &self.lattice, rule).finish()
    }
}

pub(crate) fn no_sizes() -> PictureSizes {
    PictureSizes::new(OrderedMap::new(), OrderedMap::new())
}

/// All houses of this map with nothing in their windows.
pub(crate) fn houses_on(map: &CityMap) -> Houses {
    let mut windows = DealtWindows::default();
    Houses::put_up(map, map, Rc::new(no_sizes()), &mut windows)
        .expect("houses the old game would stand")
}

/// Every picture there is asked for, 32 px square, and how often one was looked for.
#[derive(Default)]
pub(crate) struct AllPictures {
    names: RefCell<Vec<String>>,
    pub(crate) asked: Counter<usize>,
}

impl Pictures for AllPictures {
    fn find(&self, name: &str) -> Option<PictureId> {
        self.asked.set(self.asked.get() + 1);
        let mut names = self.names.borrow_mut();
        let line = names.iter().position(|here| here == name);
        let line = line.unwrap_or_else(|| {
            names.push(name.to_owned());
            names.len() - 1
        });
        Some(PictureId(line as u32))
    }
    fn region(&self, _picture: PictureId) -> Region {
        let one = paint::FakePictures(vec![(String::new(), base::Vec2::new(32.0, 32.0))]);
        one.region(PictureId(0))
    }
    /// The look that asks has no use for it.
    fn name(&self, _picture: PictureId) -> &str {
        ""
    }
    fn of_the_ground(&self, _source: i64, _which: u32) -> Option<PictureId> {
        None
    }
}

impl AllPictures {
    pub(crate) fn name_of(&self, picture: PictureId) -> String {
        self.names.borrow()[picture.0 as usize].clone()
    }
}

/// Windows that all show one look, and what a test has move behind some of them. It notes what it was asked to deal.
#[derive(Default)]
pub(crate) struct DealtWindows {
    pub(crate) asked: Vec<(u32, WindowsAsk)>,
    /// What moves in every house with a window there.
    pub(crate) moves: Vec<(Cell, Kind)>,
    /// The windows that show a look of their own, and the one whose room lights with another.
    pub(crate) tall: Vec<Cell>,
    pub(crate) lit_with: Vec<(Cell, Cell)>,
    /// What every window shows, dark and lit, where a test wants another than the doorway.
    pub(crate) shows: Option<WindowLook>,
    /// The second of the city's time at which it was last asked what is seen.
    pub(crate) asked_at: Counter<f64>,
    /// Whether what moves behind a window is seen.
    pub(crate) is_seen_moving: bool,
    /// The piece that is lent then.
    pub(crate) mover: std::cell::OnceCell<Piece>,
}

impl Windows for DealtWindows {
    fn deal(&mut self, house: u32, asked: &WindowsAsk, _draws: &mut Random) {
        self.asked.push((house, asked.clone()));
    }
    fn cage(&self, _house: u32) -> Cage {
        Cage::Box
    }
    fn moving_windows(&self, house: u32) -> Vec<Cell> {
        let its = self.asked.iter().find(|(of, _)| *of == house);
        let has = |cell: &Cell| {
            its.is_some_and(|(_, asked)| {
                asked.may_move && asked.windows.iter().any(|(there, _)| there == cell)
            })
        };
        let cells = self.moves.iter().map(|(cell, _)| *cell);
        cells.filter(has).collect()
    }
    fn moving_in_column(&self, house: u32, column: i32) -> Vec<(i32, Kind)> {
        assert!(
            self.asked.iter().any(|(of, _)| *of == house),
            "house {house} is asked before it was dealt"
        );
        let here = self.moves.iter().filter(|(cell, _)| cell.x == column);
        here.map(|(cell, kind)| (cell.y, *kind)).collect()
    }
    fn look_at(&self, _house: u32, _window: Cell, is_lit: bool) -> Option<WindowLook> {
        if self.shows.is_some() {
            return self.shows;
        }
        Some(if is_lit {
            WindowLook::LitLivingDoorway
        } else {
            WindowLook::DarkLivingDoorway
        })
    }
    fn is_tall(&self, _house: u32, window: Cell) -> bool {
        self.tall.contains(&window)
    }
    fn lights_with(&self, _house: u32, window: Cell) -> Cell {
        let room = self.lit_with.iter().find(|(there, _)| *there == window);
        room.map_or(window, |(_, other)| *other)
    }
    fn mover_at(&self, _house: u32, _at: Cell, _is_lit: bool, seconds: f64) -> Option<&Piece> {
        self.asked_at.set(seconds);
        let piece = || Piece::new("a_mover".to_owned(), Rect::default(), Vec2::new(3.0, 5.0));
        self.is_seen_moving.then(|| self.mover.get_or_init(piece))
    }
}

/// A house on its own, `columns` wide and `rows` deep, with a wall of so many floors, nothing yet rolled for it.
pub(crate) fn a_house(
    (columns, rows): (i32, i32),
    floors: i64,
    district: BlockPurpose,
    variant: i64,
) -> House {
    let size = Vec2::new(f64::from(columns), f64::from(rows)) * TILE;
    let plot = Plot {
        lot: CellRect::new(10, 10, columns, rows),
        world: Rect::at(Vec2::new(320.0, 320.0), size),
        variant,
        district,
        height: floors as f64 * 2.0 * TILE,
    };
    House::on(plot, FrontGrid::new(2, 2))
}

/// The house with its front rolled and its windows dealt.
pub(crate) fn settled(mut house: House, windows: &mut DealtWindows) -> House {
    house.settle(0, Vec::new(), windows, &no_sizes());
    house
}

pub(crate) const DAY_LIGHT: Light = Light {
    has_power: true,
    share: 0.12,
};

/// The sizes of the game's pictures, as the bake wrote them.
pub(crate) fn baked_sizes() -> PictureSizes {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let file = std::fs::read_to_string(file).expect("the bake's own file");
    PictureSizes::read(&Json::parse(&file).expect("JSON")).expect("sizes")
}
