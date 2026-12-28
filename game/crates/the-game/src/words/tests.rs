use super::*;
use base::Vec2;

#[test]
fn a_word_of_the_address_is_a_flag_of_the_old_game() {
    let config = run_config("?daylight=0.25&seed=4711&touch&lead-grows=30,20");
    assert_eq!(config.daylight(), 0.25);
    assert_eq!(config.seed_override(), 4711);
    assert!(config.forces_touch());
    assert_eq!(config.lead_growth(), Vec2::new(30.0, 20.0));
}

#[test]
fn an_address_without_words_changes_nothing() {
    for query in ["", "?", "?&"] {
        let config = run_config(query);
        assert_eq!((config.daylight(), config.seed_override()), (1.0, 0));
        assert!(config.refused_flags().is_empty());
    }
}

/// The debug view's layers stand behind one word, and the readout's number among them is this page's own.
#[test]
fn layers_are_one_word_with_all_their_numbers() {
    let config = run_config("?layers=1,4,3,map&debug=1&skip=events,crowd&day=5");
    assert_eq!(config.layers_override(), [1, 3]);
    assert!(config.asks_for_the_map());
    assert!(config.leaves_out_the_events() && config.leaves_out_the_crowd());
    assert!(
        config.refused_flags().is_empty(),
        "{:?}",
        config.refused_flags()
    );
    assert_eq!(config.day_override(), 5);
    for (query, is_named) in [
        ("?layers=4", true),
        ("?day=5&layers=1,4", true),
        ("?layers=1,3", false),
        ("?layers=14", false),
        ("?day=4", false),
        ("", false),
    ] {
        assert_eq!(names_the_readout(query), is_named, "{query}");
        assert!(run_config(query).refused_flags().is_empty() || query == "?layers=14");
    }
}

#[test]
fn a_place_is_two_numbers_and_anything_else_is_none() {
    assert_eq!(place("?a=1&at=12.5,-3", "at"), Some(Vec2::new(12.5, -3.0)));
    for query in ["", "?at", "?at=12", "?at=12,north", "?hat=1,2"] {
        assert_eq!(place(query, "at"), None, "{query}");
    }
}
