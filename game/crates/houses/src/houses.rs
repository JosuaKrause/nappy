//! All houses of the city: put up once, dressed by the day, drawn. Replaces `src/city/city_fronts.gd` and what
//! `src/city/city.gd` does with its buildings.
//!
//! **What is asked when.** In a step: what is solid near her ([`SolidThings`]), a look through a list; and an order where the
//! step gave one, which almost none does. For a picture: whether the light went on by a step, and of each house in view
//! whether anything of it changed; only then is it laid anew, and else its kept pieces are written on the list as they are. A
//! day's dawn goes through all houses once.

use crate::home_door::HomeDoor;
use crate::house::{Condition, House, Light};
use crate::kept::Kept;
use crate::put_up::{self, Standing};
use crate::rooms::Rooms;
use base::{
    BlockPurpose, Cell, CellRect, FrontPlaces, OrderedMap, Rect, RunTrace, TileGrid, Vec2, floats,
    front_grid::TILE,
};
use facts::{CityMap, CityNow, FallPlaces, PosterState, RunState};
use paint::{DrawList, PictureNow, Pictures, Roof, Shades};
use ports::{
    FrontNow, FrontOrder, FrontParts, Fronts, HungNow, PastePlace, PasteWall, Pasting, Solid,
    SolidNearHer, SolidOf, SolidShape, SolidThings, Windows,
};
use rows::wall_fall::{Wall, ground_for_a_heap};
use rows::{PictureSizes, event_catalogue::BURNT_SHELL_ID};
use std::rc::Rc;

/// How wide and how deep the ground before a way in is: a door with its steps.
const DOORWAY: Vec2 = Vec2 { x: 48.0, y: 24.0 };
/// How far a front's foot may lie from a line it is asked for by.
const ON_ONE_LINE: f64 = 2.0;
/// The windows' lights go on in so many steps a day, since a front that changes is laid anew.
const LIGHT_STEPS: f64 = 12.0;
/// The share of the windows that show a light at dawn and at dusk.
const LIT_BY_DAY: f64 = 0.12;
const LIT_AT_DUSK: f64 = 0.62;

/// All houses of a city, her street door in one of them.
#[derive(Debug)]
pub struct Houses {
    /// Each by its line, which is its number for everybody.
    standing: Vec<Standing>,
    kept: Vec<Kept>,
    /// Each one's body, with the ground it covers.
    bodies: Vec<(Rect, Solid)>,
    door: Option<HomeDoor>,
    door_span: Vec2,
    rooms: Rooms,
    upper_windows: FrontPlaces,
    house_doors: FrontPlaces,
    light: Light,
    grid: TileGrid,
    sizes: Rc<PictureSizes>,
}

