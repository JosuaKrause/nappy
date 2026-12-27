//! The rolls and the measures of one house that others rest on.

use super::{
    Condition, House, Light, Plot, Station, Whose, door_bay_from, escapes_from, window_at,
};
use crate::a_city::{DAY_LIGHT, DealtWindows, a_house, baked_sizes, no_sizes, settled};
use crate::house::sheets::{SheetPlace, sheets_along};
use crate::laid::Laid;
use crate::roof_units::TILE;
use crate::stone::Look;
use base::{BlockPurpose, Cell, CellRect, FrontGrid, Random, Rect, Vec2, tuning};
use facts::{PosterCell, PosterState};
use ports::{HungNow, TagNow, WindowPlace};
use rows::city_kit::{self, BAY, Cage, Door, Escape, GraffitiSign, Ground, Trade, WindowLook};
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

/// An escape needs its two bays of front.
#[test]
fn a_front_of_one_bay_has_no_fire_escape() {
    for variant in 0..80 {
        let house = dealt(a_house((2, 10), 3, BlockPurpose::Residential, variant));
        assert!(house.escapes.is_empty(), "{variant}");
    }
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
        assert!(!house.is_lit(Cell::new(0, 1), night));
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
    for (variant, which) in [
        (0, Door::Green),
        (6, Door::Green),
        (14, Door::Blue),
        (-7, Door::Blue),
    ] {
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

/// Of the houses of flats three in ten have a fire escape, of the wide ones that have one two in five a second, and one
/// landing in three has a pot. Each share is told over so many houses that it is the number's own.
#[test]
fn three_houses_of_flats_in_ten_have_a_fire_escape() {
    let (mut one, mut two, mut landings, mut pots) = (0, 0, 0, 0);
    for variant in 0..3000 {
        let house = dealt(a_house((16, 10), 3, BlockPurpose::Residential, variant));
        one += usize::from(!house.escapes.is_empty());
        two += usize::from(house.escapes.len() == 2);
        for escape in &house.escapes {
            landings += escape.pots.len();
            pots += escape.pots.iter().filter(|pot| **pot).count();
        }
    }
    let share = |of: usize, in_all: usize| of as f64 / in_all as f64;
    let found = [share(one, 3000), share(two, one), share(pots, landings)];
    assert!((0.28..0.32).contains(&found[0]), "{found:?}");
    assert!((0.36..0.44).contains(&found[1]), "{found:?}");
    assert!((0.31..0.36).contains(&found[2]), "{found:?}");
}

/// Two floors are enough for a fire escape, its one landing over the ground floor.
#[test]
fn a_house_of_two_floors_can_have_a_fire_escape() {
    let landings: Vec<usize> = (0..100)
        .map(|variant| dealt(a_house((16, 8), 2, BlockPurpose::Residential, variant)))
        .flat_map(|house| house.escapes.clone())
        .map(|escape| escape.pots.len())
        .collect();
    assert!(!landings.is_empty() && landings.iter().all(|count| *count == 1));
}

/// A lot of one cell has one column, whole.
#[test]
fn a_lot_of_one_cell_has_one_column() {
    let house = a_house((1, 6), 1, BlockPurpose::Residential, 1);
    assert_eq!((house.columns(), house.bays()), (1, 0));
}

/// Rows of 32 px are counted over a lot's depth, the last one there for what is left: a lot of a part of a row more has its
/// roof drawn to its north edge and no farther. A front yard is one row of wall with no roof, and a lot of two rows one of
/// each.
#[test]
fn a_roof_ends_at_the_lots_north_edge_and_a_shallow_lot_keeps_a_row_of_wall() {
    let plot = Plot {
        lot: CellRect::new(10, 10, 8, 10),
        world: Rect::new(320.0, 320.0, 256.0, 300.0),
        variant: 1,
        district: BlockPurpose::Residential,
        height: 128.0,
    };
    let house = dealt(House::on(plot, FrontGrid::new(2, 2)));
    let size = |_: &str| Vec2::new(TILE, TILE);
    let roof = house.dressed(DAY_LIGHT, &size).roof;
    let north = roof.iter().map(|piece| piece.on.position.y());
    assert_eq!(north.fold(f64::INFINITY, f64::min), -300.0);
    for (rows, roof_rows) in [(1, 0), (2, 1)] {
        let house = a_house((8, rows), 1, BlockPurpose::Residential, 1);
        assert_eq!((house.wall_rows(), house.roof_rows()), (1, roof_rows));
    }
}

/// A column nothing covers has none of its rows under a roof.
#[test]
fn a_column_in_the_open_has_no_row_under_a_roof() {
    let mut house = four_bays(BlockPurpose::Residential, 1);
    cover(&mut house, &[2, 2, 0, 0, 0, 0, 0, 0]);
    assert_eq!(
        (house.rows_under_a_roof(0), house.rows_under_a_roof(2)),
        (2, 0)
    );
    assert_eq!((house.first_whole_row(0), house.first_whole_row(2)), (2, 0));
}

/// By the run's last day about one window in eight is boarded up or broken, seven in ten of those boarded, and half as
/// many half way there.
#[test]
fn one_window_in_eight_has_gone_by_the_last_day() {
    let count = |day| {
        let (mut boarded, mut broken, mut all) = (0, 0, 0);
        for variant in 0..300 {
            let mut house = dealt(a_house((48, 10), 3, BlockPurpose::Residential, variant));
            house.today.day = day;
            for look in every_window(&house, DAY_LIGHT) {
                boarded += usize::from(look == WindowLook::Boarded);
                broken += usize::from(look == WindowLook::Broken);
                all += 1;
            }
        }
        let gone = (boarded + broken) as f64;
        (gone / f64::from(all), boarded as f64 / gone)
    };
    let (gone, of_them_boarded) = count(14);
    assert!((0.11..0.13).contains(&gone), "{gone}");
    assert!((0.66..0.74).contains(&of_them_boarded), "{of_them_boarded}");
    let (gone, _) = count(9);
    assert!((0.053..0.067).contains(&gone), "{gone}");
}

/// Seven variants in a row share a door's color, and three in a row the ends a rain pipe runs down: the west, the east,
/// then both.
#[test]
fn the_variant_picks_the_doors_color_and_the_pipes_ends() {
    for variant in 0..42 {
        let house = dealt(a_house((8, 6), 1, BlockPurpose::Residential, variant));
        let color = [Door::Green, Door::Black, Door::Blue][(variant / 7 % 3) as usize];
        assert_eq!(
            house.door(true).picture(),
            city_kit::door(color, false, false).picture(),
            "{variant}"
        );
        let ends: &[bool] = [&[false][..], &[true], &[false, true]][(variant / 3 % 3) as usize];
        assert_eq!(house.pipe_ends(), ends, "{variant}");
    }
}

/// Half the shops have an awning. By the run's last day three in ten have shut for good, half as many half way there.
#[test]
fn three_shops_in_ten_have_shut_by_the_last_day() {
    let mut shops = 0;
    let (mut awnings, mut at_nine, mut at_last) = (0, 0, 0);
    for variant in 0..500 {
        let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, variant));
        shops += house.drawn_shops().count();
        let have = |house: &House, trade| {
            let drawn = house.drawn_shops();
            drawn
                .filter(|first| house.trade_at(*first) == trade)
                .count()
        };
        awnings += have(&house, Trade::Awning);
        house.today.day = 9;
        at_nine += have(&house, Trade::Shut);
        house.today.day = 14;
        at_last += have(&house, Trade::Shut);
    }
    let found = [awnings, at_nine, at_last].map(|of| of as f64 / shops as f64);
    assert!((0.47..0.53).contains(&found[0]), "{found:?}");
    assert!((0.135..0.165).contains(&found[1]), "{found:?}");
    assert!((0.28..0.32).contains(&found[2]), "{found:?}");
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

/// A house `wide` px wide, as one on a lot laid over a street is: not a whole count of cells.
fn narrow_of_cells(wide: f64) -> House {
    let plot = Plot {
        lot: CellRect::new(10, 10, 8, 10),
        world: Rect::new(320.0, 320.0, wide, 320.0),
        variant: 1,
        district: BlockPurpose::Residential,
        height: 128.0,
    };
    House::on(plot, FrontGrid::new(2, 2))
}

/// Bays are whole, the last column of roof ends at the house's east edge, and a wall leaves a row of roof.
#[test]
fn a_house_that_ends_inside_a_cell_keeps_within_its_edges() {
    let house = dealt(narrow_of_cells(243.0));
    assert_eq!((house.bays(), house.columns()), (3, 8));
    let size = |_: &str| Vec2::new(TILE, TILE);
    let roof = house.dressed(DAY_LIGHT, &size).roof;
    assert!(roof.iter().all(|piece| piece.on.end().x() <= 121.5));
    assert!(roof.iter().any(|piece| piece.on.end().x() == 121.5));
    assert!(!house.has_a_window_at(1, 3) && house.has_a_window_at(1, 2));
    let tall = a_house((4, 4), 3, BlockPurpose::Residential, 1);
    assert_eq!((tall.wall_rows(), tall.roof_rows()), (3, 1));
}

/// A third of the landings have pots, a second escape may hang where the first left room, and the first anywhere along
/// the front; never before a bay that is covered.
#[test]
fn escapes_hang_anywhere_in_the_open_and_a_third_of_their_landings_have_pots() {
    let (mut pots, mut landings, mut at_the_last, mut second) = (0, 0, 0, 0);
    for variant in 0..900 {
        let wide = || a_house((16, 10), 3, BlockPurpose::Residential, variant);
        let open = dealt(wide());
        at_the_last += usize::from(open.escapes.first().is_some_and(|it| it.bay == 6));
        for escape in &open.escapes {
            pots += escape.pots.iter().filter(|pot| **pot).count();
            landings += escape.pots.len();
        }
        let mut house = wide();
        cover(
            &mut house,
            &[0, 0, 0, 0, 0, 0, 0, 0, 6, 6, 6, 6, 0, 0, 0, 0],
        );
        let house = dealt(house);
        second += usize::from(house.escapes.len() == 2);
        assert!(
            house
                .escapes
                .iter()
                .all(|it| [0, 1, 2, 6].contains(&it.bay))
        );
    }
    let share = pots as f64 / landings as f64;
    assert!((0.28..0.39).contains(&share), "{share}");
    assert!(at_the_last > 10 && second > 10, "{at_the_last} {second}");
}

#[test]
fn shops_are_dealt_in_a_shuffled_order_two_bays_each() {
    let mut firsts = [0; 5];
    for variant in 0..80 {
        let house = dealt(a_house((10, 10), 3, BlockPurpose::Commercial, variant));
        assert_eq!(house.shops.len(), 2);
        firsts[house.shops[0].goods as usize] += 1;
    }
    assert!(firsts.iter().all(|times| *times > 4), "{firsts:?}");
}

/// A part of a front that a roof cuts into has no window on the floors it cuts, and nothing that needs a whole bay.
#[test]
fn a_column_covered_in_part_has_windows_over_the_roof_that_cuts_it() {
    for variant in 0..40 {
        let mut house = four_bays(BlockPurpose::Residential, variant);
        house.covers.covered = vec![false; 8];
        house.covers.partly = vec![(3, 16.0)];
        house.covers.rows = vec![(0, 0); 8];
        house.covers.rows[3] = (0, 4);
        let house = dealt(house);
        assert!(!house.has_a_window_at(1, 1) && house.has_a_window_at(2, 1));
        assert!(house.has_a_window_at(1, 0) && !house.has_a_window_at(1, 4));
        assert_ne!(house.drawn_door_bay(), Some(1));
    }
}

/// A roof runs up the wall behind it as high as its own house: all of it where the two are one roof or the one behind is
/// no higher.
#[test]
fn a_roof_runs_up_a_wall_as_far_as_its_own_house_is_high() {
    let low = a_house((8, 10), 1, BlockPurpose::Residential, 1);
    let high = a_house((8, 10), 3, BlockPurpose::Residential, 1);
    assert_eq!(low.rows_up_the_wall_of(&high, false), 2);
    assert_eq!(low.rows_up_the_wall_of(&high, true), 6);
    assert_eq!(high.rows_up_the_wall_of(&low, false), 2);
    let mut odd = low.clone();
    odd.height = 3.0 * TILE;
    assert_eq!(low.rows_up_the_wall_of(&odd, false), 3);
}

/// The relief with the eagle wants an even roof; a way in is in the middle pair of bays.
#[test]
fn a_public_house_has_its_way_in_in_the_middle_and_the_eagle_only_on_an_even_roof() {
    let public = |tiles| a_house((tiles, 10), 3, BlockPurpose::Civic, 3);
    let firsts = [4, 10, 12, 14].map(|tiles| public(tiles).civic_entrance());
    assert_eq!(firsts, [Some(0), Some(1), Some(2), Some(2)]);
    assert_eq!(public(2).civic_entrance(), None);
    let mut house = dealt(public(12));
    assert!(house.looks_it_may_wear().contains(&Look::Eagle));
    house.covers.reach = vec![11.0; 12];
    assert!(house.looks_it_may_wear().contains(&Look::Eagle));
    house.covers.reach[5] = 0.0;
    assert!(!house.looks_it_may_wear().contains(&Look::Eagle));
    house.covers.reach = vec![0.0; 12];
    house.covers.goes_on = vec![0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0];
    assert!(!house.looks_it_may_wear().contains(&Look::Eagle));
    house.covers.goes_on = Vec::new();
    house.covers.seamless = vec![false; 12];
    house.covers.seamless[4] = true;
    assert!(!house.looks_it_may_wear().contains(&Look::Eagle));
}

/// The way into a public building is between its two bays, both are doorways, and no chute hangs over either, portico
/// or none.
#[test]
fn a_public_buildings_way_in_takes_two_bays() {
    let public = || a_house((12, 10), 3, BlockPurpose::Civic, 3);
    let house = dealt(public());
    let [third, fourth] = [2, 3].map(|bay| house.middle_of_bay(bay));
    assert_eq!(house.way_in(0.0).x(), third + BAY * 0.5);
    assert!(house.ways_in().contains(&third) && house.ways_in().contains(&fourth));
    let mut covered = public();
    cover(&mut covered, &[0, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0]);
    let covered = dealt(covered);
    assert!(!covered.portico_is_drawn());
    let from = covered.windows_to_hang_from();
    assert!(!from.is_empty() && !from.contains(&third) && !from.contains(&fourth));
    let low = dealt(a_house((12, 6), 1, BlockPurpose::Residential, 1));
    assert!(
        low.windows_to_hang_from().is_empty(),
        "no floor over the ground one"
    );
    let door = low.drawn_door_bay().expect("a door");
    assert!(!low.has_a_window_at(0, door));
}

/// What hangs behind a fire escape or in stone is told to be bare of what stands out of its opening.
#[test]
fn a_window_behind_a_landing_or_in_stone_keeps_to_its_opening() {
    let (mut landings, mut stone) = (0, 0);
    for variant in 0..200 {
        for district in [BlockPurpose::Residential, BlockPurpose::Civic] {
            let mut windows = DealtWindows::default();
            let mut house = a_house((12, 10), 3, district, variant);
            house.wear(Look::Framed);
            let house = settled(house, &mut windows);
            for (cell, place) in &windows.asked[0].1.windows {
                let (bay, level) = (i64::from(cell.x), i64::from(cell.y));
                let behind = level > 0
                    && house
                        .escapes
                        .iter()
                        .any(|it| bay == it.bay || bay == it.bay + 1);
                let kept = house
                    .stone
                    .as_ref()
                    .is_some_and(|it| it.keeps_to_its_opening(*cell));
                let wanted = if behind || kept {
                    WindowPlace::BehindALanding
                } else {
                    WindowPlace::Open
                };
                assert_eq!(*place, wanted, "{district:?} {variant} {cell:?}");
                landings += usize::from(behind);
                stone += usize::from(kept);
            }
        }
    }
    assert!(landings > 0 && stone > 0);
}

/// No window in stone or beside a corner's stones takes boards.
#[test]
fn a_window_in_stone_takes_no_boards() {
    let (mut in_stone, mut beside) = (0, 0);
    for variant in 0..200 {
        let mut house = a_house((12, 10), 3, BlockPurpose::Civic, variant);
        house.wear(Look::Framed);
        let mut house = dealt(house);
        house.today.condition = Condition::Boarded;
        let stone = house.stone.clone().expect("a public building");
        for (level, bay) in windows_of(&house) {
            let window = window_at(bay, level);
            let is_in = stone.is_in_stone(window);
            let is_beside = stone.is_beside_corner_stones(window);
            if is_in || is_beside {
                assert_eq!(house.window_look(bay, level, false), WindowLook::Broken);
                in_stone += usize::from(is_in);
                beside += usize::from(!is_in);
            }
        }
        assert_eq!(house.pipe_ends().is_empty(), stone.has_corner_stones());
    }
    assert!(in_stone > 0 && beside > 0, "{in_stone} {beside}");
}

/// A burnt window on the top floor has the ledge's soot over it, and a burnt house of one floor its door and shops
/// under the ledge.
#[test]
fn what_is_burnt_under_the_ledge_is_drawn_so() {
    let mut house = dealt(four_bays(BlockPurpose::Residential, 1));
    house.today.condition = Condition::Burnt;
    let looks = [0, 1, 2].map(|level| house.window_look(0, level, false));
    let soot = WindowLook::BurntUnderTheLedge;
    assert_eq!(looks, [WindowLook::Burnt, WindowLook::Burnt, soot]);
    let mut tall = DealtWindows {
        tall: vec![Cell::new(0, 1), Cell::new(0, 2)],
        ..DealtWindows::default()
    };
    let mut house = settled(four_bays(BlockPurpose::Residential, 1), &mut tall);
    house.today.condition = Condition::Burnt;
    let looks = [1, 2].map(|level| house.window_look(0, level, false));
    let tall = [WindowLook::TallBurnt, WindowLook::TallBurntUnderTheLedge];
    assert_eq!(looks, tall);
    for floors in [1, 3] {
        let mut house = dealt(a_house((8, 10), floors, BlockPurpose::Commercial, 1));
        house.today.condition = Condition::Burnt;
        let under = floors == 1;
        let row = |part: city_kit::Part| format!("{part:?}");
        assert_eq!(
            row(house.shop_at(0, true)),
            row(city_kit::burnt_shop(under))
        );
        let door = city_kit::door(Door::Burnt, false, under);
        assert_eq!(row(house.door(true)), row(door));
    }
    let [under, open] = [true, false].map(|under| format!("{:?}", city_kit::burnt_shop(under)));
    assert_ne!(under, open);
}

#[test]
fn a_shop_shows_its_awning_and_is_dark_without_power() {
    let mut awnings = 0;
    for variant in 0..30 {
        let house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, variant));
        for first in house.drawn_shops() {
            let shop = house.shops[(first / 2) as usize];
            let trade = house.trade_at(first);
            assert_eq!(trade == Trade::Awning, shop.has_an_awning);
            awnings += usize::from(shop.has_an_awning);
            assert_ne!(
                house.shop_at(first, true).picture(),
                house.shop_at(first, false).picture()
            );
        }
    }
    assert!(awnings > 0);
}

