//! A house as it stands now: its front, part by part, its roof, and what a fire is told of it. Replaces the drawing of
//! `src/city/building.gd` and `src/city/building_facade.gd`.

use super::{Condition, Escape, House, Light, Lips, Station, Whose, moved};
use crate::front::Front;
use crate::laid::Laid;
use crate::roof_units::{STATION_STACK, TILE, Unit, VENT_HOUSING};
use crate::stone::{Stone, window_at};
use base::{Cell, Color, Rect, Vec2, floats, palette, tuning, whole};
use ports::{FrontParts, Windows};
use rows::city_kit::{self, Door, Goods, Part, Trade, WindowLook};
use rows::wall_fall::Wall;
use rows::{PictureSizes, event_pictures, kit_fire};

const WALL_EDGE_W: &str = "buildings/wall_edge_w";
const WALL_EDGE_E: &str = "buildings/wall_edge_e";
const ROOF: &str = "buildings/roof";
const ROOF_EDGE_N: &str = "buildings/roof_edge_n";
const ROOF_EDGE_S: &str = "buildings/roof_edge_s";
const ROOF_EDGE_W: &str = "buildings/roof_edge_w";
const ROOF_EDGE_E: &str = "buildings/roof_edge_e";
const STATION_DOOR: &str = "buildings/power_station_door";
const STATION_YARD: &str = "buildings/power_station_yard";
const STATION_WALL: &str = "buildings/power_station_wall";
const STATION_BASE: &str = "buildings/power_station_base";
const STATION_WINDOWS: &str = "buildings/power_station_clerestory";
/// The same band with the hall lit inside: on the last night alone, the one she is sent to its door, and while the city has
/// power, so that the hall is seen to go out with everything else.
const STATION_WINDOWS_LIT: &str = "buildings/power_station_clerestory_lit";
pub(crate) const VENT_ROTOR: &str = "props/industrial_vent_rotor";
pub(crate) const VENT_ROTOR_B: &str = "props/industrial_vent_rotor_b";
/// The round opening of the vent's housing, from the housing's corner.
const VENT_ROTOR_ON_IT: Rect = Rect::new(22.0, 15.0, 14.0, 14.0);

/// How many variants in a row share a door's color: no divisor of the wall colors' count, or every yellow house would have the
/// same door.
const DOOR_TURNS_AFTER: i64 = 7;
const STREET_DOORS: [Door; 3] = [Door::Green, Door::Black, Door::Blue];
/// The share of windows boarded up or broken once the city has fallen as far as it does, and of those with nobody behind them
/// the share that is boarded.
const BROKEN_WINDOWS: f64 = 0.12;
const BOARDED_OF_BROKEN: f64 = 0.7;
/// The share of shops that stay shut by the time the city has fallen that far. A boarded up block shuts every one.
const SHUT_EARLY: f64 = 0.3;
const GOODS_SOLD: [Goods; 5] = [
    Goods::Bread,
    Goods::Grocer,
    Goods::Cafe,
    Goods::Pharmacy,
    Goods::Signs,
];

/// One picture of a house, or a part of one, from the house's origin.
#[derive(Clone, Debug, PartialEq)]
pub(crate) struct Piece {
    pub(crate) picture: String,
    /// Which part of the picture; all of it where nobody says.
    pub(crate) part: Option<Rect>,
    pub(crate) on: Rect,
    pub(crate) tint: Color,
    pub(crate) is_mirrored: bool,
}

/// Where the pictures' sizes come from: the size of the one of this name, of nothing where there is none.
pub(crate) type SizeOf<'a> = &'a dyn Fn(&str) -> Vec2;

/// Writes a house's pieces down.
struct Pieces<'a> {
    size_of: SizeOf<'a>,
    found: Vec<Piece>,
}

