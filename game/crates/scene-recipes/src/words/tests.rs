//! Every word a recipe's file may say, written out: the files are read by both games, so a word here is a contract and no
//! setting.

use super::*;

#[test]
fn every_word_of_the_ground_and_the_saved_city_is_known() {
    let tiles = [
        "building",
        "sidewalk",
        "road",
        "crossing",
        "park",
        "square",
        "alley",
        "playground",
        "home",
        "forest",
        "quiet_square",
        "courtyard",
        "spoiled",
    ];
    assert!(tiles.iter().all(|word| tile_type(word).is_some()));
    let purposes = [
        "park",
        "forest",
        "quiet_square",
        "courtyard",
        "residential",
        "commercial",
        "industrial",
        "civic",
        "requisitioned",
        "boarded_up",
        "burnt_out",
        "big_building",
    ];
    assert!(purposes.iter().all(|word| purpose(word).is_some()));
    let causes = ["scheduled", "fire", "military", "taken"];
    assert!(causes.iter().all(|word| cause(word).is_some()));
    let monuments = ["none", "statue", "fountain"];
    assert!(monuments.iter().all(|word| monument(word).is_some()));
}

#[test]
fn every_word_of_a_closure_is_read_and_written_back() {
    for word in [
        "roadworks",
        "fallen_tree",
        "crash",
        "cordon",
        "rubble",
        "crane",
    ] {
        let kind = closure_word(word);
        assert_eq!(kind.map(word_of_closure), Some(word));
    }
    assert_eq!(
        closure_word("park"),
        None,
        "a park's fence closes no street"
    );
}

#[test]
fn every_word_a_stretch_and_a_roof_list_is_taken() {
    for word in ["tree", "bollard", "sack", "sack_pile", "statue", "fountain"] {
        assert!(PROPS.contains(&word), "{word}");
    }
    for word in [
        "newspaper",
        "papers",
        "cup",
        "can",
        "bottle",
        "bag",
        "pizza_box",
        "apple",
        "drift_across",
        "drift_up",
    ] {
        assert!(LITTER.contains(&word), "{word}");
    }
    for word in [
        "VENT",
        "HVAC_A",
        "HVAC_B",
        "DUCT_STRAIGHT",
        "DUCT_CORNER",
        "SKYLIGHT_A",
        "SKYLIGHT_B",
        "VENT_STACK",
        "WATER_TANK",
        "SERVICE_BULKHEAD",
        "EXHAUST_FAN",
        "PIPE_MANIFOLD",
    ] {
        assert!(ROOF_FIXTURES.contains(&word), "{word}");
    }
    for word in ["lived_in", "boarded", "burnt"] {
        assert!(CONDITIONS.contains(&word), "{word}");
    }
}

#[test]
fn every_poster_is_named_in_either_case() {
    for word in ["leader", "RULES", "Curfew", "uniform", "wanted"] {
        assert!(poster(word).is_some(), "{word}");
    }
    assert!(poster("notice").is_none());
}