/// One house has one cage round its machines, the one its windows were dealt, and her wall and a burnt roof have their
/// own colors.
#[test]
fn a_house_wears_its_own_cage_and_colors() {
    let mut windows = DealtWindows {
        shows: Some(WindowLook::DarkCooler),
        ..DealtWindows::default()
    };
    let house = settled(four_bays(BlockPurpose::Residential, 2), &mut windows);
    let ground: Vec<String> = shown(&house)
        .into_iter()
        .filter(|name| name.starts_with("window") && name.ends_with("_box"))
        .collect();
    assert!(!ground.is_empty(), "{:?}", shown(&house));
    let size = |_: &str| Vec2::new(TILE, TILE);
    let tint = |house: &House| house.dressed(DAY_LIGHT, &size).roof[0].tint;
    let wall = |house: &House| house.front(DAY_LIGHT).color;
    let mut burnt = house.clone();
    burnt.today.condition = Condition::Burnt;
    assert_ne!(tint(&house), tint(&burnt));
    assert_ne!(wall(&house), wall(&burnt));
    let hers = house.clone().belonging_to(Whose::Hers(Vec2::ZERO));
    assert_ne!(wall(&house), wall(&hers));
    assert_eq!(tint(&house), tint(&hers));
}

/// The ledge stops where the next roof runs on with no seam, but for the part of a column it covers only partly.
#[test]
fn a_front_has_no_ledge_under_a_seamless_roof() {
    let mut house = dealt(four_bays(BlockPurpose::Residential, 1));
    let stretches = |house: &House| house.front(DAY_LIGHT).ledge;
    assert_eq!(stretches(&house), [Vec2::new(0.0, 256.0)]);
    house.covers.seamless = vec![false, false, true, true, false, false, false, false];
    let cut = [Vec2::new(0.0, 64.0), Vec2::new(128.0, 256.0)];
    assert_eq!(stretches(&house), cut);
    house.covers.partly = vec![(3, -12.0)];
    let part = [
        Vec2::new(0.0, 64.0),
        Vec2::new(96.0, 116.0),
        Vec2::new(128.0, 256.0),
    ];
    assert_eq!(stretches(&house), part);
}

