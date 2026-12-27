//! The rolls and the measures of one house that others rest on.

use super::{Condition, House, Light, Station, Whose, door_bay_from, escapes_from, window_at};
use crate::a_city::{DAY_LIGHT, DealtWindows, a_house, no_sizes, settled};
use crate::house::sheets::SheetPlace;
use crate::laid::Laid;
use crate::roof_units::TILE;
use base::{BlockPurpose, Cell, Random, Vec2};
use facts::{PosterCell, PosterState};
use ports::{HungNow, TagNow, WindowPlace};
use rows::city_kit::{self, BAY, Door, Escape, GraffitiSign, Ground, Trade, WindowLook};
use rows::poster_art::Kind as Kind_;
use rows::room_moves::Kind;

/// Eight tiles of front with three floors: four bays.
fn four_bays(district: BlockPurpose, variant: i64) -> House {
    a_house((8, 10), 3, district, variant)
}

/// Covers these columns up to so many rows of the wall; 6 are all of a wall of three floors.
fn cover(house: &mut House, rows_of: &[i64]) {
    house.covers.covered = rows_of.iter().map(|rows| *rows > 0).collect();
    house.covers.rows = rows_of.iter().map(|rows| (*rows, *rows)).collect();
}

fn dealt(mut house: House) -> House {
    house = settled(house, &mut DealtWindows::default());
    house
}

fn windows_of(house: &House) -> Vec<(i64, i64)> {
    house.drawn_windows().collect()
}

fn names(laid: &[Laid]) -> Vec<String> {
    let last = |one: &Laid| {
        one.part
            .picture()
            .rsplit('/')
            .next()
            .unwrap_or_default()
            .to_owned()
    };
    laid.iter().map(last).collect()
}

fn shown(house: &House) -> Vec<String> {
    names(&house.front(DAY_LIGHT).laid())
}

/// A house before a front leaves of it what stands over its roof: windows on the floors that show whole, and the ground
/// floor in the bays in the open alone.
#[test]
fn a_front_behind_houses_shows_what_each_of_them_leaves() {
    for variant in 0..20 {
        let mut house = four_bays(BlockPurpose::Residential, variant);
        cover(&mut house, &[2, 2, 4, 4, 0, 0, 0, 0]);
        let house = dealt(house);
        let on = |bay| {
            let floors = (0..3).filter(|level| house.has_a_window_at(*level, bay));
            floors.collect::<Vec<i64>>()
        };
        assert_eq!((on(0), on(1)), (vec![1, 2], vec![2]));
        let door = house.drawn_door_bay().expect("two bays are open");
        assert!(door == 2 || door == 3);
        assert!(house.escapes.iter().all(|escape| escape.bay >= 2));
        assert_eq!(house.front(DAY_LIGHT).from_floor, 0);
    }
}

/// Behind a house as high as itself only the ledge its roof ends on is left, and nowhere for a sheet.
#[test]
fn a_front_covered_to_its_head_has_nothing_on_it() {
    for variant in 0..20 {
        let mut house = four_bays(BlockPurpose::Residential, variant);
        cover(&mut house, &[6; 8]);
        let house = dealt(house);
        assert!(windows_of(&house).is_empty() && house.sheet_places().is_empty());
        assert!(house.drawn_door_bay().is_none() && house.ways_in().is_empty());
        let names = shown(&house);
        assert!(
            !names.is_empty() && names.iter().all(|name| name.starts_with("cornice")),
            "{names:?}"
        );
    }
}

/// With one bay in the open the door is in it, and a shop, whose two bays must both be open, gives way to it.
#[test]
fn what_a_front_has_stands_only_in_the_open() {
    for district in [BlockPurpose::Residential, BlockPurpose::Commercial] {
        for variant in 0..20 {
            let mut house = four_bays(district, variant);
            cover(&mut house, &[6, 6, 6, 6, 0, 0, 6, 6]);
            let house = dealt(house);
            assert_eq!(house.drawn_door_bay(), Some(2));
            assert_eq!(house.drawn_shops().count(), 0);
        }
    }
}

/// A wall at an alley is no front: no door, shop, window or sheet on its ground floor, and plain windows over it.
#[test]
fn a_bay_at_an_alley_has_nothing_on_its_ground_floor() {
    for district in [BlockPurpose::Residential, BlockPurpose::Commercial] {
        for variant in 0..20 {
            let mut house = four_bays(district, variant);
            house.covers.alley = vec![false, true, false, false, false, false, false, false];
            let mut windows = DealtWindows::default();
            let house = settled(house, &mut windows);
            assert_ne!(house.drawn_door_bay(), Some(0));
            assert!(house.drawn_shops().all(|first| first != 0));
            assert!(!house.has_a_window_at(0, 0) && house.has_a_window_at(1, 0));
            for (cell, place) in &windows.asked[0].1.windows {
                let is_plain = *place == WindowPlace::Plain;
                assert!(cell.x != 0 || is_plain || *place == WindowPlace::BehindALanding);
                assert!(cell.x == 0 || !is_plain);
            }
            // No sheet hangs west of where the plain bay ends.
            assert!(house.sheet_places().iter().all(|place| place.at.x() >= BAY));
        }
    }
}

