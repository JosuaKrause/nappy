//! The parts of a house's front against the pictures they name, carried over from `tests/test_city_kit.gd`: what
//! the step that builds a front from them rests on. Every part has its picture on the family's page and every
//! picture is some part's, each lies where its ground point says, what fills a hole of the wall fits its bays
//! and its floor, what runs along a wall is a bay wide, a sheet goes only where the wall or the shop has room
//! for it, and what the parts settle about laying them holds in their pictures.
//!
//! **A ground point, a width and an opening are held twice**, so that neither a number nor a picture moves
//! alone: to `places.json`, `places_stone.json` and `places_carved.json`, which the render writes from the models
//! beside the pictures, and to the pixels.

mod recorded;

use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;

use base::floats::{ceili, floori, fposmod, roundi, signf};
use base::front_grid::{BAY_TILES, FLOOR_TILES, FrontGrid};
use base::palette::GRAFFITI_PAIRS;
use base::tuning::TILE_SIZE;
use base::{Json, Rect, Vec2};

use super::drawn_art::{self, Picture};
use super::*;
use crate::ground_kit;

const FOLDER: &str = "illustrated/house-fronts";
/// The rows a sheet covers over the sidewalk, and half its width.
const SHEET_ROWS: (i64, i64) = (25, 47);
const SHEET_HALF: f64 = 10.0;
/// The alpha from which a pixel is a thing and not the shade it throws on the wall.
const SOLID: f64 = 0.75;
/// The same for how far a thing reaches, clear of the soot on a wall, which is darker than any shade.
const SURE: u8 = 230;
/// How many px over a floor's line the ledge at its head reaches: the most the soot under it may.
const OVER_THE_HEAD: f64 = 7.0;

/// Every key of a table in the order of its enum, which is the order the old game counts them in.
fn keys<K: Ord + Copy, V>(table: &[(K, V)]) -> Vec<K> {
    let mut keys: Vec<K> = table.iter().map(|(key, _)| *key).collect();
    keys.sort();
    keys
}

fn name_of(part: &Part) -> String {
    part.picture()
        .rsplit('/')
        .next()
        .expect("a name")
        .to_owned()
}

fn image_of(part: &Part) -> Rc<Picture> {
    drawn_art::picture(part.picture())
}

/// Where a part's picture lies from its ground point.
fn drawn(part: &Part) -> Rect {
    Rect::at(-part.ground_point(), image_of(part).size())
}

/// The rectangle round the pixels of a part's picture that are `at_least` so opaque (of 255), from its ground
/// point.
fn reach_of(part: &Part, at_least: u8) -> Rect {
    let image = image_of(part);
    let (mut low, mut high) = ((image.width(), image.height()), (0, 0));
    let shown = part.piece_on_a_house(image.size(), part.ground_point().x(), f64::INFINITY);
    for row in floori(shown.position.y())..image.height() {
        for column in 0..image.width() {
            if image.pixel(column, row)[3] >= at_least {
                low = (low.0.min(column), low.1.min(row));
                high = (high.0.max(column + 1), high.1.max(row + 1));
            }
        }
    }
    let low_at = Vec2::new(low.0 as f64, low.1 as f64);
    let high_at = Vec2::new(high.0 as f64, high.1 as f64);
    Rect::at(low_at - part.ground_point(), high_at - low_at)
}

fn doors() -> Vec<Part> {
    keys(DOORS)
        .into_iter()
        .flat_map(|which| [door(which, false, false), door(which, true, false)])
        .collect()
}

fn boarded_doors() -> Vec<Part> {
    keys(DOORS)
        .into_iter()
        .filter(|&which| which != Door::Burnt)
        .map(boarded_door)
        .collect()
}

fn ground_floor_windows() -> Vec<Part> {
    let mut windows = Vec::new();
    for look in keys(WINDOWS) {
        if has_a_machine(look) {
            windows.extend(keys(CAGES).into_iter().map(|cage| window(look, true, cage)));
        } else if has_bars(look) || look == WindowLook::Boarded {
            windows.push(window(look, true, Cage::Box));
        }
    }
    windows
}

fn strips(burnt: bool) -> Vec<Part> {
    keys(STRIPS)
        .into_iter()
        .flat_map(|which| [strip(which, burnt, 0), strip(which, burnt, 1)])
        .collect()
}

fn stone_strips(burnt: bool) -> Vec<Part> {
    keys(STONE_STRIPS)
        .into_iter()
        .map(|which| stone_strip(which, burnt))
        .collect()
}

/// The stone of a public building's front.
fn stone(burnt: bool) -> Vec<Part> {
    let mut made = vec![
        smooth_stone(burnt),
        corner_stones(false, burnt),
        corner_stones(true, burnt),
    ];
    made.extend(stone_strips(burnt));
    made.extend(keys(ENTRANCES).into_iter().map(|w| entrance(w, burnt)));
    made.extend(keys(SURROUNDS).into_iter().map(|w| surround(w, burnt)));
    for which in keys(BAY_RELIEFS) {
        made.push(bay_relief(which, burnt));
        made.push(small_relief(which, burnt));
    }
    made
}

/// What stands at a public building's ledge, the crouched eagle from both halves of a front.
fn at_the_ledge(burnt: bool) -> Vec<Part> {
    let mut standing = vec![
        gargoyle(BAY, 4.0 * BAY, burnt),
        gargoyle(3.0 * BAY, 4.0 * BAY, burnt),
    ];
    standing.extend(keys(ORNAMENTS).into_iter().map(|w| on_the_ledge(w, burnt)));
    standing
}

fn carved(burnt: bool) -> Vec<Part> {
    let mut made = vec![pier(true, burnt), pier(false, burnt)];
    made.extend(
        keys(RELIEFS)
            .into_iter()
            .map(|w| over_the_portico(w, burnt)),
    );
    made.extend(
        keys(ROOF_EDGES)
            .into_iter()
            .map(|w| round_the_roof(w, burnt)),
    );
    made.extend(at_the_ledge(burnt));
    made
}

