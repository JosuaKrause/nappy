//! One house: its lot, what covers it, what was rolled for it, and what its block has come to. Replaces the facts and the
//! questions of `src/city/building.gd`.
//!
//! Its origin is the middle of its lot's south edge, by which it sorts with whoever walks; the lot lies over that, the front's
//! wall in its southern rows and the roof in the rest. Both are whole cells of [`TILE`] px. **All that is rolled is settled
//! once, when the house is put up** ([`House::settle`]); a day changes only its [`HouseToday`].

mod dressed;
mod falls;
mod sheets;

pub(crate) use dressed::{Dressed, Piece, VENT_ROTOR, VENT_ROTOR_B};

use crate::roof_units::{self, TILE, Unit};
use crate::stone::{self, Look, Stone, window_at};
use base::hash::{Hashed, hash_list, hash_text};
use base::{BlockPurpose, Cell, CellRect, FrontGrid, GroundShape, Random, Rect, Vec2, floats};
use ports::{HungNow, WindowPlace, Windows, WindowsAsk};
use rows::WallFall;
use rows::city_kit::{Cage, WindowLook};
use rows::{PictureSizes, room_moves};
use std::ops::Range;

/// What rounding may leave of a cell in a lot that is a whole number of them.
const HAIR: f64 = 0.001;
/// How far the body's north edge sits south of the lot's: ground she may step a little way into, rather than a wall she stops
/// a tile short of. The south edge, where the house meets the street, stays where it is.
const NORTH_EDGE_INSET: f64 = 6.0;

/// The shares of the rolls of a front. How many shops have an awning, the others a board with lamps; how many houses have a
/// fire escape, how many of its landings a pot, how many wide fronts a second one.
const AWNINGS: f64 = 0.5;
const FIRE_ESCAPES: f64 = 0.3;
const POTS: f64 = 1.0 / 3.0;
const SECOND_FIRE_ESCAPES: f64 = 0.4;
/// The fewest floors of a front with a fire escape, how many bays one hangs over, and how many apart the first bays of two
/// stand at least: their own two and one between.
const ESCAPE_LEAST_FLOORS: i64 = 2;
const ESCAPE_BAYS: i64 = 2;
const ESCAPES_APART: i64 = ESCAPE_BAYS + 1;
/// How many kinds of shop there are.
const GOODS: i64 = 5;
/// How far up its door the point of a way in is: half a tile, whatever a floor's height is, so that it stays as near the
/// sidewalk as it is (`base::frontage::door_reach`).
const WAY_IN_HEIGHT: f64 = TILE * 0.5;

/// What has happened to a house's block.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub(crate) enum Condition {
    #[default]
    LivedIn,
    /// Nobody home, every window dark.
    Boarded,
    /// Blackened, its windows and doors gone.
    Burnt,
}

impl Condition {
    /// The condition a scene's file calls by this word: the old enum's name in small letters.
    pub(crate) fn called(word: &str) -> Option<Self> {
        match word {
            "lived_in" => Some(Self::LivedIn),
            "boarded" => Some(Self::Boarded),
            "burnt" => Some(Self::Burnt),
            _ => None,
        }
    }

    /// What a block's houses look like while the block is this.
    pub(crate) fn of(purpose: BlockPurpose) -> Self {
        match purpose {
            BlockPurpose::BoardedUp => Self::Boarded,
            BlockPurpose::BurntOut => Self::Burnt,
            BlockPurpose::Park
            | BlockPurpose::Forest
            | BlockPurpose::QuietSquare
            | BlockPurpose::Courtyard
            | BlockPurpose::Residential
            | BlockPurpose::Commercial
            | BlockPurpose::Industrial
            | BlockPurpose::Civic
            | BlockPurpose::Requisitioned
            | BlockPurpose::BigBuilding => Self::LivedIn,
        }
    }
}

/// The power station's parts: a hall over its door's block and the street it was built across, and a fenced yard over its
/// other block. Its whole lot is solid either way.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) struct Station {
    /// The column its door starts at.
    pub(crate) door: i64,
    /// The yard's first column and how many it has.
    pub(crate) yard: (i64, i64),
}

/// Whose house it is.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub(crate) enum Whose {
    #[default]
    Anybodys,
    /// On her block, where no fire escape hangs and nobody pastes: her house has stairs inside instead.
    OnHerBlock,
    /// Hers, with her street door between these two x of the world. The door is a picture of its own; the bays it stands in are
    /// plain wall.
    Hers(Vec2),
    /// No house: the front yard on this side of her steps.
    HerYard { is_east: bool },
}

/// How a house meets the ones round it, by column of its front; an entry past the end is as if nothing were there.
#[derive(Clone, Debug, Default)]
pub(crate) struct Covers {
    /// Another house and no walkable ground lies right before the column, whose roof reaches up its wall.
    pub(crate) covered: Vec<bool>,
    /// Of a column covered in part: how far it would move to stand clear of the cover.
    pub(crate) partly: Vec<(i64, f64)>,
    /// Of a covered column: how many rows of its wall the roofs in front lie over, all across it and somewhere in it.
    pub(crate) rows: Vec<(i64, i64)>,
    /// An alley or a courtyard's passage lies right before the column: a wall that faces one is no front.
    pub(crate) alley: Vec<bool>,
    /// How many rows the roof goes on to the north over the house behind.
    pub(crate) goes_on: Vec<i64>,
    /// How far from its own place such a column is drawn, at the end of the house it covers.
    pub(crate) shifts: Vec<(i64, f64)>,
    /// How many px the roof reaches over the sidewalk behind.
    pub(crate) reach: Vec<f64>,
    /// The column is covered by another piece of the same courtyard's house, whose roof goes on into this one's.
    pub(crate) seamless: Vec<bool>,
}