/// A portico is one picture over two bays, so a house before one of them takes all of it, and the front has a door in
/// another bay instead.
#[test]
fn a_covered_portico_gives_way_to_a_door() {
    let public = || a_house((12, 10), 3, BlockPurpose::Civic, 3);
    let whole = dealt(public());
    assert!(whole.portico_is_drawn() && whole.drawn_door_bay().is_none());
    assert!(shown(&whole).iter().any(|name| name.starts_with("portico")));
    let mut house = public();
    cover(&mut house, &[0, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0]);
    let house = dealt(house);
    assert!(!house.portico_is_drawn() && house.stone.is_none());
    assert!(matches!(house.drawn_door_bay(), Some(bay) if bay != 2));
    assert!(!shown(&house).iter().any(|name| name.starts_with("portico")));
}

#[test]
fn a_fire_escape_hangs_on_houses_of_flats_and_never_on_her_block() {
    let (mut one, mut two, mut pots) = (0, 0, 0);
    for variant in 0..200 {
        let wide = || a_house((16, 10), 3, BlockPurpose::Residential, variant);
        let house = dealt(wide());
        one += usize::from(!house.escapes.is_empty());
        two += usize::from(house.escapes.len() == 2);
        let first = house.escapes.first();
        pots += usize::from(first.is_some_and(|it| it.pots[0] != it.pots[1]));
        for escape in &house.escapes {
            assert_eq!(
                escape.pots.len(),
                2,
                "a landing for each floor over the ground"
            );
        }
        assert!(
            dealt(wide().belonging_to(Whose::OnHerBlock))
                .escapes
                .is_empty()
        );
        let low = a_house((16, 6), 1, BlockPurpose::Residential, variant);
        assert!(dealt(low).escapes.is_empty());
    }
    assert!(
        (30..90).contains(&one) && two > 0 && pots > 0,
        "{one} {two} {pots}"
    );
}

/// What a house has comes from its place in the city, as every morning's load of a kept run finds it again.
#[test]
fn a_house_is_the_same_every_time_it_is_built() {
    let built = |variant| shown(&dealt(four_bays(BlockPurpose::Residential, variant)));
    assert!((0..12).all(|variant| built(variant) == built(variant)));
    assert!(
        (1..12)
            .filter(|variant| built(*variant) != built(0))
            .count()
            >= 8
    );
}

/// Shops stand side by side, each two bays wide, with goods dealt as from a bag: none twice before all five were met,
/// and no two neighbors alike.
#[test]
fn shops_beside_each_other_sell_different_goods() {
    let mut awnings = 0;
    for variant in 0..60 {
        let house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, variant));
        assert_eq!(house.shops.len(), 6);
        let goods: Vec<i64> = house.shops.iter().map(|shop| shop.goods).collect();
        let mut first_five = goods[..5].to_vec();
        first_five.sort_unstable();
        assert_eq!(first_five, [0, 1, 2, 3, 4]);
        assert!(goods.windows(2).all(|pair| pair[0] != pair[1]), "{goods:?}");
        awnings += house.shops.iter().filter(|shop| shop.has_an_awning).count();
        assert!(house.escapes.is_empty());
    }
    assert!((130..230).contains(&awnings), "{awnings} of 360");
}

/// A front of an odd count of bays keeps a door to the house in the bay its shops leave over.
#[test]
fn the_door_beside_the_shops_is_in_the_bay_they_leave() {
    let house = dealt(a_house((10, 10), 3, BlockPurpose::Commercial, 1));
    assert_eq!(house.drawn_door_bay(), Some(4));
    assert_eq!(house.ways_in().len(), 3);
    let low = dealt(a_house((10, 6), 1, BlockPurpose::Commercial, 1));
    assert_eq!(
        low.drawn_door_bay(),
        None,
        "a shop of one floor has no house over it"
    );
}

#[test]
fn whoever_goes_into_a_house_takes_its_door_or_the_nearest_shop() {
    let house = dealt(four_bays(BlockPurpose::Residential, 5));
    let door = house.middle_of_bay(house.drawn_door_bay().expect("a door"));
    let way = house.way_in(house.place.x() - 100.0);
    assert_eq!(way, Vec2::new(door, house.place.y() - 16.0));
    let shops = dealt(four_bays(BlockPurpose::Commercial, 5));
    let west = shops.place.x() - BAY;
    let east = shops.place.x() + BAY;
    assert_eq!(shops.way_in(west - 9.0).x(), west);
    assert_eq!(shops.way_in(east + 9.0).x(), east);
    assert_eq!(shops.ways_in(), [west, east]);
}

