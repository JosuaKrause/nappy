//! The city's houses as the day, the run and a picture have them, on a city laid by hand.

use crate::Houses;
use crate::a_city::{ACity, AllPictures, BLOCK, DealtWindows, HOME, houses_on, no_sizes};
use crate::house::Condition;
use crate::houses::light_of;
use crate::roof_units::TILE;
use base::hash::hash_text;
use base::{BlockPurpose, Cell, CellRect, OrderedMap, Rect, RunTrace, StreetId, Vec2, whole};
use facts::map::city_map::PowerStation;
use facts::{BlockPlan, CityMap, CityNow, PosterCell, PosterState, RunState, Today};
use paint::{DrawList, Drawn, FakeShades, Layer, PictureNow, Shape};
use ports::{FrontOrder, Fronts, HungNow, Pasting, SolidShape, SolidThings};
use rows::wall_fall::Wall;
use rows::{WallFall, city_kit};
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
        | Shape::Faded { .. }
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
    // Exactly as far as asked is near enough.
    let far = at.y() - front.wall.end().y();
    assert!(houses.front_behind(at, far).is_some());
    assert!(houses.front_behind(at, far - 0.5).is_none());
    // The wall is as high as its floors, two rows of 32 px each.
    assert_eq!(front.wall.size.y(), f64::from(front.floors) * 64.0);
    let lot = map.grid().rect_of(map.building_lots()[1]);
    assert_eq!(
        (front.wall.position.x(), front.wall.size.x()),
        (lot.position.x(), lot.size.x())
    );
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
    )
    .expect("a city");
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
    let mut houses = Houses::put_up(&map, &map, Rc::new(no_sizes()), &mut windows).expect("a city");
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

/// One wide front on the street with so many windows that shares of them can be told.
fn a_long_front() -> CityMap {
    let mut city = ACity::new(7);
    let size = city.block(BLOCK).size;
    city.lot(BLOCK, (0, 0), (size.x, size.y));
    city.map()
}

/// The light goes on in twelve steps a day, from the share of the windows lit at dawn to the share lit at dusk, the old
/// game's 12 and 62 in a hundred (`Building.LIT_BY_DAY`, `LIT_AT_DUSK`): each step lays the fronts in view anew.
#[test]
fn the_light_goes_on_in_twelve_even_steps() {
    let share = |daylight| {
        light_of(&PictureNow {
            daylight,
            ..PictureNow::default()
        })
        .share
    };
    let mut steps: Vec<f64> = (0..=1200)
        .map(|left| share(f64::from(left) / 1200.0))
        .collect();
    steps.dedup();
    assert_eq!(steps.len(), 13, "{steps:?}");
    assert_eq!((steps[0], steps[12]), (0.62, 0.12));
    let each = steps.windows(2).map(|pair| pair[0] - pair[1]);
    assert!(each.clone().all(|step| (step - 0.5 / 12.0).abs() < 1.0e-12));
}

/// About one window in eight is lit at full day and three in five at dusk, the light going on in steps.
#[test]
fn more_windows_are_lit_as_the_day_goes_and_in_steps() {
    let at = |daylight| {
        light_of(&PictureNow {
            daylight,
            ..PictureNow::default()
        })
    };
    assert_eq!(at(0.93), at(0.95));
    assert_ne!(at(0.9), at(0.95));
    assert!(at(1.0).share < at(0.5).share && at(0.5).share < at(0.0).share);
    let (mut windows, mut day, mut dusk) = (0, 0, 0);
    for seed in 0..12 {
        let mut city = ACity::new(seed);
        let size = city.block(BLOCK).size;
        city.lot(BLOCK, (0, 0), (size.x, size.y));
        let houses = houses_on(&city.map());
        let house = &houses.standing[0].house;
        day += house.lit_at(at(1.0).share);
        dusk += house.lit_at(at(0.0).share);
        windows += house.lit_at(1.0);
    }
    let [day, dusk] = [day, dusk].map(|lit| lit as f64 / windows as f64);
    assert!((0.08..0.16).contains(&day), "{day}");
    assert!((0.55..0.69).contains(&dusk), "{dusk}");
}

