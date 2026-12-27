//! The questions the old game was asked, asked of the new one. It combines the modules of this crate, since the old game was
//! asked for whole houses and not for a part of one.

use super::super::{Houses, light_of};
use super::looks::WINDOW_LOOKS;
use crate::house::{Condition, Dressed, House};
use crate::old_answers::{self as old, Beside};
use crate::put_up::Standing;
use crate::rooms::Rooms;
use base::{Cell, CellRect, Json, OrderedMap, Random, Rect, RunTrace, Vec2};
use facts::{CityMap, PosterCell, RunState};
use paint::{DrawList, PictureId, PictureNow, Pictures, Region, Shape};
use ports::{
    FrontOrder, FrontParts, Fronts, HungNow, Pasting, TagNow, WindowPlace, Windows, WindowsAsk,
};
use rows::city_kit::{Cage, GraffitiSign, WindowLook};
use rows::event_catalogue::BURNT_SHELL_ID;
use rows::room_moves::{Kind, Piece};
use rows::{PictureSizes, event_pictures};
use std::cell::RefCell;
use std::rc::Rc;

const KINDS: [Kind; 6] = [
    Kind::Television,
    Kind::Pot,
    Kind::Shower,
    Kind::Cat,
    Kind::Curtains,
    Kind::Light,
];
const CAGES: [Cage; 3] = [Cage::Box, Cage::Mesh, Cage::Belly];
const SIGNS: [GraffitiSign; 3] = [
    GraffitiSign::Sprout,
    GraffitiSign::TwoBirds,
    GraffitiSign::ClosedEye,
];
/// The days as `houses.gd` has them: the word for it, the day, how much of it is left, and whether there is power.
const DAYS: [(&str, i64, f64, bool); 6] = [
    ("1", 1, 1.0, true),
    ("5", 5, 0.7, true),
    ("9", 9, 0.4, true),
    ("14", 14, 0.1, true),
    ("hung", 14, 0.1, true),
    ("dark", 14, 0.1, false),
];
const BURNT: [usize; 2] = [7, 23];

/// What the old game dealt to the windows of one house.
pub(super) struct Dealt {
    cage: Cage,
    looks: OrderedMap<Cell, [WindowLook; 2]>,
    tall: Vec<Cell>,
    lights_with: OrderedMap<Cell, Cell>,
    moving: Vec<(Cell, Kind)>,
}

/// The windows as the old game dealt them, each house by its place in the city; what it was asked is kept to be compared.
#[derive(Default)]
pub(super) struct OldWindows {
    pub(super) houses: Vec<Dealt>,
    pub(super) asked: Vec<(u32, WindowsAsk)>,
    /// What lies over a window by house, window and light at the moment that is asked about.
    seen: Vec<(u32, Cell, bool, Option<Piece>)>,
}

impl Windows for OldWindows {
    fn deal(&mut self, house: u32, asked: &WindowsAsk, _draws: &mut Random) {
        self.asked.push((house, asked.clone()));
    }
    fn cage(&self, house: u32) -> Cage {
        self.houses[house as usize].cage
    }
    fn moving_windows(&self, house: u32) -> Vec<Cell> {
        let moving = &self.houses[house as usize].moving;
        moving.iter().map(|(cell, _)| *cell).collect()
    }
    fn moving_in_column(&self, house: u32, column: i32) -> Vec<(i32, Kind)> {
        let moving = self.houses[house as usize].moving.iter();
        moving
            .filter(|(cell, _)| cell.x == column)
            .map(|(cell, kind)| (cell.y, *kind))
            .collect()
    }
    fn look_at(&self, house: u32, window: Cell, is_lit: bool) -> Option<WindowLook> {
        let looks = self.houses[house as usize].looks.get(&window)?;
        Some(looks[usize::from(is_lit)])
    }
    fn is_tall(&self, house: u32, window: Cell) -> bool {
        self.houses[house as usize].tall.contains(&window)
    }
    fn lights_with(&self, house: u32, window: Cell) -> Cell {
        let with = &self.houses[house as usize].lights_with;
        with.get(&window).copied().unwrap_or(window)
    }
    fn mover_at(&self, house: u32, at: Cell, is_lit: bool, _seconds: f64) -> Option<&Piece> {
        let seen = self
            .seen
            .iter()
            .find(|(of, cell, lit, _)| (*of, *cell, *lit) == (house, at, is_lit));
        seen.unwrap_or_else(|| panic!("the old game was not asked for {house} {at:?} {is_lit}"))
            .3
            .as_ref()
    }
}