impl Houses {
    /// Puts up every house of `shown` and deals each its windows. `whole` is the same city with the edges of its authored
    /// scene off ([`CityMap::whole_city`]), against which houses are measured; in a run the same map again.
    ///
    /// Only an authored scene can fail: one whose file says of a house what the old game's recipe reader does not know is
    /// refused, with a line for each such house.
    pub fn put_up(
        shown: &CityMap,
        whole: &CityMap,
        sizes: Rc<PictureSizes>,
        windows: &mut dyn Windows,
    ) -> Result<Self, Vec<&'static str>> {
        let standing = put_up::put_up(shown, whole, &sizes, windows)?;
        let mut houses = Self {
            kept: standing
                .iter()
                .map(|one| Kept::of(&one.house, &sizes))
                .collect(),
            bodies: standing.iter().map(|one| body_of(&one.house)).collect(),
            door: HomeDoor::of(shown),
            door_span: put_up::her_door_span(shown),
            rooms: Rooms::of(shown.city_seed()),
            upper_windows: FrontPlaces::default(),
            house_doors: FrontPlaces::default(),
            light: light_of(&PictureNow::default()),
            grid: shown.grid().clone(),
            standing,
            sizes,
        };
        for one in &houses.standing {
            let foot = one.house.place.y();
            for x in one.house.windows_to_hang_from() {
                houses.upper_windows.add(Vec2::new(x, foot));
            }
            if let Some(x) = one.house.house_door() {
                houses.house_doors.add(Vec2::new(x, foot));
            }
        }
        Ok(houses)
    }

    /// The roofs as the light meets them, for the city's [`Shades`]; a front yard has none.
    pub fn roofs(&self) -> Vec<Roof> {
        self.houses()
            .filter(|(_, one)| !one.house.is_a_yard())
            .map(|(_, one)| one.house.as_a_roof(one.piece_of))
            .collect()
    }

    /// The lots that throw their one tile of shade on the ground: every house's, and no front yard's.
    pub fn lots_in_the_light(&self) -> Vec<CellRect> {
        self.houses()
            .filter(|(_, one)| !one.house.is_a_yard())
            .map(|(_, one)| one.house.lot)
            .collect()
    }

    /// Sets what an authored scene has on the roof of the house on this lot in place of what was rolled, or answers in words
    /// what keeps it from standing. The city's shades are made anew from [`Houses::roofs`] after it.
    pub fn furnish_a_roof(
        &mut self,
        lot: CellRect,
        fixtures: &[(String, Cell)],
    ) -> Result<(), Vec<&'static str>> {
        let Some(line) = self.standing.iter().position(|one| one.house.lot == lot) else {
            return Err(vec![
                "roof_fixtures.lot: no complete production building at the authored footprint",
            ]);
        };
        self.standing[line].house.furnish(fixtures, &self.sizes)?;
        // Its shade falls on its neighbors too.
        self.kept.iter_mut().for_each(Kept::let_go);
        Ok(())
    }

    fn houses(&self) -> impl Iterator<Item = (u32, &Standing)> {
        (0..).zip(&self.standing)
    }

    // --------------------------------------------------------------------------------------------------------- the day

    /// Dresses every house for this day: what its block has come to, how far the city has fallen, which front a fire burnt, and
    /// her door. The day calls it once its blocks are what they are today and the run has photographed its dawn.
    pub fn begin_the_day(&mut self, map: &CityMap, run: &RunState, day: i64) {
        for (one, kept) in self.standing.iter_mut().zip(&mut self.kept) {
            let condition = one
                .listed_condition
                .unwrap_or_else(|| Condition::of(purpose_now(map, run, one.block)));
            change(&mut one.house.today.condition, condition, kept);
            change(&mut one.house.today.day, day, kept);
        }
        self.show_the_burnt(run);
        if let Some(door) = &mut self.door {
            door.begin_the_day(run);
        }
    }

    /// Carries out what a step ordered of the fronts, in the order it did.
    pub fn carry_out(
        &mut self,
        orders: &[FrontOrder],
        map: &CityMap,
        run: &RunState,
        trace: &mut RunTrace,
    ) {
        for order in orders {
            match order {
                FrontOrder::PresentBlock(block) => {
                    let condition = Condition::of(purpose_now(map, run, *block));
                    for (one, kept) in self.standing.iter_mut().zip(&mut self.kept) {
                        if one.block == *block {
                            change(&mut one.house.today.condition, condition, kept);
                        }
                    }
                    // A block boarded up round the house a fire burnt never boards that one up.
                    self.show_the_burnt(run);
                }
                FrontOrder::ShowTheBurnt => self.show_the_burnt(run),
                FrontOrder::SealHomeDoor => self.door.iter_mut().for_each(HomeDoor::seal),
                FrontOrder::HomeDoor { is_open } => {
                    self.door.iter_mut().for_each(|door| door.swing(*is_open));
                }
                FrontOrder::BoardNeighborWindow => self.board_the_neighbors_window(trace),
                FrontOrder::StandWhole => {
                    for (one, kept) in self.standing.iter_mut().zip(&mut self.kept) {
                        change(&mut one.house.today.fall, None, kept);
                    }
                }
                FrontOrder::LoseAWall(fall) => {
                    for (one, kept) in self.standing.iter_mut().zip(&mut self.kept) {
                        if one.house.lot == fall.lot_of_the_house() {
                            change(&mut one.house.today.fall, Some(*fall), kept);
                        }
                    }
                }
            }
        }
    }

    /// Burns the one front behind each scar a fire left, whatever its block is: the house itself is burnt, and not a thing
    /// before it.
    fn show_the_burnt(&mut self, run: &RunState) {
        for scar in run.attempt_spend().scar_positions(BURNT_SHELL_ID) {
            if let Some(line) = self.line_behind(scar) {
                let condition = &mut self.standing[line].house.today.condition;
                change(condition, Condition::Burnt, &mut self.kept[line]);
            }
        }
    }

    /// Boards the top floor's window nearest above her own door, once for the run.
    fn board_the_neighbors_window(&mut self, trace: &mut RunTrace) {
        let Some(line) = self.standing.iter().position(|one| one.house.is_hers()) else {
            return;
        };
        let house = &mut self.standing[line].house;
        if house.today.neighbor_window.is_some() {
            return;
        }
        let middle = (self.door_span.x() + self.door_span.y()) * 0.5;
        let floor = house.neighbor_floor();
        let mut nearest = (f64::INFINITY, 0);
        for bay in (0..house.bays()).filter(|bay| house.has_a_window_at(floor, *bay)) {
            let far = (house.middle_of_bay(bay) - middle).abs();
            if far < nearest.0 {
                nearest = (far, bay);
            }
        }
        house.today.neighbor_window = Some(nearest.1);
        self.kept[line].let_go();
        let bay = nearest.1;
        let told = format!(
            "the neighbor's window is boarded at column {bay}, row {floor} (the top floor)"
        );
        trace.note("contact", told);
    }

    /// The house whose lot holds the tile right north of this place.
    fn line_behind(&self, sidewalk: Vec2) -> Option<usize> {
        let wall = self.grid.tile_at(sidewalk) + Cell::UP;
        let mut houses = self.standing.iter();
        houses.position(|one| one.house.lot.has_cell(wall))
    }

    // ----------------------------------------------------------------------------------------------------- the picture

    /// Writes every house in view and her door on the list, laying anew what changed since the last picture.
    pub fn draw(
        &mut self,
        windows: &dyn Windows,
        shades: &dyn Shades,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let now = list.now();
        self.light = light_of(&now);
        self.rooms
            .follow(&self.standing, self.light, now.seconds, now.view);
        for ((number, one), kept) in (0..).zip(&self.standing).zip(&mut self.kept) {
            if !list.shows(kept.bounds()) {
                continue;
            }
            kept.bring_up_to_date(&one.house, self.light, shades, pictures);
            list.add_all(kept.drawn_at(now.seconds));
            self.rooms
                .draw(number, &one.house, self.light, windows, pictures, list);
        }
        if let Some(door) = &self.door {
            door.draw(pictures, list);
        }
    }

    /// Lays at most `most` houses in `area` that something changed of, in the light of the last picture, and says how many. The
    /// root calls it with what is round the view, so that a picture finds a house that comes into it laid.
    pub fn work_ahead(
        &mut self,
        area: Rect,
        most: usize,
        shades: &dyn Shades,
        pictures: &dyn Pictures,
    ) -> usize {
        let houses = self.standing.iter().zip(&mut self.kept);
        houses
            .filter(|(_, kept)| area.intersects(kept.bounds()))
            .map(|(one, kept)| kept.bring_up_to_date(&one.house, self.light, shades, pictures))
            .filter(|was_laid| *was_laid)
            .take(most)
            .count()
    }

    fn front_of(&self, line: usize, near: f64) -> FrontNow {
        let house = &self.standing[line].house;
        let high = house.wall_rows() as f64 * TILE;
        let foot = house.foot();
        let door = Vec2::new(house.way_in(near).x(), foot.y());
        FrontNow {
            house: line as u32,
            side: Cell::DOWN,
            wall: Rect::new(foot.x(), foot.y() - high, house.width(), high),
            door,
            inward: Vec2::UP,
            floors: house.floors() as u32,
        }
    }

    /// The places a sheet may hang on this house today, those before a sidewalk.
    fn places_on(&self, one: &Standing) -> Vec<PastePlace> {
        let house = &one.house;
        let before = house.place.y() + TILE * 0.5;
        house
            .sheet_places()
            .iter()
            .filter_map(|place| {
                let at = Vec2::new(house.foot().x() + place.at.x(), before);
                let tile = self.grid.tile_at(at);
                let along = usize::try_from(tile.x - house.lot.position.x).ok()?;
                let is_a_front = one.faces_a_sidewalk.get(along).copied().unwrap_or(false);
                is_a_front.then(|| PastePlace {
                    column: place.column(),
                    tile,
                    takes_a_sign: place.takes_a_sign(),
                    is_glass: place.is_glass(),
                })
            })
            .collect()
    }
}

