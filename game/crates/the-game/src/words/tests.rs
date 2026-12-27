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

#[test]
fn a_place_is_two_numbers_and_anything_else_is_none() {
    assert_eq!(place("?a=1&at=12.5,-3", "at"), Some(Vec2::new(12.5, -3.0)));
    for query in ["", "?at", "?at=12", "?at=12,north", "?hat=1,2"] {
        assert_eq!(place(query, "at"), None, "{query}");
    }
}
