//! `tests/test_day_spec.gd`, carried over: what a day's spec says once, on the days round the region wall's first and
//! in the escape, and that every marble of a walk's bag names a row.

use super::{
    DEFAULT_ESCAPE_BAG, DaySpec, EMPTY_MARBLE, ESCAPE_BAGS, ESCAPE_MARBLES_A_STREET, Section,
};
use crate::EventCatalogue;
use base::{CitySizes, StreetLattice, tuning};
use std::rc::Rc;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn day(number: i64) -> DaySpec {
    DaySpec::for_day(number, tuning::DAY_LENGTH_SECONDS)
}

fn section(which: Section, bag: &str) -> DaySpec {
    DaySpec::for_section(which as i64, 60.0, "", bag)
}

fn both_sections() -> [DaySpec; 2] {
    [
        section(Section::Building, DEFAULT_ESCAPE_BAG),
        section(Section::City, DEFAULT_ESCAPE_BAG),
    ]
}

#[test]
fn the_region_wall_stands_from_its_first_day_to_the_last() {
    let first = tuning::REGION_WALL_FIRST_DAY;
    assert!(!day(first - 1).region_wall_stands());
    for stands in [first, first + 1, tuning::RUN_LENGTH_DAYS] {
        assert!(day(stands).region_wall_stands(), "day {stands}");
    }
}

#[test]
fn neither_section_of_the_escape_has_the_region_wall() {
    for spec in both_sections() {
        assert!(!spec.region_wall_stands(), "day {}", spec.day_number());
    }
}

#[test]
fn the_walls_are_thinned_exactly_where_the_region_wall_stands() {
    for number in 1..=tuning::RUN_LENGTH_DAYS {
        let spec = day(number);
        assert_eq!(
            spec.share_of_walls_drawn() < 1.0,
            spec.region_wall_stands(),
            "day {number}"
        );
    }
}

#[test]
fn guards_walk_the_city_on_the_region_walls_days_and_in_the_escapes_city() {
    for number in 1..=tuning::RUN_LENGTH_DAYS {
        let spec = day(number);
        assert_eq!(
            spec.guards_walk_the_city(),
            spec.region_wall_stands(),
            "day {number}"
        );
    }
    let escape = section(Section::City, DEFAULT_ESCAPE_BAG);
    assert!(escape.guards_walk_the_city());
    let rows = catalogue();
    assert_eq!(rows.on_foot_on(&escape).id(), "guardsman_giving_chase");
    assert!(
        rows.man_out_of(rows.escape_van(), &escape)
            .id()
            .starts_with("guardsman_giving_chase")
    );
}

#[test]
fn every_marble_of_a_walks_bag_names_a_row() {
    let rows = catalogue();
    let mut specs: Vec<DaySpec> = (1..=tuning::RUN_LENGTH_DAYS).map(day).collect();
    specs.extend(both_sections());
    let mut named = 0;
    for spec in &specs {
        let found = spec.walk_bag_rows(&rows);
        for (marble, _) in spec.walk_bag().iter() {
            if *marble != EMPTY_MARBLE {
                named += 1;
                assert!(found.has(marble), "day {}: {marble}", spec.day_number());
            }
        }
    }
    assert!(named > 0, "some spec walks a bag with rows in it");
}

#[test]
fn the_escapes_default_bag_has_fewer_empty_marbles_than_any_row() {
    let bag = section(Section::City, DEFAULT_ESCAPE_BAG).walk_bag();
    let empty = *bag.get(&EMPTY_MARBLE).expect("the bag has empty marbles");
    for (marble, count) in bag.iter() {
        if *marble != EMPTY_MARBLE {
            assert!(*count > empty, "{marble}");
        }
    }
    assert!(empty < *bag.get(&"roadblock").expect("the bag has roadblocks"));
}

#[test]
fn every_named_bag_is_a_whole_bag_with_a_count_of_marbles_a_street() {
    assert!(
        ESCAPE_BAGS
            .iter()
            .any(|&(name, _)| name == DEFAULT_ESCAPE_BAG)
    );
    let rows = catalogue();
    for &(name, _) in ESCAPE_BAGS {
        let spec = section(Section::City, name);
        let found = spec.walk_bag_rows(&rows);
        for (marble, _) in spec.walk_bag().iter() {
            assert!(
                *marble == EMPTY_MARBLE || found.has(marble),
                "bag {name}: {marble}"
            );
        }
        assert!(spec.marbles_a_street() > 0, "bag {name}");
        assert!(ESCAPE_MARBLES_A_STREET.iter().any(|&(bag, _)| bag == name));
    }
    let (shipped, twice) = (section(Section::City, "A"), section(Section::City, "C"));
    assert_eq!(
        shipped.walk_bag().iter().collect::<Vec<_>>(),
        twice.walk_bag().iter().collect::<Vec<_>>()
    );
    assert!(twice.marbles_a_street() > shipped.marbles_a_street());
}

/// Carried from `tests/finale_rig.gd`: the player's order of how many of each there are, "trucks > explosions > vans >
/// barriers > empty" (the empty ones are asked above, of the bag that is played).
#[test]
fn every_named_bag_holds_more_trucks_than_explosions_than_vans_than_roadblocks() {
    for &(name, _) in ESCAPE_BAGS {
        let bag = section(Section::City, name).walk_bag();
        let of = |marble| *bag.get(&marble).expect("every bag has each row");
        let counts = [
            "military_convoy",
            "finale_explosion",
            "abduction",
            "roadblock",
        ]
        .map(of);
        assert!(
            counts.windows(2).all(|pair| pair[0] > pair[1]),
            "bag {name}: {counts:?}"
        );
    }
}
