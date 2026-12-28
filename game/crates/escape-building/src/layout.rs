//! The floor plan of the building: which tile is what, drawn by hand from the player's four sketches and the same every
//! time. Replaces `src/interior/interior_map.gd`.
//!
//! **Six parts on one grid, joined by doors alone.** Each part lies [`SLOT_STRIDE`] tiles from the next. The camera sees 20
//! by 11 tiles, so no part is ever seen from another, and a door puts her down in the next one with nothing to load.

use base::{Cell, CellRect, OrderedMap, OrderedSet};
use facts::map::tiles::{InteriorTile, InteriorTileKind as Kind};

const SLOT_STRIDE: i32 = 64;

/// The parts in the order she walks them, which is also the order they lie in from west to east. The right stairs lie east
/// of the hallway she comes to them from, so the badge of the man who comes down them is on the door's side of the screen.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Part {
    /// Her own floor.
    HallwaySecond,
    /// The stairs that burn.
    StairwellLeft,
    HallwayFirst,
    /// The stairs the masked man runs down.
    StairwellRight,
    Lobby,
    Basement,
}

impl Part {
    pub const ALL: [Self; 6] = [
        Self::HallwaySecond,
        Self::StairwellLeft,
        Self::HallwayFirst,
        Self::StairwellRight,
        Self::Lobby,
        Self::Basement,
    ];

    /// Its name, as the old game names its places. `--start-escape` has words of its own, which
    /// [`crate::Building::start_in`] takes.
    pub fn name(self) -> &'static str {
        match self {
            Self::HallwaySecond => "hallway_second",
            Self::StairwellLeft => "stairwell_left",
            Self::HallwayFirst => "hallway_first",
            Self::StairwellRight => "stairwell_right",
            Self::Lobby => "lobby",
            Self::Basement => "basement",
        }
    }

    /// Its first tile.
    pub(crate) fn origin(self) -> Cell {
        Cell::new(self as i32 * SLOT_STRIDE, 0)
    }

    /// The part `tile` belongs to, by where it lies and not by whether it is floor: a wall or a sill just outside a part's
    /// floor answers as the floor beside it.
    pub fn at(tile: Cell) -> Option<Self> {
        let slot = (tile.x + SLOT_STRIDE / 4).div_euclid(SLOT_STRIDE);
        usize::try_from(slot)
            .ok()
            .and_then(|slot| Self::ALL.get(slot))
            .copied()
    }

    pub(crate) fn is_a_stairwell(self) -> bool {
        matches!(self, Self::StairwellLeft | Self::StairwellRight)
    }
}

/// A sill that carries her to where another door puts her down.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Door {
    pub id: &'static str,
    pub tile: Cell,
    pub leads_to: &'static str,
    /// How far below its tile's middle it puts her down, in px.
    pub lower_by: f64,
}

/// A hallway is two rows deep: the one along its wall and the one the apartments' doors are on.
pub(crate) const HALLWAY_LENGTH: i32 = 15;
pub(crate) const HALLWAY_START_COLUMN: i32 = HALLWAY_LENGTH / 2;
/// The ceiling that lies across her own floor, between her door and the right stairs. Both rows, so there is no way round
/// it and the first stairs she takes are the left ones.
const TOP_FLOOR_RUBBLE: CellRect = CellRect::new(8, 0, 2, 2);

/// A stairwell, from the top: `D` a door, `F` a landing, `t` and `m` the two walkable rows of a flight that goes down
/// east, `T` and `M` of one that goes down west, `c`, `C` and `b` the sides of the stairs, which are drawn and solid.
const STAIRWELL_ROWS: [&str; 18] = [
    "..........",
    ".D........",
    ".Ft.......",
    ".Fmt......",
    ".bcmt.....",
    "...cmt....",
    "....cmt...",
    ".....cmtD.",
    "......cmF.",
    ".......cF.",
    ".......TF.",
    "......TMF.",
    ".....TMCb.",
    "....TMC...",
    "...TMC....",
    ".DTMC.....",
    ".FMC......",
    ".FC.......",
];
pub(crate) const STAIRWELL_SIZE: Cell = Cell::new(10, 18);
/// The first tile of the landing below the uppermost door.
pub(crate) const STAIRWELL_TOP_LANDING: Cell = Cell::new(1, 2);

