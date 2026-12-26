//! Carried over from `tests/test_kit_fire.gd`: the table of the fire against the pictures it names and against the
//! numbers its scripts wrote beside them. What it reads off the pixels (the fire filling its opening, behind the
//! bars) waits for a part that reads pictures.

use super::*;
use crate::test_art;
use std::collections::BTreeMap;
use std::fs;

/// Every loop of the table by the name its pictures share.
fn every_loop() -> BTreeMap<String, Loop> {
    let mut loops: Vec<Loop> = vec![door(), shop(), porch(), roof()];
    loops.extend(
        [
            city_kit::Entrance::WithAVase,
            city_kit::Entrance::FramingTheWindow,
            city_kit::Entrance::UnderAFace,
        ]
        .map(entrance),
    );
    for which in [
        Opening::Plain,
        Opening::Tall,
        Opening::Barred,
        Opening::InStone,
        Opening::BarredInStone,
    ] {
        loops.extend(
            [Flame::Tall, Flame::TallToo, Flame::Small, Flame::Inside]
                .map(|flame| window(which, flame)),
        );
    }
    loops
        .into_iter()
        .map(|a_loop| (a_loop.name.clone(), a_loop))
        .collect()
}

#[test]
fn every_loop_has_its_pictures_and_every_picture_is_a_loops() {
    let loops = every_loop();
    let mut named = Vec::new();
    for a_loop in loops.values() {
        assert_eq!(a_loop.picture(FRAMES), a_loop.picture(0));
        for frame in 0..FRAMES {
            let picture = a_loop.picture(frame);
            assert!(test_art::exists(&picture), "{picture}");
            named.push(picture);
        }
    }
    let folder = test_art::root().join("art/illustrated/front-fire");
    for entry in fs::read_dir(folder).expect("the family's folder") {
        let file = entry.expect("a file of the folder").file_name();
        let file = file.to_string_lossy();
        if let Some(stem) = file.strip_suffix(".png") {
            assert!(
                named.contains(&format!("{FOLDER}{stem}")),
                "{stem} is no loop's"
            );
        }
    }
}

#[test]
fn the_table_has_the_scripts_numbers() {
    let loops = every_loop();
    let written: Vec<_> = ["places.json", "places_stone.json"]
        .iter()
        .map(|file| test_art::json(&format!("art/illustrated/front-fire/{file}")))
        .collect();
    let count: usize = written
        .iter()
        .filter_map(|file| file.as_record())
        .map(|record| record.len())
        .sum();
    assert_eq!(count, loops.len(), "as many loops as the table has");
    for (name, a_loop) in &loops {
        let place = written
            .iter()
            .find_map(|file| file.get(name))
            .expect("a place for every loop");
        assert_eq!(
            test_art::pair(place.get("ground_point")),
            Some(a_loop.ground_point()),
            "{name}"
        );
        let canvas = test_art::pair(place.get("canvas")).expect("a canvas");
        for frame in 0..FRAMES {
            assert_eq!(test_art::size(&a_loop.picture(frame)), canvas, "{name}");
        }
    }
}

#[test]
fn a_tall_flame_gives_way_to_a_small_one_beside_the_hole_in_the_roof() {
    for flame in [Flame::Tall, Flame::TallToo, Flame::Small] {
        assert_eq!(beside_the_hole(flame, MEETS_FROM), Flame::Small);
        assert_eq!(beside_the_hole(flame, MEETS_TO), Flame::Small);
        assert_eq!(beside_the_hole(flame, MEETS_FROM - 1.0), flame);
        assert_eq!(beside_the_hole(flame, MEETS_TO + 1.0), flame);
    }
    assert_eq!(beside_the_hole(Flame::Inside, MEETS_FROM), Flame::Inside);
}