/// Every picture by its name, as large as the bake says.
struct Sized {
    sizes: PictureSizes,
    names: RefCell<Vec<String>>,
}

impl Sized {
    fn of(sizes: PictureSizes) -> Self {
        Self {
            sizes,
            names: RefCell::new(Vec::new()),
        }
    }
    fn name_of(&self, picture: PictureId) -> String {
        self.names.borrow()[picture.0 as usize].clone()
    }
}

impl Pictures for Sized {
    fn find(&self, name: &str) -> Option<PictureId> {
        let mut names = self.names.borrow_mut();
        let line = names.iter().position(|here| here == name);
        let line = line.unwrap_or_else(|| {
            names.push(name.to_owned());
            names.len() - 1
        });
        Some(PictureId(line as u32))
    }
    fn region(&self, picture: PictureId) -> Region {
        let size = event_pictures::native_size(&self.sizes, &self.name_of(picture));
        paint::FakePictures(vec![(String::new(), size)]).region(PictureId(0))
    }
    fn name(&self, _picture: PictureId) -> &str {
        ""
    }
    fn of_the_ground(&self, _source: i64, _which: u32) -> Option<PictureId> {
        None
    }
}

fn cell_of(numbers: &[i64]) -> Cell {
    Cell::new(numbers[0] as i32, numbers[1] as i32)
}

/// Reads what was dealt to every house, which stands in the file before any day.
pub(super) fn windows_of(name: &str) -> OldWindows {
    let mut windows = OldWindows::default();
    let lines = old::lines_of(name).expect("every set has the houses");
    for line in lines.iter().filter(|line| line.starts_with("windows ")) {
        let words: Vec<&str> = line.split(' ').collect();
        let mut dealt = Dealt {
            cage: CAGES[old::whole(words[3]) as usize],
            looks: OrderedMap::new(),
            tall: Vec::new(),
            lights_with: OrderedMap::new(),
            moving: Vec::new(),
        };
        for entry in old::listed(words[4]) {
            let of = old::wholes(entry);
            let cell = cell_of(&of);
            let looks = [of[3], of[4]].map(|look| WINDOW_LOOKS[look as usize]);
            dealt.looks.insert(cell, looks);
            if of[5] == 1 {
                dealt.tall.push(cell);
            }
            dealt.lights_with.insert(cell, cell_of(&of[6..]));
        }
        for entry in old::listed(words[5]) {
            let of = old::wholes(entry);
            dealt.moving.push((cell_of(&of), KINDS[of[2] as usize]));
        }
        windows.houses.push(dealt);
    }
    windows
}

pub(super) fn standing_in(map: &CityMap, windows: &mut OldWindows) -> Houses {
    Houses::put_up(map, map, Rc::new(old::sizes()), windows)
        .expect("houses the old game would stand")
}

// ---------------------------------------------------------------------------------------------------- what the words say