/// The doors of each stairwell from the top, each with where it leads and how much lower it puts her down.
///
/// **The middle door of the right stairs puts her down on the landing and not in the doorway**, which is beside the foot of
/// the flight the masked man comes down: from there a stick pointed at the lobby's door would walk her up into him.
const LEFT_DOORS: [(&str, &str, f64); 3] = [
    ("stairwell_left:landing_second", "hallway_second:left", 0.0),
    ("stairwell_left:landing_first", "hallway_first:left", 0.0),
    ("stairwell_left:landing_lobby", "lobby:left", 0.0),
];
const RIGHT_DOORS: [(&str, &str, f64); 3] = [
    (
        "stairwell_right:landing_second",
        "hallway_second:right",
        0.0,
    ),
    ("stairwell_right:landing_first", "hallway_first:right", 58.0),
    ("stairwell_right:landing_lobby", "lobby:right", 0.0),
];

const LOBBY_ENTRANCE_COLUMN: i32 = 6;
const LOBBY_LIFT_COLUMN: i32 = LOBBY_ENTRANCE_COLUMN + 3;
const LOBBY_LAMP_COLUMNS: [i32; 2] = [4, 8];

/// Where the basement's corridor is one tile wide, in the order she meets them. A steam vent stands on each and is the
/// whole width there. The stair she comes in by is as narrow and is none of them: a gate on it is one she arrives inside.
const BASEMENT_NARROWS: [Cell; 3] = [Cell::new(4, 9), Cell::new(3, 6), Cell::new(2, 3)];
pub(crate) const BASEMENT_ENTRY: Cell = Cell::new(2, 11);
/// The column at which the middle stretch has its northern row alone.
const BASEMENT_PINCH: i32 = 3;

/// The floor plan, which nothing changes once it is laid.
#[derive(Clone, Debug)]
pub(crate) struct Layout {
    /// What is painted on each tile. The sides of the stairs are here too and nobody stands on them; a tile that is not
    /// here is no floor at all.
    pub floor: OrderedMap<Cell, Kind>,
    /// What stands on the north edge of a tile. The lobby's alone: every other room's walls are in its picture.
    pub walls: OrderedMap<Cell, Kind>,
    pub doors: Vec<Door>,
    /// Her own door.
    pub start: Cell,
    pub exit: Cell,
    pub entrance: Cell,
    /// Floor with the ceiling on it.
    pub rubble: CellRect,
    pub narrows: Vec<Cell>,
    /// Corners between two tiles that touch by a point, left without a wall of their own.
    pub clear_corners: OrderedSet<Cell>,
    /// A tile in each part, and the landing below each door of the stairs, by name.
    pub places: OrderedMap<&'static str, Cell>,
}

impl Layout {
    /// The building.
    pub fn laid() -> Self {
        let mut plan = Self {
            floor: OrderedMap::new(),
            walls: OrderedMap::new(),
            doors: Vec::new(),
            start: Cell::ZERO,
            exit: Cell::ZERO,
            entrance: Cell::ZERO,
            rubble: CellRect::new(0, 0, 0, 0),
            narrows: Vec::new(),
            clear_corners: OrderedSet::new(),
            places: OrderedMap::new(),
        };
        plan.lay_hallway(
            Part::HallwaySecond,
            ["hallway_second:left", "stairwell_left:landing_second"],
            ["hallway_second:right", "stairwell_right:landing_second"],
        );
        plan.rubble = CellRect::at(
            Part::HallwaySecond.origin() + TOP_FLOOR_RUBBLE.position,
            TOP_FLOOR_RUBBLE.size,
        );
        plan.lay_hallway(
            Part::HallwayFirst,
            ["hallway_first:left", "stairwell_left:landing_first"],
            ["hallway_first:right", "stairwell_right:landing_first"],
        );
        plan.lay_stairwell(Part::StairwellLeft, LEFT_DOORS);
        plan.lay_stairwell(Part::StairwellRight, RIGHT_DOORS);
        plan.lay_lobby();
        plan.lay_basement();
        plan.start = plan.start_of(Part::HallwaySecond);
        plan.clear_the_corners();
        plan
    }