/// A shop as it was rolled: what it sells, whether under an awning, and how early in the run it stays shut.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Shop {
    goods: i64,
    has_an_awning: bool,
    shuts: f64,
}

/// A fire escape by its first bay, and which of its landings has a pot, the lowest first.
#[derive(Clone, Debug, PartialEq)]
struct Escape {
    bay: i64,
    pots: Vec<bool>,
}

/// What was dealt to one window: how it looks by day and lit, whether it is a tall one with a balcony, and whose lamp it
/// shares.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Dealt {
    dark: WindowLook,
    lit: WindowLook,
    is_tall: bool,
    lights_with: Cell,
}

impl Dealt {
    fn look(self, is_lit: bool) -> WindowLook {
        if is_lit { self.lit } else { self.dark }
    }
}

/// What a day and the run change of a house.
#[derive(Clone, Debug)]
pub(crate) struct HouseToday {
    pub(crate) condition: Condition,
    pub(crate) day: i64,
    /// The bay of the neighbor's window that is boarded up, on the top floor.
    pub(crate) neighbor_window: Option<i64>,
    /// The wall of this house that lies in the street.
    pub(crate) fall: Option<WallFall>,
    pub(crate) hung: HungNow,
}

/// One house of the city.
#[derive(Clone, Debug)]
pub(crate) struct House {
    grid: FrontGrid,
    pub(crate) lot: CellRect,
    /// The middle of its lot's south edge, and how wide and deep the lot is, in px.
    pub(crate) place: Vec2,
    footprint: Vec2,
    height: f64,
    variant: i64,
    district: BlockPurpose,
    station: Option<Station>,
    whose: Whose,
    pub(crate) covers: Covers,
    /// Whose colors its wall and roof have, where another piece of one courtyard decides it.
    pub(crate) tint: Option<i64>,
    look: Look,
    stone: Option<Stone>,
    shops: Vec<Shop>,
    escapes: Vec<Escape>,
    door_bay: Option<i64>,
    /// The pier, by the bay east of it, about which its front may fall one day.
    falls_at: Option<i64>,
    /// By window, floor by floor from the ground: what lights it, and how late in the run it breaks.
    lights: Vec<f64>,
    wear: Vec<f64>,
    /// What was dealt to each window, by the same lines, and the one kind of bars its lowest ones have.
    dealt: Vec<Option<Dealt>>,
    cage: Cage,
    /// What moves behind which windows.
    moving: Vec<(Cell, room_moves::Kind)>,
    pub(crate) units: Vec<Unit>,
    pub(crate) today: HouseToday,
}

/// What a house is put up as.
#[derive(Clone, Copy, Debug)]
pub(crate) struct Plot {
    pub(crate) lot: CellRect,
    pub(crate) world: Rect,
    pub(crate) variant: i64,
    pub(crate) district: BlockPurpose,
    /// How high its wall is asked to be, in px.
    pub(crate) height: f64,
}

impl House {
    pub(crate) fn on(plot: Plot, grid: FrontGrid) -> Self {
        Self {
            grid,
            lot: plot.lot,
            place: Vec2::new(plot.world.center().x(), plot.world.end().y()),
            footprint: plot.world.size,
            height: plot.height,
            variant: plot.variant,
            district: plot.district,
            station: None,
            whose: Whose::Anybodys,
            covers: Covers::default(),
            tint: None,
            look: Look::PorticoOx,
            stone: None,
            shops: Vec::new(),
            escapes: Vec::new(),
            door_bay: None,
            falls_at: None,
            lights: Vec::new(),
            wear: Vec::new(),
            dealt: Vec::new(),
            cage: Cage::Box,
            moving: Vec::new(),
            units: Vec::new(),
            today: HouseToday {
                condition: Condition::LivedIn,
                day: 1,
                neighbor_window: None,
                fall: None,
                hung: HungNow::default(),
            },
        }
    }

    pub(crate) fn belonging_to(self, whose: Whose) -> Self {
        Self { whose, ..self }
    }

    pub(crate) fn dress_as_the_power_station(&mut self, station: Station) {
        self.station = Some(station);
    }

    pub(crate) fn wear(&mut self, look: Look) {
        self.look = look;
    }

    /// Rolls all that is rolled for it, each from a stream of its own so that no roll moves another, and deals its windows. Its
    /// covers and its look are told before. `to_the_west` is what moves in the last bay of the house wall to wall with it
    /// there.
    pub(crate) fn settle(
        &mut self,
        number: u32,
        to_the_west: Vec<(i32, room_moves::Kind)>,
        windows: &mut dyn Windows,
        sizes: &PictureSizes,
    ) {
        self.build_the_stone();
        self.roll_the_front();
        let mut for_the_door = self.open_bays();
        for_the_door.retain(|bay| !self.is_kept_bare(*bay));
        self.door_bay = door_bay_from(self.bays(), &for_the_door, &mut self.stream("door:"));
        self.deal_the_windows(number, to_the_west, windows);
        let interior = self.roof_interior();
        self.units = roof_units::rolled(self.district, interior, &mut self.stream("roof:"), sizes);
        if self.is_a_yard() {
            self.units.clear();
        }
    }

