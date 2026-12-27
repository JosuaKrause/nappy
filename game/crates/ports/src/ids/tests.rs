use super::Seats;

#[test]
fn a_number_kept_too_long_finds_nothing_though_its_seat_is_filled_again() {
    let mut live = Seats::default();
    let cat = live.seat("cat");
    assert_eq!(live.take(cat), Some("cat"));
    let dog = live.seat("dog");
    assert_eq!(dog.seat, cat.seat);
    assert_eq!(
        (
            live.get(cat).copied(),
            live.take(cat),
            live.get(dog).copied()
        ),
        (None, None, Some("dog"))
    );
}

#[test]
fn what_is_lent_sees_the_others_and_not_itself_and_is_back_after() {
    let mut live = Seats::default();
    let [cat, dog] = [live.seat(1), live.seat(2)];
    let sees = live.lend(cat, |here, others| {
        *here += 10;
        (others.get(cat).copied(), others.get(dog).copied())
    });
    assert_eq!(sees, Some((None, Some(2))));
    assert_eq!((live.get(cat), live.ids()), (Some(&11), &[cat, dog][..]));
}

#[test]
fn the_walk_is_in_the_order_they_came_whatever_seat_they_got() {
    let mut live = Seats::default();
    let [first, second] = [live.seat(1), live.seat(2)];
    live.take(first);
    let third = live.seat(3);
    assert_eq!(live.ids(), [second, third]);
}

#[test]
fn a_thing_seated_beside_the_walk_is_found_by_its_number_and_not_walked_over() {
    let mut seats = Seats::default();
    let first = seats.seat("first");
    let shown = seats.seat_beside(|_| "for show");
    let last = seats.seat("last");
    assert_eq!(seats.ids(), [first, last]);
    assert_eq!(seats.get(shown), Some(&"for show"));
    assert_eq!(seats.take(shown), Some("for show"));
    assert_eq!(seats.get(shown), None);
    assert_eq!(seats.ids(), [first, last]);
}