#[test]
fn a_roof_furnished_anew_is_drawn_anew() {
    let map = a_long_front();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let before = drawn_by(&mut houses, PictureNow::default(), &pictures).len();
    let lot = map.building_lots()[0];
    houses.furnish_a_roof(lot, &[]).expect("an empty list");
    let after = drawn_by(&mut houses, PictureNow::default(), &pictures).len();
    assert!(after < before, "{after} {before}");
    assert!(houses.furnish_a_roof(lot.grow(1), &[]).is_err());
}

#[test]
fn a_scenes_listed_condition_is_its_houses_whatever_its_block_has_come_to() {
    for (word, block, condition) in [
        ("boarded", BlockPurpose::Commercial, Condition::Boarded),
        ("burnt", BlockPurpose::Residential, Condition::Burnt),
        ("lived_in", BlockPurpose::BurntOut, Condition::LivedIn),
    ] {
        let mut city = ACity::new(7);
        city.is_a(BLOCK, block);
        let lot = city.lot(BLOCK, (0, 0), (6, 6));
        // The burnt house of `scene-recipes/task-08-burnt-shell.json`, under each word of a condition.
        let listed = format!(
            r#"{{"district": "residential", "variant": 2595083162, "height": 6, "condition": "{word}"}}"#
        );
        city.show_alone(lot.grow(2), lot, &listed);
        let map = city.map();
        let mut houses = houses_on(&map);
        houses.begin_the_day(&map, &run_on_day(&map, 1), 1);
        assert_eq!(
            houses.standing[0].house.today.condition, condition,
            "{word}"
        );
    }
}

/// A later day is drawn as it is, and a block shown anew changes its own houses alone.
#[test]
fn a_new_day_is_drawn_and_a_block_shown_anew_is_its_own() {
    let map = a_street();
    let mut houses = houses_on(&map);
    let pictures = AllPictures::default();
    let names_on = |houses: &mut Houses| {
        let drawn = drawn_by(houses, PictureNow::default(), &pictures);
        names(&drawn, &pictures)
    };
    houses.begin_the_day(&map, &run_on_day(&map, 1), 1);
    let first = names_on(&mut houses);
    let run = run_on_day(&map, 14);
    houses.begin_the_day(&map, &run_on_day(&map, 4), 14);
    assert_ne!(names_on(&mut houses), first, "windows are broken by then");
    let order = [FrontOrder::PresentBlock(BLOCK)];
    houses.carry_out(&order, &map, &run, &mut RunTrace::new());
    let boarded: Vec<bool> = houses
        .standing
        .iter()
        .map(|one| one.house.today.condition == Condition::Boarded)
        .collect();
    assert_eq!(boarded[..2], [true, false]);
}

/// The neighbor's window is the one nearest her door, the western of two as near.
#[test]
fn the_neighbors_window_is_the_nearest_to_her_door() {
    let mut city = ACity::new(7);
    let notch = city.facts.home_rect;
    let corner = city.block(HOME).position;
    city.lot(HOME, (1, 0), (8, notch.position.y - corner.y));
    let map = city.map();
    let mut houses = houses_on(&map);
    let mut trace = RunTrace::new();
    let order = [FrontOrder::BoardNeighborWindow];
    houses.carry_out(&order, &map, &RunState::new(), &mut trace);
    assert_eq!(houses.standing[0].house.today.neighbor_window, Some(1));
    // With her door in the house's western bay, that bay's window is the nearest.
    let mut city = ACity::new(7);
    let off = notch.position - corner;
    city.lot(HOME, (off.x, 0), (8, off.y));
    let map = city.map();
    let mut houses = houses_on(&map);
    houses.carry_out(&order, &map, &RunState::new(), &mut trace);
    assert_eq!(houses.standing[0].house.today.neighbor_window, Some(0));
}