    /// A stream of the house's own, by its variant and its place in whole px.
    fn stream(&self, name: &str) -> Random {
        let (x, y) = (self.place.x() as i64, self.place.y() as i64);
        Random::new(hash_text(&format!("{name}{}:{x}:{y}", self.variant)))
    }

    // ------------------------------------------------------------------------------------------------------- the layout

    /// How many cells cover the lot's width, the last one there for what is left. A lot laid over a street is no whole number of
    /// cells wide: its last cell is drawn back to the lot's own edge, over part of the one before it.
    pub(crate) fn columns(&self) -> i64 {
        ((self.footprint.x() / TILE - HAIR).ceil() as i64).max(1)
    }

    /// How many of them stand clear of each other, from the west: what a bay, a shop and a sheet are counted in.
    fn whole_columns(&self) -> i64 {
        ((self.footprint.x() / TILE + HAIR).floor() as i64).max(1)
    }

    fn rows(&self) -> i64 {
        ((self.footprint.y() / TILE - HAIR).ceil() as i64).max(1)
    }

    pub(crate) fn width(&self) -> f64 {
        self.footprint.x()
    }

    pub(crate) fn size(&self) -> Vec2 {
        self.footprint
    }

    /// Where a cell of the front lies along the ground line, west edge and east, in the world.
    pub(crate) fn column_span(&self, column: i64) -> Vec2 {
        let west = self.place.x() + self.cell(column, 0).x();
        Vec2::new(west, west + TILE)
    }

    /// Rows of wall: at least one, and never the lot's last row, which is roof.
    pub(crate) fn wall_rows(&self) -> i64 {
        ((self.height / TILE).round() as i64).clamp(1, (self.rows() - 1).max(1))
    }

    pub(crate) fn roof_rows(&self) -> i64 {
        self.rows() - self.wall_rows()
    }

    /// How many whole bays and floors the front has.
    pub(crate) fn bays(&self) -> i64 {
        self.grid.bays_in(self.whole_columns())
    }

    pub(crate) fn floors(&self) -> i64 {
        self.grid.floors_in(self.wall_rows())
    }

    fn has_one_floor(&self) -> bool {
        self.floors() < 2
    }

    /// The lot's west edge along the ground line, from the house's origin.
    pub(crate) fn west(&self) -> f64 {
        -self.footprint.x() * 0.5
    }

    /// The west end of the wall's ground line, in the world.
    pub(crate) fn foot(&self) -> Vec2 {
        self.place + Vec2::new(self.west(), 0.0)
    }

    /// The upper left corner of a cell from the house's origin, rows counted to the north from the ground line. The last column
    /// ends on the lot's east edge and the last row on its north edge, and a row past the last, of a roof drawn on over the
    /// house behind, is counted from that north edge.
    fn cell(&self, column: i64, row: i64) -> Vec2 {
        let past = row + 1 - self.rows();
        let up = if past < 0 {
            (row + 1) as f64 * TILE
        } else {
            self.footprint.y() + past as f64 * TILE
        };
        let west = self.west();
        Vec2::new(floats::minf(west + column as f64 * TILE, -west - TILE), -up)
    }

    fn bay_west(&self, bay: i64) -> f64 {
        self.west() + self.grid.width_of(bay)
    }

    fn bay_middle(&self, bay: i64) -> f64 {
        self.bay_west(bay) + self.grid.bay_width() * 0.5
    }

    /// The x of the world of a bay's middle.
    pub(crate) fn middle_of_bay(&self, bay: i64) -> f64 {
        self.place.x() + self.bay_middle(bay)
    }

    /// Where the ground point of what stands in a bay on a floor lies, from the front's foot.
    fn ground_point_in(&self, bay: i64, level: i64) -> Vec2 {
        Vec2::new(
            self.grid.width_of(bay),
            -level as f64 * self.grid.floor_height(),
        )
    }

    /// The columns the wall and roof are over, the first and the one after the last: all, but for the power station's yard.
    pub(crate) fn hall(&self) -> Range<i64> {
        let columns = self.columns();
        match self.station {
            Some(Station {
                yard: (first, count),
                ..
            }) if count > 0 => {
                if first == 0 {
                    count..columns
                } else {
                    0..first
                }
            }
            Some(_) | None => 0..columns,
        }
    }

    /// The body: the whole lot, the strip the roof is drawn over included, but a few px of its north edge. The shape and where
    /// its middle stands in the world.
    pub(crate) fn body(&self) -> (GroundShape, Vec2) {
        let depth = floats::maxf(self.footprint.y() - NORTH_EDGE_INSET, TILE);
        let shape = GroundShape::rect(Vec2::new(self.footprint.x() * 0.5, depth * 0.5));
        let up = shape.rect_half_extents().y();
        (shape, self.place + Vec2::new(0.0, -up))
    }

    // ---------------------------------------------------------------------------------------------------- what covers it

    pub(crate) fn is_the_power_station(&self) -> bool {
        self.station.is_some()
    }

    pub(crate) fn is_a_yard(&self) -> bool {
        matches!(self.whose, Whose::HerYard { .. })
    }

