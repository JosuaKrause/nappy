//! The first day's lesson street, on a hand-laid walk of one street from the first junction to the second.

use super::*;
use crate::sent_to_her::queue::DayStart;
use crate::sent_to_her::testing::{
    Starts, Street, at, lesson_street, lesson_walk_with, open_ground,
};
use base::{Cell, CellRect, Rect};
use facts::{CityDraft, WorldMap as _};
use ports::{DaysPlans, FakeCity, FakePlans, StartRule};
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

/// What the lesson sends her where she stands, with one asked for on her way home if she has been in the park.
fn sends(
    street: &mut Street,
    queue: &Queue,
    route: &TutorialRoute,
    heading: Vec2,
    lesson: &mut LessonWalk,
) -> Option<(Rc<EventDef>, Sited)> {
    let at = street.her.place;
    let ways = ClearWays::default();
    let mut around = street.around();
    around.first_days_route = Some(route);
    lesson.send(1.0, at, heading, &mut queue.clone(), &ways, &around)
}

fn on_her_way_home() -> LessonWalk {
    LessonWalk {
        has_been_in_the_park: true,
        came_on_the_way_there: true,
        ..LessonWalk::default()
    }
}

/// On her way there the dog waits to bark until she has seen the man for a while; on her way home it does not.
#[test]
fn his_dog_is_quiet_at_first_on_the_way_there_and_not_on_the_way_home() {
    let (mut street, queue, route, heading) = on_his_street();
    let as_ever = street.row(DAY_ONE_DOG_WALKER);
    let there = sends(
        &mut street,
        &queue,
        &route,
        heading,
        &mut LessonWalk::default(),
    );
    let there = there.expect("he comes on the way there").0;
    let quiet = |row: &EventDef| row.telegraphs_for();
    assert_ne!(quiet(&there), quiet(&as_ever));
    let home = sends(
        &mut street,
        &queue,
        &route,
        -heading,
        &mut on_her_way_home(),
    );
    let home = home.expect("and on the way home").0;
    assert_eq!(quiet(&home), quiet(&as_ever));
}

/// Puts her into the junction she comes onto his street by, which the walk she is on runs through.
fn in_the_box_before_it(street: &mut Street) -> TutorialRoute {
    street.stand_her_at(at(Cell::new(3, 3)));
    lesson_walk_with(street, CellRect::default(), &[CellRect::new(0, 0, 7, 6)])
}

/// In the box before his street she may yet walk straight on over it.
#[test]
fn he_comes_once_she_has_turned_onto_his_street() {
    let (mut street, queue, _, heading) = on_his_street();
    let route = in_the_box_before_it(&mut street);
    let mut comes = |heading| {
        sends(
            &mut street,
            &queue,
            &route,
            heading,
            &mut LessonWalk::default(),
        )
    };
    let aside = Vec2::new(heading.y(), heading.x());
    assert!(comes(aside).is_none());
    assert!(comes(heading).is_some());
}

#[test]
fn he_is_not_made_where_she_would_see_it() {
    let (mut street, queue, route, heading) = on_his_street();
    let (her, ways) = (street.her.place, ClearWays::default());
    let mut comes = |starts: &Starts<'_>| {
        let mut around = street.around();
        around.first_days_route = Some(&route);
        around.starts = starts;
        let mut lesson = LessonWalk::default();
        lesson.send(1.0, her, heading, &mut queue.clone(), &ways, &around)
    };
    assert!(comes(&Starts::but_where(|_, _| false)).is_some());
    for rule in [StartRule::OutOfSight, StartRule::OpenToIt] {
        assert!(comes(&Starts::but_where(|asked, _| asked == rule)).is_none());
    }
}

/// From the street past his, once the far end he starts at is no farther than just out of her picture, and once.
#[test]
fn on_her_way_home_he_comes_once_and_from_just_out_of_her_picture() {
    let (mut street, queue, route, heading) = on_his_street();
    let start = route.way_toward_her_along(&LESSON, street.her.place, true)[0];
    let mut lesson = on_her_way_home();
    for (away, comes) in [(480.0, false), (400.0, true), (400.0, false)] {
        street.stand_her_at(start + heading * away);
        let sent = sends(&mut street, &queue, &route, -heading, &mut lesson);
        assert_eq!(sent.is_some(), comes, "{away} px from his start");
        if let Some((_, sited)) = sent {
            assert_eq!(sited.path[0], start);
        }
    }
}

/// Nothing else is sent to her on the way there, up to the ground beside the park, nor on the way home before he came.
#[test]
fn her_way_is_held_up_to_the_park_and_home_again_until_he_has_come() {
    let (mut street, _, _, _) = on_his_street();
    let on_it = street.her.place;
    let lattice = street.ground.map.lattice().clone();
    let mut rows = vec![".".repeat(80); 60];
    rows[2].replace_range(60..64, ",,,,");
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut map = CityDraft::drawn(&lattice, &rows).expect("letters it knows");
    let park = CellRect::new(60, 2, 4, 1);
    let mut layout = facts::BlockLayout::new();
    layout.carve_open_ground(park);
    map.carve_block(Cell::default(), layout);
    street.ground = FakeCity::new(map.finish());
    let route = lesson_walk_with(&street, park, &[]);
    let [by_the_park, in_it, far_off] =
        [59, 61, 50].map(|x| street.ground.tile_to_world(Cell::new(x, 2)));
    let mut around = street.around();
    around.first_days_route = Some(&route);
    let mut lesson = LessonWalk::default();
    assert!(lesson.holds_her(by_the_park, &around));
    assert!(!lesson.holds_her(far_off, &around));
    lesson.note_where_she_is(by_the_park, &around);
    assert!(
        lesson.holds_her(by_the_park, &around),
        "beside it is not in it"
    );
    lesson.note_where_she_is(in_it, &around);
    assert!(!lesson.holds_her(by_the_park, &around));
    assert!(lesson.holds_her(on_it, &around), "he is still to come");
    lesson.came_on_the_way_home = true;
    assert!(!lesson.holds_her(on_it, &around));
}

