use super::*;

#[test]
fn counts_and_pictures_are_carried_out_once_and_the_log_stays() {
    let mut sent = SentHome::default();
    sent.count("run/new");
    sent.log("one");
    sent.log("two");
    sent.keep_the_picture("burst-1");
    sent.keep_the_file("burst.json", "{}");
    assert_eq!(sent.take_counts(), ["run/new"]);
    assert_eq!(sent.take_pictures(), ["burst-1"]);
    assert_eq!(
        sent.take_files(),
        [("burst.json".to_owned(), "{}".to_owned())]
    );
    assert!(sent.take_counts().is_empty() && sent.take_pictures().is_empty());
    assert!(sent.take_files().is_empty());
    assert_eq!(sent.log_text(), "one\ntwo\n");
}

#[test]
fn an_endless_log_says_what_it_left_out() {
    let mut sent = SentHome::default();
    for _ in 0..MOST_LINES + 3 {
        sent.log("x");
    }
    assert!(sent.log_text().ends_with("x\n3 lines more were left out\n"));
}

#[test]
fn a_name_waits_in_the_game_until_the_page_has_seen_its_counter() {
    let mut sent = SentHome::default();
    assert!(!sent.has_the_counter());
    sent.counter_is_there = true;
    assert!(sent.has_the_counter());
}

#[test]
fn a_count_is_an_event_under_its_name_that_is_out_of_the_visits_session() {
    assert_eq!(
        count_fields("nappy-poster-torn"),
        [
            ("path", CountField::Text("nappy-poster-torn")),
            ("title", CountField::Text("nappy-poster-torn")),
            ("event", CountField::Yes),
            ("no_session", CountField::Yes),
        ]
    );
}