/// Every part there is, by asking the table for each in turn.
fn every_part() -> Vec<Part> {
    let mut parts = doors();
    parts.extend(boarded_doors());
    parts.extend([
        portico(false, false),
        portico(true, false),
        portico(true, true),
        burnt_shop(false),
        bricks(),
        edge(),
        her_gardens_shadow(),
    ]);
    for goods in keys(GOODS) {
        for trade in keys(TRADES) {
            parts.push(shop(goods, trade, false));
            parts.push(shop(goods, trade, true));
        }
    }
    for look in keys(WINDOWS) {
        parts.push(window(look, false, Cage::Box));
    }
    parts.extend(ground_floor_windows());
    for within_reach in [false, true] {
        for burnt in [false, true] {
            let made = wall_machine(WindowLook::DarkBathroomTowels, within_reach, burnt);
            parts.push(made.expect("a machine under a plain window"));
        }
    }
    for which in [
        Escape::Flight,
        Escape::FlightWithAPot,
        Escape::Lowest,
        Escape::LowestWithAPot,
    ] {
        parts.push(escape(which));
    }
    for burnt in [false, true] {
        for on_the_ground in [false, true] {
            parts.push(pipe(on_the_ground, burnt));
            parts.push(her_door(burnt, on_the_ground, false));
            parts.push(her_door(burnt, on_the_ground, true));
        }
        parts.push(her_garden(burnt));
        parts.extend(strips(burnt));
        parts.extend(stone(burnt));
        parts.extend(carved(burnt));
    }
    for which in keys(SHEETS) {
        parts.push(sheet(which));
        parts.extend((0..TEARS).map(|tear| torn_sheet(which, tear)));
    }
    for pair in 0..GRAFFITI_PAIRS.len() as i64 {
        parts.push(small_sprout(pair));
        for which in keys(SIGNS) {
            for on in [Ground::Wall, Ground::Shutter, Ground::Boards, Ground::Paper] {
                parts.push(sprayed(&which, pair, on));
            }
        }
    }
    parts
}

fn none_of(wrong: &[String], what: &str) {
    let shown = &wrong[..wrong.len().min(8)];
    assert!(wrong.is_empty(), "{what} ({}: {shown:?})", wrong.len());
}

#[test]
fn parts_and_pictures_are_the_same_set() {
    let baked = drawn_art::members_of("house_fronts");
    let mut named = BTreeSet::new();
    let mut unbaked = Vec::new();
    for part in every_part() {
        if !drawn_art::has_picture(part.picture()) || !baked.contains(part.picture()) {
            unbaked.push(name_of(&part));
        }
        named.insert(name_of(&part));
    }
    none_of(
        &unbaked,
        "every part's picture is baked on the family's page",
    );
    let nobodys: Vec<String> = drawn_art::pictures_in(FOLDER)
        .into_iter()
        .filter(|file| !named.contains(file))
        .collect();
    none_of(&nobodys, "every picture of the family is a part's");
}

/// The numbers the render wrote from the models, by part: in px, its ground point on its picture, how many bays
/// it is modelled in, and its openings from the ground point.
fn models_places() -> BTreeMap<String, Json> {
    let mut places = BTreeMap::new();
    for file in ["places.json", "places_stone.json", "places_carved.json"] {
        let written = drawn_art::json(&format!("{FOLDER}/{file}"));
        for (name, place) in written.as_record().expect("parts by name").iter() {
            places.insert(name.clone(), place.clone());
        }
    }
    places
}

/// Whether two rectangles are the same but for what is left of a pixel at each end.
fn is_that_to_a_pixel(a: Rect, b: Rect) -> bool {
    let start = (a.position - b.position).abs();
    let end = (a.end() - b.end()).abs();
    start.x().max(start.y()).max(end.x().max(end.y())) < 1.0
}

#[test]
fn the_table_has_the_models_numbers() {
    let places = models_places();
    let mut wrong = Vec::new();
    let mut openings = 0;
    let mut named = BTreeSet::new();
    for part in every_part() {
        let name = name_of(&part);
        named.insert(name.clone());
        let Some(place) = places.get(&name) else {
            wrong.push(format!("{name} has no place"));
            continue;
        };
        let foot = drawn_art::numbers(place.get("ground_point"));
        if part.ground_point() != Vec2::new(foot[0], foot[1]) {
            wrong.push(format!("{name} stands at {foot:?}"));
        }
        if let Some(bays) = place.get("bays").and_then(Json::as_i64)
            && part.bays() != bays
        {
            wrong.push(format!("{name} is {bays} bays wide"));
        }
        let holes: Vec<Vec<f64>> = place
            .get("openings")
            .and_then(Json::as_list)
            .map(|list| {
                list.iter()
                    .map(|hole| drawn_art::numbers(Some(hole)))
                    .collect()
            })
            .unwrap_or_default();
        if part.openings().len() != holes.len() {
            wrong.push(format!("{name} has {} openings", holes.len()));
            continue;
        }
        for (mine, hole) in part.openings().iter().zip(&holes) {
            let modelled = Rect::new(hole[0], hole[1], hole[2], hole[3]);
            openings += 1;
            if !is_that_to_a_pixel(*mine, modelled) {
                wrong.push(format!("{name} opens at {modelled:?}"));
            }
        }
    }
    for name in places.keys() {
        if !named.contains(name) {
            wrong.push(format!("{name} is no part"));
        }
    }
    assert!(openings > 0, "some openings were asked");
    none_of(
        &wrong,
        "the table has each part's ground point, width and openings",
    );
}