/// A column whose roof goes on only part of the way is drawn shifted by that much past its own rows, with the north edge
/// over the rest of its last row, and nothing stands there.
#[test]
fn a_roof_that_goes_on_over_part_of_a_column_is_shifted_there() {
    let mut house = a_house((6, 5), 1, BlockPurpose::Residential, 1);
    house.covers.goes_on = vec![0, 0, 2, 2, 0, 0];
    let whole = lips(&house, "buildings/roof");
    house.covers.shifts = vec![(2, 10.0)];
    let shifted = lips(&house, "buildings/roof");
    let moved: Vec<(f64, f64)> = shifted
        .iter()
        .zip(&whole)
        .filter(|(one, other)| one != other)
        .map(|(one, other)| (one.0 - other.0, one.1))
        .collect();
    assert_eq!(moved, [(10.0, -192.0), (10.0, -224.0)]);
    let north = lips(&house, "buildings/roof_edge_n");
    assert!(north.contains(&(-32.0, -160.0, 32.0)), "{north:?}");
    assert_eq!(north.len(), 5);
    assert!(!house.roof_interior().contains(&Cell::new(2, 2)));
    assert!(house.roof_interior().contains(&Cell::new(3, 2)));
    assert!(lips(&house, "buildings/roof_edge_s").is_empty());
}