impl Pieces<'_> {
    fn add(&mut self, picture: &str, part: Option<Rect>, on: Rect, tint: Color) {
        self.found.push(Piece {
            picture: picture.to_owned(),
            part,
            on,
            tint,
            is_mirrored: false,
        });
    }

    /// The whole picture with its corner at `at`.
    fn paint(&mut self, picture: &str, at: Vec2, tint: Color) {
        let size = (self.size_of)(picture);
        self.add(picture, None, Rect::at(at, size), tint);
    }

    /// Its upper `height` px.
    fn paint_top(&mut self, picture: &str, at: Vec2, height: f64, tint: Color) {
        let whole = (self.size_of)(picture);
        let size = Vec2::new(whole.x(), floats::minf(height, whole.y()));
        let part = Rect::at(Vec2::default(), size);
        self.add(picture, Some(part), Rect::at(at, size), tint);
    }

    /// What of it lies between two px of its width.
    fn paint_across(&mut self, picture: &str, at: Vec2, across: Vec2) {
        let part = Rect::new(
            across.x(),
            0.0,
            across.y() - across.x(),
            (self.size_of)(picture).y(),
        );
        let on = Rect::at(at + part.position, part.size);
        self.add(picture, Some(part), on, Color::WHITE);
    }

    /// Standing on its lower edge's middle, so many times its size.
    fn stand(&mut self, picture: &str, foot: Vec2, scale: f64, is_mirrored: bool) {
        let size = (self.size_of)(picture) * scale;
        let on = Rect::at(foot - Vec2::new(size.x() / 2.0, size.y()), size);
        self.add(picture, None, on, Color::WHITE);
        if let Some(last) = self.found.last_mut() {
            last.is_mirrored = is_mirrored;
        }
    }

    /// A part of a front whose foot is at `foot`.
    fn lay(&mut self, laid: &Laid, foot: Vec2) {
        let piece = laid.piece((self.size_of)(laid.part.picture()));
        if piece.has_area() {
            let on = Rect::at(laid.corner_of(piece, foot), piece.size);
            self.add(laid.part.picture(), Some(piece), on, laid.color);
        }
    }
}

/// A house's pieces in the order they are drawn, all from its origin.
#[derive(Clone, Debug, Default, PartialEq)]
pub(crate) struct Dressed {
    /// The ground of the power station's yard, which lies under everything that stands in the street.
    pub(crate) yard: Vec<Piece>,
    /// The roof and its lips; the shade lies on them.
    pub(crate) roof: Vec<Piece>,
    pub(crate) front: Vec<Piece>,
    /// What stands on the roof. A vent's rotor is followed by nothing of its own: [`VENT_ROTOR`] names it.
    pub(crate) units: Vec<Piece>,
}

impl House {
    /// The house as it is drawn now.
    pub(crate) fn dressed(&self, light: Light, size_of: SizeOf<'_>) -> Dressed {
        let pieces = || Pieces {
            size_of,
            found: Vec::new(),
        };
        let foot = Vec2::new(self.west(), 0.0);
        let (mut yard, mut roof, mut front, mut units) = (pieces(), pieces(), pieces(), pieces());
        if let Whose::HerYard { is_east } = self.whose {
            let past = city_kit::BAY;
            let between = Vec2::new(-past, self.footprint.x() + past);
            let garden = Laid::new(city_kit::her_garden(is_east), Vec2::default(), between);
            front.lay(&garden, foot);
        } else {
            self.lay_the_roof(&mut roof);
            if let Some(station) = self.station {
                self.lay_the_station(station, light, &mut front);
                self.lay_the_stations_yard(station, &mut yard);
            } else {
                for laid in self.front(light).laid() {
                    front.lay(&laid, foot);
                }
            }
            for unit in &self.units {
                self.lay_a_unit(unit, &mut units);
            }
            for foot in self.stack_feet() {
                units.stand(STATION_STACK, foot, 1.0, false);
            }
            if let Some(fall) = self.today.fall {
                // An open front covers whatever stands before it; a gap in the roof lies under what stands on the roof.
                let over = if fall.side() == Wall::South {
                    &mut units
                } else {
                    &mut front
                };
                for left in self.what_is_left_of(fall) {
                    over.paint(&left.picture, left.at, left.tint);
                }
            }
        }
        Dressed {
            yard: yard.found,
            roof: roof.found,
            front: front.found,
            units: units.found,
        }
    }

    /// Whose variant its colors go by.
    pub(super) fn tinted_as(&self) -> i64 {
        self.tint.unwrap_or(self.variant)
    }