/// Where the solid pixels of a part have to stand from its ground point, by its name, for those that are no
/// window, shop, door or sheet.
const BODIES: &[(&str, Rect)] = &[
    ("wall_cooler", Rect::new(21.0, -12.0, 22.0, 11.0)),
    ("wall_cooler_caged", Rect::new(21.0, -12.0, 22.0, 11.0)),
    ("wall_cooler_burnt", Rect::new(21.0, -12.0, 22.0, 11.0)),
    (
        "wall_cooler_caged_burnt",
        Rect::new(21.0, -12.0, 22.0, 11.0),
    ),
    ("portico", Rect::new(19.0, -79.0, 89.0, 81.0)),
    ("portico_burnt", Rect::new(19.0, -79.0, 89.0, 81.0)),
    ("portico_burnt_top", Rect::new(19.0, -79.0, 89.0, 81.0)),
    // The balcony is 92 px long, before the middle of its two bays; the lowest has its ladder west of it.
    ("escape_a", Rect::new(18.0, -39.0, 92.0, 96.0)),
    ("escape_b", Rect::new(18.0, -39.0, 92.0, 96.0)),
    ("escape_landing_a", Rect::new(6.0, -60.0, 104.0, 63.0)),
    ("escape_landing_b", Rect::new(6.0, -60.0, 104.0, 63.0)),
    ("bricks", Rect::new(0.0, -192.0, 256.0, 192.0)),
    ("plinth", Rect::new(0.0, -9.0, 64.0, 10.0)),
    // Right under the line of the floor over it.
    ("course", Rect::new(0.0, -63.0, 64.0, 4.0)),
    // Over the wall's head, and 3 px down it.
    ("cornice", Rect::new(0.0, -6.0, 64.0, 9.0)),
    // A relief leaves 9 px or more of its two bays free on each side; what stands on a line has it in its middle.
    ("over_portico_ox", Rect::new(9.0, -53.0, 110.0, 39.0)),
    ("over_portico_eagle", Rect::new(13.0, -48.0, 102.0, 42.0)),
    ("over_portico_wreaths", Rect::new(11.0, -51.0, 106.0, 39.0)),
    ("notched_side_west", Rect::new(0.0, -32.0, 7.0, 32.0)),
    ("notched_side_east", Rect::new(25.0, -32.0, 7.0, 32.0)),
    ("notched_back", Rect::new(0.0, -7.0, 32.0, 18.0)),
    ("notched_corner_west", Rect::new(0.0, -7.0, 32.0, 31.0)),
    ("notched_corner_east", Rect::new(0.0, -7.0, 32.0, 31.0)),
    ("notched", Rect::new(0.0, -13.0, 64.0, 16.0)),
    ("head_visor", Rect::new(-10.0, -18.0, 20.0, 33.0)),
    ("head_ribbed", Rect::new(-10.0, -18.0, 20.0, 33.0)),
    ("lion", Rect::new(-9.0, -3.0, 18.0, 13.0)),
    ("gargoyle_west", Rect::new(-13.0, -31.0, 27.0, 37.0)),
    ("gargoyle_east", Rect::new(-14.0, -31.0, 27.0, 37.0)),
    ("pier", Rect::new(-9.0, -64.0, 18.0, 64.0)),
    ("pier_foot", Rect::new(-10.0, -64.0, 19.0, 60.0)),
    ("pipe", Rect::new(5.0, -64.0, 6.0, 68.0)),
    ("pipe_on", Rect::new(5.0, -64.0, 6.0, 64.0)),
    ("edge", Rect::new(0.0, -64.0, 1.0, 64.0)),
    ("stone_wall", Rect::new(0.0, -64.0, 256.0, 64.0)),
    ("base", Rect::new(0.0, -8.0, 64.0, 9.0)),
    ("stone_ledge", Rect::new(0.0, -67.0, 64.0, 10.0)),
    ("balustrade", Rect::new(0.0, -75.0, 64.0, 19.0)),
    ("quoins_west", Rect::new(0.0, -64.0, 15.0, 64.0)),
    ("quoins_east", Rect::new(1.0, -64.0, 15.0, 64.0)),
    ("entrance_vase", Rect::new(23.0, -89.0, 82.0, 91.0)),
    ("entrance_framed", Rect::new(20.0, -128.0, 88.0, 130.0)),
    ("entrance_face", Rect::new(28.0, -84.0, 72.0, 86.0)),
    ("surround_round", Rect::new(4.0, -64.0, 56.0, 52.0)),
    ("surround_pointed", Rect::new(5.0, -64.0, 54.0, 52.0)),
    ("surround_garland", Rect::new(9.0, -68.0, 46.0, 56.0)),
    ("relief_horns", Rect::new(8.0, -53.0, 48.0, 35.0)),
    ("relief_roundel", Rect::new(11.0, -56.0, 42.0, 43.0)),
    ("relief_horns_small", Rect::new(-11.0, -43.0, 22.0, 13.0)),
    ("relief_roundel_small", Rect::new(-11.0, -47.0, 22.0, 22.0)),
    ("her_garden_west", Rect::new(0.0, -99.0, 128.0, 99.0)),
    ("her_garden_east", Rect::new(0.0, -75.0, 128.0, 75.0)),
    ("her_gardens_shadow", Rect::new(-11.0, -43.0, 331.0, 74.0)),
];

fn body_of(part: &Part) -> Rect {
    let name = name_of(part);
    if name.starts_with("window_") {
        // Its stone: a jamb of 3 px, a head of 6, a sill of 7.
        return part.openings()[0].grow_individual(3.0, 6.0, 3.0, 7.0);
    }
    if name.starts_with("shop_") {
        // Its sill lies 2 px out on the sidewalk.
        return Rect::new(0.0, -FLOOR, part.bays() as f64 * BAY, FLOOR + 2.0);
    }
    if name.starts_with("door_steel") {
        return Rect::new(9.0, -60.0, 52.0, 63.0);
    }
    if name.starts_with("door_") || name.starts_with("her_door_") {
        // With its bells and its lamp.
        return Rect::new(1.0, -64.0, 60.0, 68.0);
    }
    if name.starts_with("poster_") || name.starts_with("sign_") {
        // A sheet, or paint cut to one.
        return Rect::new(-SHEET_HALF, -46.0, SHEET_HALF * 2.0, 20.0);
    }
    let found = |wanted: &str| BODIES.iter().find(|(of, _)| *of == wanted).map(|b| b.1);
    let whole = name.strip_suffix("_a").unwrap_or(&name);
    let whole = whole.strip_suffix("_b").unwrap_or(whole);
    let whole = whole.strip_suffix("_burnt").unwrap_or(whole);
    found(&name)
        .or_else(|| found(whole))
        .unwrap_or_else(|| panic!("no body for {name}"))
}

/// **Where a thing's solid pixels stand from its ground point**, and that they reach no more than 2 px past
/// that. A window's stone lies round its opening, a shop fills its bays and its floor, and every other kind has
/// its rectangle above as its picture shows it. Nearly every picture that moves on its canvas by a pixel fails;
/// less closely held are a sheet and a sign, which may move 1 to 2 px up or down, and a burnt pipe and a boarded
/// up window, 1 px to a side.
#[test]
fn every_picture_stands_where_its_ground_point_says() {
    let mut astray = Vec::new();
    for part in every_part() {
        let name = name_of(&part);
        let reach = reach_of(&part, SURE);
        if name.starts_with("sign_") && !name.ends_with("_paper") || name.starts_with("sign_small")
        {
            // Paint of any shape: on the middle of its place, at a sheet's height.
            if reach.position.x() != -reach.end().x() || (reach.center().y() + 38.0).abs() > 2.0 {
                astray.push(format!("{name} {reach:?}"));
            }
            continue;
        }
        let body = body_of(&part);
        if !reach.encloses(body) || !body.grow(2.0).encloses(reach) {
            astray.push(format!("{name} {reach:?}, not {body:?}"));
        }
    }
    none_of(&astray, "every picture stands where its ground point says");
}

#[test]
fn what_fills_the_wall_fits_the_grid() {
    let grid = FrontGrid::new(BAY_TILES, FLOOR_TILES);
    assert!(
        grid.bay_width() == BAY && grid.floor_height() == FLOOR,
        "the kit is modelled for a bay and a floor of two tiles"
    );
    let mut outside = Vec::new();
    let mut open = 0;
    for part in every_part() {
        for &hole in part.openings() {
            open += 1;
            let cell = Rect::new(0.0, -FLOOR, grid.width_of(part.bays()), FLOOR);
            if !cell.encloses(hole) || !drawn(&part).encloses(hole) {
                outside.push(name_of(&part));
            }
        }
    }
    assert!(open > 0, "some parts have openings");
    none_of(
        &outside,
        "every opening is in its part's bays, floor and picture",
    );
    for goods in keys(GOODS) {
        assert_eq!(
            shop(goods, Trade::Awning, false).bays(),
            grid.shop_bays(),
            "a shop takes the bays the grid gives a shop"
        );
    }
}