/// The side of a taller column next to a reach starts at its end, on either hand, and a reach is the roof's color.
#[test]
fn a_taller_column_steps_up_on_either_hand() {
    let mut house = reaching([11.0, 11.0, 11.0, 11.0, 0.0, 0.0]);
    house.covers.goes_on = vec![0, 0, 0, 0, 2, 2];
    let west: Vec<(f64, f64, f64)> = lips(&house, "buildings/roof_edge_w")
        .into_iter()
        .filter(|lip| lip.0 == 32.0 && lip.1 < -160.0)
        .collect();
    assert_eq!(west, [(32.0, -192.0, 21.0), (32.0, -224.0, 32.0)]);
    let size = |_: &str| Vec2::new(TILE, TILE);
    let roof = house.dressed(DAY_LIGHT, &size).roof;
    let colored = roof
        .iter()
        .filter(|piece| piece.picture == "buildings/roof");
    assert!(colored.clone().count() > 15);
    assert!(
        colored
            .map(|piece| piece.tint)
            .all(|tint| tint == roof[0].tint)
    );
    // A station's yard is no column to step down to.
    let mut station = reaching([11.0; 6]);
    station.dress_as_the_power_station(Station {
        door: 1,
        yard: (4, 2),
    });
    station.covers.goes_on = vec![0, 0, 0, 2, 0, 0];
    assert!(lips(&station, "buildings/roof_edge_e").contains(&(0.0, -192.0, 32.0)));
}