pub(super) fn what_stays(file: &mut Beside, line: usize, one: &Standing, asked: &WindowsAsk) {
    let house = &one.house;
    let what = format!("house {line} at {}", old::of_cells(house.lot));
    let words = file.line("house");
    let (shape, middle) = house.body();
    let mine = [
        line.to_string(),
        old::of_cells(house.lot),
        old::at(house.place),
        house.variant().to_string(),
        words[4].clone(),
        old::at(middle),
        old::at(shape.rect_half_extents()),
    ];
    file.same(&what, &words.join(" "), &mine.join(" "));

    let words = file.line("windows");
    let places: Vec<String> = asked
        .windows
        .iter()
        .map(|(cell, place)| {
            let place = match place {
                WindowPlace::Open => 0,
                WindowPlace::Plain => 1,
                WindowPlace::BehindALanding => 2,
            };
            format!("{},{place}", old::of_cell(*cell))
        })
        .collect();
    let theirs: Vec<String> = old::listed(&words[3])
        .map(|entry| entry.splitn(4, ',').take(3).collect::<Vec<_>>().join(","))
        .collect();
    let beside: Vec<String> = asked
        .to_the_west
        .iter()
        .map(|(level, kind)| format!("{level},{}", *kind as i64))
        .collect();
    file.same(
        &format!("{what}: its windows"),
        &format!(
            "{} {} {} {}",
            words[0],
            words[1],
            old::of_list(&theirs),
            words[5]
        ),
        &format!(
            "{} {} {} {}",
            asked.columns,
            asked.floors,
            old::of_list(&places),
            old::of_list(&beside)
        ),
    );

    let words = file.line("ways");
    let near = [-70.5, 0.0, 70.5].map(|near| old::at(house.way_in(house.place.x() + near)));
    let mine = [
        old::of_longs(&house.ways_in()),
        old::of_longs(&house.windows_to_hang_from()),
        house
            .house_door()
            .map_or_else(|| "-".to_owned(), old::of_long),
        near.concat(),
    ];
    file.same(
        &format!("{what}: its ways in"),
        &words.join(" "),
        &mine.join(" "),
    );

    let words = file.line("roof");
    if house.is_a_yard() {
        file.same(&format!("{what}: no roof"), &words.join(" "), "-");
        return;
    }
    let roof = house.as_a_roof(one.piece_of);
    let things: Vec<String> = roof
        .things
        .iter()
        .map(|thing| {
            let links = thing.links.map_or(-1, i64::from);
            let scale = old::of_long(thing.scale);
            format!("{},{scale},{links},{}", thing.picture, old::at(thing.foot))
        })
        .collect();
    let goes_on: Vec<String> = roof.goes_on.iter().map(i32::to_string).collect();
    let mine = [
        roof.wall_rows.to_string(),
        old::of_list(&goes_on),
        old::of_longs(&roof.reaches_out),
        format!("{},{}", roof.hall.0, roof.hall.1),
        roof.piece_of.map_or(-1, i64::from).to_string(),
        old::of_list(&things),
    ];
    file.same(
        &format!("{what}: its roof"),
        &words.join(" "),
        &mine.join(" "),
    );
}

pub(super) fn hung_of(words: &[String]) -> HungNow {
    let tags = |word: &str| -> Vec<(i64, TagNow)> {
        old::listed(word)
            .map(|entry| {
                let of: Vec<&str> = entry.split(',').collect();
                let tag = TagNow {
                    sign: SIGNS[old::whole(of[1]) as usize],
                    picture: old::whole(of[2]) as u32,
                    shift: old::long(of[3]),
                };
                (old::whole(of[0]), tag)
            })
            .collect()
    };
    HungNow {
        posters: old::listed(&words[0])
            .map(|entry| {
                let of = old::wholes(entry);
                let cell = PosterCell {
                    kind: of[1],
                    tear: of[2],
                    under: of[3],
                    under_tear: of[4],
                    side: of[5],
                };
                (of[0], cell)
            })
            .collect(),
        over: tags(&words[1]),
        under: tags(&words[2]),
        neighbor_was_taken: words[3] == "1",
    }
}

/// The pieces by their lines, with a word where the shade lies, which the old game leaves out where there is none.
pub(super) fn pieces_of(dressed: &Dressed, has_shade: bool) -> Vec<String> {
    let lines = |of: &[crate::house::Piece]| -> Vec<String> {
        of.iter()
            .map(|piece| {
                let part = piece.part.map_or_else(|| "-".to_owned(), old::of_rect);
                let (on, tint) = (old::of_rect(piece.on), old::of_color(piece.tint));
                let mirrored = i64::from(piece.is_mirrored);
                format!("{} {part} {on} {tint} {mirrored}", piece.picture)
            })
            .collect()
    };
    let shade = has_shade.then(|| "shade".to_owned());
    [
        lines(&dressed.yard),
        lines(&dressed.roof),
        shade.into_iter().collect(),
        lines(&dressed.front),
        lines(&dressed.units),
    ]
    .concat()
}

pub(super) fn parts_of(told: &FrontParts) -> Vec<String> {
    let mut lines = vec![format!(
        "foot {} {} {}",
        old::at(told.foot),
        old::of_long(told.head),
        told.roof_rows
    )];
    for (from, to) in &told.open_wall {
        lines.push(format!("open {}", old::at(Vec2::new(*from, *to))));
    }
    for (cell, at) in &told.windows {
        let is = |list: &[Cell]| i64::from(list.contains(cell));
        lines.push(format!(
            "window {} {} {} {} {}",
            old::of_cell(*cell),
            old::at(*at),
            is(&told.tall),
            is(&told.kept_from_fire),
            is(&told.in_stone)
        ));
    }
    for at in &told.shops {
        lines.push(format!("shop {}", old::at(*at)));
    }
    if let Some(at) = told.entrance {
        lines.push(format!("entrance {}", old::at(at)));
    }
    if let Some(at) = told.portico {
        lines.push(format!("portico {}", old::at(at)));
    }
    if let Some((which, at)) = told.stone_entrance {
        lines.push(format!("stone_entrance {} {}", which as i64, old::at(at)));
    }
    for (picture, on) in &told.standing_out {
        lines.push(format!("out {picture} {}", old::of_rect(*on)));
    }
    for (row, west) in &told.roof_units {
        lines.push(format!("unit {row} {}", old::of_long(*west)));
    }
    lines
}