    pub(crate) fn is_hers(&self) -> bool {
        matches!(self.whose, Whose::Hers(_))
    }

    pub(crate) fn is_on_her_block(&self) -> bool {
        self.whose != Whose::Anybodys
    }

    pub(crate) fn variant(&self) -> i64 {
        self.variant
    }

    fn is_covered(&self, column: i64) -> bool {
        at(&self.covers.covered, column).unwrap_or(false)
    }

    fn is_partly_covered(&self, column: i64) -> bool {
        moved(&self.covers.partly, column).is_some()
    }

    fn is_at_an_alley(&self, column: i64) -> bool {
        at(&self.covers.alley, column).unwrap_or(false)
    }

    fn is_seamlessly_covered(&self, column: i64) -> bool {
        at(&self.covers.seamless, column).unwrap_or(false)
    }

    /// How many rows more than its own the roof has over a column.
    fn goes_on(&self, column: i64) -> i64 {
        at(&self.covers.goes_on, column).unwrap_or(0)
    }

    /// How many px a column's roof is drawn past the lot's north edge: none where no roof stands.
    fn reach(&self, column: i64) -> f64 {
        let reach = at(&self.covers.reach, column);
        reach
            .filter(|_| self.hall().contains(&column))
            .unwrap_or(0.0)
    }

    /// How many rows of a column's wall, from the ground, another roof covers across all of it.
    fn rows_under_a_roof(&self, column: i64) -> i64 {
        if !self.is_covered(column) {
            return 0;
        }
        let rows = at(&self.covers.rows, column).map_or(i64::MAX, |(across, _)| across);
        rows.min(self.wall_rows())
    }

    /// The first row of a column's wall that shows whole.
    fn first_whole_row(&self, column: i64) -> i64 {
        if !self.is_covered(column) && !self.is_partly_covered(column) {
            return 0;
        }
        let rows = at(&self.covers.rows, column).map_or(i64::MAX, |(_, somewhere)| somewhere);
        rows.min(self.wall_rows())
    }

    /// How many rows of the wall of `behind`, the house right behind this one, this roof runs up: a floor for each floor of
    /// this house, so all of a wall no higher than this one, and the floors past this house's own stay in view. All of it where
    /// the two are pieces of one house.
    pub(crate) fn rows_up_the_wall_of(&self, behind: &Self, one_roof: bool) -> i64 {
        let own = self.floors().max(1);
        if one_roof || behind.floors() <= own {
            return behind.wall_rows();
        }
        self.grid.tiles_of_floors(own)
    }

    fn columns_of_bay(&self, bay: i64) -> Range<i64> {
        self.grid.tiles_of_bays(bay)..self.grid.tiles_of_bays(bay + 1)
    }

    /// Whether a bay is part of a plain wall: any of its columns has an alley before it.
    fn bay_is_plain(&self, bay: i64) -> bool {
        self.columns_of_bay(bay)
            .any(|column| self.is_at_an_alley(column))
    }

    /// Whether it is one of the front's whole bays with no tile of it covered.
    fn bay_is_uncovered(&self, bay: i64) -> bool {
        (0..self.bays()).contains(&bay)
            && self
                .columns_of_bay(bay)
                .all(|column| !self.is_covered(column) && !self.is_partly_covered(column))
    }

    /// Whether something can stand in this bay on the ground floor: the one answer the door, the shops, the portico, the ground
    /// floor's windows and the sheets all take.
    fn bay_is_open(&self, bay: i64) -> bool {
        self.bay_is_uncovered(bay) && !self.bay_is_plain(bay)
    }

    fn open_bays(&self) -> Vec<i64> {
        (0..self.bays())
            .filter(|bay| self.bay_is_open(*bay))
            .collect()
    }

    /// Whether a whole bay and floor shows with none of its tiles under another house's roof.
    fn wall_shows_at(&self, level: i64, bay: i64) -> bool {
        (0..self.bays()).contains(&bay)
            && (0..self.floors()).contains(&level)
            && self
                .columns_of_bay(bay)
                .all(|column| self.grid.tiles_of_floors(level) >= self.first_whole_row(column))
    }

    // -------------------------------------------------------------------------------------------------------- the stone

    /// The looks this house may wear: none where it is no public one with its way in before the street, nor for the power
    /// station. Asked once its covers are told.
    pub(crate) fn looks_it_may_wear(&self) -> Vec<Look> {
        if self.is_the_power_station() || !self.portico_is_drawn() {
            return Vec::new();
        }
        let is_even = self.has_an_even_roof();
        let mut looks = stone::LOOKS.to_vec();
        looks.retain(|look| stone::fits(*look, self.bays(), self.floors(), is_even));
        looks
    }

    fn build_the_stone(&mut self) {
        self.stone = None;
        if self.is_the_power_station() || !self.portico_is_drawn() {
            return;
        }
        let Some(way_in) = self.civic_entrance() else {
            return;
        };
        let is_open = (0..self.bays()).map(|bay| self.bay_is_open(bay)).collect();
        let roll = hash_list(&[Hashed::Whole(self.variant), Hashed::Cell(self.lot.position)]);
        let size = (self.footprint.x(), self.floors());
        self.stone = Some(Stone::new(
            self.look, roll, self.grid, size, way_in, is_open,
        ));
    }