/// What a house's roof tells the light is what stands on it: each thing at the middle of its cells and on the floor line
/// of its own row, a duct with its links, and the power station's two stacks, which are drawn where they are told.
#[test]
fn a_roof_tells_the_light_where_each_thing_stands() {
    let (mut wide, mut ducts) = (0, 0);
    let sizes = baked_sizes();
    for variant in 0..40 {
        for district in [BlockPurpose::Residential, BlockPurpose::Industrial] {
            let mut house = a_house((12, 12), 3, district, variant);
            let mut windows = DealtWindows::default();
            house.settle(0, Vec::new(), &mut windows, &sizes);
            for (unit, thing) in house.units.iter().zip(house.as_a_roof(None).things) {
                let from_the_west = thing.foot.x() - house.place.x() - house.west();
                let middle = f64::from(unit.cell.x) * TILE + unit.cells.len() as f64 * TILE * 0.5;
                assert_eq!(from_the_west, middle);
                // Three floors are a wall of six rows, and the roof's rows are counted on from its head.
                let up = house.place.y() - thing.foot.y();
                assert_eq!(up, f64::from(6 + unit.cell.y) * TILE);
                assert_eq!(thing.links, unit.links);
                wide += usize::from(unit.cells.len() == 2);
                ducts += usize::from(unit.links.is_some());
            }
        }
    }
    assert!(wide > 0 && ducts > 0);
    let mut station = a_house((14, 12), 3, BlockPurpose::BigBuilding, 1);
    station.dress_as_the_power_station(Station {
        door: 1,
        yard: (12, 2),
    });
    let station = dealt(station);
    let feet: Vec<(f64, f64)> = station
        .as_a_roof(None)
        .things
        .iter()
        .map(|thing| (thing.foot.x(), thing.foot.y()))
        .collect();
    assert_eq!(feet, [(624.0, 448.0), (464.0, 480.0)]);
    let size = |_: &str| Vec2::new(TILE, TILE);
    let drawn: Vec<(String, (f64, f64))> = station
        .dressed(DAY_LIGHT, &size)
        .units
        .into_iter()
        .map(|piece| {
            let foot = station.place + Vec2::new(piece.on.center().x(), piece.on.end().y());
            (piece.picture, (foot.x(), foot.y()))
        })
        .collect();
    let stack = "buildings/power_station_stack".to_owned();
    assert_eq!(
        drawn,
        [(stack.clone(), (624.0, 448.0)), (stack, (464.0, 480.0))]
    );
}

/// Where sheets go on a bare stretch of wall: as far apart as a crew pastes them, spread evenly, moved on toward the
/// middle of the stretch without leaving their columns; one alone hangs in the middle; a sign needs more wall beside it.
#[test]
fn sheets_are_spread_over_a_bare_stretch_of_wall() {
    let along = |from, to| {
        let mut found = Vec::new();
        sheets_along(from, to, &mut found);
        let places = found
            .iter()
            .map(|place| (place.at.x(), place.takes_a_sign()));
        places.collect::<Vec<(f64, bool)>>()
    };
    assert_eq!(
        along(0.0, 100.0),
        [(23.0, true), (50.0, true), (76.0, true)]
    );
    assert_eq!(along(0.0, 60.0), [(18.0, true), (42.0, true)]);
    assert_eq!(
        along(20.0, 100.0),
        [(31.0, false), (55.0, true), (79.0, true)]
    );
    assert_eq!(along(0.0, 40.0), [(20.0, true)]);
    assert_eq!(along(0.0, 22.0), [(11.0, false)]);
    assert_eq!(along(0.0, 21.0), []);
}

/// A sheet keeps off the rain pipe down a house's end.
#[test]
fn a_sheet_keeps_off_the_pipe_at_the_end() {
    let mut met = 0;
    for variant in 0..120 {
        let mut windows = DealtWindows::default();
        let house = settled(
            a_house((11, 10), 3, BlockPurpose::Residential, variant),
            &mut windows,
        );
        let last = house.sheet_places().last().copied();
        let window = city_kit::window(house.window_look(4, 0, false), true, Cage::Box);
        if !house.has_a_window_at(0, 4) {
            continue;
        }
        let has_a_pipe = house.pipe_ends().contains(&true);
        let from = 320.0 - window.bare_east();
        let to = if has_a_pipe { 352.0 - 9.0 } else { 352.0 };
        let middle = ((from + to) * 0.5_f64).round();
        if to - from >= 22.0 && to - from < 46.0 {
            assert_eq!(last.expect("a place").at.x(), middle, "{variant}");
            met += usize::from(has_a_pipe);
        }
    }
    assert!(met > 0);
}

/// Sheets on the boards of a boarded house take the place of the wall's beside them where both fall in one column, and
/// all are told from the west.
#[test]
fn the_places_of_a_boarded_front_are_told_from_the_west() {
    let mut over_a_window = 0;
    for variant in 0..60 {
        let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Residential, variant));
        house.today.condition = Condition::Boarded;
        let places = house.sheet_places();
        assert!(
            places
                .windows(2)
                .all(|pair| pair[0].at.x() < pair[1].at.x())
        );
        let mut columns: Vec<i64> = places.iter().map(SheetPlace::column).collect();
        let all = columns.len();
        columns.dedup();
        assert_eq!(columns.len(), all, "{variant}");
        over_a_window += places
            .iter()
            .filter(|it| it.ground == Ground::Boards)
            .count();
    }
    assert!(over_a_window > 100);
}

