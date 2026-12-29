use super::{SeenToJump, StretchWatch, WaitsInTheVoid};
use base::{Cell, Vec2};
use facts::EventId;
use ports::{CarId, CrowdId, EventNow, WalkerId};

const WHO: CrowdId = CrowdId::Walker(WalkerId(3));

fn event(is_waiting: bool, seat: u32) -> EventNow {
    let row = crate::tests::catalogue()
        .by_id("alley_robbery")
        .expect("a row that waits");
    let mut event = EventNow::standing(&row, Vec2::ZERO);
    event.id = EventId { seat, filling: 0 };
    event.is.waiting = is_waiting;
    event
}

#[test]
fn whoever_waits_on_ground_the_scene_leaves_out_is_written_down_once() {
    let mut watch = StretchWatch::default();
    let tile = Cell::new(4, 7);
    watch.see(1, &event(false, 1), tile, true);
    watch.see(1, &event(true, 1), tile, false);
    assert!(
        watch.waits().is_empty(),
        "one comes, one stands in the scene"
    );
    watch.see(2, &event(true, 1), tile, true);
    watch.see(3, &event(true, 1), tile, true);
    let waits = |tick| WaitsInTheVoid {
        tile,
        row: "alley_robbery",
        tick,
    };
    assert_eq!(watch.waits(), [waits(2)]);
    watch.see(4, &event(true, 2), tile, true);
    assert_eq!(watch.waits(), [waits(2), waits(4)]);
}

/// Whether going from `from` to `to` in a tick is written down, with everything left of 0 out of the picture.
fn jumps(from: Vec2, to: Vec2) -> bool {
    let mut watch = StretchWatch::default();
    let is_unseen = |at: Vec2| at.x() < 0.0;
    watch.follow(8, (WHO, from), is_unseen);
    assert!(
        watch.jumps().is_empty(),
        "nobody jumps where they are first seen"
    );
    watch.follow(9, (WHO, to), is_unseen);
    let expected = SeenToJump {
        who: WHO,
        from,
        to,
        tick: 9,
    };
    assert!(watch.jumps().iter().all(|jump| *jump == expected));
    !watch.jumps().is_empty()
}

#[test]
fn one_of_the_crowd_that_comes_or_goes_in_the_picture_is_written_down() {
    let seen = Vec2::new(10.0, 0.0);
    assert!(
        !jumps(seen, seen + Vec2::new(64.0, 0.0)),
        "two tiles are a step"
    );
    assert!(jumps(seen, seen + Vec2::new(64.5, 0.0)));
    assert!(jumps(Vec2::new(-500.0, 0.0), seen), "it came");
    assert!(jumps(seen, Vec2::new(-500.0, 0.0)), "it went");
    let unseen = (Vec2::new(-500.0, 0.0), Vec2::new(-900.0, 0.0));
    assert!(!jumps(unseen.0, unseen.1), "nobody sees it");
}

#[test]
fn each_of_the_crowd_is_followed_by_itself() {
    let mut watch = StretchWatch::default();
    watch.follow(1, (WHO, Vec2::ZERO), |_| false);
    let far = Vec2::new(900.0, 0.0);
    watch.follow(1, (CrowdId::Car(CarId(3)), far), |_| false);
    watch.follow(2, (WHO, Vec2::RIGHT), |_| false);
    assert!(watch.jumps().is_empty());
}
