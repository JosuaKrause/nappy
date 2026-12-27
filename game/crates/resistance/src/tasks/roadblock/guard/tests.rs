//! Where the roadblock's guard stands, that he goes with her unseen, and how he comes after her.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Siting, Stage, across_start, lattice, town, up_start};
use ports::SeenGround;

/// A roadblock on the third street across, `east` tiles from the start of its fourth block, awake or not as it stands.
fn a_roadblock(stage: &mut Stage, east: i32) -> EventId {
    let lattice = lattice();
    let tile = Cell::new(up_start(&lattice, 3) + east, across_start(&lattice, 2) + 3);
    let row = stage.rows.by_id("roadblock").expect("a row");
    let at = stage.city.tile_to_world(tile);
    stage.events.stand(EventNow::standing(&row, at))
}

fn at(stage: &Stage, id: EventId) -> Vec2 {
    stage.events.live.get(id).expect("it stands").body_place
}

/// Her 700 px west of a roadblock and its guard set, asleep.
fn guarded() -> (Stage, Bench, Guard, EventId) {
    let mut stage = Stage::on(town());
    let roadblock = a_roadblock(&mut stage, 8);
    stage.her.place = at(&stage, roadblock) - Vec2::new(700.0, 0.0);
    let mut siting = Siting::that_allows(StartRule::DrawingOffTheView);
    siting.by_the_view = true;
    siting.start = Some(ports::Start {
        at: stage.her.place + Vec2::new(0.0, 500.0),
        clear: true,
        beside: false,
        across: false,
    });
    stage.siting = Some(siting);
    let mut bench = Bench::where_a_way(true);
    let mut guard = Guard::default();
    bench.lend(&mut stage, |lent| guard.set_over(roadblock, lent));
    sleep(&mut stage, &guard);
    (stage, bench, guard, roadblock)
}

fn sleep(stage: &mut Stage, guard: &Guard) {
    let him = guard.him.expect("he stands");
    stage
        .events
        .live
        .get_mut(him)
        .expect("he stands")
        .is
        .waiting = true;
}

fn picture(place: Vec2, half: Vec2) -> SeenGround {
    SeenGround {
        picture: Rect::at(place - half, half * 2.0),
        margin: 0.0,
        covered: None,
    }
}

#[test]
fn he_stands_in_his_band_on_the_far_side_from_her() {
    let (stage, _, guard, roadblock) = guarded();
    let [(id, robber)] = &stage.events.spawned[..] else {
        panic!("one guard");
    };
    assert_eq!(guard.him, Some(*id));
    let body = at(&stage, roadblock);
    assert!(robber.at.x() >= body.x(), "she comes from the west");
    let far = robber.at.distance_to(body);
    let reach = stage
        .events
        .live
        .get(roadblock)
        .expect("it stands")
        .row
        .solid_reach()
        + 50.0;
    assert!(far >= robber.row.core_within() + reach, "outside his catch");
    assert!(
        far <= robber.row.notice_within() + reach,
        "within his notice"
    );
}

#[test]
fn he_goes_unseen_to_the_roadblock_she_comes_to_and_not_while_she_sees_him() {
    let (mut stage, mut bench, mut guard, first) = guarded();
    let second = a_roadblock(&mut stage, 60);
    let him = guard.him.expect("a guard");
    let place = stage.events.live.get(him).expect("he stands").place;
    stage.view = picture(place, Vec2::new(50.0, 50.0));
    bench.lend(&mut stage, |lent| guard.go_to(Some(second), lent.around));
    assert!(stage.events.told.is_empty(), "he is in her view");
    assert_eq!(guard.over, Some(first));
    stage.view = picture(Vec2::ZERO, Vec2::ZERO);
    bench.lend(&mut stage, |lent| guard.go_to(Some(second), lent.around));
    let [(told, EventWord::MoveTo(to))] = &stage.events.told[..] else {
        panic!("he is moved once: {:?}", stage.events.told);
    };
    assert_eq!(*told, him);
    let body = at(&stage, second);
    assert!(to.x() >= body.x() && to.distance_to(body) < 700.0);
    assert_eq!(guard.over, Some(second));
}

#[test]
fn his_side_is_decided_once_as_the_roadblock_comes_into_her_picture() {
    let (mut stage, mut bench, mut guard, roadblock) = guarded();
    let body = at(&stage, roadblock);
    let mut note = |stage: &mut Stage| {
        bench.lend(stage, |lent| {
            guard.note_her_approach(Some(roadblock), lent.around)
        })
    };
    assert!(!note(&mut stage), "it is not in her picture");
    stage.view = picture(body, Vec2::new(300.0, 300.0));
    assert!(note(&mut stage));
    stage.her.place = body + Vec2::new(200.0, 0.0);
    assert!(!note(&mut stage), "once a day");
    let target = stage.events.live.get(roadblock).expect("it stands").clone();
    let approach = stage.lend(|around, _| guard.approach_to(&target, around));
    assert!(approach.x() < 0.0, "she came from the west");
}

