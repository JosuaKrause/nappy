//! What is kept of a house's pictures between two of the city's.

use super::{Kept, ROTOR_TURNS_EVERY};
use crate::a_city::{ACity, AllPictures, BLOCK, DealtWindows, no_sizes};
use crate::house::{House, Light, VENT_ROTOR, VENT_ROTOR_B};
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
    let mut standing = put_up(&map, &map, &no_sizes(), &mut DealtWindows::default());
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