#[test]
fn strips_and_bricks_meet_themselves() {
    let mut all = strips(false);
    all.extend(strips(true));
    all.extend(stone_strips(false));
    all.extend(stone_strips(true));
    for part in all {
        let drawn = drawn(&part);
        assert!(
            drawn.position.x() == 0.0 && drawn.size.x() == BAY,
            "{} is a bay wide, from the bay's west end",
            name_of(&part)
        );
    }
    assert_eq!(
        HALF_BAY, TILE_SIZE as f64,
        "the half bay covers the one tile a front of odd width has over"
    );
    let bricks = drawn(&bricks());
    assert!(
        bricks.end().y() == 0.0
            && fposmod(bricks.size.x(), BAY) == 0.0
            && fposmod(bricks.size.y(), FLOOR) == 0.0,
        "the bricks are whole bays by whole floors, standing on the line"
    );
}

/// How many px of `part`'s picture in `within`, from its ground point, are not wood or the dark between two
/// planks: iron and glass have more blue than red, and wall has nothing drawn on it.
fn px_that_are_no_board(part: &Part, within: Rect) -> usize {
    let image = image_of(part);
    let from = (within.position + part.ground_point()).to_cell();
    let mut found = 0;
    for y in i64::from(from.y)..i64::from(from.y) + within.size.y() as i64 {
        for x in i64::from(from.x)..i64::from(from.x) + within.size.x() as i64 {
            let [r, _, b, a] = image.pixel(x, y);
            found += usize::from(a < SURE || b > r);
        }
    }
    found
}

fn sheet_over(at: Vec2) -> Rect {
    Rect::new(
        at.x() - SHEET_HALF,
        at.y() - SHEET_ROWS.1 as f64,
        SHEET_HALF * 2.0,
        (SHEET_ROWS.1 - SHEET_ROWS.0) as f64,
    )
}

#[test]
fn a_sheet_hangs_where_there_is_room() {
    let between = window(WindowLook::DarkBathroomTowels, true, Cage::Box);
    assert!(
        between.bare_east() + between.bare_west() >= WALL_FOR_A_SHEET,
        "a sheet hangs between two windows"
    );
    // A sheet has the wall it covers, and two beside each other do not touch: settings alone, so the build holds it.
    const { assert!(WALL_FOR_A_SHEET >= SHEET_HALF * 2.0 && SHEETS_APART >= SHEET_HALF * 2.0) };
    for door in doors() {
        assert!(
            door.sheet_places().is_empty(),
            "no sheet hangs on {}",
            name_of(&door)
        );
    }
    for goods in keys(GOODS) {
        for trade in keys(TRADES) {
            let front = shop(goods, trade, false);
            let places = front.sheet_places();
            for (i, place) in places.iter().enumerate() {
                assert!(
                    place.x() >= SHEET_HALF
                        && place.x() <= front.bays() as f64 * BAY - SHEET_HALF
                        && (i == 0 || place.x() - places[i - 1].x() >= SHEET_HALF * 2.0),
                    "sheet {i} is whole on {} and beside the others",
                    name_of(&front)
                );
            }
            assert!(
                places.contains(&front.sign_place()),
                "a sign goes on {} where a sheet may hang",
                name_of(&front)
            );
            let open = shop(goods, Trade::Awning, false);
            assert_eq!(
                floori(front.sign_place().x() / TILE_SIZE as f64),
                floori(open.sign_place().x() / TILE_SIZE as f64),
                "and over the same tile of sidewalk on {} as on the open shop",
                name_of(&front)
            );
        }
    }
    let mut boards = 0;
    for part in ground_floor_windows() {
        let places = part.sheet_places();
        let Some(&hung) = places.first() else {
            continue;
        };
        boards += 1;
        let covered = sheet_over(hung).grow(3.0);
        assert_eq!(
            px_that_are_no_board(&part, covered),
            0,
            "a sheet on {} has boards behind it and round it",
            name_of(&part)
        );
    }
    assert_eq!(boards, 1, "a sheet hangs on the boarded window alone");
    let doorway = door(Door::Green, false, false).openings()[0];
    for boarded in boarded_doors() {
        let places = boarded.sheet_places();
        assert!(
            boarded.openings().is_empty() && places.len() == 1,
            "a sheet hangs on {}",
            name_of(&boarded)
        );
        assert!(
            doorway.encloses(sheet_over(places[0])) && places[0].y() == 0.0,
            "in the doorway, as high as on the wall ({})",
            name_of(&boarded)
        );
    }
}

/// Her steps are the ground's and lie under the shadow of her two gardens, which leaves them out.
#[test]
fn the_shadow_of_her_gardens_leaves_her_steps_out() {
    let part = her_gardens_shadow();
    let shadow = image_of(&part);
    let steps = drawn_art::picture(&format!("{}her_steps", ground_kit::FOLDER));
    let from = (Vec2::new(BAY * 2.0, -(steps.height() as f64)) + part.ground_point()).to_cell();
    let (left, top) = (i64::from(from.x), i64::from(from.y));
    let mut shaded = 0;
    for y in (-top).max(0)..steps.height() {
        for x in 0..steps.width() {
            shaded +=
                usize::from(steps.pixel(x, y)[3] == 255 && shadow.pixel(left + x, top + y)[3] > 0);
        }
    }
    assert!(
        shaded == 0 && shadow.pixel(left - 1, top + steps.height())[3] > 0,
        "no shadow of the gardens on her steps ({shaded} px), and some beside them"
    );
}

/// What the table calls bare wall holds nothing of the part at a sheet's height but the shade it throws.
#[test]
fn the_bare_wall_is_bare() {
    let mut parts = doors();
    parts.extend(boarded_doors());
    parts.extend(ground_floor_windows());
    parts.extend([
        portico(false, false),
        portico(true, false),
        portico(true, true),
        her_door(false, false, false),
    ]);
    parts.extend(
        stone(false)
            .into_iter()
            .chain(stone(true))
            .filter(|part| part.bare_west() > 0.0),
    );
    for part in parts {
        let image = image_of(&part);
        let wide = roundi(part.bays() as f64 * BAY);
        let foot = part.ground_point().to_cell();
        let mut met = 0;
        for column in 0..wide {
            let at_column = column as f64;
            if at_column >= part.bare_west() && at_column < wide as f64 - part.bare_east() {
                continue;
            }
            for row in SHEET_ROWS.0..SHEET_ROWS.1 {
                let (x, y) = (i64::from(foot.x) + column, i64::from(foot.y) - row - 1);
                if image.has(x, y) && image.alpha(x, y) > SOLID {
                    met += 1;
                }
            }
        }
        assert_eq!(
            met,
            0,
            "the wall beside {} is bare where the table says so",
            name_of(&part)
        );
    }
}