#[test]
fn done_he_comes_from_where_he_stands_or_under_a_badge_or_waits_between_the_two() {
    // All in her sight: he warns her there.
    let (mut stage, mut bench, mut guard, _) = guarded();
    let him = guard.him.expect("a guard");
    let place = stage.events.live.get(him).expect("he stands").place;
    stage.view = picture(place, Vec2::new(400.0, 400.0));
    bench.lend(&mut stage, |lent| guard.come_after_her(lent));
    let [
        (
            told,
            EventWord::NoticeHer {
                stand: true,
                notice: Some(second),
                ..
            },
        ),
    ] = &stage.events.told[..]
    else {
        panic!("he is told of her: {:?}", stage.events.told);
    };
    assert_eq!((*told, *second), (him, 1.0));

    // Half of him past the picture's edge: he waits, and then he is off it.
    let (mut stage, mut bench, mut guard, _) = guarded();
    let him = guard.him.expect("a guard");
    let place = stage.events.live.get(him).expect("he stands").place;
    stage.view = picture(place - Vec2::new(100.0, 0.0), Vec2::new(100.0, 100.0));
    bench.lend(&mut stage, |lent| guard.come_after_her(lent));
    assert!(guard.is_held() && stage.events.told.is_empty());
    bench.lend(&mut stage, |lent| guard.come_after_her(lent));
    let said = stage.said();
    assert_eq!(
        said.iter()
            .filter(|line| line.contains("waits until"))
            .count(),
        1
    );
    stage.view = picture(Vec2::ZERO, Vec2::ZERO);
    bench.lend(&mut stage, |lent| guard.come_after_her(lent));
    assert!(!guard.is_held());
    assert!(matches!(stage.events.told[..], [(_, EventWord::TakeAway)]));
    assert_eq!(stage.warnings.badges()[0].row.id(), "task_guard_sent");
}

#[test]
fn an_awake_guard_is_neither_moved_nor_told() {
    let (mut stage, mut bench, mut guard, _) = guarded();
    let second = a_roadblock(&mut stage, 60);
    let him = guard.him.expect("a guard");
    stage
        .events
        .live
        .get_mut(him)
        .expect("he stands")
        .is
        .waiting = false;
    bench.lend(&mut stage, |lent| {
        guard.go_to(Some(second), lent.around);
        guard.come_after_her(lent);
    });
    assert!(stage.events.told.is_empty());
}

/// Every place he may stand at for this roadblock, on either side.
fn every_place(stage: &mut Stage, roadblock: EventId) -> Vec<Vec2> {
    let target = stage.events.live.get(roadblock).expect("it stands").clone();
    let approach = stage.her.place - target.body_place;
    let sides = stage.lend(|around, _| places_round(&target, approach, around));
    let all = sides.expect("a city").into_iter().flat_map(|side| {
        let past = side.past.into_values().flatten();
        side.alleys.into_iter().chain(side.band).chain(past)
    });
    all.collect()
}

#[test]
fn he_stands_only_on_open_ground_out_of_her_view_and_notice_with_a_line_to_the_body() {
    let mut stage = Stage::on(town());
    let roadblock = a_roadblock(&mut stage, 8);
    stage.her.place = at(&stage, roadblock) - Vec2::new(700.0, 0.0);
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting.clone());
    let all = every_place(&mut stage, roadblock);
    let one = all[0];
    assert!(all.len() > 4);
    for rule in [StartRule::LegalGround, StartRule::OpenToIt] {
        let mut refused = siting.clone();
        refused.refused = vec![(rule, one)];
        stage.siting = Some(refused);
        assert!(
            !every_place(&mut stage, roadblock).contains(&one),
            "{rule:?}"
        );
    }
    stage.siting = Some(siting);
    stage.view = picture(one, Vec2::new(8.0, 8.0));
    assert!(
        !every_place(&mut stage, roadblock).contains(&one),
        "in view"
    );
    stage.view = picture(Vec2::ZERO, Vec2::ZERO);
    stage.ways.hidden = vec![one];
    assert!(
        !every_place(&mut stage, roadblock).contains(&one),
        "no line"
    );
    stage.ways.hidden.clear();
    let notice = stage.rows.task_guard().notice_within();
    stage.her.place = one + Vec2::new(notice - 1.0, 0.0);
    let near = every_place(&mut stage, roadblock);
    assert!(
        near.iter()
            .all(|place| place.distance_to(stage.her.place) > notice)
    );
}