/// A dumpster's chute hangs from a window of the first floor over the ground with nothing below or before it.
#[test]
fn a_chute_hangs_from_a_bare_window_with_no_way_in_below() {
    let mut escapes = 0;
    for variant in 0..80 {
        let house = dealt(a_house((12, 10), 3, BlockPurpose::Residential, variant));
        let door = house.drawn_door_bay().expect("a door");
        escapes += house.escapes.len();
        let behind = |bay| {
            let escape = house.escapes.iter();
            escape
                .map(|it| it.bay)
                .any(|west| bay == west || bay == west + 1)
        };
        let bare: Vec<f64> = (0..6)
            .filter(|bay| *bay != door && !behind(*bay))
            .map(|bay| house.middle_of_bay(bay))
            .collect();
        assert_eq!(house.windows_to_hang_from(), bare);
    }
    assert!(escapes > 0);
    let public = dealt(a_house((12, 10), 3, BlockPurpose::Civic, 3));
    let [third, fourth] = [2, 3].map(|bay| public.middle_of_bay(bay));
    let from = public.windows_to_hang_from();
    assert!(!from.is_empty() && !from.contains(&third) && !from.contains(&fourth));
}

#[test]
fn her_door_takes_the_ground_floor_of_the_bay_it_stands_in() {
    let lot = four_bays(BlockPurpose::Residential, 2);
    let west = lot.place.x() - 2.0 * BAY;
    let door = Vec2::new(west + BAY + 10.0, west + BAY + 50.0);
    let house = dealt(lot.belonging_to(Whose::Hers(door)));
    assert_eq!(
        [0, 1, 2, 3].map(|bay| house.has_a_window_at(0, bay)),
        [true, false, true, true]
    );
    assert!(house.drawn_door_bay().is_none() && house.escapes.is_empty());
    assert!((0..4).all(|bay| house.has_a_window_at(1, bay) && house.has_a_window_at(2, bay)));
    assert_eq!(house.windows_to_hang_from().len(), 3);
    assert_eq!(house.ways_in(), [(door.x() + door.y()) * 0.5]);
    assert!(
        house.sheet_places().is_empty(),
        "nobody pastes on her block"
    );
}

fn every_window(house: &House, light: Light) -> Vec<WindowLook> {
    let looks = windows_of(house).into_iter().map(|(level, bay)| {
        let is_lit = house.is_lit(window_at(bay, level), light);
        house.window_look(bay, level, is_lit)
    });
    looks.collect()
}

#[test]
fn a_front_without_power_or_boarded_or_burnt_shows_no_light() {
    let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Residential, 4));
    let night = Light {
        has_power: true,
        share: 0.62,
    };
    let lit = |house: &House, light| {
        let looks = every_window(house, light);
        let lit = looks
            .iter()
            .filter(|look| **look == WindowLook::LitLivingDoorway);
        lit.count()
    };
    assert!(lit(&house, night) > lit(&house, DAY_LIGHT) && lit(&house, DAY_LIGHT) > 0);
    let dark = Light {
        has_power: false,
        ..night
    };
    assert_eq!(lit(&house, dark), 0);
    for condition in [Condition::Boarded, Condition::Burnt] {
        house.today.condition = condition;
        assert_eq!(lit(&house, night), 0);
    }
}

/// No part of a burnt front is whole.
#[test]
fn a_burnt_front_is_burnt_all_over() {
    for district in [
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Civic,
    ] {
        for variant in 0..30 {
            let mut house = dealt(a_house((12, 10), 3, district, variant));
            house.today.condition = Condition::Burnt;
            let whole: Vec<String> = shown(&house)
                .into_iter()
                .filter(|name| !name.contains("burnt") && !name.starts_with("escape"))
                .filter(|name| name != "bricks" && !name.starts_with("edge"))
                .collect();
            assert!(whole.is_empty(), "{district:?} {variant}: {whole:?}");
        }
    }
}

/// Windows break as the run goes on, most of them boarded up: none on her block, none on the first day, and all of a
/// boarded house's.
#[test]
fn windows_wear_late_in_a_run_and_never_on_her_block() {
    let count = |day, condition, whose| {
        let mut house =
            dealt(a_house((48, 10), 3, BlockPurpose::Residential, 6).belonging_to(whose));
        house.today.day = day;
        house.today.condition = condition;
        let looks = every_window(&house, DAY_LIGHT);
        let boarded = looks
            .iter()
            .filter(|look| **look == WindowLook::Boarded)
            .count();
        let broken = looks
            .iter()
            .filter(|look| **look == WindowLook::Broken)
            .count();
        (boarded, broken, looks.len())
    };
    let anybodys = Whose::Anybodys;
    assert_eq!(count(1, Condition::LivedIn, anybodys).0, 0);
    let (boarded, broken, all) = count(14, Condition::LivedIn, anybodys);
    assert!(boarded > broken && broken > 0 && (boarded + broken) * 4 < all);
    let (boarded, broken, all) = count(14, Condition::LivedIn, Whose::OnHerBlock);
    assert_eq!((boarded, broken), (0, 0), "of {all}");
    let (boarded, broken, all) = count(1, Condition::Boarded, anybodys);
    assert_eq!(boarded + broken, all);
    assert!(boarded > broken);
}