    fn is_burnt(&self) -> bool {
        self.today.condition == Condition::Burnt
    }

    // --------------------------------------------------------------------------------------------------------- the roof

    /// The roof first and the front over it, since the ledge at the wall's head and a burnt window's soot reach up over its first
    /// row. A column that goes on over a house behind is as many rows deeper, and a cell that is an edge along part of its
    /// width has its lip along that part.
    fn lay_the_roof(&self, pieces: &mut Pieces<'_>) {
        let (wall_rows, roof_rows) = (self.wall_rows(), self.roof_rows());
        let mut color = palette::building_roof(self.tinted_as());
        if self.is_burnt() {
            color = palette::burnt(color);
        }
        let hall = self.hall();
        let deepest = hall
            .clone()
            .map(|column| roof_rows + self.goes_on(column))
            .fold(roof_rows, i64::max);
        let notched = self.stone.as_ref().filter(|stone| stone.is_notched());
        for row in 0..deepest {
            for column in hall.clone() {
                if row >= roof_rows + self.goes_on(column) {
                    continue;
                }
                let at = self.cell(column, wall_rows + row);
                if notched.is_some() {
                    self.lay_under_the_notches(pieces, at, row == roof_rows - 1, color);
                } else {
                    self.lay_a_cell(pieces, (column, row), at, color);
                }
            }
        }
        if let Some(stone) = notched {
            let head = -wall_rows as f64 * TILE;
            let end = -self.footprint.y() - self.reach_under_the_notches();
            for laid in stone.round_the_roof(head, end, self.is_burnt()) {
                pieces.lay(&laid, Vec2::new(self.west(), 0.0));
            }
        }
    }

    fn lay_a_cell(
        &self,
        pieces: &mut Pieces<'_>,
        (column, row): (i64, i64),
        mut at: Vec2,
        color: Color,
    ) {
        let roof_rows = self.roof_rows();
        let shift = moved(&self.covers.shifts, column);
        if row >= roof_rows {
            at = Vec2::new(at.x() + shift.unwrap_or(0.0), at.y());
        }
        let mut lips = self.lips_of(column, row);
        if lips.north && self.reach(column) > 0.0 {
            self.lay_the_reach(pieces, column, at, lips, color);
            lips.north = false;
        }
        pieces.paint(ROOF, at, color);
        if lips.south && self.is_the_power_station() {
            pieces.paint(ROOF_EDGE_S, at, Color::WHITE);
        }
        if lips.north {
            pieces.paint(ROOF_EDGE_N, at, Color::WHITE);
        } else if row == roof_rows - 1
            && let Some(shift) = shift
        {
            pieces.paint_across(ROOF_EDGE_N, at, part_beside(shift));
        }
        if lips.west {
            let high = self.step_beside(column - 1, row);
            pieces.paint_top(ROOF_EDGE_W, at, high, Color::WHITE);
        }
        if lips.east {
            let high = self.step_beside(column + 1, row);
            pieces.paint_top(ROOF_EDGE_E, at, high, Color::WHITE);
        }
    }

    /// How far a roof with a notched edge reaches past its lot: so much less than another as the edge's teeth stand over it, and
    /// never less than to the lot's end, so that between two teeth one sees the ground behind the house.
    fn reach_under_the_notches(&self) -> f64 {
        floats::maxf(0.0, self.reach(0) - city_kit::NOTCHES_OVER_THE_ROOF)
    }

    /// The roof's cell under a notched edge, which has no lips of its own: past its `last` one it goes on as far as that roof
    /// reaches.
    fn lay_under_the_notches(&self, pieces: &mut Pieces<'_>, at: Vec2, last: bool, color: Color) {
        pieces.paint(ROOF, at, color);
        let past = self.reach_under_the_notches();
        if last && past > 0.0 {
            pieces.paint_top(ROOF, at - Vec2::new(0.0, past), past, color);
        }
    }

