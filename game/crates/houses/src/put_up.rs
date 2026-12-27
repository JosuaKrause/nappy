//! The houses put up on a map: which stands where, how high, whose it is and how each meets the ones round it. Replaces
//! what `src/city/city.gd` does from `_spawn_buildings()` on.
//!
//! **Everything here is settled once for a city.** A house's own rolls come from its lot and the city's seed, so no house's
//! moves another's; what lies over which wall is measured with every lot known, and only then is any house settled.

use crate::house::{Condition, Covers, House, Plot, Station, Whose};
use crate::roof_units::TILE;
use crate::stone;
use base::hash::hash_text;
use base::{
    BlockPurpose, Cell, CellRect, FrontGrid, Json, OrderedMap, Random, TileType, Vec2, front_grid,
    run_trace, tuning, whole, words,
};
use facts::{CityMap, Tile};
use ports::Windows;
use rows::wall_fall::ground_for_a_heap;
use rows::{PictureSizes, city_kit};
use std::ops::Range;

/// The fewest rows of roof a house keeps, whatever height its district rolls: a room and a hallway behind the front. The wall
/// gives way, but never its one floor.
const LEAST_ROOF_ROWS: i64 = 3;
/// How many floors her own house has on every seed: one for each floor of the escape's building from the street up.
const HER_FLOORS: i64 = 3;

/// A house as it stands in the city.
#[derive(Clone, Debug)]
pub(crate) struct Standing {
    pub(crate) house: House,
    /// The block whose fate it shares.
    pub(crate) block: Cell,
    /// The courtyard's lot it is one of the pieces of, whose pieces have one roof between them.
    pub(crate) piece_of: Option<u32>,
    /// By tile of its lot's width: whether the sidewalk right before it is a front's, where people paste and tear.
    pub(crate) faces_a_sidewalk: Vec<bool>,
    /// What an authored scene's file has happen to it, whatever its block has come to; none in a city.
    pub(crate) listed_condition: Option<Condition>,
}

/// What a scene's file says of the house on one lot: a word for its district and one for its condition, a whole number
/// for its variant and one for its height in tiles.
#[derive(Clone, Copy, Debug, PartialEq)]
struct Listed {
    district: BlockPurpose,
    variant: i64,
    rows: i64,
    condition: Condition,
}

/// What the old recipe reader says of an entry that lacks one of the four or has a word it does not know.
const NO_SUCH_HOUSE: &str = "stretch.buildings: requires lot [x,y,w,h], a district, an integer variant, a height in tiles and a condition";
/// And of a height that is no front yard's one tile and no whole number of floors.
const NO_WHOLE_FLOORS: &str =
    "stretch.buildings: a height is whole floors of 2 tiles, or a front yard's one";

impl Listed {
    /// Reads one entry as the old game's recipe reader does (`SceneRecipe._validate_stretch`), which refuses the whole
    /// recipe for an entry it cannot read.
    fn read(entry: &Json) -> Result<Self, &'static str> {
        let word = |key: &str| entry.get(key).and_then(Json::as_str);
        let whole = |key: &str| {
            let number = entry.get(key).and_then(Json::as_f64);
            number
                .filter(|number| number.fract() == 0.0)
                .map(|number| number as i64)
        };
        let listed = (|| {
            Some(Self {
                district: purpose_called(word("district")?)?,
                condition: Condition::called(word("condition")?)?,
                variant: whole("variant")?,
                rows: whole("height").filter(|rows| *rows >= 1)?,
            })
        })()
        .ok_or(NO_SUCH_HOUSE)?;
        if listed.rows > 1 && listed.rows % front_grid::FLOOR_TILES != 0 {
            return Err(NO_WHOLE_FLOORS);
        }
        Ok(listed)
    }
}

/// Everything an authored scene's file says of its houses, or a line for each it cannot be read for.
fn listed_in(map: &CityMap) -> Result<Vec<(CellRect, Listed)>, Vec<&'static str>> {
    let entries = map.stretch().map(|stretch| stretch.buildings.as_slice());
    let mut listed = Vec::new();
    let mut refused = Vec::new();
    for (lot, entry) in entries.unwrap_or_default() {
        match Listed::read(entry) {
            Ok(one) => listed.push((*lot, one)),
            Err(why) => refused.push(why),
        }
    }
    if refused.is_empty() {
        Ok(listed)
    } else {
        Err(refused)
    }
}