#[test]
fn the_neighbors_window_alone_is_sealed_on_the_top_floor() {
    let mut house = dealt(four_bays(BlockPurpose::Residential, 2));
    house.today.neighbor_window = Some(1);
    let sealed: Vec<(i64, i64)> = windows_of(&house)
        .into_iter()
        .filter(|(level, bay)| house.window_look(*bay, *level, false) == WindowLook::Sealed)
        .collect();
    assert_eq!(sealed, [(2, 1)]);
}

/// The door of a house is dark without power, boarded with its house, burnt with it, steel in an industrial block, and
/// otherwise one of the three street doors by the house's color.
#[test]
fn a_houses_door_is_what_the_day_has_made_of_it() {
    let mut house = dealt(four_bays(BlockPurpose::Residential, 7));
    let door = |house: &House, power| house.door(power).picture().to_owned();
    assert_eq!(
        door(&house, true),
        city_kit::door(Door::Black, false, false).picture()
    );
    assert_eq!(
        door(&house, false),
        city_kit::door(Door::Black, true, false).picture()
    );
    for (variant, which) in [(0, Door::Green), (14, Door::Blue), (-7, Door::Blue)] {
        let other = four_bays(BlockPurpose::Residential, variant);
        assert_eq!(
            door(&other, true),
            city_kit::door(which, false, false).picture()
        );
    }
    let works = four_bays(BlockPurpose::Industrial, 7);
    assert_eq!(
        door(&works, true),
        city_kit::door(Door::Steel, false, false).picture()
    );
    house.today.condition = Condition::Boarded;
    assert_eq!(
        door(&house, true),
        city_kit::boarded_door(Door::Black).picture()
    );
    house.today.condition = Condition::Burnt;
    assert_eq!(
        door(&house, true),
        city_kit::door(Door::Burnt, false, false).picture()
    );
}

/// A shop has its awning or its board out until it shuts for good, which more of them do as the run goes on; a boarded
/// house's are all boarded.
#[test]
fn shops_shut_as_the_run_goes_on() {
    let count = |day, condition, trade: Trade| {
        let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, 9));
        house.today.day = day;
        house.today.condition = condition;
        let shops = house.drawn_shops().map(|first| house.trade_at(first));
        shops.filter(|one| *one == trade).count()
    };
    assert_eq!(count(1, Condition::LivedIn, Trade::Shut), 0);
    assert!((1..6).contains(&count(14, Condition::LivedIn, Trade::Shut)));
    assert_eq!(count(1, Condition::Boarded, Trade::Boarded), 6);
}

#[test]
fn no_pipe_runs_down_an_end_that_an_escape_hangs_at() {
    for variant in 0..200 {
        let house = dealt(four_bays(BlockPurpose::Residential, variant));
        let at_the_west = house.escapes.iter().any(|escape| escape.bay == 0);
        let pipes = house.pipe_ends();
        assert!(!pipes.is_empty() && !(at_the_west && pipes.contains(&false)));
    }
}

/// What a fire is told of a front is what is drawn on it: every window where it stands, the shops and the way in.
#[test]
fn a_fire_is_told_of_the_front_as_it_is_drawn() {
    for district in [
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Civic,
    ] {
        for variant in 0..40 {
            let house = dealt(a_house((12, 10), 3, district, variant));
            let told = house.parts(DAY_LIGHT, &no_sizes()).expect("a front");
            let laid = house.front(DAY_LIGHT).laid();
            let drawn_at = |start: &str, at: Vec2| {
                let is_it = |(name, one): (String, &Laid)| name.starts_with(start) && one.at == at;
                names(&laid).into_iter().zip(&laid).any(is_it)
            };
            assert_eq!(told.windows.len(), windows_of(&house).len());
            assert!(
                told.windows.iter().all(|(_, at)| drawn_at("window", *at)),
                "{variant}"
            );
            assert!(told.shops.iter().all(|at| drawn_at("shop", *at)));
            assert_eq!(told.shops.len(), house.drawn_shops().count());
            assert!(told.entrance.is_none_or(|at| drawn_at("door", at)));
            assert!(told.portico.is_none_or(|at| drawn_at("portico", at)));
            assert!(
                told.stone_entrance
                    .is_none_or(|(_, at)| drawn_at("entrance", at))
            );
            let landings: usize = house.escapes.iter().map(|it| it.pots.len()).sum();
            assert_eq!(told.standing_out.len(), landings);
            assert_eq!(
                told.roof_units.len(),
                house.units.iter().map(|it| it.cells.len()).sum()
            );
            assert_eq!((told.head, told.roof_rows), (-192.0, 4));
        }
    }
}

