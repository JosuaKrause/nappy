//! The city's houses as the day, the run and a picture have them, on a city laid by hand.

use crate::Houses;
use crate::a_city::{ACity, AllPictures, BLOCK, DealtWindows, HOME, houses_on, no_sizes};
use crate::roof_units::TILE;
use base::{BlockPurpose, Cell, CellRect, Rect, RunTrace, Vec2};
use facts::{BlockPlan, CityMap, PosterCell, PosterState, RunState};
use paint::{DrawList, Drawn, FakeShades, Layer, PictureNow, Shape};
use ports::{FrontOrder, Fronts, HungNow, Pasting, SolidShape, SolidThings};
use rows::city_kit;
use std::rc::Rc;

/// A front on the street in a block that is boarded up from day 5 on, one beside it, and her own house with its yards.
fn a_street() -> CityMap {
    let mut city = ACity::new(7);
    let beside = Cell::new(2, 1);
    let arc = BlockPlan::of(BlockPurpose::Residential).then(
        BlockPurpose::BoardedUp,
        5,
        base::BlockCause::Scheduled,
    );
    city.facts.block_plans.insert(BLOCK, arc);
    city.is_a(beside, BlockPurpose::Residential);
    city.is_a(HOME, BlockPurpose::Residential);
    let deep = city.block(BLOCK).size.y;
    city.lot(BLOCK, (0, 0), (10, deep));
    city.lot(beside, (0, 0), (10, deep));
    let notch = city.facts.home_rect;
    let corner = city.block(HOME).position;
    city.lot(HOME, (0, 0), (10, notch.position.y - corner.y));
    let west = CellRect::new(notch.position.x - 2, notch.position.y, 2, 1);
    let east = CellRect::new(notch.end().x, notch.position.y, 2, 1);
    city.facts.front_yards = vec![west, east];
    city.map()
}

fn run_on_day(map: &CityMap, day: i64) -> RunState {
    let mut run = RunState::new();
    let arcs = run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(map.plans_by_block(), day, &mut RunTrace::new());
    run
}

/// The place on the sidewalk right before the middle of this lot.
fn before(map: &CityMap, line: usize) -> Vec2 {
    let ground = map.grid().rect_of(map.building_lots()[line]);
    Vec2::new(ground.center().x() + 4.0, ground.end().y() + 10.0)
}

fn drawn_by(houses: &mut Houses, now: PictureNow, pictures: &AllPictures) -> Vec<Drawn> {
    let mut list = DrawList::default();
    list.begin(now);
    let shades = FakeShades::default();
    houses.draw(&DealtWindows::default(), &shades, pictures, &mut list);
    list.drawn().to_vec()
}

fn names(drawn: &[Drawn], pictures: &AllPictures) -> Vec<String> {
    let picture = |one: &Drawn| match one.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
            Some(pictures.name_of(picture))
        }
        Shape::Tiled { .. }
        | Shape::Filled(_)
        | Shape::Outline(_)
        | Shape::Line(..)
        | Shape::Slanted { .. }
        | Shape::Harbor { .. }
        | Shape::Text { .. } => None,
    };
    drawn.iter().filter_map(picture).collect()
}

fn is_burnt(houses: &Houses, line: u32) -> bool {
    let walls = houses.walls_to_paste_on();
    let wall = walls.iter().find(|wall| wall.house == line);
    wall.expect("a front on the street").is_burnt
}

#[test]
fn a_block_that_is_boarded_up_boards_its_houses_and_no_others() {
    let map = a_street();
    let pictures = AllPictures::default();
    let mut houses = houses_on(&map);
    let boards = |houses: &mut Houses| {
        let drawn = drawn_by(houses, PictureNow::default(), &pictures);
        let west = map.grid().rect_of(map.building_lots()[0]);
        let on_the_west: Vec<Drawn> = drawn
            .into_iter()
            .filter(|one| match one.what {
                Shape::Picture { on, .. } | Shape::Part { on, .. } => west.encloses(on),
                _ => false,
            })
            .collect();
        let names = names(&on_the_west, &pictures);
        names.iter().filter(|name| name.contains("board")).count()
    };
    houses.begin_the_day(&map, &run_on_day(&map, 4), 4);
    assert_eq!(boards(&mut houses), 0);
    houses.begin_the_day(&map, &run_on_day(&map, 5), 5);
    assert!(boards(&mut houses) > 0);
}