pub(super) fn places_on(house: &House, map: &CityMap) -> Vec<String> {
    house
        .sheet_places()
        .iter()
        .map(|place| {
            let at = Vec2::new(house.foot().x() + place.at.x(), house.place.y() + 16.0);
            let tile = map.grid().tile_at(at);
            let is_a_front = map.sidewalk_inward(tile) == Cell::UP
                && map.laid_tile(tile + Cell::UP) == base::TileType::Building;
            format!(
                "{} {} {} {} {} {} {}",
                place.column(),
                old::at(place.at),
                place.ground as i64,
                i64::from(place.takes_a_sign()),
                i64::from(place.is_glass()),
                old::of_cell(tile),
                i64::from(is_a_front)
            )
        })
        .collect()
}

/// Her door shut and open, and the way through it.
fn her_door(
    houses: &mut Houses,
    map: &CityMap,
    run: &RunState,
    pictures: &Sized,
    power: bool,
) -> String {
    let mut words = Vec::new();
    if houses.door.is_none() {
        return "-".to_owned();
    }
    for is_open in [false, true] {
        let order = [FrontOrder::HomeDoor { is_open }];
        houses.carry_out(&order, map, run, &mut RunTrace::new());
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view: Rect::new(-1e6, -1e6, 2e6, 2e6),
            is_powered: power,
            ..PictureNow::default()
        });
        let door = houses.door.as_ref().expect("every city has her door");
        door.draw(pictures, &mut list);
        let last = list.drawn().last().expect("her door is in view");
        let Shape::Picture { picture, on, .. } = last.what else {
            panic!("her door is one whole picture");
        };
        words.push(format!(
            "{},{}",
            pictures.name_of(picture),
            old::at(on.position)
        ));
    }
    words.push(old::of_rect(houses.home_doorway()));
    let shut = [FrontOrder::HomeDoor { is_open: false }];
    houses.carry_out(&shut, map, run, &mut RunTrace::new());
    words.join(";")
}

// --------------------------------------------------------------------------------------------------------- the questions

fn a_day(
    file: &mut Beside,
    houses: &mut Houses,
    map: &CityMap,
    run: &RunState,
    pictures: &Sized,
    power: bool,
    hung_by_the_run: bool,
) {
    let sizes = Rc::clone(&houses.sizes);
    let size_of = |name: &str| event_pictures::native_size(&sizes, name);
    let light = houses.light;
    for line in 0..houses.standing.len() {
        let words = file.line("now");
        houses.hang(line as u32, hung_of(&words[2..]));
        let house = &houses.standing[line].house;
        let what = format!("house {line} at {}", old::of_cells(house.lot));
        let condition = match house.today.condition {
            Condition::LivedIn => "0",
            Condition::Boarded => "1",
            Condition::Burnt => "2",
        };
        file.same(&format!("{what}: its condition"), &words[1], condition);
        let dressed = house.dressed(light, &size_of);
        // The old game leaves the shade out of a roof that has none, which is not this crate's to know.
        let without = pieces_of(&dressed, false);
        let has_shade = file.next_count() > without.len() as i64;
        file.summed(&what, "pieces", &pieces_of(&dressed, has_shade));
        let parts = house.parts(light, &sizes);
        let told = parts.as_ref().map_or_else(Vec::new, parts_of);
        file.summed(&what, "parts", &told);
        file.summed(&what, "places", &places_on(house, map));
    }
    let words = file.line("door");
    let door = her_door(houses, map, run, pictures, power);
    file.same("her door", &words[0], &door);
    // Where the sheets are made up the old game still answers by those of its run.
    if !hung_by_the_run {
        file.pass_over("sheet_ground");
        return;
    }
    let ground: Vec<String> = houses
        .sheet_ground()
        .into_iter()
        .map(old::of_rect)
        .collect();
    file.summed("the ground before the sheets", "sheet_ground", &ground);
}