    pub fn is_walkable(&self, tile: Cell) -> bool {
        !self.rubble.has_cell(tile) && InteriorTile::is_walkable(self.kind_at(tile))
    }

    /// What is painted on `tile`, [`Kind::None`] for nothing.
    pub fn kind_at(&self, tile: Cell) -> Kind {
        self.floor.get(&tile).copied().unwrap_or(Kind::None)
    }

    /// The tile of this name: a part's own, or the landing below a door of the stairs.
    pub fn place(&self, name: &str) -> Option<Cell> {
        self.places
            .iter()
            .find(|(here, _)| **here == name)
            .map(|(_, tile)| *tile)
    }

    /// Where somebody begins in `part`. Never a door's own tile, which would carry her off at once.
    pub fn start_of(&self, part: Part) -> Cell {
        self.place(part.name())
            .expect("every part lays its own place")
    }

    pub fn door(&self, id: &str) -> Option<&Door> {
        self.doors.iter().find(|door| door.id == id)
    }

    pub fn door_on(&self, tile: Cell) -> Option<&Door> {
        self.doors.iter().find(|door| door.tile == tile)
    }

    /// The tiles from the first to the last that is painted.
    pub fn footprint(&self) -> CellRect {
        let mut least = Cell::new(999_999, 999_999);
        let mut most = Cell::new(-999_999, -999_999);
        for tile in self.floor.keys() {
            least = least.min(*tile);
            most = most.max(*tile);
        }
        CellRect::at(least, most - least + Cell::ONE)
    }

    fn add_door(&mut self, id: &'static str, tile: Cell, leads_to: &'static str, lower_by: f64) {
        self.floor.insert(tile, Kind::Door);
        self.doors.push(Door {
            id,
            tile,
            leads_to,
            lower_by,
        });
    }

    fn lay_two_rows(&mut self, origin: Cell) {
        for x in 0..HALLWAY_LENGTH {
            self.floor
                .insert(origin + Cell::new(x, 0), Kind::HallwayFloorEdgeN);
            self.floor
                .insert(origin + Cell::new(x, 1), Kind::HallwayFloorEdgeS);
        }
    }

    fn lay_hallway(&mut self, part: Part, left: [&'static str; 2], right: [&'static str; 2]) {
        let origin = part.origin();
        self.lay_two_rows(origin);
        self.add_door(left[0], origin + Cell::new(0, 1), left[1], 0.0);
        self.add_door(
            right[0],
            origin + Cell::new(HALLWAY_LENGTH - 1, 1),
            right[1],
            0.0,
        );
        self.places
            .insert(part.name(), origin + Cell::new(HALLWAY_START_COLUMN, 1));
    }

    fn lay_stairwell(&mut self, part: Part, doors: [(&'static str, &'static str, f64); 3]) {
        let mut doors = doors.into_iter();
        for (y, row) in (0..).zip(STAIRWELL_ROWS) {
            for (x, symbol) in (0..).zip(row.chars()) {
                let at = part.origin() + Cell::new(x, y);
                let kind = match symbol {
                    'F' => Kind::StairwellFloor,
                    't' => Kind::StairTopE,
                    'm' => Kind::StairMiddleE,
                    'T' => Kind::StairTopW,
                    'M' => Kind::StairMiddleW,
                    'c' => Kind::StairCornerE,
                    'C' => Kind::StairCornerW,
                    'b' => Kind::StairBlock,
                    'D' => {
                        let (id, leads_to, lower_by) =
                            doors.next().expect("the rows have three doors");
                        self.add_door(id, at, leads_to, lower_by);
                        self.places.insert(id, at + Cell::DOWN);
                        continue;
                    }
                    _ => continue,
                };
                self.floor.insert(at, kind);
            }
        }
        self.places
            .insert(part.name(), part.origin() + STAIRWELL_TOP_LANDING);
    }

