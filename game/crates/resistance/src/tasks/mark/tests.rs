use super::*;
use crate::MARK_GUARD_WITHIN;
use crate::testing::Siting;
use facts::CityNow;
use ports::EventNow;

const AT: Vec2 = Vec2::new(1000.0, 1000.0);

fn near(by: f64) -> Vec2 {
    AT + Vec2::new(by, 0.0)
}

#[test]
fn a_mark_is_seen_after_a_whole_second_near_and_in_view_and_a_break_starts_over() {
    let mut notice = Notice::default();
    assert!(!notice.look(0.5, AT, near(150.0), true));
    assert!(!notice.look(0.25, AT, near(150.0), true));
    // Too far for a step: the look starts over.
    assert!(!notice.look(0.25, AT, near(151.0), true));
    assert!(!notice.look(0.75, AT, near(0.0), true));
    // Out of view for a step: the same.
    assert!(!notice.look(0.25, AT, near(0.0), false));
    assert!(!notice.look(0.5, AT, near(0.0), true));
    // A sixteenth short of the second, and then the whole of it.
    assert!(!notice.look(0.4375, AT, near(0.0), true));
    assert!(!notice.is_seen());
    assert!(notice.look(0.0625, AT, near(0.0), true));
    assert!(notice.is_seen());
}

/// A guard she is looking at is not taken from under her eyes, so his mark stays with him.
#[test]
fn a_mark_whose_guard_she_sees_stays_however_far_off_it_is() {
    let mut stage = crate::tasks::walk_tests::two_alleys();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = ChalkMarks::of(city);
    let at = facts::WorldMap::tile_to_world(&stage.city, marks.tiles()[0]);
    let row = stage.rows.mark_guard();
    let his = at + Vec2::new(0.0, 240.0);
    let mut robber = EventNow::standing(&row, his);
    robber.is.waiting = true;
    let id = stage.events.stand(robber);
    // Her below the far alley, and nothing in any picture but what is set below.
    let by = facts::WorldMap::tile_to_world(&stage.city, *marks.tiles().last().expect("marks"));
    stage.her.place = by + Vec2::new(0.0, 250.0);
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    let mut goes = |picture: Rect| {
        stage.view.picture = picture;
        stage.lend(|around, _| where_it_goes(&marks, at, Some(id), MARK_GUARD_WITHIN, around))
    };
    assert!(goes(Rect::at(Vec2::ZERO, Vec2::ZERO)).is_some());
    assert_eq!(
        goes(Rect::at(his - Vec2::new(1.0, 1.0), Vec2::new(2.0, 2.0))),
        None
    );
}

/// Nearer than that and she may still be on her way to it.
#[test]
fn a_mark_moves_only_from_more_than_400_px_off() {
    let mut stage = crate::tasks::walk_tests::two_alleys();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = ChalkMarks::of(city);
    let by = facts::WorldMap::tile_to_world(&stage.city, marks.tiles()[0]);
    // Above an alley's end, where one of the marks would take it; nothing in any picture.
    let her = by + Vec2::new(0.0, -250.0);
    stage.her.place = her;
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    for (off, moves) in [(400.0, false), (400.5, true)] {
        let at = her + Vec2::new(-off, 0.0);
        let goes =
            stage.lend(|around, _| where_it_goes(&marks, at, None, MARK_GUARD_WITHIN, around));
        assert_eq!(goes.is_some(), moves, "{off}");
    }
}