#[test]
fn the_front_behind_a_fires_scar_is_burnt_whatever_its_block_is() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let mut run = run_on_day(&map, 5);
    run.add_scar(rows::event_catalogue::BURNT_SHELL_ID, before(&map, 0));
    houses.begin_the_day(&map, &run, 5);
    assert!(is_burnt(&houses, 0) && !is_burnt(&houses, 1));
    // A block shown anew in the middle of a day leaves the burnt house burnt.
    let order = [FrontOrder::PresentBlock(BLOCK)];
    houses.carry_out(&order, &map, &run, &mut RunTrace::new());
    assert!(is_burnt(&houses, 0));
    // A day begun again without the scar has its front whole.
    houses.begin_the_day(&map, &run_on_day(&map, 5), 5);
    assert!(!is_burnt(&houses, 0));
}

#[test]
fn a_scar_made_during_the_day_burns_its_front_on_the_order() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let mut run = run_on_day(&map, 2);
    houses.begin_the_day(&map, &run, 2);
    run.add_scar(rows::event_catalogue::BURNT_SHELL_ID, before(&map, 1));
    assert!(!is_burnt(&houses, 1));
    let order = [FrontOrder::ShowTheBurnt];
    houses.carry_out(&order, &map, &run, &mut RunTrace::new());
    assert!(is_burnt(&houses, 1));
}

#[test]
fn the_neighbors_window_is_boarded_once() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let run = run_on_day(&map, 11);
    let mut trace = RunTrace::new();
    let order = [FrontOrder::BoardNeighborWindow; 2];
    houses.carry_out(&order, &map, &run, &mut trace);
    let told = trace.take();
    assert_eq!(told.len(), 1);
    assert_eq!(told[0].kind, "contact");
    // Her door stands over the notch, four tiles along, on the bays two and three; the first of two as near is taken.
    let words = "the neighbor's window is boarded at column 2, row 2 (the top floor)";
    assert_eq!(told[0].text, words);
    let pictures = AllPictures::default();
    let drawn = drawn_by(&mut houses, PictureNow::default(), &pictures);
    let sealed = names(&drawn, &pictures)
        .iter()
        .filter(|name| name.contains("window_sealed"))
        .count();
    assert_eq!(sealed, 1);
}

#[test]
fn her_door_opens_shuts_and_stays_sealed() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let mut run = run_on_day(&map, 10);
    houses.begin_the_day(&map, &run, 10);
    let door_after = |houses: &mut Houses, order: Option<FrontOrder>, run: &RunState| {
        houses.carry_out(order.as_slice(), &map, run, &mut RunTrace::new());
        let drawn = drawn_by(houses, PictureNow::default(), &pictures);
        let last = names(&drawn, &pictures).pop().expect("her door");
        last.rsplit('/').next().expect("its own name").to_owned()
    };
    let open = Some(FrontOrder::HomeDoor { is_open: true });
    let shut = Some(FrontOrder::HomeDoor { is_open: false });
    assert_eq!(door_after(&mut houses, None, &run), "her_door_shut");
    assert_eq!(door_after(&mut houses, open, &run), "her_door_open");
    let sealed = Some(FrontOrder::SealHomeDoor);
    assert_eq!(door_after(&mut houses, sealed, &run), "her_door_sealed");
    assert_eq!(door_after(&mut houses, open, &run), "her_door_sealed_open");
    assert_eq!(door_after(&mut houses, shut, &run), "her_door_sealed");
    // A day begun again gives the seal back; one after the raid has it.
    houses.begin_the_day(&map, &run, 10);
    assert_eq!(door_after(&mut houses, None, &run), "her_door_shut");
    run.add_scar("sealed_door", Vec2::ZERO);
    houses.begin_the_day(&map, &run, 11);
    assert_eq!(door_after(&mut houses, None, &run), "her_door_sealed");
}

#[test]
fn a_house_is_laid_again_only_when_something_of_it_changed() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let asked = |houses: &mut Houses, now: PictureNow| {
        pictures.asked.set(0);
        let drawn = drawn_by(houses, now, &pictures);
        (drawn, pictures.asked.get())
    };
    let day = PictureNow::default();
    let (first, laid_all) = asked(&mut houses, day);
    // Her door and the shadow of her yards are looked up in every picture.
    let (second, laid_none) = asked(&mut houses, day);
    assert_eq!(first, second);
    assert!(laid_none <= 2 && laid_all > 100, "{laid_none}, {laid_all}");
    // The same light with the clock on and less of the day left, but not by a step.
    let later = PictureNow {
        seconds: 1.0,
        daylight: 0.99,
        ..day
    };
    assert_eq!(asked(&mut houses, later).1, laid_none);
    let hung = HungNow {
        neighbor_was_taken: true,
        ..HungNow::default()
    };
    houses.hang(1, hung.clone());
    let (_, laid_one) = asked(&mut houses, day);
    assert!(laid_one > laid_none && laid_one < laid_all / 2);
    houses.hang(1, hung);
    assert_eq!(asked(&mut houses, day).1, laid_none);
    let dark = PictureNow {
        is_powered: false,
        ..day
    };
    assert_eq!(asked(&mut houses, dark).1, laid_all);
}