/// How many floors a house rolls in its district, the fewest and the most. A big building's lowest is higher than any other's
/// highest, since it is what one finds the way by.
fn floors_of(purpose: BlockPurpose) -> (i64, i64) {
    match purpose {
        BlockPurpose::Residential | BlockPurpose::Courtyard | BlockPurpose::Commercial => (2, 3),
        BlockPurpose::Industrial => (1, 2),
        BlockPurpose::Civic => (3, 3),
        BlockPurpose::BigBuilding => (5, 6),
        // No block starts as one of the last three, for which the old table has no line.
        BlockPurpose::Park
        | BlockPurpose::Forest
        | BlockPurpose::QuietSquare
        | BlockPurpose::BoardedUp
        | BlockPurpose::BurntOut
        | BlockPurpose::Requisitioned => (1, 1),
    }
}

/// Where her street door's opening lies in the world, west end and east.
pub(crate) fn her_door_span(map: &CityMap) -> Vec2 {
    let middle = map.grid().rect_of(map.home_tile_rect()).center().x();
    let half = city_kit::her_door(false, false, false).openings()[0]
        .size
        .x()
        * 0.5;
    Vec2::new(middle - half, middle + half)
}

/// Puts up every house of `shown`, each dealt its windows under its line in what is returned. `whole` is the same city with
/// the edges of its authored scene off ([`CityMap::whole_city`]), against which they are measured, since the void round a
/// scene would read as more houses; in a run the two are one. A scene that lists a house in words the old game does not
/// know is refused.
pub(crate) fn put_up(
    shown: &CityMap,
    whole: &CityMap,
    sizes: &PictureSizes,
    windows: &mut dyn Windows,
) -> Result<Vec<Standing>, Vec<&'static str>> {
    let site = Site {
        shown,
        whole,
        grid: FrontGrid::new(front_grid::BAY_TILES, front_grid::FLOOR_TILES),
        door: her_door_span(shown),
        listed: listed_in(shown)?,
        lots: shown
            .building_lots()
            .iter()
            .chain(shown.front_yard_lots())
            .copied()
            .collect(),
    };
    let mut houses: Vec<House> = site.lots.iter().map(|lot| site.house_on(*lot)).collect();
    let courtyard_of = site.courtyard_of_each();
    site.cover(&mut houses, &courtyard_of);
    site.share_the_tint(&mut houses, &courtyard_of);
    for house in &mut houses {
        house.covers.reach = site.reach_over_the_sidewalk(house);
    }
    let choices: Vec<Vec<stone::Look>> = houses.iter().map(House::looks_it_may_wear).collect();
    let looks = stone::dealt(&site.lots, &choices, shown.city_seed());
    for (house, look) in houses.iter_mut().zip(looks) {
        if let Some(look) = look {
            house.wear(look);
        }
    }
    site.deal_the_fronts_that_may_fall(&mut houses);
    let mut standing: Vec<Standing> = houses
        .into_iter()
        .zip(courtyard_of)
        .filter(|(house, _)| site.is_shown(house.lot))
        .map(|(house, piece_of)| Standing {
            block: shown.lattice().block_of(house.lot.position),
            faces_a_sidewalk: site.faces_a_sidewalk(house.lot),
            listed_condition: site.listed(house.lot).map(|listed| listed.condition),
            house,
            piece_of,
        })
        .collect();
    settle_from_the_west(&mut standing, windows, sizes);
    Ok(standing)
}

/// Settles every house once the one wall to wall with it on the west is, since that one's last bay says what may not move
/// beside it. A house begins east of where its western neighbor does, so going by that settles each after it.
fn settle_from_the_west(
    standing: &mut [Standing],
    windows: &mut dyn Windows,
    sizes: &PictureSizes,
) {
    let mut by_foot: OrderedMap<Cell, usize> = OrderedMap::new();
    for (line, one) in standing.iter().enumerate() {
        by_foot.insert(one.house.lot.end(), line);
    }
    let mut turns: Vec<usize> = (0..standing.len()).collect();
    turns.sort_by_key(|line| standing[*line].house.lot.position.x);
    for line in turns {
        let lot = standing[line].house.lot;
        let west = by_foot.get(&Cell::new(lot.position.x, lot.end().y));
        let moves_there = west.map_or_else(Vec::new, |west| {
            let last = standing[*west].house.bays() - 1;
            windows.moving_in_column(*west as u32, last as i32)
        });
        standing[line]
            .house
            .settle(line as u32, moves_there, windows, sizes);
    }
}

