use super::*;

fn counted_as(held: i64, shown: i64, moving: i64) -> Counted {
    Counted {
        held,
        shown,
        moving,
    }
}

#[test]
fn both_kinds_have_to_move_in_the_picture_each_on_a_tick_of_its_own() {
    let mut watch = CrowdWatch::new(2, 1);
    watch.see(1, counted_as(3, 3, 2), counted_as(1, 1, 0));
    assert!(!watch.is_met(), "no car has moved yet");
    watch.see(2, counted_as(3, 3, 0), counted_as(1, 1, 1));
    assert!(watch.is_met());
    assert_eq!(
        watch.said(),
        "over 2 ticks, 2 walkers asked and met on 1 tick, first at tick 1, the most at once 2 (tick 1); 1 car asked and \
         met on 1 tick, first at tick 2, the most at once 1 (tick 2)"
    );
}

#[test]
fn what_was_missing_is_told_apart() {
    let said = |now: Counted| {
        let mut watch = CrowdWatch::new(3, 0);
        watch.see(1, now, Counted::default());
        assert!(!watch.is_met());
        watch.said()
    };
    let after = "; cars: none asked, the most at once none";
    let told = [
        (counted_as(0, 0, 0), "the crowd held none"),
        (
            counted_as(5, 0, 0),
            "none of the crowd's 5 ever came into the picture",
        ),
        (
            counted_as(5, 4, 0),
            "none in the picture ever moved, up to 4 standing there",
        ),
        (
            counted_as(5, 4, 2),
            "never that many, the most at once 2 (tick 1)",
        ),
    ];
    for (now, why) in told {
        assert_eq!(
            said(now),
            format!("over 1 tick, 3 walkers asked and {why}{after}")
        );
    }
}

#[test]
fn one_who_moves_out_of_the_picture_does_not_count() {
    let mut now = Counted::default();
    now.add(false, true);
    now.add(true, false);
    now.add(true, true);
    assert_eq!(now, counted_as(3, 2, 1));
}
