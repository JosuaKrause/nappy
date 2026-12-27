//! How a charge is counted: warned once, begun once, ended one way.

use super::ChargeRecord;
use ports::Told;

#[test]
fn a_charge_is_warned_once_begun_once_and_ended_one_way_only_if_it_began() {
    let mut record = ChargeRecord::default();
    let mut told = Vec::new();
    record.end(Told::PursuitCaught("dog"), &mut told);
    assert!(told.is_empty() && !record.has_begun(), "nothing to end");
    for _ in 0..2 {
        record.warn("dog", &mut told);
        record.begin("dog", &mut told);
    }
    record.end(Told::PursuitCaught("dog"), &mut told);
    record.end(Told::PursuitCutShort("dog"), &mut told);
    assert_eq!(
        told,
        [
            Told::PursuitWarned("dog"),
            Told::PursuitBegan("dog"),
            Told::PursuitCaught("dog")
        ]
    );
}

#[test]
fn a_new_warning_takes_the_place_of_one_that_was_up_and_what_is_over_says_nothing_more() {
    let mut record = ChargeRecord::default();
    let mut told = Vec::new();
    record.warn("dog", &mut told);
    record.take_back_its_warning();
    record.warn("dog", &mut told);
    assert_eq!(told.len(), 2);
    let mut over = ChargeRecord::default();
    over.count_as_over();
    let mut came_back = ChargeRecord::default();
    came_back.was(true, true);
    for record in [&mut over, &mut came_back] {
        record.warn("dog", &mut told);
        record.begin("dog", &mut told);
    }
    assert_eq!(told.len(), 2);
    came_back.end(Told::PursuitCutShort("dog"), &mut told);
    over.end(Told::PursuitCutShort("dog"), &mut told);
    assert_eq!(told.len(), 3, "the one that was under way ends");
}