    /// Whether the roof is one rectangle that ends at one height all along its back, over no other house and under none of its
    /// own lot's.
    fn has_an_even_roof(&self) -> bool {
        let is_even = |column| {
            self.goes_on(column) <= 0
                && !self.is_seamlessly_covered(column)
                && floats::is_equal_approx(self.reach(column), self.reach(0))
        };
        self.columns() > 2 && (0..self.columns()).all(is_even)
    }

    /// The first of the two bays of a public building's way in: the middle ones, and of an odd number the two west of the last
    /// middle; none on another front and on one narrower than it.
    fn civic_entrance(&self) -> Option<i64> {
        let is_public = self.district == BlockPurpose::Civic && self.bays() >= 2;
        is_public.then_some((self.bays() - 2) / 2)
    }

    fn is_in_the_civic_entrance(&self, bay: i64) -> bool {
        self.civic_entrance()
            .is_some_and(|first| bay == first || bay == first + 1)
    }

    /// Whether the way in of a public building can be drawn: both bays of it can be stood in.
    fn portico_is_drawn(&self) -> bool {
        self.civic_entrance()
            .is_some_and(|first| self.bay_is_open(first) && self.bay_is_open(first + 1))
    }

    // -------------------------------------------------------------------------------------------------------- the front

    fn roll_the_front(&mut self) {
        self.shops.clear();
        self.escapes.clear();
        let bays = self.bays();
        let mut draws = self.stream("front:");
        if self.district == BlockPurpose::Commercial {
            self.roll_the_shops(&mut draws);
        } else if self.district == BlockPurpose::Residential
            && self.floors() >= 2
            && draws.randf() < FIRE_ESCAPES
        {
            // Rolled on every such front and dropped where it cannot hang, so that no roll of another front moves.
            let first = draws.randi_range(0, (bays - ESCAPE_BAYS).max(0));
            if self.floors() >= ESCAPE_LEAST_FLOORS
                && !self.is_on_her_block()
                && self.an_escape_hangs_clear_at(first)
            {
                let mut escapes =
                    escapes_from(first, bays, self.floors() - 1, &mut self.stream("escape:"));
                escapes.retain(|escape| self.an_escape_hangs_clear_at(escape.bay));
                self.escapes = escapes;
            }
        }
    }

    /// A shuffled bag gives one front a varied mixture, and no two alike beside each other where a bag ends.
    fn roll_the_shops(&mut self, draws: &mut Random) {
        let mut bag: Vec<i64> = Vec::new();
        let mut before = None;
        let step = self.grid.shop_bays() as usize;
        for _ in (0..self.bays() - 1).step_by(step) {
            if bag.is_empty() {
                bag.extend(0..GOODS);
                for last in (1..bag.len()).rev() {
                    let other = draws.randi_range(0, last as i64);
                    bag.swap(last, other as usize);
                }
                if before == bag.first().copied() {
                    bag.swap(0, 1);
                }
            }
            let goods = bag.remove(0);
            before = Some(goods);
            self.shops.push(Shop {
                goods,
                has_an_awning: draws.randf() < AWNINGS,
                shuts: draws.randf(),
            });
        }
    }

    /// Whether an escape beginning at this bay has no other house's roof under it and hangs over no bay the front may fall at.
    fn an_escape_hangs_clear_at(&self, first: i64) -> bool {
        (first..first + ESCAPE_BAYS)
            .all(|bay| self.bay_is_uncovered(bay) && !self.is_kept_bare(bay))
    }

    fn is_behind_an_escape(&self, bay: i64, level: i64) -> bool {
        level > 0
            && self
                .escapes
                .iter()
                .any(|escape| (escape.bay..escape.bay + ESCAPE_BAYS).contains(&bay))
    }

    /// The bay of the door that is this front's way in. A row of shops, a public building's entrance and her street door are
    /// ways in themselves; a front whose shops or portico all fell on covered bays still needs a door.
    fn entrance_door_bay(&self) -> Option<i64> {
        if self.is_the_power_station()
            || self.is_on_her_block()
            || self.portico_is_drawn()
            || self.district == BlockPurpose::Commercial && self.has_a_shop_to_see()
        {
            return None;
        }
        self.door_bay
    }

    /// The bay with a door in it: its way in, or on a row of shops the door to the homes over them, in the bay the shops leave at
    /// the east end. Shops of one floor have no home over them.
    pub(crate) fn drawn_door_bay(&self) -> Option<i64> {
        let way_in = self.entrance_door_bay();
        if way_in.is_some()
            || self.is_the_power_station()
            || self.has_one_floor()
            || !self.has_a_shop_to_see()
        {
            return way_in;
        }
        let left = self.bays() - 1;
        (self.bays() % self.grid.shop_bays() == 1 && self.bay_is_open(left)).then_some(left)
    }

    /// The x of the world of the middle of its house's door, one that is no shop's nor a public building's entrance.
    pub(crate) fn house_door(&self) -> Option<f64> {
        let bay = self.drawn_door_bay().filter(|_| !self.is_a_yard())?;
        Some(self.middle_of_bay(bay))
    }

    /// Whether the shop that begins at this bay stands: one that was rolled, with all its bays whole and open.
    fn shop_is_drawn(&self, first: i64) -> bool {
        let wide = self.grid.shop_bays();
        first / wide < self.shops.len() as i64
            && (first..first + wide).all(|bay| self.bay_is_open(bay))
    }