/// The soot over a burnt window ends on the ledge where the window is one for the floor right under it, and would
/// stand on the roof behind it where it is another floor's: what the two kinds are for.
#[test]
fn soot_under_the_ledge_ends_on_it() {
    let under = [
        window(WindowLook::BurntUnderTheLedge, false, Cage::Box),
        window(WindowLook::BurntUnderTheLedge, true, Cage::Box),
        window(WindowLook::TallBurntUnderTheLedge, false, Cage::Box),
        door(Door::Burnt, false, true),
        burnt_shop(true),
    ];
    let over = [
        window(WindowLook::Burnt, false, Cage::Box),
        door(Door::Burnt, false, false),
        burnt_shop(false),
        window(WindowLook::Burnt, true, Cage::Box),
        window(WindowLook::TallBurnt, false, Cage::Box),
    ];
    let ledge = reach_of(&strip(Strip::Ledge, false, 0), 1);
    assert_eq!(
        ledge.position.y(),
        -OVER_THE_HEAD,
        "the ledge reaches so far over the wall's head"
    );
    let limit = -FLOOR - OVER_THE_HEAD;
    for part in under {
        assert!(
            reach_of(&part, 1).position.y() >= limit,
            "the soot of {} ends on the ledge",
            name_of(&part)
        );
    }
    for part in over {
        assert!(
            reach_of(&part, 1).position.y() < limit,
            "{} is for a floor with another over it",
            name_of(&part)
        );
    }
    let bare = reach_of(&portico(false, false), 1).position.y();
    assert_eq!(
        reach_of(&portico(true, true), 1).position.y(),
        bare,
        "nothing but its stone stands over the ledge of a burnt portico on a house of one floor"
    );
    assert!(
        reach_of(&portico(true, false), 1).position.y() < bare,
        "and its soot is for a floor over it"
    );
}

/// How bright a part's picture is where one sees into the house, the mean over each of its openings by itself: a
/// shop whose door is dark and whose window is lit is no dark shop.
fn brightness_inside(part: &Part) -> Vec<f64> {
    let image = image_of(part);
    part.openings()
        .iter()
        .map(|opening| {
            let seen = Rect::at(opening.position + part.ground_point(), opening.size).to_cells();
            let mut sum = 0.0;
            for y in seen.position.y..seen.end().y {
                for x in seen.position.x..seen.end().x {
                    sum += image.luminance(x.into(), y.into());
                }
            }
            sum / seen.area() as f64
        })
        .collect()
}

/// With the power out each part that has a lamp is darker inside, stands where it stood and leaves the same
/// openings, and a part with none stays the picture it is.
#[test]
fn the_power_out_puts_out_every_light() {
    let mut pairs = Vec::new();
    for which in keys(DOORS) {
        if which == Door::Burnt {
            assert_eq!(
                door(which, true, false).picture(),
                door(which, false, false).picture(),
                "a burnt door has no light"
            );
            continue;
        }
        pairs.push((door(which, false, false), door(which, true, false)));
    }
    for goods in keys(GOODS) {
        for trade in [Trade::Awning, Trade::Board] {
            pairs.push((shop(goods, trade, false), shop(goods, trade, true)));
        }
        for trade in [Trade::Shut, Trade::Boarded] {
            assert_eq!(
                shop(goods, trade, true).picture(),
                shop(goods, trade, false).picture(),
                "{} has no light",
                name_of(&shop(goods, trade, false))
            );
        }
    }
    for open in [false, true] {
        for sealed in [false, true] {
            pairs.push((her_door(open, sealed, false), her_door(open, sealed, true)));
        }
    }
    for (lit, dark) in pairs {
        let name = name_of(&dark);
        let (without, with) = (brightness_inside(&dark), brightness_inside(&lit));
        for (opening, (without, with)) in without.iter().zip(&with).enumerate() {
            assert!(
                without < with,
                "{name} has its lamps off in opening {opening} ({without}, {with})"
            );
        }
        assert!(
            drawn(&dark) == drawn(&lit)
                && dark.openings() == lit.openings()
                && dark.sheet_places() == lit.sheet_places(),
            "{name} stands where the lit one does"
        );
    }
}

#[test]
fn what_is_laid_over_the_ledge() {
    for look in keys(WINDOWS) {
        let part = window(look, false, Cage::Box);
        let sooty = reach_of(&part, 1).position.y() < -FLOOR;
        assert_eq!(
            part.goes_over_the_ledge(),
            sooty,
            "{} goes over the ledge if its soot does, and else into its shade",
            name_of(&part)
        );
    }
    let mut under = strips(false);
    under.extend(strips(true));
    under.extend([pipe(true, false), pipe(false, false), edge(), bricks()]);
    for part in under {
        assert!(
            !part.goes_over_the_ledge(),
            "the ledge covers {}",
            name_of(&part)
        );
    }
    let mut over = doors();
    over.extend([portico(false, false), burnt_shop(false)]);
    for part in over {
        assert!(
            part.goes_over_the_ledge(),
            "{} stands out over the ledge",
            name_of(&part)
        );
    }
}

/// What shows on a house so wide of a part with its ground point `west` px from the house's west end: its solid
/// pixels, from that end.
fn on_a_house(part: &Part, west: f64, house_width: f64) -> Rect {
    let piece = part.piece_on_a_house(drawn(part).size, west, house_width);
    Rect::new(
        west - part.ground_point().x() + piece.position.x(),
        0.0,
        piece.size.x(),
        1.0,
    )
}

#[test]
fn a_house_cuts_what_it_lays_at_its_ends() {
    let wide = 2.0 * BAY + HALF_BAY;
    let front = shop(Goods::Cafe, Trade::Awning, false);
    let laid = on_a_house(&front, 0.0, wide);
    assert!(
        drawn(&front).position.x() < 0.0 && laid.position.x() == 0.0,
        "the line at a shop's foot is cut at the house's west end"
    );
    assert!(
        laid.end().x() == drawn(&front).end().x() && laid.end().x() > front.bays() as f64 * BAY,
        "and runs on over the wall beside the shop"
    );
    let laid = on_a_house(&front, 0.0, front.bays() as f64 * BAY);
    assert_eq!(
        laid.end().x(),
        front.bays() as f64 * BAY,
        "and is cut at the east end"
    );
    let laid = on_a_house(&strip(Strip::Band, false, 0), 2.0 * BAY, wide);
    assert!(
        laid.end().x() == wide && laid.size.x() == HALF_BAY,
        "the half bay is half a strip"
    );
    for burnt in [false, true] {
        for part in [pipe(true, burnt), pipe(false, burnt)] {
            let iron = reach_of(&part, SURE);
            let from_the_west = part.at_the_end(false, wide) + iron.position.x();
            let from_the_east = wide - part.at_the_end(true, wide) - iron.end().x();
            assert!(
                from_the_west >= 0.0
                    && from_the_east >= 0.0
                    && from_the_west < HALF_BAY * 0.5
                    && from_the_east < HALF_BAY * 0.5,
                "{} stands at either end of a house and inside it",
                name_of(&part)
            );
        }
    }
    let line = edge();
    assert!(
        line.at_the_end(false, wide) == 0.0
            && line.at_the_end(true, wide) + reach_of(&line, SURE).size.x() == wide,
        "the edge is the first and the last pixel of a house"
    );
}