/// He has the one place on the way there, so what stands silent beside it does not keep him; on the way home it does.
#[test]
fn something_beside_his_start_keeps_him_only_on_the_way_home() {
    let (mut street, queue, _, heading) = on_his_street();
    let route = in_the_box_before_it(&mut street);
    let there = route.way_toward_her_along(&LESSON, street.her.place, false)[0];
    street.plan("poster_crew", there);
    let sent = sends(
        &mut street,
        &queue,
        &route,
        heading,
        &mut LessonWalk::default(),
    );
    assert_eq!(sent.expect("he comes").1.path[0], there);

    let (mut street, queue, route, heading) = on_his_street();
    let home = route.way_toward_her_along(&LESSON, street.her.place, true)[0];
    street.stand_her_at(home + heading * 400.0);
    street.plan("poster_crew", home);
    assert!(
        sends(
            &mut street,
            &queue,
            &route,
            -heading,
            &mut on_her_way_home()
        )
        .is_none()
    );
}

#[test]
fn he_walks_as_far_as_the_first_thing_in_his_way() {
    let (mut street, queue, _, heading) = on_his_street();
    let route = in_the_box_before_it(&mut street);
    let way = route.way_toward_her_along(&LESSON, street.her.place, false);
    let path = |street: &mut Street| {
        let sent = sends(street, &queue, &route, heading, &mut LessonWalk::default());
        sent.expect("he comes").1.path
    };
    let end = path(&mut street)[1];
    assert!(
        (end - way[1]).dot(heading) < 0.0,
        "past where she comes onto it"
    );
    let shut = way[1] + heading * 40.0;
    street.ways.trims_to = Some(shut);
    assert_eq!(path(&mut street), [way[0], shut]);
}

/// On his street on her way home he comes down her own line, out of her picture, and not from the end of the street.
#[test]
fn on_his_street_on_her_way_home_he_comes_down_her_line() {
    let (mut street, queue, route, heading) = on_his_street();
    let start = route.way_toward_her_along(&LESSON, street.her.place, true)[0];
    street.stand_her_at(start + heading * 280.0);
    let (her, ways) = (street.her.place, ClearWays::default());
    let starts = Starts::but_where(|_, _| false);
    let mut around = street.around();
    around.first_days_route = Some(&route);
    around.starts = &starts;
    let sent = on_her_way_home().send(1.0, her, -heading, &mut queue.clone(), &ways, &around);
    let path = sent.expect("he comes").1.path;
    assert!((path[0] - her).dot(-heading) > (start - her).dot(-heading) + 32.0);
}

/// Where the far end has no place for him and she is on his street already, he comes down her line too.
#[test]
fn with_no_place_at_the_far_end_he_comes_down_her_line_on_the_way_there() {
    let (mut street, queue, route, heading) = on_his_street();
    let her = street.her.place;
    let far_end = route.way_toward_her_along(&LESSON, her, false)[0];
    let ways = ClearWays::default();
    let starts = Starts::but_where(|_, at| at == far_end);
    let mut around = street.around();
    around.first_days_route = Some(&route);
    around.starts = &starts;
    let mut lesson = LessonWalk::default();
    let sent = lesson.send(1.0, her, heading, &mut queue.clone(), &ways, &around);
    let path = sent.expect("he comes").1.path;
    assert!(path[0] != far_end && (path[0] - her).dot(heading) > 0.0);
}

#[test]
fn only_the_dog_walker_is_sent_by_the_lesson() {
    let (mut street, _, route, heading) = on_his_street();
    let mut queue = Queue::default();
    let plans = FakePlans::default();
    let start = DayStart {
        day: 9,
        heat: 0,
        sends: DirectorSends::TheDaysRows,
        wait_share: 1.0,
        has_a_way_with_lessons: true,
        plans: &plans,
    };
    queue.start_day(start, base::Random::new(7), &street.rows);
    queue.owe_the_return(0, &street.rows);
    assert!(queue.begins_with_a_marble());
    let next = queue.clone().next_marble().expect("a marble");
    assert_ne!(next.id(), DAY_ONE_DOG_WALKER);
    assert!(
        sends(
            &mut street,
            &queue,
            &route,
            heading,
            &mut LessonWalk::default()
        )
        .is_none()
    );
}

#[test]
fn the_opening_shot_shows_him_only_while_he_is_still_to_come() {
    let (mut street, queue, route, _) = on_his_street();
    let mut around = street.around();
    around.first_days_route = Some(&route);
    let mut lesson = LessonWalk::default();
    assert!(lesson.what_will_be_sent(&queue, &around).is_some());
    lesson.came_on_the_way_there = true;
    assert!(lesson.what_will_be_sent(&queue, &around).is_none());
}