    /// The first bay of every shop that stands.
    fn drawn_shops(&self) -> impl Iterator<Item = i64> {
        let wide = self.grid.shop_bays();
        (0..self.shops.len() as i64)
            .map(move |store| store * wide)
            .filter(|first| self.shop_is_drawn(*first))
    }

    fn has_a_shop_to_see(&self) -> bool {
        self.drawn_shops().next().is_some()
    }

    fn shop_middle(&self, first: i64) -> f64 {
        self.bay_west(first) + self.grid.width_of(self.grid.shop_bays()) * 0.5
    }

    /// Where its way in stands along the ground line, from the house's origin: its door, else the middle of a public building's
    /// entrance, else the shop nearest `near`, and `near` itself where there is none of them.
    fn way_in_along(&self, near: f64) -> f64 {
        if let Some(door) = self.entrance_door_bay() {
            return self.bay_middle(door);
        }
        if let Some(first) = self.civic_entrance().filter(|_| self.portico_is_drawn()) {
            return self.bay_west(first + 1);
        }
        let mut best = (f64::INFINITY, near);
        for x in self.drawn_shops().map(|first| self.shop_middle(first)) {
            if (x - near).abs() < best.0 {
                best = ((x - near).abs(), x);
            }
        }
        best.1
    }

    /// The way in nearest the x `near` of the world, up its door.
    pub(crate) fn way_in(&self, near: f64) -> Vec2 {
        let along = self.way_in_along(near - self.place.x());
        self.place + Vec2::new(along, -WAY_IN_HEIGHT)
    }

    /// The x of the world of the middle of every way into it: hers, its door, a public building's entrance, each of its shops and
    /// the power station's.
    pub(crate) fn ways_in(&self) -> Vec<f64> {
        if self.is_a_yard() {
            return Vec::new();
        }
        if let Some(station) = self.station {
            return vec![self.place.x() + self.station_door(station)];
        }
        let mut found = Vec::new();
        if let Whose::Hers(door) = self.whose {
            found.push((door.x() + door.y()) * 0.5);
        }
        found.extend(self.drawn_door_bay().map(|bay| self.middle_of_bay(bay)));
        if let Some(first) = self.civic_entrance() {
            found.extend([first, first + 1].map(|bay| self.middle_of_bay(bay)));
        }
        let shops = self.drawn_shops().map(|first| self.shop_middle(first));
        found.extend(shops.map(|near| self.place.x() + self.way_in_along(near)));
        found
    }

    fn station_door(&self, station: Station) -> f64 {
        let wide = f64::from(facts::CityMap::POWER_STATION_DOOR_TILES);
        self.cell(station.door, 0).x() + TILE * wide * 0.5
    }

    // ------------------------------------------------------------------------------------------------------ the windows

    /// Whether a floor has a window in a bay: every whole one whose wall shows, but on the ground floor those with a door, a shop
    /// or an entrance in them, and what a public building's stone leaves none. What is drawn and what burns are the same
    /// windows.
    pub(crate) fn has_a_window_at(&self, level: i64, bay: i64) -> bool {
        self.wall_shows_at(level, bay)
            && self
                .stone
                .as_ref()
                .is_none_or(|stone| stone.leaves_a_window_at(window_at(bay, level)))
            && (level > 0 || self.ground_floor_has_room_at(bay))
    }

    fn ground_floor_has_room_at(&self, bay: i64) -> bool {
        self.bay_is_open(bay)
            && !self.is_under_her_door(bay)
            && self.drawn_door_bay() != Some(bay)
            && !self.shop_is_drawn(bay - bay % self.grid.shop_bays())
    }

    /// Whether her street door, which may straddle two bays, lies over this one.
    fn is_under_her_door(&self, bay: i64) -> bool {
        let Whose::Hers(door) = self.whose else {
            return false;
        };
        let west = self.place.x() + self.bay_west(bay);
        west < door.y() && west + self.grid.bay_width() > door.x()
    }

    /// The x of the world of the middle of every window something can hang from down to the ground: those of the first floor over
    /// it, but over a way in or behind a fire escape.
    pub(crate) fn windows_to_hang_from(&self) -> Vec<f64> {
        if self.is_the_power_station() || self.is_a_yard() {
            return Vec::new();
        }
        (0..self.bays())
            .filter(|bay| {
                self.has_a_window_at(1, *bay)
                    && self.drawn_door_bay() != Some(*bay)
                    && !self.is_in_the_civic_entrance(*bay)
                    && !self.is_under_her_door(*bay)
                    && !self.is_behind_an_escape(*bay, 1)
            })
            .map(|bay| self.middle_of_bay(bay))
            .collect()
    }