/// Puts a new value in place of an old one, and lets go of what was laid only where the two differ.
fn change<T: PartialEq>(held: &mut T, now: T, kept: &mut Kept) {
    if *held != now {
        *held = now;
        kept.let_go();
    }
}

fn purpose_now(map: &CityMap, run: &RunState, block: Cell) -> BlockPurpose {
    let arcs = run.attempt_spend().block_arcs();
    arcs.purpose_of(map.plans_by_block(), block)
}

/// How the houses are lit in this picture: with every step of the day that goes, more windows.
fn light_of(now: &PictureNow) -> Light {
    let left = (now.daylight * LIGHT_STEPS).ceil() / LIGHT_STEPS;
    Light {
        has_power: now.is_powered,
        share: floats::lerpf(LIT_AT_DUSK, LIT_BY_DAY, left),
    }
}

fn body_of(house: &House) -> (Rect, Solid) {
    let (shape, at) = house.body();
    let half = shape.rect_half_extents();
    let solid = Solid {
        at,
        axis: Vec2::RIGHT,
        shape: SolidShape::Rectangle(half),
        of: SolidOf::City,
    };
    (Rect::at(at - half, half * 2.0), solid)
}

impl SolidThings for Houses {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        let near = self.bodies.iter().filter(|(on, _)| on.intersects(within));
        out.extend(near.map(|(_, solid)| solid.clone()));
    }
}