#[test]
fn what_is_pasted_and_sprayed_is_what_the_walls_say() {
    let house = || dealt(a_house((24, 10), 3, BlockPurpose::Civic, 9));
    let places = house().sheet_places();
    let roomy = places
        .iter()
        .position(|it| it.room.is_some_and(|room| room > 1.5) && it.ground == Ground::Wall)
        .expect("wall with room for a sign");
    let column = places[roomy].column();
    let at = places[roomy].at;
    let mut shifted = house();
    let sprayed = |shift| TagNow {
        sign: GraffitiSign::ClosedEye,
        picture: 1,
        shift,
    };
    let spray = |house: &mut House, shift| {
        house.today.hung = HungNow {
            under: vec![(column, sprayed(shift))],
            ..HungNow::default()
        };
        house.on_the_wall()[0].at.x() - at.x()
    };
    assert_eq!(spray(&mut shifted, 1.0), 1.0);
    let room = places[roomy].room.expect("bare wall");
    assert_eq!(spray(&mut shifted, 500.0), room);
    assert_eq!(spray(&mut shifted, -500.0), -room);
    let mut pasted = house();
    let mut wanted = sheet(PosterState::NONE, 1);
    wanted.kind = Kind_::Wanted as i64;
    let mut hung = HungNow {
        posters: [2, 3, 4]
            .map(|line: usize| (places[line].column(), wanted))
            .to_vec(),
        ..HungNow::default()
    };
    pasted.today.hung = hung.clone();
    let before = names(&pasted.on_the_wall());
    assert_eq!(before.len(), 3, "nothing under any of them");
    hung.neighbor_was_taken = true;
    pasted.today.hung = hung;
    assert_ne!(names(&pasted.on_the_wall()), before);
}

/// The roof under a notched edge ends so far past the lot as the edge's teeth stand over its last row.
#[test]
fn a_notched_roof_reaches_less_far_than_a_plain_one() {
    let mut house = a_house((12, 10), 3, BlockPurpose::Civic, 3);
    house.wear(Look::Eagle);
    house.covers.reach = vec![30.0; 12];
    let house = dealt(house);
    assert!(
        house
            .stone
            .as_ref()
            .is_some_and(crate::stone::Stone::is_notched)
    );
    let over = city_kit::NOTCHES_OVER_THE_ROOF;
    let past: Vec<(f64, f64, f64)> = lips(&house, "buildings/roof")
        .into_iter()
        .filter(|piece| piece.1 < -320.0)
        .collect();
    assert_eq!(past.len(), 12);
    assert!(
        past.iter()
            .all(|piece| (piece.1, piece.2) == (-320.0 - (30.0 - over), 30.0 - over))
    );
    let strips = lips(&house, "buildings/roof");
    let strips = strips.iter().filter(|piece| piece.2 == 30.0 - over);
    assert_eq!(strips.count(), 12, "behind the last row alone");
}

/// A thing on a roof is drawn at its scale, and a run of duct as its links say: up and down, across, and to the sides
/// that have no neighbor no farther than the joint.
#[test]
fn a_thing_on_a_roof_is_drawn_at_its_scale_and_a_duct_as_it_is_linked() {
    let size = |_: &str| Vec2::new(60.0, 30.0);
    let mut house = dealt(a_house((8, 10), 1, BlockPurpose::Industrial, 1));
    let entry = |name: &str, x| (name.to_owned(), Cell::new(x, 1));
    house
        .furnish(&[entry("exhaust_fan", 1)], &no_sizes())
        .expect("a fan");
    let fan = house.dressed(DAY_LIGHT, &size).units;
    assert_eq!(fan[0].on.size, Vec2::new(40.0, 20.0));
    let mut sections = |name: &str| {
        house
            .furnish(&[entry(name, 2)], &no_sizes())
            .expect("a run");
        let pieces = house.dressed(DAY_LIGHT, &size).units;
        let foot = house.units[0].cell.x * 32 + 16;
        let foot = Vec2::new(house.west() + f64::from(foot), 0.0);
        let rects = pieces.iter().take_while(|_| true).map(|piece| {
            let at = piece.on.position;
            (at.x() - foot.x(), piece.on.size.x(), piece.on.size.y())
        });
        rects.collect::<Vec<(f64, f64, f64)>>()
    };
    let across = sections("duct_straight");
    assert_eq!(across, [(-16.0, 32.0, 20.0), (16.0, 32.0, 20.0)]);
    let corner = sections("duct_corner");
    assert_eq!(corner, [(-5.0, 10.0, 32.0), (-16.0, 21.0, 20.0)]);
}

#[test]
fn the_power_station_is_drawn_as_a_hall_beside_its_yard() {
    let station = |rows_of_wall: i64, yard| {
        let mut station = a_house((14, 12), 3, BlockPurpose::BigBuilding, 1);
        station.height = rows_of_wall as f64 * TILE;
        station.dress_as_the_power_station(Station { door: 6, yard });
        dealt(station)
    };
    let size = |_: &str| Vec2::new(TILE, TILE);
    let count = |pieces: &[super::Piece], name: &str| {
        let these = pieces.iter().filter(|piece| piece.picture.ends_with(name));
        these.count()
    };
    let mut house = station(4, (10, 4));
    house.today.day = tuning::POWER_STATION_DAY;
    let dressed = house.dressed(DAY_LIGHT, &size);
    assert_eq!(count(&dressed.front, "station_base"), 10);
    assert_eq!(count(&dressed.front, "station_wall"), 30);
    assert_eq!(count(&dressed.front, "station_clerestory_lit"), 10);
    assert_eq!(count(&dressed.front, "wall_edge_w"), 8);
    assert_eq!(count(&dressed.front, "wall_edge_e"), 8);
    assert_eq!(count(&dressed.roof, "roof_edge_s"), 10);
    assert_eq!(count(&dressed.front, "station_door"), 1);
    // The hall is the ten columns west of the yard, from 224 px west of the middle: the band lies on the wall's fourth and
    // top row, the dark lines down the hall's first column and its last.
    let lies = |name: &str| {
        let these = dressed.front.iter();
        let these = these.filter(|piece| piece.picture.ends_with(name));
        let at = these.map(|piece| (piece.on.position.x(), piece.on.position.y()));
        at.collect::<Vec<(f64, f64)>>()
    };
    let band = lies("station_clerestory_lit");
    assert_eq!((band[0], band[9]), ((-224.0, -128.0), (64.0, -128.0)));
    assert!(band.iter().all(|it| it.1 == -128.0), "{band:?}");
    assert!(lies("wall_edge_w").iter().all(|it| it.0 == -224.0));
    assert!(lies("wall_edge_e").iter().all(|it| it.0 == 64.0));
    assert_eq!(dressed.yard.len(), 4 * 12 + 1);
    assert!(!dressed.yard.last().expect("its yard").is_mirrored);
    let dark = Light {
        has_power: false,
        ..DAY_LIGHT
    };
    let off = house.dressed(dark, &size).front;
    assert_eq!(count(&off, "station_clerestory"), 10);
    house.today.day -= 1;
    let other = house.dressed(DAY_LIGHT, &size).front;
    assert_eq!(count(&other, "station_clerestory_lit"), 0);
    let low = station(2, (0, 4));
    let dressed = low.dressed(DAY_LIGHT, &size);
    assert_eq!(count(&dressed.front, "clerestory"), 0);
    assert!(dressed.yard.last().expect("its yard").is_mirrored);
    // Three rows of wall are the fewest with a band of high windows.
    let dressed = station(3, (10, 4)).dressed(DAY_LIGHT, &size);
    assert_eq!(count(&dressed.front, "station_clerestory"), 10);
}