#[test]
fn the_power_station_tells_a_fire_nothing_and_has_no_window_or_sheet() {
    let mut station = a_house((12, 10), 3, BlockPurpose::BigBuilding, 1);
    station.dress_as_the_power_station(Station {
        door: 1,
        yard: (8, 4),
    });
    let mut windows = DealtWindows::default();
    let station = settled(station, &mut windows);
    assert!(station.parts(DAY_LIGHT, &no_sizes()).is_none());
    assert!(station.sheet_places().is_empty() && station.windows_to_hang_from().is_empty());
    assert!(!windows.asked[0].1.may_move);
    assert_eq!(station.ways_in(), [station.place.x() - 192.0 + 64.0]);
    assert!(station.looks_it_may_wear().is_empty());
}

/// Her front gardens are no houses to go into, with nothing on a roof and nothing moving.
#[test]
fn a_front_yard_is_no_house_to_go_into() {
    let yard =
        four_bays(BlockPurpose::Residential, 1).belonging_to(Whose::HerYard { is_east: true });
    let mut windows = DealtWindows::default();
    let yard = settled(yard, &mut windows);
    assert!(yard.units.is_empty() && yard.ways_in().is_empty() && yard.house_door().is_none());
    assert!(yard.windows_to_hang_from().is_empty() && !windows.asked[0].1.may_move);
}

/// What moves behind a window shows only in a house that is lived in and has power, and on a pane that is whole.
#[test]
fn what_happens_to_a_house_wins_over_what_moves_behind_its_windows() {
    let cell = Cell::new(1, 1);
    let mut windows = DealtWindows {
        moves: vec![(cell, Kind::Light)],
        is_seen_moving: true,
        ..DealtWindows::default()
    };
    let mut house = settled(four_bays(BlockPurpose::Residential, 1), &mut windows);
    let night = Light {
        has_power: true,
        share: 0.62,
    };
    let seen = |house: &House, light| {
        house
            .seen_moving_in(0, cell, light, 1.0, &windows)
            .is_some()
    };
    assert!(seen(&house, night));
    let dark = Light {
        has_power: false,
        ..night
    };
    assert!(!seen(&house, dark));
    for condition in [Condition::Boarded, Condition::Burnt] {
        house.today.condition = condition;
        assert!(!seen(&house, night));
    }
    house.today.condition = Condition::LivedIn;
    house.today.neighbor_window = Some(1);
    assert!(
        seen(&house, night),
        "the sealed window is on the top floor, not this one"
    );
    let line = house.line_of(cell).expect("a window of it");
    house.today.day = 14;
    house.wear[line] = 0.0;
    assert!(!seen(&house, night), "nothing moves over a broken pane");
}

/// A room with a loop is lit all day long; one whose light goes on and off is lit as its share has it. The windows of
/// one room are lit together.
#[test]
fn a_room_with_a_loop_is_lit_all_day_and_a_room_is_lit_as_one() {
    let (with_a_loop, with_a_light) = (Cell::new(0, 1), Cell::new(1, 1));
    let dim = Light {
        has_power: true,
        share: 1e-9,
    };
    for variant in 0..20 {
        let mut windows = DealtWindows {
            moves: vec![(with_a_loop, Kind::Television), (with_a_light, Kind::Light)],
            lit_with: vec![(Cell::new(3, 2), Cell::new(2, 2))],
            ..DealtWindows::default()
        };
        let house = settled(four_bays(BlockPurpose::Residential, variant), &mut windows);
        assert!(house.is_lit(with_a_loop, dim) && !house.is_lit(with_a_light, dim));
        assert_eq!(house.room_of(Cell::new(3, 2)), Cell::new(2, 2));
        for share in [0.1, 0.3, 0.6, 0.9] {
            let light = Light {
                has_power: true,
                share,
            };
            assert_eq!(
                house.is_lit(Cell::new(3, 2), light),
                house.is_lit(Cell::new(2, 2), light)
            );
        }
    }
}

/// The pieces of a house's roof, as `(picture, west, north, height)` from the house's foot, of this row of pictures.
fn lips(house: &House, picture: &str) -> Vec<(f64, f64, f64)> {
    let size = |_: &str| Vec2::new(TILE, TILE);
    let pieces = house.dressed(DAY_LIGHT, &size).roof;
    let these = pieces.iter().filter(|piece| piece.picture == picture);
    these
        .map(|piece| {
            let at = piece.on.position;
            (at.x(), at.y(), piece.on.size.y())
        })
        .collect()
}