    /// Deals its windows: each one's light and wear by the house's own rolls, then the rooms, from the same stream. The windows
    /// of one room have one light between them. Somebody is in a room where something moves, so it is lit all day; only a light
    /// that goes on and off by itself is the day's.
    fn deal_the_windows(
        &mut self,
        number: u32,
        to_the_west: Vec<(i32, room_moves::Kind)>,
        windows: &mut dyn Windows,
    ) {
        let mut draws = self.stream("");
        (self.lights, self.wear) = (0..self.bays() * self.floors())
            .map(|_| {
                let light = draws.randf();
                (light, draws.randf())
            })
            .unzip();
        let places = self.places_of_the_windows();
        let asked = WindowsAsk {
            columns: self.bays() as u32,
            floors: self.floors() as u32,
            windows: places,
            to_the_west,
            may_move: !self.is_the_power_station() && !self.is_a_yard(),
        };
        windows.deal(number, &asked, &mut draws);
        self.cage = windows.cage(number);
        self.dealt = vec![None; self.lights.len()];
        for (window, _) in &asked.windows {
            let lights_with = windows.lights_with(number, *window);
            let look = |is_lit| windows.look_at(number, *window, is_lit);
            let Some(line) = self.line_of(*window) else {
                continue;
            };
            if let Some(there) = self.line_of(lights_with) {
                self.lights[line] = self.lights[there];
            }
            if let (Some(dark), Some(lit)) = (look(false), look(true)) {
                self.dealt[line] = Some(Dealt {
                    dark,
                    lit,
                    is_tall: windows.is_tall(number, *window),
                    lights_with,
                });
            }
        }
        self.moving.clear();
        for window in windows.moving_windows(number) {
            let in_its_bay = windows.moving_in_column(number, window.x);
            let kind = in_its_bay.iter().find(|(floor, _)| *floor == window.y);
            let Some((_, kind)) = kind else { continue };
            self.moving.push((window, *kind));
            if *kind != room_moves::Kind::Light
                && let Some(line) = self.line_of(window)
            {
                self.lights[line] = 0.0;
            }
        }
    }

    fn places_of_the_windows(&self) -> Vec<(Cell, WindowPlace)> {
        let mut places = Vec::new();
        for (level, bay) in self.drawn_windows() {
            let window = window_at(bay, level);
            let is_bare = self.is_behind_an_escape(bay, level)
                || self
                    .stone
                    .as_ref()
                    .is_some_and(|stone| stone.keeps_to_its_opening(window));
            let place = if is_bare {
                WindowPlace::BehindALanding
            } else if self.bay_is_plain(bay) {
                WindowPlace::Plain
            } else {
                WindowPlace::Open
            };
            places.push((window, place));
        }
        places
    }

    /// Every window that is drawn, floor and bay, floor by floor from the ground.
    fn drawn_windows(&self) -> impl Iterator<Item = (i64, i64)> {
        (0..self.floors())
            .flat_map(|level| (0..self.bays()).map(move |bay| (level, bay)))
            .filter(|(level, bay)| self.has_a_window_at(*level, *bay))
    }

    /// Where a window is among the rolls.
    fn line_of(&self, window: Cell) -> Option<usize> {
        let line = i64::from(window.y) * self.bays() + i64::from(window.x);
        usize::try_from(line)
            .ok()
            .filter(|line| *line < self.lights.len())
    }

    fn dealt_at(&self, window: Cell) -> Option<Dealt> {
        self.dealt[self.line_of(window)?]
    }

    /// The first window of the room behind this one, which may be itself.
    pub(crate) fn room_of(&self, window: Cell) -> Cell {
        self.dealt_at(window)
            .map_or(window, |dealt| dealt.lights_with)
    }

    /// The windows something moves behind, and what.
    pub(crate) fn moving(&self) -> &[(Cell, room_moves::Kind)] {
        &self.moving
    }

    /// How many of its windows would show a light while this share of them does: what changes about its light in a day.
    pub(crate) fn lit_at(&self, share: f64) -> usize {
        self.lights.iter().filter(|light| **light < share).count()
    }

    fn is_lit(&self, window: Cell, light: Light) -> bool {
        light.has_power
            && self.today.condition == Condition::LivedIn
            && self
                .line_of(window)
                .is_some_and(|line| self.lights[line] < light.share)
    }

    /// The floor of the neighbor's window: the top one, down the hall from her own door.
    pub(crate) fn neighbor_floor(&self) -> i64 {
        self.floors() - 1
    }

    // --------------------------------------------------------------------------------------------------------- the roof

    /// The cells a unit may stand on, row by row from row 1, each from the west: below its own column's top, on no cell of the
    /// roof drawn on that has a lip, and not where a lip runs along part of a cell. **The order is what the roll goes by.** None
    /// on a roof under three columns wide or three rows deep.
    fn roof_interior(&self) -> Vec<Cell> {
        let (rows, columns) = (self.roof_rows(), self.columns());
        let deepest = (0..columns)
            .map(|column| rows + self.goes_on(column))
            .fold(rows, i64::max);
        if deepest < 3 || columns < 3 {
            return Vec::new();
        }
        let is_free = |row: i64, column: i64| {
            row < rows + self.goes_on(column) - 1
                && !(row >= rows && self.lips_of(column, row) != Lips::default())
                && !(row == rows - 1 && moved(&self.covers.shifts, column).is_some())
        };
        (1..deepest - 1)
            .flat_map(|row| (1..columns - 1).map(move |column| (row, column)))
            .filter(|(row, column)| is_free(*row, *column))
            .map(|(row, column)| Cell::new(column as i32, row as i32))
            .collect()
    }

