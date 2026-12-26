//! Carries over `tests/test_city_sizes.gd`: what the settings' words are read as, which choices are refused and in
//! what words, and what one setting leaves alone. Numbers only: no city is generated.

use super::*;

fn read(asked: &[(&str, &str)]) -> CitySizes {
    let asked: OrderedMap<String, String> = asked
        .iter()
        .map(|(setting, said)| ((*setting).to_owned(), (*said).to_owned()))
        .collect();
    CitySizes::read(&asked)
}

#[test]
fn a_setting_changes_its_own_size_and_no_other() {
    let game = CitySizes::of_the_game();
    assert_eq!(read(&[]).words(), game.words());
    assert_eq!(game.refusal(), "");
    let deep = read(&[("block", "10x13")]);
    assert_eq!(deep.block(), Cell::new(10, 13), "10 wide and 13 deep");
    let was = format!("block {}x{}", game.block().x, game.block().y);
    assert_eq!(deep.words(), game.words().replace(&was, "block 10x13"));
}

#[test]
fn settings_combine_and_the_one_left_out_is_the_games() {
    let both = read(&[
        ("tile", "28x48"),
        ("streets-up", "64,160"),
        ("streets-across", "96,128"),
        ("house-rows", "4"),
        ("archways", "2"),
        ("roof-reach", "8"),
    ]);
    assert_eq!(both.refusal(), "", "{}", both.words());
    assert_eq!(both.block(), CitySizes::of_the_game().block());
    assert_eq!(both.tile(), Cell::new(28, 48));
    let (up, across) = (both.streets(true), both.streets(false));
    assert_eq!((up.sidewalk_px(), up.road_px()), (64, 160));
    assert_eq!((across.sidewalk_px(), across.road_px()), (96, 128));
    assert_eq!(
        (both.house_rows(), both.archways(), both.roof_reach()),
        (4, 2, 8)
    );
}

#[test]
fn words_that_are_no_size_are_refused_by_name_in_one_line() {
    for (setting, said) in [
        ("block", "13"),
        ("block", "10x"),
        ("block", "10,13"),
        ("block", ""),
        ("tile", "ax32"),
        ("streets-up", "80"),
        ("streets-across", "72x96"),
        ("house-rows", "many"),
        ("archways", "1x2"),
        ("roof-reach", "far"),
    ] {
        let why = read(&[(setting, said)]).refusal();
        assert!(why.starts_with(setting), "{setting} {said}: {why}");
        assert!(why.contains(&format!("'{said}'")), "{why}");
        assert!(!why.contains('\n'), "{why}");
    }
}

#[test]
fn a_choice_no_city_stands_on_is_refused_by_the_rule_it_breaks() {
    for (asked, words) in [
        (("block", "9x13"), "a block of 9x13 tiles"),
        (("block", "10x15"), "a block of 10x15 tiles"),
        (("block", "-10x10"), "a block of -10x10 tiles"),
        (("tile", "26x32"), "a tile of 26x32 px"),
        (("tile", "32x50"), "a tile of 32x50 px"),
        (("tile", "33x32"), "a tile of 33x32 px"),
        (
            ("streets-up", "60,128"),
            "streets running up: a sidewalk is",
        ),
        (("streets-up", "80,210"), "streets running up: a road is"),
        (("streets-across", "72,97"), "streets running across: "),
        (
            ("streets-across", "98,96"),
            "streets running across: a sidewalk is",
        ),
        (("house-rows", "3"), "buildings of 3 rows"),
        (("house-rows", "0"), "buildings of 0 rows"),
        (("house-rows", "6"), "holds no two buildings of 6 rows"),
        (("archways", "3"), "3 archways"),
        (("archways", "0"), "0 archways"),
        (("roof-reach", "33"), "a roof 33 px"),
        (("roof-reach", "-1"), "a roof -1 px"),
    ] {
        let why = read(&[asked]).refusal();
        assert!(why.contains(words), "{asked:?}: {why}");
    }
    let deep_enough = read(&[("house-rows", "6"), ("block", "10x14")]);
    assert_eq!(
        deep_enough.refusal(),
        "",
        "six rows fit twice with an alley"
    );
}

/// No number inside the range of a road or a sidewalk is refused for its tiles.
#[test]
fn every_even_width_of_the_ranges_has_tiles_that_share_it() {
    for setting in ["streets-up", "streets-across"] {
        for road in (ROAD_PX.x..=ROAD_PX.y).step_by(2) {
            let why = read(&[(setting, &format!("72,{road}"))]).refusal();
            assert_eq!(why, "", "road {road}");
        }
        for sidewalk in (SIDEWALK_PX.x..=SIDEWALK_PX.y).step_by(2) {
            let why = read(&[(setting, &format!("{sidewalk},96"))]).refusal();
            assert_eq!(why, "", "sidewalk {sidewalk}");
        }
    }
}

/// The line the log and the readout show can be given back as flags.
#[test]
fn the_words_say_the_sizes_back() {
    let sizes = read(&[
        ("block", "12x14"),
        ("tile", "30x40"),
        ("streets-up", "72,96"),
        ("archways", "2"),
    ]);
    let words = sizes.words();
    let asked: Vec<(&str, &str)> = words
        .split("  ")
        .map(|part| part.split_once(' ').unwrap())
        .collect();
    assert_eq!(asked.len(), SETTINGS.len());
    assert_eq!(read(&asked).words(), words);
}