/// The solid px of a public building's carved stone keep off what is beside them: a relief off a pier at either
/// side of it and off the ledge, a pier and what stands at the ledge off the windows of the two bays, and all of
/// it off a sheet on the ground floor, on a house of one floor too, where the ledge is over that floor.
#[test]
fn carved_stone_leaves_room() {
    let beside = window(WindowLook::DarkBathroomTowels, false, Cage::Box);
    for burnt in [false, true] {
        let engaged = reach_of(&pier(true, burnt), SURE);
        assert!(
            -engaged.position.x() <= beside.bare_east() && engaged.end().x() <= beside.bare_west(),
            "a pier stands between two windows"
        );
        assert!(engaged.end().y() <= 0.0, "and ends over the ground floor");
        let shaft = reach_of(&pier(false, burnt), SURE);
        for which in keys(RELIEFS) {
            let relief = over_the_portico(which, burnt);
            let reach = reach_of(&relief, SURE);
            assert!(
                reach.position.x() >= shaft.end().x()
                    && reach.end().x() <= relief.bays() as f64 * BAY + shaft.position.x(),
                "{} lies between two piers",
                name_of(&relief)
            );
            assert!(
                reach.position.y() > -FLOOR && reach.end().y() <= 0.0,
                "and on its own floor"
            );
            assert!(!relief.goes_over_the_ledge(), "in the ledge's shade");
        }
        for ornament in at_the_ledge(burnt) {
            assert!(
                ornament.goes_over_the_ledge(),
                "{} stands out over the ledge",
                name_of(&ornament)
            );
            assert!(
                reach_of(&ornament, SURE).end().y() <= FLOOR - SHEET_ROWS.1 as f64,
                "and ends over a sheet on a house of one floor"
            );
        }
    }
}

/// The side a crouched eagle looks to, as its picture shows it: -1.0 to the west, 1.0 to the east. Its beak is
/// what reaches farthest from its middle in the rows of its head, the uppermost third of it.
fn way_it_looks(eagle: &Part) -> f64 {
    let image = image_of(eagle);
    let top = roundi(reach_of(eagle, SURE).position.y() + eagle.ground_point().y());
    let (mut west, mut east) = (image.width(), 0);
    for row in top..top + 12 {
        for column in 0..image.width() {
            if image.pixel(column, row)[3] >= SURE {
                west = west.min(column);
                east = east.max(column + 1);
            }
        }
    }
    signf((west + east) as f64 - 2.0 * eagle.ground_point().x())
}

/// **On every front the crouched eagles look away from the building's middle**, whole and burnt, on fronts of
/// whole bays and with half a bay over. The one place with no outward, the very middle, has the western one.
#[test]
fn a_crouched_eagle_looks_outward() {
    for burnt in [false, true] {
        let mut inward = Vec::new();
        let mut asked = 0;
        for tiles in 4..15 {
            let wide = f64::from(tiles) * HALF_BAY;
            for line in 1..ceili(wide / BAY) {
                let along = line as f64 * BAY;
                let outward = if along <= wide - along { -1.0 } else { 1.0 };
                asked += 1;
                if way_it_looks(&gargoyle(along, wide, burnt)) != outward {
                    inward.push(format!("{along} of {wide} px"));
                }
            }
        }
        assert!(asked > 0, "some eagles were asked");
        none_of(&inward, "a crouched eagle looks outward");
    }
}

/// The notched edge closes round a roof: its pieces are a tile, each repeats without a seam, and a corner is a
/// side and the back in one. **Nothing of the back stands farther over what is behind the house than the roof is
/// shortened by**, down to the faintest pixel, and between two teeth one sees that ground.
#[test]
fn the_notched_edge_goes_round_a_roof() {
    let tile = TILE_SIZE as f64;
    for burnt in [false, true] {
        for which in [RoofEdge::West, RoofEdge::East] {
            let side = reach_of(&round_the_roof(which, burnt), SURE);
            assert!(
                side.position.y() == -tile && side.end().y() == 0.0,
                "a side fills its tile's height"
            );
        }
        let west = reach_of(&round_the_roof(RoofEdge::West, burnt), SURE);
        let east = reach_of(&round_the_roof(RoofEdge::East, burnt), SURE);
        assert!(
            west.position.x() == 0.0 && east.end().x() == tile,
            "each on the house's own edge"
        );
        let back = reach_of(&round_the_roof(RoofEdge::Back, burnt), SURE);
        for which in [RoofEdge::Back, RoofEdge::CornerWest, RoofEdge::CornerEast] {
            let piece = round_the_roof(which, burnt);
            let stone = reach_of(&piece, SURE);
            assert!(
                stone.position.x() == 0.0 && stone.size.x() == tile,
                "{} fills its tile",
                name_of(&piece)
            );
            assert!(
                stone.position.y() < 0.0
                    && reach_of(&piece, 1).position.y() >= -NOTCHES_OVER_THE_ROOF,
                "and ends where a roof with no notches does"
            );
            if which != RoofEdge::Back {
                assert!(
                    stone.end().y() > back.end().y()
                        && (stone.end().y() + NOTCHES_OVER_THE_ROOF) as i64 == TILE_SIZE,
                    "and goes down to where the side's own tiles end"
                );
            }
        }
    }
}

#[test]
fn what_stands_behind_a_landing_leaves_it_free() {
    let plain = reach_of(
        &window(WindowLook::DarkBathroomTowels, false, Cage::Box),
        SURE,
    )
    .end()
    .y();
    let mut some = 0;
    for look in keys(WINDOWS) {
        if stands_behind_an_escape(look) {
            some += 1;
            let part = window(look, false, Cage::Box);
            assert!(
                reach_of(&part, SURE).end().y() <= plain,
                "the sill of {} is over the landing",
                name_of(&part)
            );
        }
    }
    assert!(some > 0, "some windows stand behind a fire escape");
    for look in [
        WindowLook::DarkCooler,
        WindowLook::LitCooler,
        WindowLook::DarkFlowers,
        WindowLook::LitKitchenRefrigerator,
    ] {
        assert!(
            !stands_behind_an_escape(look),
            "nothing on a sill stands in the way out to the landing"
        );
    }
}

/// The places of a window's picture beside its opening, from its ground point, where it has its stone at all. The
/// 2 px right round the opening are the joint, where a shutter's hinges are.
fn beside_the_opening(part: &Part) -> Vec<(i64, i64)> {
    let hole = part.openings()[0].grow(2.0);
    let mut places = Vec::new();
    for row in roundi(hole.position.y()) - 7..roundi(hole.end().y()) + 8 {
        for column in 0..roundi(BAY) {
            if !hole.has_point(Vec2::new(column as f64, row as f64)) {
                places.push((column, row));
            }
        }
    }
    places
}

/// The pixel of a part's picture at a place from its ground point.
fn pixel_from_the_ground(image: &Picture, part: &Part, place: (i64, i64)) -> [u8; 4] {
    let at = (Vec2::new(place.0 as f64, place.1 as f64) + part.ground_point()).to_cell();
    image.pixel(at.x.into(), at.y.into())
}