/// Six columns, one floor, three rows of roof.
fn reaching(reach: [f64; 6]) -> House {
    let mut house = a_house((6, 5), 1, BlockPurpose::Residential, 1);
    house.covers.reach = reach.to_vec();
    house.covers.goes_on = vec![0; 6];
    house
}

/// A roof that reaches over a sidewalk has its north edge at the end of the reach and none on its top row, its sides
/// closed as the row's are, and nothing but the picture reaches.
#[test]
fn a_roof_reaches_past_its_lot_with_its_edge_at_the_end() {
    let house = reaching([11.0; 6]);
    let north = lips(&house, "buildings/roof_edge_n");
    assert_eq!(north.len(), 6);
    assert!(
        north.iter().all(|lip| (lip.1, lip.2) == (-171.0, 11.0)),
        "{north:?}"
    );
    let west = lips(&house, "buildings/roof_edge_w");
    assert!(west.contains(&(-96.0, -171.0, 11.0)));
    assert_eq!(house.body(), reaching([0.0; 6]).body());
    let flat = lips(&reaching([0.0; 6]), "buildings/roof_edge_n");
    assert!(
        flat.len() == 6 && flat.iter().all(|lip| lip.1 == -160.0),
        "{flat:?}"
    );
}

#[test]
fn a_reach_that_ends_is_closed_at_its_side() {
    let house = reaching([0.0, 0.0, 11.0, 11.0, 0.0, 0.0]);
    let sides = |picture| {
        let all = lips(&house, picture).into_iter();
        let reaching = all.filter(|lip| lip.1 < -160.0);
        reaching.map(|lip| lip.0).collect::<Vec<f64>>()
    };
    assert_eq!(sides("buildings/roof_edge_w"), [-32.0]);
    assert_eq!(sides("buildings/roof_edge_e"), [0.0]);
}

/// The side of a taller column next to a reach starts at the end of the reach.
#[test]
fn a_taller_column_steps_up_from_the_reach_beside_it() {
    let mut house = reaching([0.0, 0.0, 11.0, 11.0, 11.0, 11.0]);
    house.covers.goes_on = vec![2, 2, 0, 0, 0, 0];
    let east: Vec<(f64, f64, f64)> = lips(&house, "buildings/roof_edge_e")
        .into_iter()
        .filter(|lip| lip.0 == -64.0 && lip.1 < -160.0)
        .collect();
    assert_eq!(east, [(-64.0, -192.0, 21.0), (-64.0, -224.0, 32.0)]);
}

#[test]
fn the_power_stations_reach_is_over_its_hall_alone() {
    let mut station = reaching([11.0; 6]);
    station.dress_as_the_power_station(Station {
        door: 1,
        yard: (4, 2),
    });
    let north = lips(&station, "buildings/roof_edge_n");
    assert!(
        north.len() == 4 && north.iter().all(|lip| lip.0 < 32.0),
        "{north:?}"
    );
    assert!(lips(&station, "buildings/roof_edge_e").contains(&(0.0, -171.0, 11.0)));
}

#[test]
fn a_fire_escape_is_cut_at_no_end_of_the_wall() {
    // Its pictures' sizes, and a wall that ends right after the escape's own two bays.
    let pieces = [
        (Escape::Lowest, Vec2::new(120.0, 96.0)),
        (Escape::LowestWithAPot, Vec2::new(120.0, 96.0)),
        (Escape::Flight, Vec2::new(112.0, 120.0)),
        (Escape::FlightWithAPot, Vec2::new(112.0, 120.0)),
    ];
    for (which, size) in pieces {
        let part = city_kit::escape(which);
        let picture = rows::city_kit::drawn_art::picture(part.picture());
        assert_eq!(
            (picture.width(), picture.height()),
            (size.x as i64, size.y as i64)
        );
        for (west, wall) in [(0.0, BAY * 2.0), (BAY * 3.0, BAY * 5.0)] {
            let shows = part.piece_on_a_house(size, west, wall);
            assert_eq!(
                (shows.position, shows.size),
                (Vec2::ZERO, size),
                "{which:?}"
            );
        }
    }
}

#[test]
fn a_door_stands_in_an_inner_bay_where_one_is_open() {
    for seed in 0..40 {
        let bay = |bays, open: &[i64]| door_bay_from(bays, open, &mut Random::new(seed));
        assert!(matches!(bay(5, &[0, 2, 3, 4]), Some(2 | 3)));
        assert_eq!(bay(5, &[0]), Some(0));
        assert!(matches!(bay(2, &[0, 1]), Some(0 | 1)));
        assert_eq!(bay(5, &[]), None);
    }
}

