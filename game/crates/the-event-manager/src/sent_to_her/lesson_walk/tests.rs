//! The first day's lesson street, on a hand-laid walk of one street from the first junction to the second.

use super::*;
use crate::sent_to_her::queue::DayStart;
use crate::sent_to_her::testing::{Street, lesson_street, open_ground};
use base::Rect;
use ports::{DaysPlans, FakePlans};
use rows::day_spec::DirectorSends;

/// A first day that owes two of its dog walkers, and her on the lesson's street a little way in, walking down it.
fn on_his_street() -> (Street, Queue, TutorialRoute, Vec2) {
    let mut street = open_ground();
    let route = lesson_street(&street);
    street.draw_the_walker_as_a_figure();
    let row = street.row(DAY_ONE_DOG_WALKER);
    let mut plans = FakePlans::default();
    for _ in 0..2 {
        plans.add(EventPlan::new(&row, Vec2::INF, &[]));
    }
    let mut queue = Queue::default();
    let start = DayStart {
        day: 1,
        heat: 0,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: true,
        plans: &plans,
    };
    queue.start_day(start, base::Random::new(7), &street.rows);
    let way = route.way_toward_her_along(&LESSON, street.her.place, false);
    let [far, near] = way[..] else {
        panic!("a way down the street");
    };
    let heading = (far - near).normalized();
    street.her.place = near + heading * 48.0;
    street.view.picture = Rect::at(
        street.her.place - Vec2::new(50.0, 50.0),
        Vec2::new(100.0, 100.0),
    );
    (street, queue, route, heading)
}

#[test]
fn his_dog_walker_comes_once_down_his_street_on_the_way_there() {
    let (mut street, queue, route, heading) = on_his_street();
    let at = street.her.place;
    let mut around = street.around();
    around.first_days_route = Some(&route);
    let mut lesson = LessonWalk::default();
    let ways = ClearWays::default();
    let send = |lesson: &mut LessonWalk| {
        // A queue that still has him first: that he came already is what holds him back.
        lesson.send(1.0, at, heading, &mut queue.clone(), &ways, &around)
    };
    let (row, sited) = send(&mut lesson).expect("he comes");
    assert_eq!(row.id(), DAY_ONE_DOG_WALKER);
    assert!((sited.path[0] - at).dot(heading) > 0.0, "from ahead of her");
    assert!(send(&mut lesson).is_none());
}

#[test]
fn nothing_else_is_sent_to_her_on_the_way_with_the_lessons() {
    let (mut street, _, route, _) = on_his_street();
    let at = street.her.place;
    let off_it = at + Vec2::new(0.0, 900.0);
    let mut around = street.around();
    assert!(!LessonWalk::default().holds_her(at, &around), "no lessons");
    around.first_days_route = Some(&route);
    assert!(LessonWalk::default().holds_her(at, &around));
    assert!(!LessonWalk::default().holds_her(off_it, &around));
}