/// A house is solid where its body is and no farther, on each of its four sides.
#[test]
fn a_house_is_solid_as_far_as_its_body_on_every_side() {
    let map = a_street();
    let houses = houses_on(&map);
    let (shape, at) = houses.standing[1].house.body();
    let half = shape.rect_half_extents();
    let met = |from: Vec2| {
        let mut out = Vec::new();
        houses.solid_within(Rect::at(from, Vec2::new(1.0, 1.0)), &mut out);
        !out.is_empty()
    };
    // The body is the whole lot but a strip of its north edge.
    let lot = map.grid().rect_of(map.building_lots()[1]);
    assert_eq!(at.x(), lot.center().x());
    assert_eq!(half.x(), lot.size.x() * 0.5);
    let (west, east) = (at.x() - half.x(), at.x() + half.x());
    let (north, south) = (at.y() - half.y(), at.y() + half.y());
    assert!(met(Vec2::new(west - 0.5, at.y())) && !met(Vec2::new(west - 1.5, at.y())));
    assert!(met(Vec2::new(east - 0.5, at.y())) && !met(Vec2::new(east + 0.5, at.y())));
    assert!(met(Vec2::new(at.x(), north - 0.5)) && !met(Vec2::new(at.x(), north - 1.5)));
    assert!(met(Vec2::new(at.x(), south - 0.5)) && !met(Vec2::new(at.x(), south + 0.5)));
}

/// What moves in a house's windows is drawn over that house, also where another house stands before it on the list, and
/// goes on while a side wall of that house lies in the street.
#[test]
fn what_moves_in_a_house_is_drawn_on_that_house() {
    let map = a_street();
    let mut windows = DealtWindows {
        moves: vec![(Cell::new(1, 1), rows::room_moves::Kind::Pot)],
        is_seen_moving: true,
        ..DealtWindows::default()
    };
    let mut houses = Houses::put_up(&map, &map, Rc::new(no_sizes()), &mut windows).expect("a city");
    let lot = map.grid().rect_of(map.building_lots()[1]);
    let pictures = AllPictures::default();
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: lot,
        daylight: 1.0,
        is_powered: true,
        ..PictureNow::default()
    });
    let feet_of_movers = |houses: &mut Houses, list: &mut DrawList| {
        list.begin(list.now());
        houses.draw(&windows, &FakeShades::default(), &pictures, list);
        list.drawn()
            .iter()
            .filter(|drawn| {
                matches!(drawn.what, Shape::Part { picture, .. } if pictures.name_of(picture) == "a_mover")
            })
            .map(|drawn| drawn.feet)
            .collect::<Vec<f64>>()
    };
    assert_eq!(feet_of_movers(&mut houses, &mut list), [lot.end().y()]);
    let house = &houses.standing[1].house;
    let fall = WallFall::new(house.lot, Wall::West, lot.position, house.floors(), 0);
    let order = [FrontOrder::LoseAWall(fall)];
    houses.carry_out(&order, &map, &RunState::new(), &mut RunTrace::new());
    assert_eq!(feet_of_movers(&mut houses, &mut list), [lot.end().y()]);
}

/// A front is told from the sidewalk before it: it faces down the screen, has the house's floors, is gone into at its
/// ways in alone, and is pasted on only where a sidewalk lies before it.
#[test]
fn a_front_tells_where_it_is_and_where_one_goes_in() {
    let mut city = ACity::new(7);
    let deep = city.block(BLOCK).size.y;
    let lot = city.lot(BLOCK, (0, 0), (10, deep));
    city.lay(
        CellRect::new(lot.position.x, lot.end().y, 4, 1),
        base::TileType::Road,
    );
    let map = city.map();
    let houses = houses_on(&map);
    let ground = map.grid().rect_of(lot);
    let before = Vec2::new(ground.center().x(), ground.end().y() + 8.0);
    let front = houses.front_behind(before, 48.0).expect("a front");
    assert_eq!(
        (front.side, front.floors),
        (Cell::DOWN, houses.standing[0].house.floors() as u32)
    );
    let ways: Vec<i32> = houses.standing[0]
        .house
        .ways_in()
        .iter()
        .map(|x| map.grid().tile_at(Vec2::new(*x, before.y())).x)
        .collect();
    for x in lot.position.x..lot.end().x {
        let tile = Cell::new(x, lot.end().y);
        assert_eq!(houses.front_at(tile).is_some(), ways.contains(&x), "{x}");
    }
    let places = houses.walls_to_paste_on().remove(0).places;
    assert!(!places.is_empty());
    for place in places {
        assert_eq!(place.tile.y, lot.end().y);
        assert!(
            place.tile.x >= lot.position.x + 4,
            "a road lies there: {:?}",
            place.tile
        );
    }
}