#[test]
fn a_second_escape_hangs_a_bay_clear_of_the_first() {
    let mut twice = 0;
    for seed in 0..200 {
        let escapes = escapes_from(2, 8, 2, &mut Random::new(seed));
        assert_eq!((escapes[0].bay, escapes[0].pots.len()), (2, 2));
        if let Some(second) = escapes.get(1) {
            twice += 1;
            assert!((second.bay - 2).abs() >= 3 && second.bay <= 6);
        }
        assert_eq!(escapes_from(0, 4, 2, &mut Random::new(seed)).len(), 1);
    }
    assert!((40..120).contains(&twice), "{twice} of 200");
}

/// What throws a shadow is what is drawn, where it is drawn, and a recipe's cleared roof has neither.
#[test]
fn every_unit_casts_its_shadow_from_where_it_stands() {
    let size = |_: &str| Vec2::new(TILE, TILE);
    for district in [BlockPurpose::Residential, BlockPurpose::Industrial] {
        for variant in 0..20 {
            let mut house = dealt(a_house((12, 12), 3, district, variant));
            let feet: Vec<Vec2> = house
                .as_a_roof(None)
                .things
                .iter()
                .map(|thing| thing.foot - house.place)
                .collect();
            assert!(!feet.is_empty() && feet.len() == house.units.len());
            let drawn = house.dressed(DAY_LIGHT, &size).units;
            for (unit, foot) in house.units.iter().zip(&feet) {
                if unit.links.is_none() {
                    let stands = drawn.iter().any(|piece| {
                        let under = Vec2::new(piece.on.center().x(), piece.on.end().y());
                        under.distance_to(*foot) < 0.01
                    });
                    assert!(stands, "{:?} at {foot:?}", unit.kind);
                }
            }
            house.furnish(&[], &no_sizes()).expect("an empty list");
            assert!(house.as_a_roof(None).things.is_empty());
            assert!(house.dressed(DAY_LIGHT, &size).units.is_empty());
        }
    }
}

/// A roof's interior is what none of its lips is drawn on, the rows it runs up the wall behind included; one that is
/// too narrow or too shallow has none.
#[test]
fn nothing_stands_on_a_lip() {
    let interior = |columns, rows| {
        let house = a_house((columns, rows), 1, BlockPurpose::Residential, 1);
        house.roof_interior()
    };
    let cells = |of: &[(i32, i32)]| {
        of.iter()
            .map(|(x, y)| Cell::new(*x, *y))
            .collect::<Vec<_>>()
    };
    assert_eq!(interior(4, 5), cells(&[(1, 1), (2, 1)]));
    assert!(interior(2, 8).is_empty() && interior(8, 4).is_empty());
    let mut stepped = a_house((5, 5), 1, BlockPurpose::Residential, 1);
    stepped.covers.goes_on = vec![2, 2, 2, 0, 0];
    let interior = stepped.roof_interior();
    assert!(interior.contains(&Cell::new(1, 3)), "{interior:?}");
    assert!(
        !interior.contains(&Cell::new(2, 3)),
        "the step's lip: {interior:?}"
    );
    assert!(
        !interior.contains(&Cell::new(3, 2)),
        "the north lip: {interior:?}"
    );
}

fn sheet(under: i64, side: i64) -> PosterCell {
    PosterCell {
        kind: Kind_::Rules as i64,
        tear: PosterState::INTACT,
        under,
        under_tear: PosterState::INTACT,
        side,
    }
}

/// Every sheet's place lies on the wall, in a column of the house, clear of its neighbor and of every window whose
/// glass it would cover.
#[test]
fn sheets_hang_on_bare_wall_apart_from_each_other() {
    let mut met = 0;
    for district in [
        BlockPurpose::Residential,
        BlockPurpose::Commercial,
        BlockPurpose::Civic,
    ] {
        for variant in 0..60 {
            let house = dealt(a_house((12, 10), 3, district, variant));
            let places = house.sheet_places();
            let pipes = house.pipe_ends();
            for place in &places {
                assert!(
                    place.at.x() >= 0.0 && place.at.x() <= house.width(),
                    "{variant}"
                );
                assert_eq!(place.column(), (place.at.x() / TILE).floor() as i64);
                let from_an_end = |east| if pipes.contains(&east) { 20.0 } else { 11.0 };
                if place.ground == Ground::Wall {
                    met += 1;
                    assert!(place.at.x() >= from_an_end(false), "{variant} {places:?}");
                    assert!(house.width() - place.at.x() >= from_an_end(true));
                }
                assert_eq!(place.is_glass(), place.ground == Ground::Glass);
            }
            assert!(
                places
                    .windows(2)
                    .all(|pair| pair[1].at.x() - pair[0].at.x() >= 24.0)
            );
        }
    }
    assert!(met > 200, "{met}");
}