    /// A column's roof over the sidewalk behind the house, on from its top cell: the back's lip at the end of the reach, and a
    /// side's where the cell has one or the roof beside it reaches less far.
    fn lay_the_reach(
        &self,
        pieces: &mut Pieces<'_>,
        column: i64,
        at: Vec2,
        lips: Lips,
        color: Color,
    ) {
        let reach = self.reach(column);
        let far = at - Vec2::new(0.0, reach);
        pieces.paint_top(ROOF, far, reach, color);
        pieces.paint_top(ROOF_EDGE_N, far, reach, Color::WHITE);
        if lips.west || self.is_lower_beside(column, column - 1) {
            pieces.paint_top(ROOF_EDGE_W, far, reach, Color::WHITE);
        }
        if lips.east || self.is_lower_beside(column, column + 1) {
            pieces.paint_top(ROOF_EDGE_E, far, reach, Color::WHITE);
        }
    }

    /// Whether the roof over the column `beside` ends south of this column's reach over the sidewalk.
    fn is_lower_beside(&self, column: i64, beside: i64) -> bool {
        self.goes_on(beside) == 0 && self.reach(beside) < self.reach(column)
    }

    /// How much of a row of the roof, from its top, stands higher than the roof over the column `beside`: all of it, but in the
    /// first row past that column's own roof, whose foot its reach over the sidewalk stands beside.
    fn step_beside(&self, beside: i64, row: i64) -> f64 {
        if row == self.roof_rows() + self.goes_on(beside) {
            TILE - self.reach(beside)
        } else {
            TILE
        }
    }

    /// A unit's picture on its foot. A duct's sections are parts of one picture, without its elbow and its mouth, which look
    /// away from the camera; one that runs only up and down keeps the elbow's support under it.
    fn lay_a_unit(&self, unit: &Unit, pieces: &mut Pieces<'_>) {
        let foot = self.foot_of(unit);
        let picture = unit.kind.picture();
        let Some(links) = unit.links else {
            let scale = unit.kind.scale();
            pieces.stand(picture, foot, scale, false);
            if picture == VENT_HOUSING {
                let size = (pieces.size_of)(picture);
                let corner = -Vec2::new(size.x() * 0.5, size.y()) + VENT_ROTOR_ON_IT.position;
                let on = Rect::at(foot + corner * scale, VENT_ROTOR_ON_IT.size * scale);
                pieces.add(VENT_ROTOR, None, on, Color::WHITE);
            }
            return;
        };
        let (west, east) = (links & 1 != 0, links & 2 != 0);
        let (south, north) = (links & 4 != 0, links & 8 != 0);
        let mut section = |on: Rect, part: Rect| {
            let on = Rect::at(foot + on.position, on.size);
            pieces.add(picture, Some(part), on, Color::WHITE);
        };
        if north || south {
            let top = if north { -40.0 } else { -24.0 };
            section(
                Rect::new(-5.0, top, 10.0, -8.0 - top),
                Rect::new(53.0, 26.0, 10.0, 16.0),
            );
        }
        if west || east {
            let left = if west { -16.0 } else { -5.0 };
            let right = if east { 16.0 } else { 5.0 };
            section(
                Rect::new(left, -20.0, right - left, 20.0),
                Rect::new(18.0, 44.0, 24.0, 20.0),
            );
        } else {
            section(
                Rect::new(-6.0, -9.0, 12.0, 9.0),
                Rect::new(52.0, 55.0, 12.0, 9.0),
            );
        }
    }

    // ------------------------------------------------------------------------------------------------------ the station

    /// Its hall: steel in its own colors, a striped course at the ground, a band of high windows, the dark line down each side,
    /// and its door.
    fn lay_the_station(&self, station: Station, light: Light, pieces: &mut Pieces<'_>) {
        let rows = self.wall_rows();
        let hall = self.hall();
        for row in 0..rows {
            let picture = if row == 0 { STATION_BASE } else { STATION_WALL };
            for column in hall.clone() {
                pieces.paint(picture, self.cell(column, row), Color::WHITE);
            }
        }
        if rows >= 3 {
            let is_lit = light.has_power && self.today.day == tuning::POWER_STATION_DAY;
            let band = if is_lit {
                STATION_WINDOWS_LIT
            } else {
                STATION_WINDOWS
            };
            for column in hall.clone() {
                pieces.paint(band, self.cell(column, rows - 1), Color::WHITE);
            }
        }
        // The dark lines are drawn twice, once with the wall and once more over it: they are half clear, so it shows.
        for _ in 0..2 {
            for row in 0..rows {
                pieces.paint(WALL_EDGE_W, self.cell(hall.start, row), Color::WHITE);
                pieces.paint(WALL_EDGE_E, self.cell(hall.end - 1, row), Color::WHITE);
            }
        }
        let x = self.station_door(station);
        pieces.stand(STATION_DOOR, Vec2::new(x, 0.0), 1.0, false);
    }