#[test]
fn every_house_of_three_cities_is_laid_as_the_old_game_lays_it() {
    for seed in old::SEEDS {
        let name = format!("houses-{seed}.txt");
        let map = old::city(seed);
        let mut windows = windows_of(&name);
        let mut houses = standing_in(&map, &mut windows);
        let mut file = Beside::of(&name).expect("every set has the houses");
        assert_eq!(houses.standing.len(), windows.houses.len(), "{seed}");
        for (line, one) in houses.standing.iter().enumerate() {
            let asked = windows.asked.iter().find(|(of, _)| *of as usize == line);
            let (_, asked) = asked.expect("each house is dealt its windows");
            what_stays(&mut file, line, one, asked);
        }
        let pictures = Sized::of(old::sizes());
        let mut run = RunState::new();
        for (word, day, left, power) in DAYS {
            assert_eq!(file.line("day"), [word]);
            if word == day.to_string() {
                a_dawn(&mut houses, &map, &mut run, day);
            }
            houses.light = light_of(&PictureNow {
                daylight: left,
                is_powered: power,
                ..PictureNow::default()
            });
            a_day(
                &mut file,
                &mut houses,
                &map,
                &run,
                &pictures,
                power,
                word == day.to_string(),
            );
        }
        file.all_the_same();
    }
}

/// Every house of the authored scenes, on each scene's own day: the district, the number, the height and the condition
/// its recipe lists, and the roofs it furnishes.
#[test]
fn every_house_of_the_authored_scenes_is_laid_as_the_old_game_lays_it() {
    for name in old::scenes() {
        let recipe = old::recipe(&name);
        let map = old::scene_city(&name);
        let file_name = format!("scene-{name}.txt");
        let mut windows = windows_of(&file_name);
        let sizes = Rc::new(old::sizes());
        let mut houses = Houses::put_up(&map, &map.whole_city(), sizes, &mut windows)
            .unwrap_or_else(|why| panic!("{name}: {why:?}"));
        assert_eq!(houses.standing.len(), windows.houses.len(), "{name}");
        let setup = recipe.get("setup").expect("every recipe sets a day up");
        let day = setup.get("day").and_then(Json::as_i64).expect("its day");
        let mut run = RunState::new();
        let arcs = run.attempt_spend_mut().block_arcs_mut();
        arcs.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
        houses.begin_the_day(&map, &run, day);
        furnish_as(&mut houses, setup);
        let mut file = Beside::of(&file_name).expect("every scene asked has its houses");
        for (line, one) in houses.standing.iter().enumerate() {
            let asked = windows.asked.iter().find(|(of, _)| *of as usize == line);
            let (_, asked) = asked.expect("each house is dealt its windows");
            what_stays(&mut file, line, one, asked);
        }
        assert_eq!(file.line("day"), ["scene"]);
        houses.light = light_of(&PictureNow {
            daylight: 0.4,
            is_powered: true,
            ..PictureNow::default()
        });
        let pictures = Sized::of(old::sizes());
        a_day(&mut file, &mut houses, &map, &run, &pictures, true, true);
        file.all_the_same();
    }
}

/// Sets on the roofs what a recipe's setup furnishes them with.
fn furnish_as(houses: &mut Houses, setup: &Json) {
    let roofs = setup.get("roof_fixtures").and_then(Json::as_list);
    for roof in roofs.unwrap_or_default() {
        let numbers = |of: Option<&Json>| -> Vec<i32> {
            let of = of.and_then(Json::as_list).expect("a list of numbers");
            of.iter()
                .map(|one| one.as_i64().expect("a whole number") as i32)
                .collect()
        };
        let lot = numbers(roof.get("lot"));
        let fixtures = roof.get("fixtures").and_then(Json::as_list);
        let fixtures: Vec<(String, Cell)> = fixtures
            .expect("its fixtures")
            .iter()
            .map(|one| {
                let kind = one.get("kind").and_then(Json::as_str).expect("a kind");
                (kind.to_owned(), cell_of_numbers(&numbers(one.get("cell"))))
            })
            .collect();
        let lot = CellRect::new(lot[0], lot[1], lot[2], lot[3]);
        houses
            .furnish_a_roof(lot, &fixtures)
            .unwrap_or_else(|why| panic!("{why:?}"));
    }
}

fn cell_of_numbers(of: &[i32]) -> Cell {
    Cell::new(of[0], of[1])
}