    fn lay_lobby(&mut self) {
        let origin = Part::Lobby.origin();
        self.lay_two_rows(origin);
        for x in 0..HALLWAY_LENGTH {
            let kind = match x {
                LOBBY_ENTRANCE_COLUMN => Kind::EntranceDoor,
                LOBBY_LIFT_COLUMN => Kind::LiftDoor,
                lamp if LOBBY_LAMP_COLUMNS.contains(&lamp) => Kind::WallLamp,
                _ => Kind::Window,
            };
            self.walls.insert(origin + Cell::new(x, 0), kind);
        }
        self.entrance = origin + Cell::new(LOBBY_ENTRANCE_COLUMN, 0);
        self.add_door(
            "lobby:left",
            origin + Cell::new(0, 1),
            "stairwell_left:landing_lobby",
            0.0,
        );
        self.add_door(
            "lobby:right",
            origin + Cell::new(HALLWAY_LENGTH - 1, 1),
            "stairwell_right:landing_lobby",
            0.0,
        );
        self.add_door(
            "lobby:basement",
            origin + Cell::new(LOBBY_ENTRANCE_COLUMN, 1),
            "basement:entry",
            0.0,
        );
        self.places.insert(
            Part::Lobby.name(),
            origin + Cell::new(LOBBY_ENTRANCE_COLUMN + 1, 1),
        );
    }

    /// Three short stretches one above the other, joined by jogs one tile wide: in at the bottom, out at the top.
    fn lay_basement(&mut self) {
        let origin = Part::Basement.origin();
        self.lay_stretch(origin, 0..=4, 10, None);
        for y in [8, 9] {
            self.floor
                .insert(origin + Cell::new(4, y), Kind::BasementFloor);
        }
        self.lay_stretch(origin, 2..=6, 6, Some(BASEMENT_PINCH));
        for y in 2..=5 {
            self.floor
                .insert(origin + Cell::new(2, y), Kind::BasementFloor);
        }
        self.lay_stretch(origin, 0..=4, 0, None);
        self.narrows = BASEMENT_NARROWS.map(|narrow| origin + narrow).to_vec();
        self.add_door(
            "basement:entry",
            origin + Cell::new(2, 13),
            "lobby:basement",
            0.0,
        );
        self.floor
            .insert(origin + Cell::new(2, 12), Kind::StairDown);
        self.exit = origin + Cell::new(1, 0);
        self.floor.insert(self.exit, Kind::EmergencyExit);
        self.places
            .insert(Part::Basement.name(), origin + BASEMENT_ENTRY);
    }

    fn lay_stretch(
        &mut self,
        origin: Cell,
        columns: std::ops::RangeInclusive<i32>,
        row: i32,
        pinched_at: Option<i32>,
    ) {
        for x in columns {
            self.floor
                .insert(origin + Cell::new(x, row), Kind::BasementFloor);
            if Some(x) != pinched_at {
                self.floor
                    .insert(origin + Cell::new(x, row + 1), Kind::BasementFloor);
            }
        }
    }

    /// Two tiles that touch by a corner alone hold her between two whole walls, though the plan reads as joined: there the
    /// walls are left out. No tile of the building is so today, and a flight one row narrower would be.
    fn clear_the_corners(&mut self) {
        let tiles: Vec<Cell> = self.floor.keys().copied().collect();
        for tile in tiles {
            for step in [
                Cell::new(1, 1),
                Cell::new(1, -1),
                Cell::new(-1, 1),
                Cell::new(-1, -1),
            ] {
                let corners = [
                    Cell::new(tile.x + step.x, tile.y),
                    Cell::new(tile.x, tile.y + step.y),
                ];
                if self.is_walkable(tile)
                    && self.is_walkable(tile + step)
                    && !corners.iter().any(|corner| self.is_walkable(*corner))
                {
                    for corner in corners {
                        if !self.floor.has(&corner) {
                            self.clear_corners.insert(corner);
                        }
                    }
                }
            }
        }
    }
}

#[cfg(test)]
mod tests;