    /// Its yard: gravel over its block, and the picture of the yard on it, whose lines run off its west edge towards the hall, so
    /// that a yard west of the hall is drawn mirrored.
    fn lay_the_stations_yard(&self, station: Station, pieces: &mut Pieces<'_>) {
        let (first, count) = station.yard;
        if count <= 0 {
            return;
        }
        for row in 0..self.rows() {
            for column in first..first + count {
                let at = self.cell(column, row);
                pieces.paint(ROOF, at, palette::STATION_YARD_GRAVEL);
            }
        }
        let middle = self.cell(first, 0).x() + count as f64 * TILE * 0.5;
        let is_west = first < self.hall().start;
        pieces.stand(STATION_YARD, Vec2::new(middle, 0.0), 1.0, is_west);
    }

    // -------------------------------------------------------------------------------------------------------- the front

    /// Its front with nothing on it but its wall.
    fn bare_front(&self) -> Front<'_> {
        let as_whom = self.tinted_as();
        let color = if self.is_hers() {
            palette::her_wall(as_whom)
        } else {
            palette::building_wall(as_whom)
        };
        Front {
            grid: self.grid,
            width: self.footprint.x(),
            floors: self.floors(),
            from_floor: 0,
            color: if self.is_burnt() {
                palette::burnt_wall(color)
            } else {
                color
            },
            burnt: false,
            ledge: vec![Vec2::new(0.0, self.footprint.x())],
            pipes: Vec::new(),
            windows: Vec::new(),
            ground_floor: Vec::new(),
            stone: None,
            on_the_wall: Vec::new(),
            escapes: Vec::new(),
        }
    }

    /// Its front as it stands now: the wall, what each bay of it has, what is pasted on it, and its fire escapes.
    pub(crate) fn front(&self, light: Light) -> Front<'_> {
        let shown = self.drawn_windows().map(|(level, bay)| {
            let window = window_at(bay, level);
            let is_lit = self.is_lit(window, light);
            let look = self.window_look(bay, level, is_lit);
            let part = city_kit::window(look, level == 0, self.cage);
            (window, part)
        });
        let mut ground_floor: Vec<(i64, Part)> = self
            .drawn_shops()
            .map(|first| (first, self.shop_at(first, light.has_power)))
            .collect();
        ground_floor.extend(
            self.drawn_door_bay()
                .map(|bay| (bay, self.door(light.has_power))),
        );
        if let (Some(stone), Some(first)) = (&self.stone, self.civic_entrance()) {
            ground_floor.push((first, stone.way_in(self.is_burnt())));
        }
        Front {
            from_floor: self.first_floor_in_sight(),
            burnt: self.is_burnt(),
            ledge: self.ledge_stretches(),
            pipes: self.pipe_ends(),
            windows: shown.collect(),
            ground_floor,
            stone: self.stone.as_ref(),
            on_the_wall: self.on_the_wall(),
            escapes: self.fire_escapes(),
            ..self.bare_front()
        }
    }

    /// The lowest floor of which any of the wall shows: what lies under it is behind another house's roof.
    fn first_floor_in_sight(&self) -> i64 {
        let rows = (0..self.columns())
            .map(|column| self.rows_under_a_roof(column))
            .fold(self.wall_rows(), i64::min);
        self.grid.floor_of_tile(rows).min(self.floors())
    }

    /// Where the wall's head has its ledge: all along it but where another piece of the same courtyard's house carries its roof
    /// on into this one's.
    fn ledge_stretches(&self) -> Vec<Vec2> {
        let mut found: Vec<Vec2> = Vec::new();
        for column in 0..self.columns() {
            let from = self.cell(column, 0).x() - self.west();
            let mut part = Vec2::new(from, from + TILE);
            if self.is_seamlessly_covered(column) {
                let Some(shift) = moved(&self.covers.partly, column) else {
                    continue;
                };
                part = Vec2::new(from, from) + part_still_under(shift);
            }
            match found.last_mut() {
                Some(last) if part.x <= last.y => last.y = part.y,
                _ => found.push(part),
            }
        }
        found
    }

    /// The ends of the house a rain pipe runs down, `false` for the west: one or both by the house's variant, none at an end a
    /// fire escape hangs at, since its ladder needs the room, nor beside corner stones, which stand where it would.
    pub(super) fn pipe_ends(&self) -> Vec<bool> {
        if self.stone.as_ref().is_some_and(Stone::has_corner_stones) {
            return Vec::new();
        }
        let mut ends = Vec::new();
        let pick = whole::posmod(self.variant / STREET_DOORS.len() as i64, 3);
        if pick != 1 && !self.escapes.iter().any(|escape| escape.bay == 0) {
            ends.push(false);
        }
        if pick != 0 || ends.is_empty() {
            ends.push(true);
        }
        ends
    }

    /// Its door: burnt with the house, boarded up with it, a workshop's of steel, and else one of three colors.
    pub(super) fn door(&self, has_power: bool) -> Part {
        if self.is_burnt() {
            return city_kit::door(Door::Burnt, false, self.has_one_floor());
        }
        let which = if self.district == base::BlockPurpose::Industrial {
            Door::Steel
        } else {
            let turn = whole::posmod(self.variant / DOOR_TURNS_AFTER, STREET_DOORS.len() as i64);
            STREET_DOORS[turn as usize]
        };
        if self.today.condition == Condition::Boarded {
            return city_kit::boarded_door(which);
        }
        city_kit::door(which, !has_power, false)
    }

    pub(super) fn shop_at(&self, first: i64, has_power: bool) -> Part {
        if self.is_burnt() {
            return city_kit::burnt_shop(self.has_one_floor());
        }
        let shop = self.shops[(first / self.grid.shop_bays()) as usize];
        let goods = GOODS_SOLD[shop.goods as usize];
        city_kit::shop(goods, self.trade_at(first), !has_power)
    }

    /// How the shop at this bay stands: boarded up with its block, shut once the city has fallen past its own roll, else open.
    pub(super) fn trade_at(&self, first: i64) -> Trade {
        let shop = self.shops[(first / self.grid.shop_bays()) as usize];
        if self.today.condition == Condition::Boarded {
            Trade::Boarded
        } else if shop.shuts < tuning::degradation_for(self.today.day) * SHUT_EARLY {
            Trade::Shut
        } else if shop.has_an_awning {
            Trade::Awning
        } else {
            Trade::Board
        }
    }

    /// What a window shows: the neighbor's boards, a fire's soot, the boards and broken panes of a block nobody lives in and,
    /// late in the run, of a few windows anywhere, or a room's light or its dark.
    pub(super) fn window_look(&self, bay: i64, level: i64, is_lit: bool) -> WindowLook {
        if self.today.neighbor_window == Some(bay) && level == self.neighbor_floor() {
            return WindowLook::Sealed;
        }
        if let Some(look) = self.window_at_the_break(bay, level) {
            return look;
        }
        let window = window_at(bay, level);
        if self.is_burnt() {
            let is_top = level == self.floors() - 1;
            return match (self.is_tall(window), is_top) {
                (true, true) => WindowLook::TallBurntUnderTheLedge,
                (true, false) => WindowLook::TallBurnt,
                (false, true) => WindowLook::BurntUnderTheLedge,
                (false, false) => WindowLook::Burnt,
            };
        }
        let wear = self.line_of(window).map_or(1.0, |line| self.wear[line]);
        let broken = if self.today.condition == Condition::Boarded {
            1.0
        } else if self.is_on_her_block() {
            0.0
        } else {
            tuning::degradation_for(self.today.day) * BROKEN_WINDOWS
        };
        if wear < broken {
            // Boards are wider than the opening: none are nailed before heavy stone or beside a corner's.
            let takes_no_boards = self.stone.as_ref().is_some_and(|stone| {
                stone.is_in_stone(window) || stone.is_beside_corner_stones(window)
            });
            return if !takes_no_boards && wear < broken * BOARDED_OF_BROKEN {
                WindowLook::Boarded
            } else {
                WindowLook::Broken
            };
        }
        // A window that is drawn was dealt.
        self.dealt_at(window)
            .map_or(WindowLook::DarkBlind, |dealt| dealt.look(is_lit))
    }

    /// Whether a window is a tall one with a balcony: none on a boarded block, whose boards are the ordinary windows'.
    fn is_tall(&self, window: Cell) -> bool {
        self.today.condition != Condition::Boarded
            && self.dealt_at(window).is_some_and(|dealt| dealt.is_tall)
    }

    /// Every fire escape's pieces by its first bay: the lowest landing, then a flight for each floor over it.
    fn fire_escapes(&self) -> Vec<(i64, Vec<Part>)> {
        self.escapes
            .iter()
            .map(|escape| {
                let pieces = escape_pieces(escape).map(city_kit::escape);
                (escape.bay, pieces.collect())
            })
            .collect()
    }

    /// What lies over a window now that something moves behind, and the corner of the window's picture from the house's origin.
    /// **Whatever else has happened to the house or its window wins**: only a room of a lived-in house with the power on moves,
    /// behind a window that shows it, so not one that is boarded, broken or burnt.
    pub(crate) fn seen_moving_in<'w>(
        &self,
        number: u32,
        window: Cell,
        light: Light,
        seconds: f64,
        windows: &'w dyn Windows,
    ) -> Option<(&'w rows::room_moves::Piece, Vec2)> {
        if !light.has_power || self.today.condition != Condition::LivedIn {
            return None;
        }
        let is_lit = self.is_lit(window, light);
        let (bay, level) = (i64::from(window.x), i64::from(window.y));
        let look = self.window_look(bay, level, is_lit);
        if self.dealt_at(window)?.look(is_lit) != look {
            return None;
        }
        let piece = windows.mover_at(number, window, is_lit, seconds)?;
        Some((piece, self.corner_of_a_window(window, look)))
    }

    /// The corner of a window's picture, from the house's origin.
    fn corner_of_a_window(&self, window: Cell, look: WindowLook) -> Vec2 {
        let at = self.ground_point_in(i64::from(window.x), i64::from(window.y));
        let part = city_kit::window(look, false, city_kit::Cage::Box);
        Vec2::new(self.west(), 0.0) + at - part.ground_point()
    }

    /// Where the picture of a window that may move lies, for whether it is in view: from the house's origin.
    pub(crate) fn place_of_a_window(&self, window: Cell, light: Light) -> Vec2 {
        let is_lit = self.is_lit(window, light);
        let (bay, level) = (i64::from(window.x), i64::from(window.y));
        self.corner_of_a_window(window, self.window_look(bay, level, is_lit))
    }

    // ----------------------------------------------------------------------------------------------- what a fire is told

    /// What shows on its front, as numbers, for what is drawn over it without being part of it; nothing for the power station,
    /// which draws a front of its own and never burns.
    pub(crate) fn parts(&self, light: Light, sizes: &PictureSizes) -> Option<FrontParts> {
        if self.is_the_power_station() {
            return None;
        }
        let mut told = FrontParts {
            foot: self.foot(),
            head: -self.wall_rows() as f64 * TILE,
            roof_rows: self.roof_rows() as u32,
            open_wall: self.open_wall(),
            shops: self
                .drawn_shops()
                .map(|first| self.ground_point_in(first, 0))
                .collect(),
            entrance: self
                .drawn_door_bay()
                .map(|bay| self.ground_point_in(bay, 0)),
            ..FrontParts::default()
        };
        for bay in 0..self.bays() {
            for level in (0..self.floors()).filter(|level| self.has_a_window_at(*level, bay)) {
                let window = window_at(bay, level);
                if self.is_tall(window) {
                    told.tall.push(window);
                }
                let is_lit = self.is_lit(window, light);
                let look = self.window_look(bay, level, is_lit);
                if kit_fire::leaves_out(look, level == 0) {
                    told.kept_from_fire.push(window);
                }
                let mut at = self.ground_point_in(bay, level);
                if let Some(stone) = &self.stone {
                    at += stone.shift_of_a_window(window);
                    if stone.is_in_stone(window) {
                        told.in_stone.push(window);
                    }
                }
                told.windows.push((window, at));
            }
        }
        // A low house may have nothing but such windows, and a house on fire burns in one at least.
        if told.kept_from_fire.len() == told.windows.len() {
            told.kept_from_fire.clear();
        }
        let front = Front {
            escapes: self.fire_escapes(),
            ..self.bare_front()
        };
        told.standing_out = front
            .standing_out()
            .into_iter()
            .zip(self.escapes.iter().flat_map(escape_pieces))
            .map(|(laid, which)| {
                let corner = laid.at - laid.part.ground_point();
                let size = event_pictures::native_size(sizes, laid.part.picture());
                (name_of(which), Rect::at(corner, size))
            })
            .collect();
        let end = self.footprint.x() - TILE;
        told.roof_units = self
            .units
            .iter()
            .flat_map(|unit| &unit.cells)
            .map(|cell| (cell.y as u32, floats::minf(f64::from(cell.x) * TILE, end)))
            .collect();
        if let (Some(stone), Some(first)) = (&self.stone, self.civic_entrance()) {
            let at = self.ground_point_in(first, 0);
            match stone.entrance() {
                Some(which) => told.stone_entrance = Some((which, at)),
                None => told.portico = Some(at),
            }
        }
        Some(told)
    }

    /// The stretches along the front whose wall shows up to its head, from its foot, and never past the wall's own end.
    fn open_wall(&self) -> Vec<(f64, f64)> {
        let mut open: Vec<(i64, i64)> = Vec::new();
        for column in 0..self.columns() {
            if self.rows_under_a_roof(column) >= self.wall_rows() {
                continue;
            }
            match open.last_mut() {
                Some(last) if last.1 == column => last.1 = column + 1,
                _ => open.push((column, column + 1)),
            }
        }
        let wide = self.footprint.x();
        open.into_iter()
            .map(|(first, end)| {
                let stretch = Vec2::new(
                    floats::minf(first as f64 * TILE, wide - TILE),
                    floats::minf(end as f64 * TILE, wide),
                );
                (stretch.x(), stretch.y())
            })
            .collect()
    }
}