#[test]
fn a_fire_finds_no_front_on_the_power_station() {
    let mut city = ACity::new(7);
    let blocks = CellRect::new(1, 1, 2, 1);
    let mass = city.lattice.blocks_rect(blocks);
    city.lay(mass, base::TileType::Building);
    city.is_a(BLOCK, BlockPurpose::BigBuilding);
    let door = CellRect::new(mass.end().x - 8, mass.end().y, 2, 1);
    city.facts.building_lots.push(mass);
    city.facts.power_station = Some(PowerStation {
        blocks,
        door_street: base::StreetId {
            junction: Cell::ZERO,
            runs_up: false,
        },
        door,
    });
    let map = city.map();
    let houses = houses_on(&map);
    let ground = map.grid().rect_of(mass);
    let before = Vec2::new(ground.center().x(), ground.end().y() + 8.0);
    assert!(houses.front_behind(before, 48.0).is_none());
}

// ------------------------------------------------------------------------------------------------------- the walls that fall

/// The street right south of a block, and the one right east of it.
fn street_by(map: &CityMap, block: CellRect, is_across: bool) -> StreetId {
    let beside = |tiles: CellRect| {
        if is_across {
            tiles.position == Cell::new(block.position.x, block.end().y)
        } else {
            tiles.position == Cell::new(block.end().x, block.position.y)
        }
    };
    let mut streets = map.street_segments().into_iter();
    let found =
        streets.find(|segment| segment.is_horizontal() == is_across && beside(segment.tile_rect()));
    found.expect("a street on that side").key()
}

/// The walls that can fall into a street, as the houses of this map say.
fn falls_into(map: &CityMap, houses: &Houses, key: StreetId) -> Vec<WallFall> {
    let today = Today::new(map);
    let falls = houses.falls(CityNow { map, today: &today });
    falls.on(key, 0)
}

/// A city with blocks wide and deep enough for two houses that each can lose their front.
fn a_wide_city(seed: i64) -> ACity {
    let mut asked = OrderedMap::new();
    asked.insert("block".to_owned(), "24x24".to_owned());
    ACity::sized(seed, &asked)
}

/// Two houses of flats side by side on the south edge of one block, and the lot of each.
fn two_above_a_street(seed: i64, purpose: BlockPurpose) -> (CityMap, [CellRect; 2]) {
    let mut city = a_wide_city(seed);
    city.is_a(BLOCK, purpose);
    let size = city.block(BLOCK).size;
    let wide = size.x / 2;
    assert!(wide >= 10, "each has a pier and a bay for a door");
    let west = city.lot(BLOCK, (0, size.y - 12), (wide, 12));
    let east = city.lot(BLOCK, (wide, size.y - 12), (wide, 12));
    (city.map(), [west, east])
}