/// What a fire keeps from, the tall windows and the ones in stone are those of the front as it stands; where it would
/// keep from all of them it keeps from none.
#[test]
fn a_fire_is_told_what_kind_each_window_is() {
    let mut tall = DealtWindows {
        tall: vec![Cell::new(0, 1)],
        ..DealtWindows::default()
    };
    let house = settled(four_bays(BlockPurpose::Residential, 1), &mut tall);
    let told = |house: &House| house.parts(DAY_LIGHT, &no_sizes()).expect("a front");
    assert_eq!(told(&house).tall, [Cell::new(0, 1)]);
    assert!(told(&house).in_stone.is_empty());
    let mut bars = DealtWindows {
        shows: Some(WindowLook::DarkCooler),
        ..DealtWindows::default()
    };
    let cooled = settled(four_bays(BlockPurpose::Residential, 2), &mut bars);
    let kept = told(&cooled).kept_from_fire;
    let wanted: Vec<Cell> = windows_of(&cooled)
        .into_iter()
        .filter(|(level, bay)| {
            let look = cooled.window_look(*bay, *level, false);
            rows::kit_fire::leaves_out(look, *level == 0)
        })
        .map(|(level, bay)| window_at(bay, level))
        .collect();
    assert_eq!(kept.len(), wanted.len());
    assert!(
        !kept.is_empty() && kept.len() < told(&cooled).windows.len(),
        "{kept:?}"
    );
    let low = settled(a_house((8, 6), 1, BlockPurpose::Residential, 2), &mut bars);
    let all = windows_of(&low)
        .iter()
        .all(|(level, _)| rows::kit_fire::leaves_out(WindowLook::DarkCooler, *level == 0));
    assert!(!all || told(&low).kept_from_fire.is_empty());
    let mut public = a_house((12, 10), 3, BlockPurpose::Civic, 3);
    public.wear(Look::Framed);
    let public = dealt(public);
    let stone = public.stone.clone().expect("stone");
    let in_stone: Vec<Cell> = told(&public).in_stone;
    assert!(!in_stone.is_empty() && in_stone.iter().all(|cell| stone.is_in_stone(*cell)));
    let over = window_at(2, 1);
    let at = told(&public).windows;
    let (_, at) = at
        .iter()
        .find(|(cell, _)| *cell == over)
        .expect("over the way in");
    assert_eq!(*at, Vec2::new(128.0, -64.0) + stone.shift_of_a_window(over));
}

/// The stretches of a front that no roof covers to its head, and where each thing on the roof stands along it.
#[test]
fn a_fire_is_told_the_open_stretches_of_a_wall() {
    let mut house = four_bays(BlockPurpose::Residential, 1);
    cover(&mut house, &[0, 0, 6, 6, 2, 2, 0, 0]);
    let house = dealt(house);
    let told = house.parts(DAY_LIGHT, &no_sizes()).expect("a front");
    assert_eq!(told.open_wall, [(0.0, 64.0), (128.0, 256.0)]);
    let along: Vec<f64> = told.roof_units.iter().map(|unit| unit.1).collect();
    let cells = house.units.iter().flat_map(|unit| &unit.cells);
    let wanted: Vec<f64> = cells.map(|cell| f64::from(cell.x) * TILE).collect();
    assert_eq!(along, wanted);
}

/// Shifted the other way, a column's roof shows its edge at its east end.
#[test]
fn a_roof_shifted_to_the_west_shows_its_edge_to_the_east() {
    let mut house = a_house((6, 5), 1, BlockPurpose::Residential, 1);
    house.covers.goes_on = vec![0, 0, 2, 2, 0, 0];
    house.covers.shifts = vec![(2, -10.0)];
    let north = lips(&house, "buildings/roof_edge_n");
    let size = |_: &str| Vec2::new(TILE, TILE);
    let part = house
        .dressed(DAY_LIGHT, &size)
        .roof
        .into_iter()
        .filter(|piece| piece.picture == "buildings/roof_edge_n")
        .find_map(|piece| piece.part)
        .expect("a part of a lip");
    assert_eq!((part.position.x(), part.size.x()), (22.0, 10.0));
    assert!(north.contains(&(-10.0, -160.0, 32.0)), "{north:?}");
}