/// A boarded house takes sheets on its boards, a shut shop on its shutter and an open one on its glass.
#[test]
fn what_a_sheet_sticks_to_is_what_is_there() {
    let grounds = |house: &House| {
        let mut all: Vec<Ground> = house.sheet_places().iter().map(|it| it.ground).collect();
        all.dedup();
        all
    };
    let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, 9));
    assert!(grounds(&house).contains(&Ground::Glass));
    assert!(!grounds(&house).contains(&Ground::Shutter));
    house.today.day = 14;
    assert!(grounds(&house).contains(&Ground::Shutter));
    house.today.condition = Condition::Boarded;
    let boarded = grounds(&house);
    assert!(
        boarded.contains(&Ground::Boards) && !boarded.contains(&Ground::Glass),
        "{boarded:?}"
    );
    let mut windows = dealt(a_house((24, 10), 3, BlockPurpose::Residential, 9));
    assert!(!grounds(&windows).contains(&Ground::Boards));
    windows.today.condition = Condition::Boarded;
    assert!(grounds(&windows).contains(&Ground::Boards));
}

/// A sheet hangs at its place; an older one shows from under it only where the sheets beside it leave room, and nothing
/// hangs on a burnt house.
#[test]
fn an_older_sheet_shows_only_where_it_covers_nothing() {
    let mut pairs = 0;
    let mut alone = 0;
    for variant in 0..60 {
        let district = [BlockPurpose::Residential, BlockPurpose::Commercial][variant as usize % 2];
        let mut house = dealt(a_house((24, 10), 3, district, variant));
        // A boarded row of shops has boards enough for sheets side by side.
        if district == BlockPurpose::Commercial {
            house.today.condition = Condition::Boarded;
        }
        let places = house.sheet_places();
        for (line, place) in places.iter().enumerate() {
            house.today.hung = HungNow {
                posters: vec![(place.column(), sheet(Kind_::Leader as i64, -1))],
                ..HungNow::default()
            };
            let hung = house.on_the_wall();
            let near = |other: &SheetPlace| {
                other.ground == place.ground && (other.at.x() - place.at.x()).abs() <= TILE
            };
            // With several places in one column, the sheet is at the last of them.
            let last = places.iter().rposition(|it| it.column() == place.column());
            if last != Some(line) {
                continue;
            }
            let is_in_a_row = line > 0
                && line + 1 < places.len()
                && near(&places[line - 1])
                && near(&places[line + 1]);
            if is_in_a_row {
                pairs += 1;
                let at: Vec<Vec2> = hung.iter().map(|one| one.at).collect();
                let under = place.at + Vec2::new(4.0, -2.0);
                assert_eq!(at, [under, place.at + Vec2::new(-4.0, 0.0)]);
            } else {
                alone += 1;
                assert_eq!(hung.len(), 1);
                assert_eq!(hung[0].at, place.at);
            }
        }
        house.today.condition = Condition::Burnt;
        assert!(house.on_the_wall().is_empty());
    }
    assert!(pairs > 0 && alone > 0, "{pairs} {alone}");
}

/// What is sprayed lies under the sheets or over them; over a sheet it is on the paper too, and on glass nothing but a
/// small sprout on the paper.
#[test]
fn what_is_sprayed_lies_under_or_over_the_sheets() {
    let tag = TagNow {
        sign: GraffitiSign::TwoBirds,
        picture: 0,
        shift: 0.0,
    };
    let house = |district| dealt(a_house((24, 10), 3, district, 9));
    let hung = |mut house: House, ground, under: bool, pasted: bool| {
        let places = house.sheet_places();
        let column = places
            .iter()
            .find(|it| it.ground == ground)
            .expect("such a place")
            .column();
        let tags = vec![(column, tag)];
        house.today.hung = HungNow {
            posters: if pasted {
                vec![(column, sheet(PosterState::NONE, 1))]
            } else {
                Vec::new()
            },
            over: if under { Vec::new() } else { tags.clone() },
            under: if under { tags } else { Vec::new() },
            ..HungNow::default()
        };
        names(&house.on_the_wall())
    };
    let wall = || house(BlockPurpose::Residential);
    let is_sheet = |name: &String| name.starts_with("poster");
    let under = hung(wall(), Ground::Wall, true, true);
    assert!(
        under.len() == 2 && !is_sheet(&under[0]) && is_sheet(&under[1]),
        "{under:?}"
    );
    let over = hung(wall(), Ground::Wall, false, true);
    assert!(
        over.len() == 3 && is_sheet(&over[0]) && !is_sheet(&over[1]),
        "{over:?}"
    );
    assert_ne!(over[1], over[2]);
    assert_eq!(hung(wall(), Ground::Wall, false, false).len(), 1);
    let shop = || house(BlockPurpose::Commercial);
    assert!(hung(shop(), Ground::Glass, false, false).is_empty());
    assert!(hung(shop(), Ground::Glass, true, false).is_empty());
    let on_glass = hung(shop(), Ground::Glass, false, true);
    assert_eq!(on_glass.len(), 2, "{on_glass:?}");
}