#[test]
fn each_street_across_has_one_house_above_it_dealt_so_that_its_front_can_fall() {
    let block = |map: &CityMap| map.lattice().block_rect(BLOCK);
    let mut picked = [0, 0];
    for seed in 0..40 {
        let (map, lots) = two_above_a_street(seed, BlockPurpose::Residential);
        let houses = houses_on(&map);
        let key = street_by(&map, block(&map), true);
        let fronts: Vec<CellRect> = falls_into(&map, &houses, key)
            .iter()
            .filter(|fall| fall.side() == Wall::South)
            .map(WallFall::lot_of_the_house)
            .collect();
        assert_eq!(fronts.len(), 1, "{seed}");
        let which = lots.iter().position(|lot| *lot == fronts[0]);
        picked[which.expect("one of the two")] += 1;
        // The same every morning.
        let again = falls_into(&map, &houses_on(&map), key);
        assert_eq!(again, falls_into(&map, &houses, key));
    }
    assert!(picked[0] > 5 && picked[1] > 5, "{picked:?}");
}

/// The lots of the houses whose fronts can fall into the street right south of this block, and where their heaps lie.
fn fronts_south_of(map: &CityMap, houses: &Houses, block: Cell) -> Vec<(CellRect, f64)> {
    let key = street_by(map, map.lattice().block_rect(block), true);
    falls_into(map, houses, key)
        .iter()
        .filter(|fall| fall.side() == Wall::South)
        .map(|fall| (fall.lot_of_the_house(), fall.middle().x()))
        .collect()
}

/// Every street across is dealt for itself: one with houses on the same line as another's picks among its own.
#[test]
fn each_street_picks_among_the_houses_above_it_by_a_roll_of_its_own() {
    let blocks = [BLOCK, Cell::new(2, 1), Cell::new(4, 1)];
    let (mut alike, mut apart) = (0, 0);
    for seed in 0..40 {
        let mut city = a_wide_city(seed);
        let size = city.block(BLOCK).size;
        let lots = blocks.map(|block| {
            city.is_a(block, BlockPurpose::Residential);
            [0, size.x / 2].map(|west| city.lot(block, (west, size.y - 12), (size.x / 2, 12)))
        });
        let map = city.map();
        let houses = houses_on(&map);
        let picks: Vec<usize> = blocks
            .into_iter()
            .zip(lots)
            .map(|(block, own)| {
                let found = fronts_south_of(&map, &houses, block);
                assert_eq!(found.len(), 1, "{seed} {block:?}");
                let lot = found[0].0;
                own.iter().position(|one| *one == lot).expect("its own")
            })
            .collect();
        alike += usize::from(picks[0] == picks[1]);
        apart += usize::from(picks[0] != picks[1]);
    }
    assert!(alike > 5 && apart > 5, "{alike} {apart}");
}

/// The roll is the old game's, by the city's number and the street's three: the same street of the same city picks the
/// same pier in both games. Twelve tiles of front offer the piers of bays 2, 3 and 4.
#[test]
fn the_pier_is_picked_by_the_citys_number_and_the_streets() {
    for seed in 0..12 {
        let mut city = a_wide_city(seed);
        city.is_a(BLOCK, BlockPurpose::Residential);
        let size = city.block(BLOCK).size;
        let lot = city.lot(BLOCK, (0, size.y - 12), (12, 12));
        let map = city.map();
        let key = street_by(&map, map.lattice().block_rect(BLOCK), true);
        let text = format!("fall:{seed}:({}, {}, 0)", key.junction.x, key.junction.y);
        let pier = 2 + whole::posmod(hash_text(&text), 3);
        let found = fronts_south_of(&map, &houses_on(&map), BLOCK);
        let west = map.grid().rect_of(lot).position.x();
        assert_eq!(found, [(lot, west + 64.0 * pier as f64)], "{seed}");
    }
}

#[test]
fn a_house_of_shops_is_never_dealt_so_and_a_street_with_nothing_else_above_it_has_no_front() {
    let (map, _) = two_above_a_street(7, BlockPurpose::Commercial);
    let houses = houses_on(&map);
    let key = street_by(&map, map.lattice().block_rect(BLOCK), true);
    let found = falls_into(&map, &houses, key);
    assert!(found.iter().all(|fall| fall.side() != Wall::South));
}