impl Fronts for Houses {
    /// None for the power station, which draws a front of its own and never burns.
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow> {
        let line = self.line_behind(at)?;
        let house = &self.standing[line].house;
        let is_near = (at.y() - house.place.y()).abs() <= within;
        (is_near && !house.is_the_power_station()).then(|| self.front_of(line, at.x()))
    }

    fn front_at(&self, tile: Cell) -> Option<FrontNow> {
        let line = self.line_behind(self.grid.middle_of(tile))?;
        let ways_in = self.standing[line].house.ways_in();
        let before = self.grid.middle_of(tile).y();
        let here = ways_in
            .into_iter()
            .find(|x| self.grid.tile_at(Vec2::new(*x, before)) == tile)?;
        Some(self.front_of(line, here))
    }

    fn parts(&self, front: &FrontNow) -> FrontParts {
        let one = self.standing.get(front.house as usize);
        one.and_then(|one| one.house.parts(self.light, &self.sizes))
            .unwrap_or_default()
    }

    fn upper_windows(&self) -> &FrontPlaces {
        &self.upper_windows
    }

    fn house_doors(&self) -> &FrontPlaces {
        &self.house_doors
    }

    fn doorways(&self) -> Vec<Rect> {
        let mut found = Vec::new();
        for (_, one) in self.houses() {
            let foot = one.house.place.y();
            for x in one.house.ways_in() {
                found.push(Rect::at(Vec2::new(x - DOORWAY.x() * 0.5, foot), DOORWAY));
            }
        }
        found
    }

