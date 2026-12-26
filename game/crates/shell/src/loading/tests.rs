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
