//! The first day's lesson street, on a hand-laid walk of one street from the first junction to the second.

use super::*;
use crate::sent_to_her::queue::DayStart;
use crate::sent_to_her::testing::{Street, open_ground};
use base::{Cell, CellRect, OrderedMap, Rect, StreetId};
use facts::{LaidLessonWalk, WalkUnit};
use ports::{DaysPlans, FakePlans};
use rows::PictureSizes;
use rows::day_spec::DirectorSends;
use rows::event_def::Look;
use rows::picture_sizes::FigureBoxes;

/// One lesson street, the noise's, between the first two junctions.
fn walk(street: &Street) -> TutorialRoute {
    let map = &street.ground.map;
    let street_of_lesson = StreetId {
        junction: Cell::new(0, 0),
        runs_up: false,
    };
    let segment = map.street_network().by_key(street_of_lesson);
    let street_of_lesson_tiles = segment.expect("a street of the lattice").tile_rect();
    let mut lessons = OrderedMap::new();
    lessons.insert(LESSON, 0);
    let laid = LaidLessonWalk {
        doorstep_street: street_of_lesson,
        junctions: vec![Cell::new(0, 0), Cell::new(1, 0)],
        lesson_streets: vec![street_of_lesson],
        lessons,
        sides: vec![0],
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: Cell::default(),
        park_rect: CellRect::default(),
        park_street: None,
        remembered_park: CellRect::default(),
        units: vec![WalkUnit {
            rect: street_of_lesson_tiles,
            step: Cell::new(1, 0),
            starts_after: 0,
            is_street: true,
        }],
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}

/// A first day that owes two of its dog walkers, and her on the lesson's street a little way in, walking down it.
fn on_his_street() -> (Street, Queue, TutorialRoute, Vec2) {
    let mut street = open_ground();
    let route = walk(&street);
    // The man and his dog, as large as a figure.
    let figure = FigureBoxes {
        body: Rect::new(-8.0, -30.0, 16.0, 30.0),
        shadow: Rect::new(-8.0, -4.0, 16.0, 8.0),
    };
    let mut figures = OrderedMap::new();
    figures.insert(Look::DogWalker, vec![figure, figure]);
    street.sizes = PictureSizes::new(OrderedMap::new(), figures);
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