    /// Before every sheet that hangs whole: a strip up the middle of the sidewalk's tile, with which free half the tile and all
    /// of the next are hers to stand on. Asked once the dawn has pasted.
    fn sheet_ground(&self) -> Vec<Rect> {
        let mut found = Vec::new();
        for (_, one) in self.houses() {
            let posters = &one.house.today.hung.posters;
            if posters.is_empty() {
                continue;
            }
            let places = self.places_on(one);
            let hangs_whole = |place: &PastePlace| {
                posters.iter().any(|(column, cell)| {
                    *column == place.column && cell.tear == PosterState::INTACT
                })
            };
            let whole: Vec<Cell> = places
                .iter()
                .filter(|place| hangs_whole(place))
                .map(|place| place.tile)
                .collect();
            for place in places.iter().filter(|place| whole.contains(&place.tile)) {
                let tile = CellRect {
                    position: place.tile,
                    size: Cell::new(1, 1),
                };
                let ground = self.grid.rect_of(tile);
                let side = 1.0 - ground.size.x() * 0.5;
                found.push(ground.grow_individual(side, 0.0, side, 0.0));
            }
        }
        found
    }

    fn ways_in_along(&self, wall: f64, near: f64) -> Vec<f64> {
        self.houses()
            .filter(|(_, one)| (one.house.place.y() - wall).abs() < ON_ONE_LINE)
            .map(|(_, one)| one.house.way_in(near).x())
            .collect()
    }

    fn way_in_behind(&self, sidewalk: Vec2) -> Option<Vec2> {
        let line = self.line_behind(sidewalk)?;
        Some(self.standing[line].house.way_in(sidewalk.x()))
    }

    fn walls_to_paste_on(&self) -> Vec<PasteWall> {
        self.houses()
            .map(|(house, one)| PasteWall {
                house,
                is_burnt: one.house.today.condition == Condition::Burnt,
                places: self.places_on(one),
            })
            .filter(|wall| !wall.places.is_empty())
            .collect()
    }

    /// Of no size where a scene does not show her door.
    fn home_doorway(&self) -> Rect {
        self.door
            .as_ref()
            .map(HomeDoor::doorway)
            .unwrap_or_default()
    }

    /// The houses along either side of each street the city has, those on its north or west side first.
    fn falls(&self, city: CityNow<'_>) -> FallPlaces {
        let map = city.map;
        // By the line in whole px along which a lot's edge runs, across the screen and up it.
        let mut by_row: OrderedMap<i64, Vec<usize>> = OrderedMap::new();
        let mut by_column: OrderedMap<i64, Vec<usize>> = OrderedMap::new();
        for (line, one) in self.standing.iter().enumerate() {
            let lot = map.grid().rect_of(one.house.lot);
            for edge in [lot.position.y(), lot.end().y()] {
                let on_it = by_row.get_or_insert_with(edge.round() as i64, Vec::new);
                on_it.push(line);
            }
            for edge in [lot.position.x(), lot.end().x()] {
                let on_it = by_column.get_or_insert_with(edge.round() as i64, Vec::new);
                on_it.push(line);
            }
        }
        let mut found = FallPlaces::default();
        for segment in map.street_segments() {
            let is_across = segment.is_horizontal();
            let street = map.grid().rect_of(segment.tile_rect());
            let inner = ground_for_a_heap(street, !is_across);
            let (lines, near, far, sides) = if is_across {
                let sides = [Wall::South, Wall::North];
                (&by_row, street.position.y(), street.end().y(), sides)
            } else {
                let sides = [Wall::East, Wall::West];
                (&by_column, street.position.x(), street.end().x(), sides)
            };
            for (edge, side) in [near, far].into_iter().zip(sides) {
                let on_it = lines.get(&(edge.round() as i64));
                for line in on_it.map_or(&[][..], Vec::as_slice) {
                    let house = &self.standing[*line].house;
                    let lot = map.grid().rect_of(house.lot);
                    house.add_the_falls(side, lot, inner, segment.key(), &mut found);
                }
            }
        }
        found
    }
}

impl Pasting for Houses {
    fn hang(&mut self, house: u32, hung: HungNow) {
        let line = house as usize;
        if let Some(one) = self.standing.get_mut(line) {
            change(&mut one.house.today.hung, hung, &mut self.kept[line]);
        }
    }
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