/// How many solid px of a window beside its opening the stone over it leaves in sight. Soot is no stone.
fn left_in_sight(under_it: &Part, over_it: &Part) -> usize {
    let (under, over) = (image_of(under_it), image_of(over_it));
    beside_the_opening(under_it)
        .into_iter()
        .filter(|&place| {
            let [r, g, b, a] = pixel_from_the_ground(&under, under_it, place);
            a >= SURE
                && f64::from(r.max(g).max(b)) / 255.0 > 0.2
                && pixel_from_the_ground(&over, over_it, place)[3] < SURE
        })
        .count()
}

/// How many px of a window beside its opening are another color than the plain window's.
fn differs_beside(one_part: &Part, plain: &Part) -> usize {
    let (one, other) = (image_of(one_part), image_of(plain));
    beside_the_opening(one_part)
        .into_iter()
        .filter(|&place| {
            let a = pixel_from_the_ground(&one, one_part, place);
            let b = pixel_from_the_ground(&other, plain, place);
            let apart = (0..3)
                .map(|channel| (f64::from(a[channel]) - f64::from(b[channel])).abs() / 255.0)
                .fold(0.0, f64::max);
            a[3] >= SURE && apart > 0.12
        })
        .count()
}

/// **A surround covers a window's own lintel and sill and nothing else of it**: of a plain window no solid pixel
/// beside the opening is left in sight, and a look that may stand in one is beside its opening the plain window to
/// the pixel. One that may not has something there that the stone would cut: flowers, a machine, planks.
#[test]
fn a_surround_covers_the_windows_own_stone() {
    for on_the_ground in [false, true] {
        for burnt in [false, true] {
            let look = if burnt {
                WindowLook::Burnt
            } else {
                WindowLook::DarkBathroomTowels
            };
            let plain = window(look, on_the_ground, Cage::Box);
            for which in keys(SURROUNDS) {
                let stone = surround(which, burnt);
                assert_eq!(
                    left_in_sight(&plain, &stone),
                    0,
                    "{} covers the stone of {}",
                    name_of(&stone),
                    name_of(&plain)
                );
                assert_eq!(
                    stone.goes_over_the_ledge(),
                    plain.goes_over_the_ledge(),
                    "and is laid where its window is, before the ledge or after it"
                );
            }
        }
        let towels = window(WindowLook::DarkBathroomTowels, on_the_ground, Cage::Box);
        for look in keys(WINDOWS) {
            if look >= WindowLook::Burnt {
                continue;
            }
            let part = window(look, on_the_ground, Cage::Box);
            let beside = differs_beside(&part, &towels);
            if stands_in_a_surround(look) {
                assert_eq!(
                    beside,
                    0,
                    "{} has nothing a surround would cut",
                    name_of(&part)
                );
            } else if !on_the_ground {
                assert!(beside > 0, "{} has", name_of(&part));
            }
        }
    }
    for look in [
        WindowLook::Sealed,
        WindowLook::TallDarkBedroomBed,
        WindowLook::TallLitBedroomBed,
        WindowLook::TallBurnt,
        WindowLook::TallBurntUnderTheLedge,
    ] {
        assert!(
            !stands_in_a_surround(look),
            "no tall window and not the neighbor's in a surround"
        );
    }
}

/// **No wall is bare between a way in and the window that belongs to it**: the window is on the middle of its two
/// bays, on the floor over it, and the stone goes up to the window's sill at least. The door is as wide as a
/// house's.
#[test]
fn an_entrance_reaches_the_window_over_it() {
    let sill = window(WindowLook::DarkBathroomTowels, false, Cage::Box).openings()[0]
        .end()
        .y();
    for burnt in [false, true] {
        for which in keys(ENTRANCES) {
            let way = entrance(which, burnt);
            let middle = way.bays() as f64 * BAY * 0.5;
            assert!(
                way.window_place().x() + BAY * 0.5 == middle
                    && way.openings()[0].center().x() == middle,
                "{} and its window share a middle",
                name_of(&way)
            );
            assert!(
                reach_of(&way, SURE).position.y() <= way.window_place().y() + sill,
                "with no wall between them"
            );
            assert!(
                way.openings()[0].size.x()
                    >= door(Door::Green, false, false).openings()[0].size.x(),
                "and its door is no narrower than a house's"
            );
        }
    }
    assert_eq!(
        portico(false, false).window_place(),
        Vec2::INF,
        "a portico has no window of its own"
    );
}

/// The corner's stones leave a plain window's own stone free and are where nothing wider stands, and a line where
/// the brick begins ends under the sill of the windows over it.
#[test]
fn smooth_stone_joins_what_is_beside_it() {
    let beside = window(WindowLook::DarkBathroomTowels, false, Cage::Box);
    let wide = 5.0 * BAY;
    for burnt in [false, true] {
        let western = corner_stones(false, burnt);
        let eastern = corner_stones(true, burnt);
        let west = on_a_house(&western, western.at_the_end(false, wide), wide);
        let east = on_a_house(&eastern, eastern.at_the_end(true, wide), wide);
        assert!(
            west.position.x() == 0.0 && east.end().x() == wide && west.size.x() == east.size.x(),
            "the corner's stones stand on a house's two ends"
        );
        assert!(
            reach_of(&western, SURE).end().x() <= beside.bare_west()
                && stands_beside_corner_stones(&beside),
            "and leave a window its place"
        );
        for which in keys(SURROUNDS) {
            assert!(
                !stands_beside_corner_stones(&surround(which, burnt)),
                "but no surround"
            );
        }
        for which in [StoneStrip::Cornice, StoneStrip::Balustrade] {
            assert!(
                reach_of(&stone_strip(which, burnt), SURE).position.y() + FLOOR
                    >= reach_of(&beside, SURE).end().y() - 1.0,
                "the line where the brick begins ends under the windows"
            );
        }
    }
}

/// **The horns of plenty stand over a window and over no way in**: no portico, entrance, door or shop has a place
/// for them, nor has anything else that is no window.
#[test]
fn horns_stand_over_a_window_alone() {
    let mut windows = 0;
    for part in every_part() {
        let is_a_window = name_of(&part).starts_with("window_");
        windows += usize::from(is_a_window);
        assert_eq!(
            part.horns_place() != Vec2::INF,
            is_a_window,
            "{} has a place for the horns over it where it is a window",
            name_of(&part)
        );
    }
    assert!(windows > 0, "some windows were asked");
}