/// A house stands on each side of a street, and each offers the wall toward it.
#[test]
fn a_street_is_offered_the_walls_of_the_houses_that_line_it() {
    let mut city = a_wide_city(7);
    let below = Cell::new(1, 2);
    let beside = Cell::new(2, 1);
    for block in [BLOCK, below, beside] {
        city.is_a(block, BlockPurpose::Residential);
    }
    let size = city.block(BLOCK).size;
    let north = city.lot(BLOCK, (size.x - 12, size.y - 16), (12, 16));
    let south = city.lot(below, (size.x - 12, 0), (12, 16));
    let east = city.lot(beside, (0, size.y - 16), (12, 16));
    let map = city.map();
    let mut houses = houses_on(&map);
    // Nothing on a roof stands in a gap.
    for lot in [north, south, east] {
        houses.furnish_a_roof(lot, &[]).expect("an empty roof");
    }
    let lot = map.lattice().block_rect(BLOCK);
    let sides = |key| {
        let mut found: Vec<(Wall, CellRect)> = falls_into(&map, &houses, key)
            .iter()
            .map(|fall| (fall.side(), fall.lot_of_the_house()))
            .collect();
        found.dedup();
        found
    };
    let across = sides(street_by(&map, lot, true));
    assert_eq!(across, [(Wall::North, south), (Wall::South, north)]);
    let up = sides(street_by(&map, lot, false));
    assert_eq!(up, [(Wall::West, east), (Wall::East, north)]);
}

#[test]
fn a_street_the_city_does_not_have_is_offered_nothing() {
    let (map, _) = two_above_a_street(7, BlockPurpose::Residential);
    let key = street_by(&map, map.lattice().block_rect(BLOCK), true);
    let mut city = a_wide_city(7);
    let below = Cell::new(1, 2);
    city.is_a(BLOCK, BlockPurpose::Residential);
    city.is_a(below, BlockPurpose::Residential);
    let size = city.block(BLOCK).size;
    let north = city.lot(BLOCK, (0, size.y - 12), (size.x / 2, 12));
    let south = city.lot(below, (0, 0), (size.x / 2, 12));
    city.facts.absent_streets.insert(key);
    let map = city.map();
    let mut houses = houses_on(&map);
    for lot in [north, south] {
        houses.furnish_a_roof(lot, &[]).expect("an empty roof");
    }
    assert!(falls_into(&map, &houses, key).is_empty());
}

#[test]
fn a_dawn_stands_every_house_whole_and_then_without_the_walls_that_fell() {
    let (map, lots) = two_above_a_street(3, BlockPurpose::Residential);
    let mut houses = houses_on(&map);
    let run = RunState::new();
    let pictures = AllPictures::default();
    let key = street_by(&map, map.lattice().block_rect(BLOCK), true);
    let found = falls_into(&map, &houses, key);
    let front = *found
        .iter()
        .find(|fall| fall.side() == Wall::South)
        .expect("one was dealt");
    let left = |houses: &mut Houses| {
        let drawn = drawn_by(houses, PictureNow::default(), &pictures);
        let lot = map.grid().rect_of(front.lot_of_the_house());
        let mut inside = 0;
        for one in drawn {
            if let Shape::Picture { picture, on, .. } = one.what
                && pictures.name_of(picture).contains("house-falls")
            {
                assert!(on.center().x() > lot.position.x() && on.center().x() < lot.end().x());
                inside += 1;
            }
        }
        inside
    };
    assert_eq!(left(&mut houses), 0);
    let tell = |houses: &mut Houses, order| {
        houses.carry_out(&[order], &map, &run, &mut RunTrace::new());
    };
    tell(&mut houses, FrontOrder::LoseAWall(front));
    assert!(left(&mut houses) > 2);
    tell(&mut houses, FrontOrder::StandWhole);
    assert_eq!(left(&mut houses), 0);
    // A wall of a house that stands on no lot of the city changes nothing.
    let nowhere = WallFall::new(CellRect::new(0, 0, 1, 1), Wall::West, Vec2::ZERO, 3, 0);
    tell(&mut houses, FrontOrder::LoseAWall(nowhere));
    assert_eq!(left(&mut houses), 0);
    assert!(lots.contains(&front.lot_of_the_house()));
}