    /// Furnishes the roof as a recipe says, or tells what is wrong with it. The city's shade is made anew after it.
    pub(crate) fn furnish(
        &mut self,
        entries: &[(String, Cell)],
        sizes: &PictureSizes,
    ) -> Result<(), Vec<&'static str>> {
        let district = if self.is_the_power_station() {
            BlockPurpose::BigBuilding
        } else {
            self.district
        };
        self.units = roof_units::authored(district, &self.roof_interior(), entries, sizes)?;
        Ok(())
    }

    /// Which lips a cell of the roof has. Row 0 is right over the wall, and a column's roof has its own rows and those it goes
    /// on. The front's lip but where another piece of the same courtyard's house carries its roof on into this one; the back's
    /// on a column's top row, but where the roof runs on over another house, since a raised edge there reads as an alley; a
    /// side's on the house's own ends and where the column beside it has stopped.
    fn lips_of(&self, column: i64, row: i64) -> Lips {
        let hall = self.hall();
        let rows = self.roof_rows();
        let ends = rows + self.goes_on(column);
        if !hall.contains(&column) || !(0..ends).contains(&row) {
            return Lips::default();
        }
        Lips {
            south: row == 0 && !self.is_seamlessly_covered(column),
            north: row == ends - 1 && self.goes_on(column) == 0,
            west: column == hall.start || row >= rows + self.goes_on(column - 1),
            east: column == hall.end - 1 || row >= rows + self.goes_on(column + 1),
        }
    }

    /// Where the foot of a unit stands, from the house's origin: the middle of its columns, on the floor line of its row.
    fn foot_of(&self, unit: &Unit) -> Vec2 {
        let span = unit.cells.len() as f64;
        self.cell(
            i64::from(unit.cell.x),
            self.wall_rows() + i64::from(unit.cell.y),
        ) + Vec2::new(TILE * span * 0.5, TILE)
    }

    /// Where the power station's two stacks stand, from its origin, the farther first.
    fn stack_feet(&self) -> Vec<Vec2> {
        if !self.is_the_power_station() {
            return Vec::new();
        }
        let hall = self.hall();
        [(9, 2), (4, 1)]
            .into_iter()
            .map(|(column, row): (i64, i64)| {
                let column = hall.start + column.min(hall.end - hall.start - 1);
                let row = row.min(self.roof_rows() - 1);
                self.cell(column, self.wall_rows() + row) + Vec2::new(TILE * 0.5, TILE)
            })
            .collect()
    }

    /// The house as the light meets it.
    pub(crate) fn as_a_roof(&self, piece_of: Option<u32>) -> paint::Roof {
        let units = self.units.iter().map(|unit| paint::RoofThing {
            picture: unit.kind.picture(),
            scale: unit.kind.scale(),
            links: unit.links,
            foot: self.place + self.foot_of(unit),
        });
        let stacks = self.stack_feet().into_iter().map(|foot| paint::RoofThing {
            picture: roof_units::STATION_STACK,
            scale: 1.0,
            links: None,
            foot: self.place + foot,
        });
        let hall = self.hall();
        paint::Roof {
            lot: self.lot,
            wall_rows: self.wall_rows() as i32,
            goes_on: self
                .covers
                .goes_on
                .iter()
                .map(|rows| *rows as i32)
                .collect(),
            reaches_out: self.covers.reach.clone(),
            hall: (hall.start as i32, hall.end as i32),
            piece_of,
            things: units.chain(stacks).collect(),
        }
    }
}

/// How light it is: whether the city has power, and the share of the windows that show a light.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Light {
    pub(crate) has_power: bool,
    pub(crate) share: f64,
}

/// The raised edges of one cell of a roof.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
struct Lips {
    north: bool,
    south: bool,
    west: bool,
    east: bool,
}

fn at<T: Copy>(by_column: &[T], column: i64) -> Option<T> {
    by_column.get(usize::try_from(column).ok()?).copied()
}

/// How far a column is moved, where it is.
fn moved(by_column: &[(i64, f64)], column: i64) -> Option<f64> {
    let found = by_column.iter().find(|(there, _)| *there == column)?;
    Some(found.1)
}

/// The door's bay: one of the open ones that is neither the front's first nor its last, where there is one, else any of them,
/// and none with no open bay, since a front nobody can stand before has no door.
fn door_bay_from(bays: i64, open: &[i64], draws: &mut Random) -> Option<i64> {
    let inner: Vec<i64> = open
        .iter()
        .filter(|bay| bays < 3 || (1..bays - 1).contains(*bay))
        .copied()
        .collect();
    let offered = if inner.is_empty() { open } else { &inner };
    if offered.is_empty() {
        return None;
    }
    let which = draws.randi_range(0, offered.len() as i64 - 1);
    Some(offered[which as usize])
}

/// The fire escapes of a front whose first hangs at the bay `first`: which of its `landings` have a pot, and on a front wide
/// enough perhaps a second escape. They come from a stream of their own, so that neither moves a roll of the front's.
fn escapes_from(first: i64, bays: i64, landings: i64, draws: &mut Random) -> Vec<Escape> {
    let escape = |bay, draws: &mut Random| Escape {
        bay,
        pots: (0..landings).map(|_| draws.randf() < POTS).collect(),
    };
    let mut escapes = vec![escape(first, draws)];
    if bays >= ESCAPES_APART + ESCAPE_BAYS && draws.randf() < SECOND_FIRE_ESCAPES {
        let candidates: Vec<i64> = (0..=bays - ESCAPE_BAYS)
            .filter(|bay| (bay - first).abs() >= ESCAPES_APART)
            .collect();
        if !candidates.is_empty() {
            let which = draws.randi_range(0, candidates.len() as i64 - 1);
            escapes.push(escape(candidates[which as usize], draws));
        }
    }
    escapes
}

#[cfg(test)]
mod tests;
