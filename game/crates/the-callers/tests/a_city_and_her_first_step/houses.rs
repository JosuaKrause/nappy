//! `house_front.gd` and `building.gd`: a house with its front, its side ends and its door, dealt its windows, drawn.
use base::{
    BlockPurpose, Cell, CellRect, Color, FrontGrid, FrontPlaces, OrderedMap, Random, Rect, Vec2,
    hash, palette, tuning,
};
use facts::{CityMap, CityNow, FallPlaces, RunState, WorldMap};
use paint::{
    DrawList, Drawn, Layer, Look, PictureId, Pictures, Roof, RoofOutlines, RoofThing, Shade,
    Shades, Shape,
};
use ports::{
    Dressing, FrontNow, FrontOrder, FrontParts, Fronts, PasteWall, Solid, SolidNearHer, SolidOf,
    SolidShape, SolidThings, WindowPlace, Windows, WindowsAsk,
};
use rows::{
    WallFall,
    city_kit::{self, Door, Ground, Part, Strip, WindowLook},
    room_moves,
    wall_fall::{HALF_A_GAP, Wall, ground_for_a_heap},
};

struct Laid {
    part: Part,
    at: Vec2,
    between: Vec2,
    color: Color,
    height: f64,
}
impl Laid {
    fn piece(&self, size: Vec2) -> Rect {
        let shown = self.part.piece_on_a_house(
            size,
            self.at.x() - self.between.x(),
            self.between.y() - self.between.x(),
        );
        let top = base::floats::maxf(
            shown.position.y(),
            self.part.ground_point().y() - self.height,
        );
        Rect::new(shown.position.x(), top, shown.size.x(), size.y() - top)
    }
}
#[derive(Clone, Copy, PartialEq)]
enum Condition {
    LivedIn,
    Boarded,
    Burnt,
}
struct House {
    number: u32,
    lot: CellRect,
    foot: Vec2,
    size: Vec2,
    variant: i64,
    floors: i64,
    bays: i64,
    purpose: BlockPurpose,
    is_hers: bool,
    condition: Condition,
    is_open: bool,
    lights: Vec<f64>,
    wear: Vec<f64>,
    /// The front as it is laid, made anew where something changed.
    laid: Vec<Laid>,
    roof: Roof,
    shade: Shade,
    /// The wall of it that lies in the street today.
    fall: Option<WallFall>,
}
pub struct Houses {
    houses: Vec<House>,
    grid: FrontGrid,
    windows_up: FrontPlaces,
    doors: FrontPlaces,
    home: Rect,
}

pub fn put_up(
    map: &CityMap,
    windows: &mut dyn Windows,
    outlines: &dyn RoofOutlines,
) -> (Houses, Vec<Roof>) {
    let grid = FrontGrid::new(2, 2);
    let mut houses: Vec<House> = Vec::new();
    for (number, lot) in map
        .building_lots()
        .iter()
        .chain(map.front_yard_lots())
        .enumerate()
    {
        let number = number as u32;
        let ground = map.grid().rect_of(*lot);
        let foot = Vec2::new(ground.center().x(), ground.end().y());
        let variant = hash::hash_text(&format!("{}:{}", map.city_seed(), lot.position.x));
        let block = map.lattice().block_of(lot.position);
        let bays = grid.bays_in(i64::from(lot.size.x));
        let floors = grid.floors_in(i64::from(lot.size.y) - 1);
        let mut draws = Random::new(hash::hash_text(&format!(
            "{variant}:{}:{}",
            foot.x() as i64,
            foot.y() as i64
        )));
        let (mut lights, mut wear) = (Vec::new(), Vec::new());
        for _ in 0..bays * floors {
            lights.push(draws.randf());
            wear.push(draws.randf());
        }
        // The house wall to wall with it on its west was put up before it.
        let to_the_west = houses
            .iter()
            .find(|h| h.lot.end().x == lot.position.x && h.lot.end().y == lot.end().y)
            .map(|h| windows.moving_in_column(h.number, h.bays as i32 - 1))
            .unwrap_or_default();
        let asked = WindowsAsk {
            columns: bays as u32,
            floors: floors as u32,
            windows: CellRect::new(0, 0, bays as i32, floors as i32)
                .cells()
                .map(|c| (c, WindowPlace::Open))
                .collect(),
            // `_rooms_move and _has_rooms()`: neither the power station nor a yard.
            may_move: map.starting_purpose(block) != BlockPurpose::BigBuilding
                && !map.front_yard_lots().contains(lot),
            to_the_west,
        };
        windows.deal(number, &asked, &mut draws);
        let share = |cell: Cell| cell.y as usize * bays as usize + cell.x as usize;
        let was = lights.clone();
        for (cell, _) in &asked.windows {
            lights[share(*cell)] = was[share(windows.lights_with(number, *cell))];
        }
        for cell in windows.moving_windows(number) {
            // `_deal.mover_at(cell).kind() != LIGHT`
            let kind = windows
                .moving_in_column(number, cell.x)
                .iter()
                .find(|(floor, _)| *floor == cell.y)
                .map(|(_, kind)| *kind);
            if kind != Some(room_moves::Kind::Light) {
                lights[share(cell)] = 0.0;
            }
        }
        let things = vec![RoofThing {
            picture: "roof_tank",
            scale: 1.0,
            links: None,
            foot,
        }];
        let _its_outline = outlines.shadow_of("roof_tank", 1.0, None);
        let roof = Roof {
            lot: *lot,
            wall_rows: 2,
            goes_on: vec![0; lot.size.x as usize],
            reaches_out: vec![0.0; lot.size.x as usize],
            hall: (0, lot.size.x),
            piece_of: None,
            things,
        };
        houses.push(House {
            number,
            lot: *lot,
            foot,
            size: ground.size,
            variant,
            floors,
            bays,
            purpose: map.starting_purpose(block),
            is_hers: map.is_on_home_block(lot.position),
            condition: Condition::LivedIn,
            is_open: false,
            lights,
            wear,
            laid: Vec::new(),
            roof,
            shade: Shade::default(),
            fall: None,
        });
    }
    let roofs = houses.iter().map(|h| h.roof.clone()).collect();
    (
        Houses {
            houses,
            grid,
            windows_up: FrontPlaces::default(),
            doors: FrontPlaces::default(),
            home: map.grid().rect_of(map.home_tile_rect()),
        },
        roofs,
    )
}