/// Two walls lie in the streets after one dawn, of two houses of different sizes: both are open, the house as large as
/// the first stands whole, and all three are as solid and as open to her as before, since a fall takes neither a body nor
/// a way in, and their fronts are found and pasted on as before. The next dawn stands both whole.
#[test]
fn two_walls_fallen_on_one_day_open_their_two_houses_and_leave_every_body_and_way_in() {
    let mut city = a_wide_city(7);
    let apart = Cell::new(2, 1);
    for block in [BLOCK, apart] {
        city.is_a(block, BlockPurpose::Residential);
    }
    let size = city.block(BLOCK).size;
    let lots = [
        city.lot(BLOCK, (0, size.y - 12), (12, 12)),
        city.lot(BLOCK, (12, size.y - 12), (12, 12)),
        city.lot(apart, (0, size.y - 16), (10, 16)),
    ];
    let map = city.map();
    let mut houses = houses_on(&map);
    let of_line = |houses: &Houses, line: usize, side, middle| {
        let house = &houses.standing[line].house;
        WallFall::new(house.lot, side, middle, house.floors(), 0)
    };
    let grounds = lots.map(|lot| map.grid().rect_of(lot));
    let beside_the_first = Vec2::new(grounds[0].position.x() - 64.0, grounds[0].end().y() - 60.0);
    let behind_the_third = Vec2::new(grounds[2].center().x(), grounds[2].position.y() - 64.0);
    let orders = [
        FrontOrder::StandWhole,
        FrontOrder::LoseAWall(of_line(&houses, 0, Wall::West, beside_the_first)),
        FrontOrder::LoseAWall(of_line(&houses, 2, Wall::North, behind_the_third)),
    ];
    let solids = |houses: &Houses| {
        let mut found = Vec::new();
        houses.solid_within(Rect::new(-1e5, -1e5, 2e5, 2e5), &mut found);
        found
    };
    let fronts = |houses: &Houses| {
        let found = grounds.map(|ground| {
            let before = Vec2::new(ground.center().x(), ground.end().y() + 8.0);
            houses.front_behind(before, 48.0).expect("a front")
        });
        (found, houses.walls_to_paste_on())
    };
    let (solid, ways_in, told) = (solids(&houses), houses.doorways(), fronts(&houses));
    for ground in grounds {
        let is_its = |door: &Rect| {
            door.position.y() == ground.end().y()
                && door.center().x() > ground.position.x()
                && door.center().x() < ground.end().x()
        };
        assert!(ways_in.iter().any(is_its), "a way into each");
    }
    houses.carry_out(&orders, &map, &RunState::new(), &mut RunTrace::new());
    let pictures = AllPictures::default();
    let left_of = |houses: &mut Houses| -> Vec<Rect> {
        drawn_by(houses, PictureNow::default(), &pictures)
            .iter()
            .filter_map(|drawn| match drawn.what {
                Shape::Picture { picture, on, .. } => pictures
                    .name_of(picture)
                    .contains("house-falls")
                    .then_some(on),
                _ => None,
            })
            .collect()
    };
    let left = left_of(&mut houses);
    let on_each = grounds.map(|ground| {
        let is_on = |on: &&Rect| {
            on.center().x() > ground.position.x() && on.center().x() < ground.end().x()
        };
        left.iter().filter(is_on).count()
    });
    // The bricks and what lies over them, of each of the two.
    assert_eq!((left.len(), on_each), (4, [2, 0, 2]));
    assert_eq!(solids(&houses), solid);
    assert_eq!(houses.doorways(), ways_in);
    assert_eq!(fronts(&houses), told);
    houses.carry_out(&orders[..1], &map, &RunState::new(), &mut RunTrace::new());
    assert!(left_of(&mut houses).is_empty());
}