#[test]
fn a_house_out_of_view_is_neither_laid_nor_drawn() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let one = map.grid().rect_of(map.building_lots()[0]);
    let now = PictureNow {
        view: Rect::at(one.center(), Vec2::new(10.0, 10.0)),
        ..PictureNow::default()
    };
    let drawn = drawn_by(&mut houses, now, &pictures);
    let feet = one.end().y();
    assert!(!drawn.is_empty() && drawn.iter().all(|it| it.feet == feet));
    // What is round the view is laid ahead, no more at a time than is asked, and then the picture asks for nothing.
    let shades = FakeShades::default();
    let everywhere = PictureNow::default().view;
    let mut ahead = |most| houses.work_ahead(everywhere, most, &shades, &pictures);
    assert_eq!([ahead(1), ahead(9), ahead(9)], [1, 3, 0]);
}

#[test]
fn a_front_yard_is_her_garden_on_its_side_and_has_no_roof() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let names = names(
        &drawn_by(&mut houses, PictureNow::default(), &pictures),
        &pictures,
    );
    let gardens: Vec<&str> = names
        .iter()
        .filter_map(|name| name.strip_prefix("illustrated/house-fronts/her_garden_"))
        .collect();
    assert_eq!(gardens, ["west", "east"]);
    assert_eq!(houses.roofs().len(), 3);
    assert_eq!(houses.lots_in_the_light(), map.building_lots());
}

#[test]
fn a_houses_body_is_its_lot_less_a_little_of_its_north() {
    let map = a_street();
    let houses = houses_on(&map);
    let lot = map.grid().rect_of(map.building_lots()[0]);
    let solid_at = |at: Vec2| {
        let mut out = Vec::new();
        houses.solid_within(Rect::at(at, Vec2::new(1.0, 1.0)), &mut out);
        out
    };
    assert!(solid_at(lot.position + Vec2::new(20.0, 2.0)).is_empty());
    let met = solid_at(lot.position + Vec2::new(20.0, 8.0));
    assert_eq!(met.len(), 1);
    let half = Vec2::new(lot.size.x() * 0.5, (lot.size.y() - 6.0) * 0.5);
    assert_eq!(met[0].shape, SolidShape::Rectangle(half));
    assert_eq!(met[0].at.y() + half.y(), lot.end().y());
}

#[test]
fn a_front_is_found_from_the_sidewalk_before_it() {
    let map = a_street();
    let houses = houses_on(&map);
    let at = before(&map, 1);
    let front = houses.front_behind(at, 12.0).expect("the front before it");
    assert_eq!(front.house, 1);
    assert_eq!(
        front.wall.end().y(),
        map.grid().rect_of(map.building_lots()[1]).end().y()
    );
    assert!(houses.front_behind(at, 9.0).is_none());
    assert!(
        houses
            .front_behind(at + Vec2::new(0.0, TILE), 90.0)
            .is_none()
    );
    let way_in = houses.way_in_behind(at).expect("its door");
    assert_eq!(
        way_in,
        Vec2::new(front.door.x(), front.door.y() - TILE * 0.5)
    );
    let before_the_door = map.grid().tile_at(front.door + Vec2::new(0.0, 8.0));
    assert_eq!(houses.front_at(before_the_door), Some(front));
    assert_eq!(
        houses.parts(&front).foot,
        front.wall.position + Vec2::new(0.0, front.wall.size.y())
    );
}

#[test]
fn only_the_fronts_on_one_line_tell_where_they_are_gone_into() {
    let map = a_street();
    let houses = houses_on(&map);
    let foot = map.grid().rect_of(map.building_lots()[0]).end().y();
    let ways = houses.ways_in_along(foot + 1.0, 0.0);
    assert_eq!(ways.len(), 2);
    assert!(houses.ways_in_along(foot + 2.0, 0.0).is_empty());
    let doors = houses.doorways();
    assert!(doors.iter().any(|door| door.center().x() == ways[0]
        && door.position.y() == foot
        && door.size == Vec2::new(48.0, 24.0)));
}

#[test]
fn a_whole_sheet_keeps_the_middle_of_its_tile_free_and_a_torn_one_does_not() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let wall = houses.walls_to_paste_on().remove(0);
    let (first, second) = (wall.places[0], wall.places[1]);
    assert!(houses.sheet_ground().is_empty());
    let sheet = |tear| PosterCell {
        kind: 0,
        tear,
        under: PosterState::NONE,
        under_tear: 0,
        side: 1,
    };
    houses.hang(
        wall.house,
        HungNow {
            posters: vec![
                (first.column, sheet(PosterState::INTACT)),
                (second.column, sheet(PosterState::INTACT + 1)),
            ],
            ..HungNow::default()
        },
    );
    let ground = houses.sheet_ground();
    let tile = map.grid().rect_of(CellRect {
        position: first.tile,
        size: Cell::new(1, 1),
    });
    let strip = Rect::new(
        tile.center().x() - 1.0,
        tile.position.y(),
        2.0,
        tile.size.y(),
    );
    assert_eq!(ground, [strip]);
}

