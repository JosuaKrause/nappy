use super::*;

#[test]
fn counts_and_pictures_are_carried_out_once_and_the_log_stays() {
    let mut sent = SentHome::default();
    sent.count("run/new");
    sent.log("one");
    sent.log("two");
    sent.keep_the_picture("burst-1");
    assert_eq!(sent.take_counts(), ["run/new"]);
    assert_eq!(sent.take_pictures(), ["burst-1"]);
    assert!(sent.take_counts().is_empty() && sent.take_pictures().is_empty());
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
