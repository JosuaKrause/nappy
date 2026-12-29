use super::{Goes, Offered, TaskNames, Thing};
use base::Vec2;
use facts::EventId;

const MARK: Vec2 = Vec2 { x: 100.0, y: 200.0 };
const RIDER: EventId = EventId {
    seat: 4,
    filling: 0,
};
const ANOTHER: EventId = EventId {
    seat: 9,
    filling: 0,
};
const TASK: Vec2 = Vec2 { x: 700.0, y: 200.0 };

fn offered(at: Vec2, is_a_mark: bool, is_open: bool, rider: Option<EventId>) -> Option<Offered> {
    Some(Offered {
        at,
        is_a_mark,
        is_open,
        rider,
    })
}

fn stands(at: Vec2, is_open: bool) -> Option<Thing> {
    Some(Thing { at, is_open })
}

#[test]
fn a_mark_is_named_until_she_reads_it_and_then_as_the_one_she_read() {
    let mut names = TaskNames::default();
    assert_eq!(names.name(None, offered(MARK, true, true, None)), Goes::On);
    assert_eq!((names.mark(), names.task()), (stands(MARK, true), None));

    let task = offered(TASK, false, true, Some(RIDER));
    assert_eq!(names.name(Some(MARK), task), Goes::On);
    assert_eq!(
        names.mark(),
        stands(MARK, false),
        "read, she is done with it"
    );
    assert_eq!(names.task(), stands(TASK, true));
    assert_eq!(names.rider(), Some(RIDER));
}

#[test]
fn a_day_that_offers_its_task_from_the_start_has_no_mark() {
    let mut names = TaskNames::default();
    assert_eq!(names.name(None, offered(TASK, false, true, None)), Goes::On);
    assert_eq!((names.mark(), names.task()), (None, stands(TASK, true)));
    assert_eq!(
        names.name(None, offered(TASK, false, false, None)),
        Goes::On
    );
    assert_eq!(names.task(), stands(TASK, false), "done, and still there");
}

#[test]
fn the_rider_is_the_one_the_task_was_placed_on() {
    let mut names = TaskNames::default();
    names.name(Some(MARK), offered(TASK, false, true, Some(RIDER)));
    let elsewhere = MARK + Vec2::RIGHT;
    names.name(Some(MARK), offered(elsewhere, false, true, Some(ANOTHER)));
    assert_eq!(names.rider(), Some(RIDER));
    assert_eq!(
        names.task(),
        stands(elsewhere, true),
        "the task goes with her"
    );
}

#[test]
fn a_mark_whose_task_was_never_there_leads_nowhere_and_one_that_is_over_does_not() {
    let mut refused = TaskNames::default();
    refused.name(None, offered(MARK, true, true, None));
    assert_eq!(refused.name(Some(MARK), None), Goes::Nowhere);
    assert_eq!(TaskNames::default().name(None, None), Goes::Nowhere);

    let mut over = TaskNames::default();
    over.name(Some(MARK), offered(TASK, false, true, None));
    assert_eq!(over.name(Some(MARK), None), Goes::On);
    assert_eq!(over.task(), None, "it names nothing from then on");
    assert_eq!(over.mark(), stands(MARK, false));
}