/// The pieces of one fire escape, from the lowest landing up.
fn escape_pieces(escape: &Escape) -> impl Iterator<Item = city_kit::Escape> {
    escape
        .pots
        .iter()
        .enumerate()
        .map(|(landing, pot)| match (landing, pot) {
            (0, false) => city_kit::Escape::Lowest,
            (0, true) => city_kit::Escape::LowestWithAPot,
            (_, false) => city_kit::Escape::Flight,
            (_, true) => city_kit::Escape::FlightWithAPot,
        })
}

/// The pictures of a fire escape by their whole names, as a front's parts are told; the kit makes the same names.
fn name_of(which: city_kit::Escape) -> &'static str {
    match which {
        city_kit::Escape::Lowest => "illustrated/house-fronts/escape_landing_a",
        city_kit::Escape::LowestWithAPot => "illustrated/house-fronts/escape_landing_b",
        city_kit::Escape::Flight => "illustrated/house-fronts/escape_a",
        city_kit::Escape::FlightWithAPot => "illustrated/house-fronts/escape_b",
    }
}

/// The part of a cell's width that a cell moved `shift` px along the front no longer lies over: its east end where it moved
/// west, its west end where it moved east.
fn part_beside(shift: f64) -> Vec2 {
    if shift < 0.0 {
        Vec2::new(TILE + shift, TILE)
    } else {
        Vec2::new(0.0, shift)
    }
}

/// The rest of that cell's width, which the moved cell still lies over.
fn part_still_under(shift: f64) -> Vec2 {
    Vec2::new(floats::maxf(shift, 0.0), TILE + floats::minf(shift, 0.0))
}