#[test]
fn nobody_pastes_on_her_block() {
    let map = a_street();
    let houses = houses_on(&map);
    let walls: Vec<u32> = houses
        .walls_to_paste_on()
        .iter()
        .map(|wall| wall.house)
        .collect();
    assert_eq!(walls, [0, 1]);
}

#[test]
fn a_roof_is_furnished_on_a_lot_that_has_a_house() {
    let map = a_street();
    let mut houses = Houses::put_up(
        &map,
        &map,
        Rc::new(no_sizes()),
        &mut DealtWindows::default(),
    );
    let nowhere = CellRect::new(0, 0, 1, 1);
    let refused = houses.furnish_a_roof(nowhere, &[]).expect_err("no house");
    assert!(refused[0].starts_with("roof_fixtures.lot"));
    let lot = map.building_lots()[1];
    let duct = [("DUCT_STRAIGHT".to_owned(), Cell::new(2, 1))];
    assert_eq!(
        houses.furnish_a_roof(lot, &duct),
        Err(vec![
            "roof_fixtures.kind: fixture is not available on this production roof"
        ])
    );
    let tank = [("WATER_TANK".to_owned(), Cell::new(2, 1))];
    houses
        .furnish_a_roof(lot, &tank)
        .expect("a tank stands there");
    assert_eq!(houses.roofs()[1].things.len(), 1);
}

#[test]
fn what_lies_on_the_ground_lies_under_what_stands() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let drawn = drawn_by(&mut houses, PictureNow::default(), &pictures);
    let shadow: Vec<&Drawn> = drawn
        .iter()
        .filter(|it| it.layer != Layer::Entities)
        .collect();
    assert_eq!(shadow.len(), 1);
    assert_eq!(shadow[0].layer, Layer::GroundMarks);
    // Her door stands on the line of her house's foot and is added after it.
    let her_house = map.grid().rect_of(map.building_lots()[2]).end().y();
    assert_eq!(drawn.last().map(|door| door.feet), Some(her_house));
}

/// Draws the street with these windows, `seconds` into the run.
fn drawn_with(
    houses: &mut Houses,
    windows: &DealtWindows,
    power: bool,
    seconds: f64,
) -> Vec<String> {
    let pictures = AllPictures::default();
    let mut list = DrawList::default();
    let now = PictureNow {
        is_powered: power,
        seconds,
        ..PictureNow::default()
    };
    list.begin(now);
    houses.draw(windows, &FakeShades::default(), &pictures, &mut list);
    names(list.drawn(), &pictures)
}

/// What moves behind a window is laid over it while its house has power, and her door goes dark with the city's.
#[test]
fn what_moves_is_drawn_over_its_window_and_all_goes_dark_with_the_city() {
    let map = a_street();
    let mut windows = DealtWindows {
        moves: vec![(Cell::new(1, 1), rows::room_moves::Kind::Pot)],
        is_seen_moving: true,
        ..DealtWindows::default()
    };
    let mut houses = Houses::put_up(&map, &map, Rc::new(no_sizes()), &mut windows);
    let movers = |names: &[String]| names.iter().filter(|name| *name == "a_mover").count();
    let lit = drawn_with(&mut houses, &windows, true, 0.0);
    assert!(movers(&lit) > 0);
    let door = |dark| city_kit::her_door(false, false, dark).picture().to_owned();
    assert!(lit.contains(&door(false)) && !lit.contains(&door(true)));
    let dark = drawn_with(&mut houses, &windows, false, 0.0);
    assert_eq!(movers(&dark), 0);
    assert!(dark.contains(&door(true)) && !dark.contains(&door(false)));
    assert_ne!(lit, dark);
    assert_eq!(drawn_with(&mut houses, &windows, true, 0.0), lit);
}

/// A dawn dresses the houses anew and moves none: what she walks into stays, and every lot has its body.
#[test]
fn a_dawn_replaces_no_body_and_leaves_no_lot_without_one() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let all = Rect::new(-1e5, -1e5, 2e5, 2e5);
    let solid = |houses: &Houses| {
        let mut found = Vec::new();
        houses.solid_within(all, &mut found);
        found
    };
    let before = solid(&houses);
    let lots = map.building_lots().len() + map.front_yard_lots().len();
    assert_eq!(before.len(), lots);
    houses.begin_the_day(&map, &run_on_day(&map, 5), 5);
    assert_eq!(solid(&houses), before);
}
