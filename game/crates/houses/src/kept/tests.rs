//! What is kept of a house's pictures between two of the city's.

use super::{Kept, ROTOR_TURNS_EVERY};
use crate::a_city::{ACity, AllPictures, BLOCK, DealtWindows, a_house, baked_sizes, no_sizes};
use crate::house::{House, Light, Station, VENT_ROTOR, VENT_ROTOR_B, Whose};
use crate::put_up::put_up;
use base::{BlockPurpose, Cell};
use paint::{FakeShades, Shade, Shape, shade};

const DAY: Light = Light {
    has_power: true,
    share: 0.12,
};

fn a_works() -> House {
    let mut city = ACity::new(7);
    city.is_a(BLOCK, BlockPurpose::Industrial);
    city.lot(BLOCK, (0, 0), (8, 8));
    let map = city.map();
    let mut windows = DealtWindows::default();
    let mut standing = put_up(&map, &map, &no_sizes(), &mut windows).expect("a city");
    let mut house = standing.remove(0).house;
    let vent = [("VENT".to_owned(), Cell::new(3, 1))];
    house
        .furnish(&vent, &no_sizes())
        .expect("a vent on its roof");
    house
}

#[test]
fn a_vents_rotor_turns_with_the_clock_and_nothing_is_laid_for_it() {
    let house = a_works();
    let pictures = AllPictures::default();
    let mut kept = Kept::of(&house, &no_sizes());
    assert!(kept.bring_up_to_date(&house, DAY, &FakeShades::default(), &pictures));
    pictures.asked.set(0);
    let mut shown_at = |seconds: f64| {
        let drawn = kept.drawn_at(seconds);
        let names = drawn.iter().filter_map(|one| match one.what {
            Shape::Picture { picture, .. } => Some(pictures.name_of(picture)),
            _ => None,
        });
        let rotors: Vec<String> = names.filter(|name| name.contains("rotor")).collect();
        rotors
    };
    assert_eq!(shown_at(0.0), [VENT_ROTOR]);
    assert_eq!(shown_at(ROTOR_TURNS_EVERY * 1.5), [VENT_ROTOR_B]);
    assert_eq!(shown_at(ROTOR_TURNS_EVERY * 2.5), [VENT_ROTOR]);
    assert_eq!(pictures.asked.get(), 0);
}

#[test]
fn a_light_that_goes_on_in_no_window_of_it_lays_nothing() {
    let house = a_works();
    let (pictures, shades) = (AllPictures::default(), FakeShades::default());
    let mut kept = Kept::of(&house, &no_sizes());
    kept.bring_up_to_date(&house, DAY, &shades, &pictures);
    let hair = Light {
        share: DAY.share + 1.0e-12,
        ..DAY
    };
    assert_eq!(house.lit_at(hair.share), house.lit_at(DAY.share));
    assert!(!kept.bring_up_to_date(&house, hair, &shades, &pictures));
    let dusk = Light { share: 1.0, ..DAY };
    assert!(house.lit_at(dusk.share) > house.lit_at(DAY.share));
    assert!(kept.bring_up_to_date(&house, dusk, &shades, &pictures));
    kept.let_go();
    assert!(kept.bring_up_to_date(&house, dusk, &shades, &pictures));
}

#[test]
fn the_shade_lies_on_the_roof_and_under_the_front() {
    let house = a_works();
    let pictures = AllPictures::default();
    let mut dark = Shade::default();
    dark.lay(shade::corners(base::Rect::new(0.0, 0.0, 9.0, 9.0)));
    let mut kept = Kept::of(&house, &no_sizes());
    kept.bring_up_to_date(&house, DAY, &FakeShades(dark), &pictures);
    let drawn = kept.drawn_at(0.0);
    let is = |line: &paint::Drawn, word: &str| match line.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
            pictures.name_of(picture).contains(word)
        }
        _ => false,
    };
    let shade = drawn
        .iter()
        .position(|it| matches!(it.what, Shape::Outline(_)));
    let last_of_the_roof = drawn.iter().rposition(|it| is(it, "buildings/roof"));
    let first_of_the_front = drawn.iter().position(|it| is(it, "house-fronts/"));
    assert!(last_of_the_roof < shade && shade < first_of_the_front);
}

/// The rotor shows each of its two pictures for one second and two fifths.
#[test]
fn a_rotor_turns_about_once_in_a_second_and_a_half() {
    let house = a_works();
    let pictures = AllPictures::default();
    let mut kept = Kept::of(&house, &no_sizes());
    kept.bring_up_to_date(&house, DAY, &FakeShades::default(), &pictures);
    let mut is_second = |seconds| {
        kept.drawn_at(seconds).iter().any(|one| match one.what {
            Shape::Picture { picture, .. } => pictures.name_of(picture) == VENT_ROTOR_B,
            _ => false,
        })
    };
    assert!(!is_second(1.39) && is_second(1.41) && is_second(2.79) && !is_second(2.81));
}