impl House {
    fn on_floor(&self, grid: &FrontGrid, bay: i64, level: i64) -> Vec2 {
        Vec2::new(grid.width_of(bay), -(level as f64) * grid.floor_height())
    }
    fn is_lit(&self, bay: i64, level: i64, daylight: f64) -> bool {
        self.lights[(level * self.bays + bay) as usize] < 1.0 - daylight
    }
    fn window_look(
        &self,
        bay: i64,
        level: i64,
        windows: &dyn Windows,
        daylight: f64,
    ) -> Option<WindowLook> {
        if self.condition == Condition::Burnt {
            return Some(WindowLook::Burnt);
        }
        if self.condition == Condition::Boarded
            && self.wear[(level * self.bays + bay) as usize] < 0.5
        {
            return Some(WindowLook::Boarded);
        }
        let cell = Cell::new(bay as i32, level as i32);
        windows.look_at(self.number, cell, self.is_lit(bay, level, daylight))
    }
    fn lay(
        &mut self,
        grid: &FrontGrid,
        windows: &dyn Windows,
        dressing: &dyn Dressing,
        daylight: f64,
        city: CityNow<'_>,
        run: &RunState,
    ) {
        let mut found = Vec::new();
        let width = self.size.x();
        let ends = Vec2::new(0.0, width);
        let burnt = self.condition == Condition::Burnt;
        let wall = if self.is_hers {
            palette::her_wall(self.variant)
        } else {
            palette::building_wall(self.variant)
        };
        let wall = if burnt {
            palette::burnt_wall(wall)
        } else {
            wall
        };
        let one = |part: Part, at: Vec2| Laid {
            part,
            at,
            between: ends,
            color: Color::WHITE,
            height: f64::INFINITY,
        };
        for level in (0..self.floors).step_by(3) {
            for bay in (0..self.bays).step_by(4) {
                found.push(Laid {
                    part: city_kit::bricks(),
                    at: self.on_floor(grid, bay, level),
                    between: ends,
                    color: wall,
                    height: 3.0 * grid.floor_height(),
                });
            }
        }
        for level in 0..self.floors {
            for bay in 0..self.bays {
                let which = if level == 0 { Strip::Foot } else { Strip::Band };
                found.push(one(
                    city_kit::strip(which, burnt, bay + level),
                    self.on_floor(grid, bay, level),
                ));
            }
            // The two sides: a pipe, and the house's end.
            for east in [false, true] {
                for part in [city_kit::pipe(level == 0, burnt), city_kit::edge()] {
                    let at = Vec2::new(
                        part.at_the_end(east, width),
                        -(level as f64) * grid.floor_height(),
                    );
                    found.push(one(part, at));
                }
            }
            for bay in 0..self.bays {
                if let Some(look) = self.window_look(bay, level, windows, daylight) {
                    let part = city_kit::window(look, level == 0, windows.cage(self.number));
                    found.push(one(part, self.on_floor(grid, bay, level)));
                }
            }
        }
        let door = if self.is_hers {
            city_kit::her_door(self.is_open, false, daylight < 0.5)
        } else {
            city_kit::door(Door::Green, daylight < 0.5, false)
        };
        found.push(one(door, self.on_floor(grid, 0, 0)));
        for col in 0..self.lot.size.x {
            let tile = Cell::new(self.lot.position.x + col, self.lot.end().y);
            let is_a_front =
                city.map.sidewalk_inward(tile) == Cell::UP && run.posters().has_intact_sheet(tile);
            if let Some(tag) = dressing.tag_at(tile)
                && !is_a_front
            {
                found.push(one(
                    city_kit::sprayed(&tag.sign, i64::from(tag.picture), Ground::Wall),
                    Vec2::new(tag.shift, 0.0),
                ));
            }
        }
        self.laid = found;
    }
}
struct HouseLook;
struct HouseSeen<'a> {
    house: &'a House,
    windows: &'a dyn Windows,
    grid: &'a FrontGrid,
}
impl Look<HouseSeen<'_>> for HouseLook {
    fn draw(
        &self,
        seen: &HouseSeen<'_>,
        _between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let house = seen.house;
        let west = house.foot - Vec2::new(house.size.x() / 2.0, 0.0);
        let whole = Rect::at(
            Vec2::new(west.x(), house.foot.y() - house.size.y()),
            house.size,
        );
        if !list.shows(whole) {
            return;
        }
        let feet = house.foot.y();
        house.shade.draw(Layer::Entities, feet, list);
        for laid in &house.laid {
            let Some(picture) = pictures.find(laid.part.picture()) else {
                continue;
            };
            let piece = laid.piece(pictures.region(picture).size);
            if piece.has_area() {
                let what =
                    Shape::part_in_place(picture, piece, west + laid.at - laid.part.ground_point());
                list.add(Drawn::new(Layer::Entities, feet, what).tinted(laid.color));
            }
        }
        // `seen_moving_in(cell, seconds)`, then `room_runner.gd` lays the piece over the window.
        for cell in seen.windows.moving_windows(house.number) {
            let lit = house.is_lit(i64::from(cell.x), i64::from(cell.y), list.now().daylight);
            let piece: Option<&room_moves::Piece> =
                seen.windows
                    .mover_at(house.number, cell, lit, list.now().seconds);
            let Some(piece) = piece else { continue };
            let Some(picture) = pictures.find(piece.picture()) else {
                continue;
            };
            let corner = west
                + house.on_floor(seen.grid, i64::from(cell.x), i64::from(cell.y))
                + piece.corner();
            let what = if piece.part().has_area() {
                Shape::Part {
                    picture,
                    part: piece.part(),
                    on: Rect::at(corner, piece.part().size),
                }
            } else {
                Shape::picture(picture, Rect::at(corner, pictures.region(picture).size))
            };
            list.add(Drawn::new(Layer::Entities, feet, what));
        }
    }
}
impl Houses {
    pub fn take_the_light(&mut self, shades: &dyn Shades) {
        for h in &mut self.houses {
            h.shade = shades.on_roof(h.lot).clone();
        }
    }
    pub fn begin_the_day(
        &mut self,
        city: CityNow<'_>,
        windows: &dyn Windows,
        dressing: &dyn Dressing,
        run: &RunState,
    ) {
        for h in &mut self.houses {
            h.lay(&self.grid, windows, dressing, 1.0, city, run);
        }
    }
    pub fn carry_out(&mut self, orders: &[FrontOrder], city: CityNow<'_>, run: &RunState) {
        for order in orders {
            match order {
                FrontOrder::PresentBlock(block) => {
                    for h in self
                        .houses
                        .iter_mut()
                        .filter(|h| city.map.lattice().block_of(h.lot.position) == *block)
                    {
                        h.condition = Condition::Boarded;
                    }
                }
                FrontOrder::ShowTheBurnt => {
                    for scar in run
                        .attempt_spend()
                        .scar_positions(rows::event_catalogue::BURNT_SHELL_ID)
                    {
                        let wall = city.world_to_tile(scar) + Cell::UP;
                        if let Some(h) = self.houses.iter_mut().find(|h| h.lot.has_cell(wall)) {
                            h.condition = Condition::Burnt;
                        }
                    }
                }
                FrontOrder::HomeDoor { is_open } => {
                    for h in &mut self.houses {
                        h.is_open = *is_open && h.is_hers;
                    }
                }
                FrontOrder::StandWhole => {
                    for h in &mut self.houses {
                        h.fall = None;
                    }
                }
                FrontOrder::LoseAWall(fall) => {
                    let lot = fall.lot_of_the_house();
                    if let Some(h) = self.houses.iter_mut().find(|h| h.lot == lot) {
                        h.fall = Some(*fall);
                    }
                }
                FrontOrder::SealHomeDoor | FrontOrder::BoardNeighborWindow => {}
            }
        }
    }
    pub fn draw(&self, windows: &dyn Windows, pictures: &dyn Pictures, list: &mut DrawList) {
        for house in &self.houses {
            HouseLook.draw(
                &HouseSeen {
                    house,
                    windows,
                    grid: &self.grid,
                },
                1.0,
                pictures,
                list,
            );
        }
    }
}
impl SolidThings for Houses {
    fn solid_within(&self, within: Rect, out: &mut SolidNearHer) {
        for h in &self.houses {
            let ground = Rect::at(h.foot - Vec2::new(h.size.x() / 2.0, h.size.y()), h.size);
            if ground.intersects(within) {
                out.push(Solid {
                    at: ground.center(),
                    axis: Vec2::RIGHT,
                    shape: SolidShape::Rectangle(h.size / 2.0),
                    of: SolidOf::City,
                });
            }
        }
    }
}
impl Fronts for Houses {
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow> {
        self.houses
            .iter()
            .find(|h| h.foot.distance_to(at) <= within)
            .map(front_now)
    }
    fn front_at(&self, _tile: Cell) -> Option<FrontNow> {
        self.houses.first().map(front_now)
    }
    fn parts(&self, _front: &FrontNow) -> FrontParts {
        FrontParts::default()
    }
    fn upper_windows(&self) -> &FrontPlaces {
        &self.windows_up
    }
    fn house_doors(&self) -> &FrontPlaces {
        &self.doors
    }
    // `CityFronts.falls()`: whoever stands on either side of a street says which of its walls can lie in it, here at the
    // middle of the house alone.
    fn falls(&self, city: CityNow<'_>) -> FallPlaces {
        let mut found = FallPlaces::default();
        for segment in city.map.street_segments() {
            let runs_up = !segment.is_horizontal();
            let street = city.grid().rect_of(segment.tile_rect());
            let inner = ground_for_a_heap(street, runs_up);
            for h in self.houses.iter().filter(|h| !h.is_hers) {
                let lot = city.grid().rect_of(h.lot);
                let (wall, middle) = if runs_up {
                    let y = lot.end().y() - HALF_A_GAP;
                    let is_west_of_it = lot.end().x() == street.position.x();
                    let wall = if is_west_of_it {
                        Wall::East
                    } else {
                        Wall::West
                    };
                    (wall, Vec2::new(inner.center().x(), y))
                } else {
                    let is_above_it = lot.end().y() == street.position.y();
                    let wall = if is_above_it {
                        Wall::South
                    } else {
                        Wall::North
                    };
                    (wall, Vec2::new(lot.center().x(), inner.center().y()))
                };
                if street.grow(1.0).intersects(lot) && inner.has_point(middle) {
                    let bricks = palette::color_of_brick(h.variant);
                    let fall = WallFall::new(h.lot, wall, middle, h.floors, bricks);
                    found.add(segment.key(), fall);
                }
            }
        }
        found
    }
    fn doorways(&self) -> Vec<Rect> {
        Vec::new()
    }
    fn sheet_ground(&self, _: &facts::PosterState) -> Vec<Rect> {
        Vec::new()
    }
    fn ways_in_along(&self, _wall: f64, _near: f64) -> Vec<f64> {
        Vec::new()
    }
    fn way_in_behind(&self, sidewalk: Vec2) -> Option<Vec2> {
        self.front_behind(sidewalk, 64.0).map(|front| front.door)
    }
    fn walls_to_paste_on(&self) -> Vec<PasteWall> {
        Vec::new()
    }
    fn home_doorway(&self) -> Rect {
        self.home
    }
}
fn front_now(h: &House) -> FrontNow {
    FrontNow {
        house: h.number,
        side: Cell::DOWN,
        wall: Rect::at(h.foot, h.size),
        door: h.foot,
        inward: Vec2::UP,
        floors: h.floors as u32,
    }
}
fn _unused(_: OrderedMap<u32, PictureId>, _: BlockPurpose) -> i64 {
    let _ = tuning::TILE_SIZE;
    0
}