/// What the houses are put up by.
struct Site<'a> {
    shown: &'a CityMap,
    whole: &'a CityMap,
    grid: FrontGrid,
    door: Vec2,
    /// The lots of the houses and after them the front yards beside her steps, where a low house is solid and drawn.
    lots: Vec<CellRect>,
    /// What an authored scene's file says of its houses, by lot; none in a city.
    listed: Vec<(CellRect, Listed)>,
}

/// Of a covered column: how far up its wall the roofs in front go, on the map's tiles that lie under it.
struct Met {
    /// Those of its tiles a roof comes up from.
    tiles: Vec<i64>,
    least: i64,
    most: i64,
    /// All of them are pieces of one courtyard's house with it.
    is_one_house: bool,
}

impl Site<'_> {
    fn purpose_at(&self, lot: CellRect) -> BlockPurpose {
        self.shown
            .starting_purpose(self.shown.lattice().block_of(lot.position))
    }

    fn is_her_lot(&self, lot: CellRect) -> bool {
        let world = self.shown.grid().rect_of(lot);
        world.position.x() < self.door.y() && world.end().x() > self.door.x()
    }

    /// Whether a house on this lot is shown: every one in a city, those inside a scene's window, and in a stretch laid by hand
    /// the scene's own alone.
    fn is_shown(&self, lot: CellRect) -> bool {
        if self.shown.has_stretch() {
            return self.listed(lot).is_some();
        }
        self.shown
            .scene()
            .is_none_or(|scene| !scene.has_exterior || scene.window.encloses(lot))
    }

    /// What an authored scene says of the house on this lot.
    fn listed(&self, lot: CellRect) -> Option<&Listed> {
        let listed = self.listed.iter().find(|(there, _)| *there == lot)?;
        Some(&listed.1)
    }

    fn house_on(&self, lot: CellRect) -> House {
        let map = self.shown;
        let world = map.grid().rect_of(lot);
        let mut plot = Plot {
            lot,
            world,
            variant: self.variant_for(lot),
            district: self.purpose_at(lot),
            height: self.height_for(lot),
        };
        // What a scene lists decides the shape too, how far a roof goes on and what color a courtyard's pieces share, so it is
        // told before any of that is measured.
        if let Some(listed) = self.listed(lot) {
            plot.district = listed.district;
            plot.variant = listed.variant;
            plot.height = listed.rows as f64 * tuning::TILE_SIZE as f64;
        }
        let whose = if map.front_yard_lots().contains(&lot) {
            Whose::HerYard {
                is_east: world.center().x() > self.door.y(),
            }
        } else if !map.is_on_home_block(lot.position) {
            Whose::Anybodys
        } else if self.is_her_lot(lot) {
            Whose::Hers(self.door)
        } else {
            Whose::OnHerBlock
        };
        let mut house = House::on(plot, self.grid).belonging_to(whose);
        if let Some(station) = self.station_on(lot, &house) {
            house.dress_as_the_power_station(station);
        }
        house
    }

    /// A house's own number, which its colors and rolls go by. On her block it is no matter of the seed, so that her street is
    /// the same in every run.
    fn variant_for(&self, lot: CellRect) -> i64 {
        let Cell { x, y } = lot.position;
        if self.shown.is_on_home_block(lot.position) {
            hash_text(&format!("home:{x}:{y}"))
        } else {
            hash_text(&format!("{}:{x}:{y}", self.shown.city_seed()))
        }
    }

    /// How many rows of a picture's 32 px a lot is deep, and never fewer than one of wall and one of roof.
    fn rows_of(&self, lot: CellRect) -> i64 {
        let deep = i64::from(lot.size.y);
        let tile = i64::from(self.shown.lattice().sizes().tile().y);
        let rows = ((deep * tile) as f64 / tuning::TILE_SIZE as f64).round() as i64;
        rows.max(deep.min(2))
    }

    fn height_for(&self, lot: CellRect) -> f64 {
        let rows = self.rows_of(lot);
        if self.shown.is_on_home_block(lot.position) {
            let floors = if self.is_her_lot(lot) { HER_FLOORS } else { 1 };
            return self.wall_of(floors, rows);
        }
        let (least, most) = floors_of(self.purpose_at(lot));
        let Cell { x, y } = lot.position;
        let seed = hash_text(&format!("h:{}:{x}:{y}", self.shown.city_seed()));
        self.wall_of(Random::new(seed).randi_range(least, most), rows)
    }

    /// The height of a wall of `floors` floors on a lot of `rows` rows: as many as leave the roof its rows. A lot no floor and
    /// roof fit on, a front yard, stands one row high.
    fn wall_of(&self, floors: i64, rows: i64) -> f64 {
        if rows <= self.grid.tiles_of_floors(1) {
            return TILE;
        }
        let room = self.grid.floors_in(rows - LEAST_ROOF_ROWS).max(1);
        floors.min(room) as f64 * self.grid.floor_height()
    }

    /// Its parts, where it is the power station: the yard is the block its door is not on, and the hall the door's block and the
    /// street the mass was built across.
    fn station_on(&self, lot: CellRect, house: &House) -> Option<Station> {
        let map = self.shown;
        if !map.has_power_station() || lot != map.lattice().blocks_rect(map.power_station_blocks())
        {
            return None;
        }
        let door = map.power_station_door_tiles().position.x;
        let block = map.lattice().block_size().x;
        let yard = if door - lot.position.x >= block {
            lot.position.x
        } else {
            lot.end().x - block
        };
        let over = self.cells_over_tiles(house);
        let cells = |tile: i32| over.get(&i64::from(tile)).cloned();
        let (door, first, last) = (cells(door)?, cells(yard)?, cells(yard + block - 1)?);
        Some(Station {
            door: door.start,
            yard: (first.start, last.end - first.start),
        })
    }

    // ---------------------------------------------------------------------------------------- what lies over which column

    /// The columns of the map's tiles a column of a front stands over, any part of them: one over a block, whose tiles are as
    /// wide as it, and one or two over a street, whose tiles are wider.
    fn tiles_under(&self, house: &House, column: i64) -> Range<i64> {
        let span = house.column_span(column);
        let south = house.place.y() - 1.0;
        let tile = |x: f64| i64::from(self.shown.grid().tile_at(Vec2::new(x, south)).x);
        tile(span.x() + 1.0)..tile(span.y() - 1.0) + 1
    }

    /// The same read the other way: by column of the map's tiles, the front's columns over it.
    fn cells_over_tiles(&self, house: &House) -> OrderedMap<i64, Range<i64>> {
        let mut over: OrderedMap<i64, Range<i64>> = OrderedMap::new();
        for column in 0..house.columns() {
            for x in self.tiles_under(house, column) {
                let first = over.get(&x).map_or(column, |cells| cells.start);
                over.insert(x, first..column + 1);
            }
        }
        over
    }

    /// Which courtyard's lot each lot was cut from, by its place among the courtyards.
    fn courtyard_of_each(&self) -> Vec<Option<u32>> {
        let map = self.shown;
        let blocks = map.blocks_with_layouts();
        let courtyards: Vec<CellRect> = blocks
            .into_iter()
            .filter(|block| map.starting_purpose(*block) == BlockPurpose::Courtyard)
            .map(|block| map.lot_rect(block))
            .collect();
        let of = |lot: &CellRect| courtyards.iter().position(|yard| yard.encloses(*lot));
        self.lots
            .iter()
            .map(|lot| of(lot).map(|line| line as u32))
            .collect()
    }

    /// Tells every house what lies before its front and how far its roof goes on up the walls behind. **A front loses its
    /// ground floor only where a roof covers it**: a column nothing covers, before a yard or the map's edge, keeps its front.
    /// Nobody's roof covers a house of her block, whose fronts stay as they are.
    fn cover(&self, houses: &mut [House], courtyard_of: &[Option<u32>]) {
        let mut house_on: OrderedMap<(i64, i64), usize> = OrderedMap::new();
        for (line, lot) in self.lots.iter().enumerate() {
            for cell in lot.cells() {
                house_on.insert((i64::from(cell.x), i64::from(cell.y)), line);
            }
        }
        let cells_over: Vec<_> = houses.iter().map(|it| self.cells_over_tiles(it)).collect();
        let mut told: Vec<Covers> = houses.iter().map(|it| self.uncovered(it)).collect();
        // By house, the columns of the map's tiles its roof runs on north over.
        let mut runs_on: Vec<Vec<i64>> = vec![Vec::new(); houses.len()];
        for (back, house) in houses.iter().enumerate() {
            let columns = house.columns();
            if house.is_on_her_block() {
                continue;
            }
            told[back].covered = vec![false; columns as usize];
            told[back].rows = vec![(0, 0); columns as usize];
            let south = i64::from(house.lot.end().y);
            for column in house.hall() {
                let under = self.tiles_under(house, column);
                if under.clone().all(|x| self.is_walkable(x, south)) {
                    continue;
                }
                let mut met = Met {
                    tiles: Vec::new(),
                    least: house.wall_rows(),
                    most: 0,
                    is_one_house: courtyard_of[back].is_some(),
                };
                for x in under.clone() {
                    let Some(front) = house_on.get(&(x, south)).copied() else {
                        continue;
                    };
                    let cells = roofed_cells(&houses[front], &cells_over[front], x);
                    if cells.is_empty() {
                        continue;
                    }
                    let is_one =
                        courtyard_of[back].is_some() && courtyard_of[back] == courtyard_of[front];
                    let up = houses[front].rows_up_the_wall_of(house, is_one);
                    met.tiles.push(x);
                    met.is_one_house &= is_one;
                    met.least = met.least.min(up);
                    met.most = met.most.max(up);
                    if !runs_on[front].contains(&x) {
                        runs_on[front].push(x);
                    }
                    for cell in cells {
                        let goes_on = &mut told[front].goes_on[cell as usize];
                        *goes_on = up.max(*goes_on);
                    }
                }
                self.note_what_covers(house, column, &under, &met, &mut told[back]);
            }
        }
        for ((house, mut covers), runs_on) in houses.iter_mut().zip(told).zip(runs_on) {
            for column in 0..house.columns() {
                let under = self.tiles_under(house, column);
                let bare: Vec<i64> = under.filter(|x| !runs_on.contains(x)).collect();
                if !bare.is_empty() && covers.goes_on[column as usize] > 0 {
                    let shift = self.back_from(house.column_span(column), &bare);
                    covers.shifts.push((column, shift));
                }
            }
            house.covers = covers;
        }
    }

    /// A house with nothing before it but what an alley makes of its wall.
    fn uncovered(&self, house: &House) -> Covers {
        let columns = house.columns() as usize;
        let before = i64::from(house.lot.end().y);
        let is_at_an_alley = |column| {
            self.tiles_under(house, column)
                .any(|x| Tile::is_alley(self.tile_at(x, before)))
        };
        Covers {
            alley: (0..house.columns()).map(is_at_an_alley).collect(),
            goes_on: vec![0; columns],
            seamless: vec![false; columns],
            ..Covers::default()
        }
    }

    fn note_what_covers(
        &self,
        house: &House,
        column: i64,
        under: &Range<i64>,
        met: &Met,
        covers: &mut Covers,
    ) {
        let line = column as usize;
        let is_covered = met.tiles.len() as i64 == under.end - under.start;
        covers.covered[line] = is_covered;
        covers.rows[line] = (if is_covered { met.least } else { 0 }, met.most);
        if !met.tiles.is_empty() && !is_covered {
            let shift = self.back_from(house.column_span(column), &met.tiles);
            covers.partly.push((column, shift));
        }
        covers.seamless[line] = !met.tiles.is_empty() && met.is_one_house;
    }

    /// How far a column over `span` is moved along its front to stand clear of these columns of tiles, which lie under one end
    /// of it.
    fn back_from(&self, span: Vec2, tiles: &[i64]) -> f64 {
        let columns = self.shown.grid().columns();
        let west = columns.start_of(tiles[0]);
        let east = columns.start_of(tiles[tiles.len() - 1] + 1);
        if west <= span.x() {
            east - span.x()
        } else {
            west - span.y()
        }
    }

    /// How far each column of a roof reaches over the sidewalk behind it: nothing over an alley, a square, a park, another
    /// house or the map's edge. A lot with a road anywhere behind it, the wall that shuts a street, reaches nowhere, so that
    /// its roof ends in one line.
    fn reach_over_the_sidewalk(&self, house: &House) -> Vec<f64> {
        let lot = house.lot;
        let behind = i64::from(lot.position.y) - 1;
        let reach = self.shown.lattice().sizes().roof_reach() as f64;
        let mut along = lot.position.x..lot.end().x;
        let has_a_road = along.any(|x| self.whole.is_carriageway(Cell::new(x, behind as i32)));
        let is_before_a_sidewalk = |column| {
            self.tiles_under(house, column)
                .all(|x| self.tile_at(x, behind) == TileType::Sidewalk)
        };
        (0..house.columns())
            .map(|column| {
                if !has_a_road && is_before_a_sidewalk(column) {
                    reach
                } else {
                    0.0
                }
            })
            .collect()
    }

    fn tile_at(&self, x: i64, y: i64) -> TileType {
        self.whole.laid_tile(Cell::new(x as i32, y as i32))
    }

    fn is_walkable(&self, x: i64, y: i64) -> bool {
        self.whole.is_walkable(Cell::new(x as i32, y as i32))
    }

    /// Gives every piece of one courtyard the colors of the first, so that they read as the one house they are. In a stretch
    /// laid by hand it is the first that is shown: one that is not must not choose what is seen.
    fn share_the_tint(&self, houses: &mut [House], courtyard_of: &[Option<u32>]) {
        let mut first: OrderedMap<u32, i64> = OrderedMap::new();
        let mut note = |only_shown: bool| {
            for (house, yard) in houses.iter().zip(courtyard_of) {
                if let Some(yard) = yard
                    && !first.has(yard)
                    && (!only_shown || self.is_shown(house.lot))
                {
                    first.insert(*yard, house.variant());
                }
            }
        };
        if self.shown.has_stretch() {
            note(true);
        }
        note(false);
        for (house, yard) in houses.iter_mut().zip(courtyard_of) {
            house.tint = yard.and_then(|yard| first.get(&yard).copied());
        }
    }

    /// **Picks one house above every street running across whose front can fall one day**, and has its door and its fire
    /// escapes dealt so that the front can carry it: without that such a front is so rare that a wall seldom falls there. A
    /// house of shops is never picked, so a street with nothing else above it has none. By the street alone, so that every day
    /// of a run finds the same house. A later street may deal the same house again.
    fn deal_the_fronts_that_may_fall(&self, houses: &mut [House]) {
        let mut by_foot: OrderedMap<i64, Vec<usize>> = OrderedMap::new();
        for (line, house) in houses.iter().enumerate() {
            let foot = house.place.y().round() as i64;
            by_foot.get_or_insert_with(foot, Vec::new).push(line);
        }
        for segment in self.shown.street_segments() {
            if !segment.is_horizontal() {
                continue;
            }
            let street = ground_for_a_heap(self.shown.grid().rect_of(segment.tile_rect()), false);
            let above = by_foot.get(&(street.position.y().round() as i64));
            let mut offered: Vec<(usize, i64)> = Vec::new();
            for line in above.map_or(&[][..], Vec::as_slice) {
                let house = &houses[*line];
                let is_over_the_street = |bay: &i64| {
                    let x = house.pier_at(*bay);
                    x > street.position.x() && x < street.end().x()
                };
                let piers = house.piers_to_fall_at().into_iter();
                offered.extend(piers.filter(is_over_the_street).map(|bay| (*line, bay)));
            }
            if offered.is_empty() {
                continue;
            }
            let seed = self.shown.city_seed();
            let roll = hash_text(&format!("fall:{seed}:{}", words::street(segment.key())));
            let (line, bay) = offered[whole::posmod(roll, offered.len() as i64) as usize];
            houses[line].deal_for_a_fall(bay);
        }
    }

    /// By tile of the lot's width, whether the tile before it is the sidewalk in front of a front. A lot's south edge can face
    /// an alley, a park or a court instead, where nobody pastes.
    fn faces_a_sidewalk(&self, lot: CellRect) -> Vec<bool> {
        let map = self.shown;
        (lot.position.x..lot.end().x)
            .map(|x| Cell::new(x, lot.end().y))
            .map(|tile| {
                map.sidewalk_inward(tile) == Cell::UP
                    && map.laid_tile(tile + Cell::UP) == TileType::Building
            })
            .collect()
    }
}

/// The purpose a scene's file calls by this word: the old enum's name in small letters, as the log writes it.
fn purpose_called(word: &str) -> Option<BlockPurpose> {
    use BlockPurpose::{
        BigBuilding, BoardedUp, BurntOut, Civic, Commercial, Courtyard, Forest, Industrial, Park,
        QuietSquare, Requisitioned, Residential,
    };
    [
        Park,
        Forest,
        QuietSquare,
        Courtyard,
        Residential,
        Commercial,
        Industrial,
        Civic,
        Requisitioned,
        BoardedUp,
        BurntOut,
        BigBuilding,
    ]
    .into_iter()
    .find(|purpose| run_trace::purpose(*purpose) == word)
}

/// The columns of `front` over this column of tiles that a roof stands on: none where it is the power station's yard, which is
/// fenced ground.
fn roofed_cells(front: &House, over: &OrderedMap<i64, Range<i64>>, x: i64) -> Range<i64> {
    let cells = over.get(&x).cloned().unwrap_or(0..0);
    if !front.is_the_power_station() {
        return cells;
    }
    let hall = front.hall();
    cells.start.max(hall.start)..cells.end.min(hall.end)
}

#[cfg(test)]
mod tests;