pub(super) fn a_dawn(houses: &mut Houses, map: &CityMap, run: &mut RunState, day: i64) {
    let arcs = run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    if day == 5 {
        for line in BURNT {
            let before = houses.standing[line].house.place + Vec2::new(4.0, 10.0);
            run.add_scar(BURNT_SHELL_ID, before);
        }
    }
    if day == 14 {
        run.add_scar("sealed_door", map.home_world_position());
    }
    if day == 9 {
        let order = [FrontOrder::BoardNeighborWindow];
        houses.carry_out(&order, map, run, &mut RunTrace::new());
    }
    houses.begin_the_day(map, run, day);
}

/// One window as the old game saw it at one step: whose, which, whether lit, what lies over it, where its picture's corner
/// is in the world, and whether it is shown.
struct Seen {
    house: u32,
    window: Cell,
    is_lit: bool,
    piece: Option<Piece>,
    corner: Vec2,
    is_shown: bool,
}

fn seen_of(entry: &str) -> Seen {
    let of: Vec<&str> = entry.split(',').collect();
    let piece = (of[4] != "-")
        .then(|| Piece::new(of[4].to_owned(), old::rect(of[5]), old::places(of[6])[0]));
    Seen {
        house: old::whole(of[0]) as u32,
        window: Cell::new(old::whole(of[1]) as i32, old::whole(of[2]) as i32),
        is_lit: of[3] == "1",
        piece,
        corner: old::places(of[7])[0],
        is_shown: of[8] == "1",
    }
}

/// What a room's window shows, by its picture, its part and where that lies in the world.
fn shown_as(picture: &str, part: Rect, on: Vec2) -> String {
    format!("{picture} {} {}", old::of_rect(part), old::at(on))
}

/// The windows here answer for what the old game had running, and stop the test when another is asked for.
#[test]
fn the_same_rooms_run_over_ten_seconds_and_show_the_same() {
    for seed in old::SEEDS {
        let Some(lines) = old::lines_of(&format!("rooms-{seed}.txt")) else {
            continue;
        };
        let map = old::city(seed);
        let mut windows = windows_of(&format!("houses-{seed}.txt"));
        let mut houses = standing_in(&map, &mut windows);
        let mut run = RunState::new();
        for day in [1, 5, 9, 14] {
            a_dawn(&mut houses, &map, &mut run, day);
        }
        let pictures = Sized::of(old::sizes());
        let mut rooms = Rooms::of(seed);
        let (mut step, mut shown) = (0, 0);
        for line in &lines {
            let words: Vec<&str> = line.split(' ').collect();
            if words[0] == "walk" {
                rooms = Rooms::of(seed);
                step = 0;
                continue;
            }
            step += 1;
            let now = PictureNow {
                view: old::rect(words[3]),
                seconds: f64::from(step) * 0.0625,
                daylight: old::long(words[2]),
                is_powered: true,
                ..PictureNow::default()
            };
            let light = light_of(&now);
            let seen: Vec<Seen> = old::listed(words[4]).map(seen_of).collect();
            windows.seen = seen
                .iter()
                .map(|it| (it.house, it.window, it.is_lit, it.piece.clone()))
                .collect();
            rooms.follow(&houses.standing, light, now.seconds, now.view);
            let mut list = DrawList::default();
            list.begin(now);
            for (line, one) in houses.standing.iter().enumerate() {
                rooms.draw(
                    line as u32,
                    &one.house,
                    light,
                    &windows,
                    &pictures,
                    &mut list,
                );
            }
            let mut mine: Vec<String> = list
                .drawn()
                .iter()
                .map(|drawn| match drawn.what {
                    Shape::Part { picture, part, on } => {
                        shown_as(&pictures.name_of(picture), part, on.position)
                    }
                    _ => panic!("a room shows a part of a picture"),
                })
                .collect();
            let mut theirs: Vec<String> = seen
                .iter()
                .filter(|it| it.is_shown)
                .filter_map(|it| {
                    let piece = it.piece.as_ref()?;
                    let whole = event_pictures::native_size(&houses.sizes, piece.picture());
                    let part = if piece.part().has_area() {
                        piece.part()
                    } else {
                        Rect::at(Vec2::ZERO, whole)
                    };
                    Some(shown_as(piece.picture(), part, it.corner + piece.corner()))
                })
                .collect();
            mine.sort();
            theirs.sort();
            assert_eq!(theirs, mine, "{seed}, step {step}");
            shown += mine.len();
        }
        assert!(shown > 100, "{seed}: only {shown} windows moved");
    }
}
