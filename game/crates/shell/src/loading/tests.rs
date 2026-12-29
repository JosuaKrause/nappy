use super::*;

#[test]
fn the_page_names_the_first_thing_that_is_not_there() {
    let mut loading = Loading::default();
    assert!(loading.is_done() && loading.sentence().is_none());
    loading.say("the city", 0, 1);
    loading.say("the pictures", 2, 9);
    assert_eq!(loading.sentence().as_deref(), Some("Loading the city"));
    loading.say("the city", 1, 1);
    assert_eq!(
        loading.sentence().as_deref(),
        Some("Loading the pictures, 2 of 9")
    );
    assert!(!loading.is_done());
    loading.say("the pictures", 9, 9);
    assert!(loading.is_done() && loading.sentence().is_none());
}

/// What came is made ready a little at a time only while somebody plays.
#[test]
fn a_long_picture_jerks_nobody_behind_a_screen_or_while_something_is_loaded() {
    let mut loading = Loading::default();
    assert!(loading.may_not_jerk());
    loading.behind_a_screen(true);
    assert!(!loading.may_not_jerk());
    loading.behind_a_screen(false);
    loading.say("the pictures", 1, 2);
    assert!(!loading.may_not_jerk());
    loading.say("the pictures", 2, 2);
    assert!(loading.may_not_jerk());
}