/// A front yard lies on the ground under what stands, and no roof's shade lies on it.
#[test]
fn a_yard_lies_on_the_ground_without_a_roofs_shade() {
    let yard = a_house((2, 1), 1, BlockPurpose::Residential, 1)
        .belonging_to(Whose::HerYard { is_east: false });
    let pictures = AllPictures::default();
    let mut dark = Shade::default();
    dark.lay(shade::corners(base::Rect::new(0.0, 0.0, 9.0, 9.0)));
    let mut kept = Kept::of(&yard, &no_sizes());
    kept.bring_up_to_date(&yard, DAY, &FakeShades(dark), &pictures);
    let drawn = kept.drawn_at(0.0);
    assert!(
        !drawn
            .iter()
            .any(|one| matches!(one.what, Shape::Outline(_)))
    );
    assert!(!drawn.is_empty());
}

/// What is looked at to tell whether a house is in view holds all of it: a tile round its lot, the walls its roof runs up
/// and two tiles more, and what stands on its roof.
#[test]
fn a_house_is_looked_for_as_far_as_it_is_drawn() {
    let mut house = a_house((8, 10), 1, BlockPurpose::Residential, 1);
    house.covers.goes_on = vec![0, 4, 4, 0, 0, 0, 0, 0];
    let lot = base::Rect::new(320.0, 320.0, 256.0, 320.0);
    let bounds = Kept::of(&house, &no_sizes()).bounds();
    let round = lot.grow_individual(32.0, 4.0 * 32.0 + 64.0, 32.0, 32.0);
    assert_eq!(bounds, round);
    // Something tall at the roof's far end stands higher than that.
    let mut windows = DealtWindows::default();
    house.covers.goes_on = Vec::new();
    house.settle(0, Vec::new(), &mut windows, &baked_sizes());
    let north = house
        .units
        .iter()
        .map(|unit| unit.cell.y)
        .max()
        .expect("units");
    let sizes = baked_sizes();
    let bounds = Kept::of(&house, &sizes).bounds();
    for thing in house.as_a_roof(None).things {
        let size = rows::event_pictures::native_size(&sizes, thing.picture) * thing.scale;
        let corner = thing.foot - base::Vec2::new(size.x() * 0.5, size.y());
        assert!(bounds.encloses(base::Rect::at(corner, size)), "{north}");
    }
    let mut stack = a_house((14, 6), 1, BlockPurpose::BigBuilding, 1);
    stack.dress_as_the_power_station(Station {
        door: 1,
        yard: (12, 2),
    });
    let lot = base::Rect::new(320.0, 320.0, 448.0, 192.0);
    assert!(Kept::of(&stack, &sizes).bounds().position.y() < lot.position.y() - 64.0);
}

/// The power station's fenced yard lies with the ground, under whoever stands, and its hall sorts with them.
#[test]
fn the_stations_yard_lies_with_the_ground() {
    let mut station = a_house((14, 6), 1, BlockPurpose::BigBuilding, 1);
    station.dress_as_the_power_station(Station {
        door: 1,
        yard: (12, 2),
    });
    let pictures = AllPictures::default();
    let mut kept = Kept::of(&station, &no_sizes());
    kept.bring_up_to_date(&station, DAY, &FakeShades::default(), &pictures);
    let layer_of = |word: &str| {
        let found = kept.drawn.iter().find(|one| match one.what {
            Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
                pictures.name_of(picture).ends_with(word)
            }
            _ => false,
        });
        found.map(|one| one.layer)
    };
    assert_eq!(layer_of("station_yard"), Some(paint::Layer::Buildings));
    assert_eq!(layer_of("station_base"), Some(paint::Layer::Entities));
}

/// Whoever walks past a house is sorted against it by the south edge of its lot: all of it that stands is written there.
#[test]
fn all_of_a_house_that_stands_is_sorted_at_its_south_edge() {
    let house = a_works();
    let pictures = AllPictures::default();
    let mut dark = Shade::default();
    dark.lay(shade::corners(base::Rect::new(0.0, 0.0, 9.0, 9.0)));
    let mut kept = Kept::of(&house, &no_sizes());
    kept.bring_up_to_date(&house, DAY, &FakeShades(dark), &pictures);
    let south = house.place.y();
    assert!(kept.drawn.len() > 20);
    for one in &kept.drawn {
        assert_eq!(
            (one.layer, one.feet),
            (paint::Layer::Entities, south),
            "{one:?}"
        );
    }
}