/// A torn sheet hangs torn beside a whole one, and a boarded shop takes the tag's own sign on its boards.
#[test]
fn a_front_draws_a_torn_sheet_torn_and_sprays_a_boarded_shop() {
    let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, 9));
    let column = house.sheet_places()[1].column();
    let mut torn = sheet(PosterState::NONE, 1);
    let drawn = |house: &mut House, hung: HungNow| {
        house.today.hung = hung;
        names(&house.on_the_wall())
    };
    let pasted = |cell| HungNow {
        posters: vec![(column, cell)],
        ..HungNow::default()
    };
    let whole = drawn(&mut house, pasted(torn));
    torn.tear = 1;
    let ragged = drawn(&mut house, pasted(torn));
    assert_ne!(whole, ragged);
    assert!(ragged[0].contains("torn"), "{ragged:?}");
    house.today.condition = Condition::Boarded;
    let column = house.sheet_places()[1].column();
    let tag = TagNow {
        sign: GraffitiSign::ClosedEye,
        picture: 2,
        shift: 0.0,
    };
    let sprayed = HungNow {
        over: vec![(column, tag)],
        ..HungNow::default()
    };
    let boards = drawn(&mut house, sprayed);
    assert_eq!(boards, ["sign_closed_eye_2_boards"]);
}

/// A run of duct reaches to the edge of its cell on the sides it goes on, and stops at the joint on the others.
#[test]
fn a_run_of_duct_reaches_the_sides_it_goes_on_to() {
    let size = |_: &str| Vec2::new(TILE, TILE);
    let mut house = dealt(a_house((8, 10), 1, BlockPurpose::Industrial, 1));
    let entry = [("duct_corner".to_owned(), Cell::new(2, 1))];
    house.furnish(&entry, &no_sizes()).expect("a run");
    let mut spans = |links: u32| {
        house.units[0].links = Some(links);
        let pieces = house.dressed(DAY_LIGHT, &size).units;
        // The run's cell is the second row over a wall of two: its floor line lies three rows up from the house's foot.
        let foot = Vec2::new(house.west() + 2.0 * TILE + 16.0, -3.0 * TILE);
        let spans = pieces.iter().map(|piece| {
            let at = piece.on.position - foot;
            (at.x(), at.y(), piece.on.size.x(), piece.on.size.y())
        });
        spans.collect::<Vec<_>>()
    };
    // West, east, south, north are 1, 2, 4 and 8.
    let wide = |links| {
        spans(links)
            .iter()
            .map(|it| (it.0, it.2))
            .collect::<Vec<_>>()
    };
    let mut wide = wide;
    assert_eq!(wide(1), [(-16.0, 21.0)]);
    assert_eq!(wide(2), [(-5.0, 21.0)]);
    assert_eq!(wide(3), [(-16.0, 32.0)]);
    assert_eq!(wide(0), [(-6.0, 12.0)]);
    assert_eq!(wide(4), [(-5.0, 10.0), (-6.0, 12.0)]);
    assert_eq!(wide(12), [(-5.0, 10.0), (-6.0, 12.0)]);
    // How high over that floor line each section lies and how tall it is: the level one, the stub of a run that goes
    // neither west nor east, and over the stub the upright one, half as tall to the south as to the north.
    let mut high = |links| {
        spans(links)
            .iter()
            .map(|it| (it.1, it.3))
            .collect::<Vec<_>>()
    };
    assert_eq!(high(3), [(-20.0, 20.0)]);
    assert_eq!(high(0), [(-9.0, 9.0)]);
    assert_eq!(high(4), [(-24.0, 16.0), (-9.0, 9.0)]);
    assert_eq!(high(8), [(-40.0, 32.0), (-9.0, 9.0)]);
}

/// Which ends of a front a rain pipe runs down is picked by the house's color.
#[test]
fn a_houses_color_picks_where_its_pipes_run() {
    let pipes = |variant| dealt(four_bays(BlockPurpose::Industrial, variant)).pipe_ends();
    assert_eq!(pipes(0), [false]);
    assert_eq!(pipes(3), [true]);
    assert_eq!(pipes(6), [false, true]);
    assert_eq!(pipes(9), [false]);
}

/// No sheet hangs on a corner's stones, on a front that ends in half a bay of blank wall too.
#[test]
fn a_sheet_keeps_off_the_corner_stones() {
    let (mut met, mut at_the_end) = (0, 0);
    for variant in 0..300 {
        for tiles in [12, 11] {
            let mut house = a_house((tiles, 10), 3, BlockPurpose::Civic, variant);
            house.wear(Look::Framed);
            let house = dealt(house);
            let stone = house.stone.as_ref().expect("a public building");
            if !stone.has_corner_stones() {
                continue;
            }
            met += 1;
            // Half the stones' 32 px and half the sheet's 22.
            for place in house.sheet_places() {
                if place.ground == Ground::Wall {
                    let x = place.at.x();
                    assert!(
                        x >= 27.0 && x <= house.width() - 27.0,
                        "{variant} {tiles} {x}"
                    );
                    at_the_end += usize::from(x > house.width() - 64.0);
                }
            }
        }
    }
    assert!(met > 50 && at_the_end > 0, "{met} {at_the_end}");
}

/// Some open shops have wall enough before them for a sign, and a sheet pasted in a row with none under it hangs alone.
#[test]
fn a_shop_has_room_for_a_sign_and_nothing_lies_under_a_single_sheet() {
    let mut signs = 0;
    for variant in 0..40 {
        let mut house = dealt(a_house((24, 10), 3, BlockPurpose::Commercial, variant));
        signs += house
            .sheet_places()
            .iter()
            .filter(|place| place.ground == Ground::Glass && place.takes_a_sign())
            .count();
        house.today.condition = Condition::Boarded;
        let places = house.sheet_places();
        house.today.hung = HungNow {
            posters: vec![(places[2].column(), sheet(PosterState::NONE, 1))],
            ..HungNow::default()
        };
        assert_eq!(house.on_the_wall().len(), 1, "{variant}");
    }
    assert!(signs > 0);
}

#[test]
fn a_service_bulkhead_is_drawn_a_third_larger_than_its_picture() {
    let size = |_: &str| Vec2::new(60.0, 30.0);
    let mut house = dealt(a_house((8, 10), 1, BlockPurpose::Civic, 1));
    let entry = [("service_bulkhead".to_owned(), Cell::new(1, 1))];
    house.furnish(&entry, &no_sizes()).expect("a bulkhead");
    let drawn = house.dressed(DAY_LIGHT, &size).units;
    assert_eq!(drawn[0].on.size, Vec2::new(80.0, 40.0));
}