/// **A small relief touches no stone of what is beside it**: with its shade it keeps to the wall a sign needs,
/// as much as there is between two windows, and over a window lies between that one's lintel, or the band over
/// it, and the sill of a surround over it. The big one of the same thing is the larger by far.
#[test]
fn a_small_relief_has_the_wall_it_stands_on() {
    for burnt in [false, true] {
        for which in keys(BAY_RELIEFS) {
            let small = small_relief(which, burnt);
            let reach = reach_of(&small, 1);
            assert!(
                (-reach.position.x()).max(reach.end().x()) <= WALL_FOR_A_SIGN * 0.5,
                "{} has room where a sign has",
                name_of(&small)
            );
            assert!(
                reach_of(&bay_relief(which, burnt), SURE).area()
                    > reach_of(&small, SURE).area() * 2.0,
                "and is no big one"
            );
        }
        let mut horns = reach_of(&small_relief(BayRelief::HornsOfPlenty, burnt), SURE);
        horns.position += window(WindowLook::DarkBathroomTowels, false, Cage::Box).horns_place();
        for look in keys(WINDOWS) {
            let cages = if has_a_machine(look) {
                keys(CAGES)
            } else {
                vec![Cage::Box]
            };
            for cage in cages {
                let under = window(look, has_bars(look), cage);
                assert!(
                    horns.end().y() <= reach_of(&under, SURE).position.y(),
                    "the horns stand over the lintel of {}",
                    name_of(&under)
                );
            }
        }
        for bay in 0..2 {
            assert!(
                horns.end().y() <= reach_of(&strip(Strip::Band, burnt, bay), SURE).position.y(),
                "and over the band"
            );
        }
        for which in keys(SURROUNDS) {
            let stone = surround(which, burnt);
            assert!(
                horns.position.y() >= reach_of(&stone, SURE).end().y() - FLOOR,
                "and under the sill of {}",
                name_of(&stone)
            );
        }
    }
}

/// **What stands on the wall between two floors has its room under every window the table says leaves it, and
/// under no other**: the small horns, and the two lines where the brick begins, of which the cornice has it under
/// all.
#[test]
fn a_window_leaves_the_wall_under_it_or_not() {
    let (mut free, mut taken) = (0, 0);
    for burnt in [false, true] {
        let horns = reach_of(&small_relief(BayRelief::HornsOfPlenty, burnt), SURE)
            .position
            .y()
            + window(WindowLook::DarkBathroomTowels, false, Cage::Box)
                .horns_place()
                .y();
        let rail = reach_of(&stone_strip(StoneStrip::Balustrade, burnt), SURE)
            .position
            .y();
        let cornice = reach_of(&stone_strip(StoneStrip::Cornice, burnt), SURE)
            .position
            .y();
        for look in keys(WINDOWS) {
            let over = window(look, false, Cage::Box);
            let sill = reach_of(&over, SURE).end().y() - FLOOR;
            let leaves = leaves_the_wall_under_it(look);
            free += usize::from(leaves);
            taken += usize::from(!leaves);
            assert_eq!(horns >= sill, leaves, "the horns under {}", name_of(&over));
            assert_eq!(
                rail >= sill,
                leaves,
                "the balustrade under {}",
                name_of(&over)
            );
            assert!(cornice >= sill, "the cornice has it");
        }
    }
    assert!(
        free > 0 && taken > 0,
        "some windows leave the wall free and some do not"
    );
}

/// A house hands its cage to every window of its ground floor, so a cage changes a window with a machine, on that
/// floor, and no other.
#[test]
fn a_cage_is_round_a_machine_alone() {
    let mut caged = 0;
    for look in keys(WINDOWS) {
        for on_the_ground in [false, true] {
            if on_the_ground && !has_bars(look) {
                continue;
            }
            let shown: BTreeSet<String> = keys(CAGES)
                .into_iter()
                .map(|cage| window(look, on_the_ground, cage).picture().to_owned())
                .collect();
            let due = if on_the_ground && has_a_machine(look) {
                keys(CAGES).len()
            } else {
                1
            };
            caged += usize::from(due > 1);
            assert_eq!(shown.len(), due, "{look:?} has so many looks by the cage");
        }
    }
    assert!(caged > 0, "some windows are caged");
}

/// **A cage shows nothing beside its window's opening**, on neither side, but its shade: what is solid there is so
/// on the same window with no cage, whose stone and its soft edge it is. How low a cage hangs before the wall is
/// free, since it stands out toward the street (inbox #2658 in silky-bison).
#[test]
fn a_cage_stays_within_its_window() {
    for look in [WindowLook::DarkCooler, WindowLook::LitCooler] {
        let bare = window(look, false, Cage::Box);
        let plain = image_of(&bare);
        let hole = bare.openings()[0];
        for cage in keys(CAGES) {
            let caged = window(look, true, cage);
            let image = image_of(&caged);
            let mut beside = 0;
            for row in 0..image.height() {
                for column in 0..image.width() {
                    let at = Vec2::new(column as f64, row as f64) - caged.ground_point();
                    if at.x() >= hole.position.x() && at.x() < hole.end().x() {
                        continue;
                    }
                    beside += usize::from(
                        image.alpha(column, row) > SOLID && plain.alpha(column, row) < 0.5,
                    );
                }
            }
            assert_eq!(beside, 0, "{} has iron beside its opening", name_of(&caged));
        }
    }
}

/// The machine through the wall lies between the sill of the window over it and the band at its floor's line, with
/// a row of wall free of both. So none stands under a window whose sill comes down into its place, and one stands
/// under every other.
#[test]
fn a_machine_in_the_wall_is_clear_of_the_windows() {
    let usual = WindowLook::DarkBathroomTowels;
    let (mut some, mut none) = (0, 0);
    for within_reach in [false, true] {
        for burnt in [false, true] {
            let place = reach_of(
                &wall_machine(usual, within_reach, burnt).expect("a machine under a plain window"),
                SURE,
            );
            for look in keys(WINDOWS) {
                let sill = reach_of(&window(look, false, Cage::Box), SURE).end().y();
                let Some(part) = wall_machine(look, within_reach, burnt) else {
                    none += 1;
                    assert!(
                        sill >= place.position.y(),
                        "the sill of {look:?} leaves room for no machine"
                    );
                    continue;
                };
                some += 1;
                let machine = reach_of(&part, SURE);
                assert!(
                    machine.position.y() > sill && machine.end().y() < 0.0,
                    "{} is under the sill of {look:?} and over the band ({machine:?})",
                    name_of(&part)
                );
                assert_eq!(
                    machine.center().x(),
                    HALF_BAY,
                    "and under the window's middle"
                );
            }
        }
    }
    assert!(
        some > 0 && none > 0,
        "a machine stands under some windows and not under others"
    );
}

#[test]
#[should_panic(expected = "no ground floor has such a window")]
fn a_window_without_bars_is_not_on_a_ground_floor() {
    window(WindowLook::TallBurnt, true, Cage::Box);
}

#[test]
#[should_panic(expected = "no paint holds on glass")]
fn no_sign_is_sprayed_on_glass() {
    sprayed(&keys(SIGNS)[0], 0, Ground::Glass);
}

#[test]
#[should_panic(expected = "a burnt door has boards of its own")]
fn a_burnt_door_is_not_boarded_up() {
    boarded_door(Door::Burnt);
}
