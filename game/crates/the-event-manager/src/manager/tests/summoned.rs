//! What a burning house calls in as she sees it. The stop lies 100 px east of the street's west end, and the road to it runs
//! east; the drawn city has one more road, shorter than any warning needs, the other way.

use super::{EAST, Street, dressed};
use base::Vec2;
use ports::{DaysPlans, EventPhase, FrontStop, LiveEvents, StopOnAWay, Told};

/// A house burns beside her, in her view.
fn a_house_burns() -> Street {
    let mut street = Street::new(dressed::nothing);
    street.lay("burning_building", Vec2::new(200.0, 48.0));
    street.her_at(Vec2::new(150.0, 48.0));
    let way = |out: Vec2| StopOnAWay {
        out,
        at: Vec2::new(200.0, 80.0),
        furthest: Vec2::new(200.0, 80.0),
    };
    street.dawn.stops = vec![FrontStop(vec![way(-EAST), way(EAST)])];
    street
}

fn how_many_live(street: &Street) -> usize {
    LiveEvents::ids(street.manager.living()).len()
}

fn sighted(street: &Street) -> usize {
    let seen = |one: &&Told| matches!(one, Told::EventSighted("burning_building"));
    street.told.iter().filter(seen).count()
}

#[test]
fn a_burning_house_she_sees_calls_its_engine_which_is_warned_of_and_then_comes_down_its_road() {
    let mut street = a_house_burns();
    street.step(0.1);
    let badges = street.manager.warnings().badges();
    assert_eq!(badges.len(), 1);
    assert_eq!(badges[0].logged_name, "fire_truck");
    // On the road's own line, east of the stop.
    let points_at = badges[0].points_at;
    assert!(points_at.y() == 80.0 && points_at.x() >= 232.0);
    assert_eq!((how_many_live(&street), sighted(&street)), (1, 1));
    let warned_for = street.row("fire_truck").warned_for();
    street.step(warned_for + 0.1);
    assert_eq!(how_many_live(&street), 2, "it is made as its warning ends");
    let living = street.manager.living();
    let engine = living.now(LiveEvents::ids(living)[1]).expect("it lives");
    assert_eq!(engine.row.id(), "fire_truck");
    assert!(engine.place.y() == 80.0 && engine.place.x() >= 232.0);
    // She has not moved, so it comes in just out of her sight, where the warning pointed, and not at the road's end.
    assert!(
        engine.place.distance_to(points_at) < 1.0,
        "{:?}",
        engine.place
    );
    assert_ne!(engine.phase, EventPhase::Gone);
    // One house has one engine.
    for _ in 0..30 {
        street.step(warned_for);
    }
    assert_eq!((how_many_live(&street), sighted(&street)), (2, 1));
}

#[test]
fn a_house_out_of_her_view_calls_nobody() {
    let mut street = a_house_burns();
    street.her_at(Vec2::new(700.0, 48.0));
    street.view.picture = street.view.picture.grow(-290.0);
    street.step(0.1);
    assert_eq!(how_many_live(&street), 1);
    assert_eq!(sighted(&street), 0);
    assert!(street.manager.warnings().badges().is_empty());
}

/// A fire on her way is met as one thing: while it waits to be seen it calls nobody, though its foot is in her picture, and
/// once it was seen its engine comes, though she saw it from behind and its foot never came into her picture.
#[test]
fn a_fire_that_waits_to_be_seen_calls_its_engine_as_it_comes_to_pass() {
    let mut street = a_house_burns();
    let house = street.plans.ids()[0];
    street.plans.today_mut(house).wait_to_be_seen();
    street.step(0.1);
    assert!(street.manager.warnings().badges().is_empty());
    assert_eq!(sighted(&street), 0);
    street.plans.today_mut(house).comes_to_pass();
    street.view.picture = street.view.picture.grow(-290.0);
    let foot = street.plans.plan(house).placed_at();
    assert!(!street.view.picture.has_point(foot));
    street.step(0.1);
    assert_eq!(street.manager.warnings().badges().len(), 1);
    assert_eq!(sighted(&street), 1);
}

#[test]
fn with_its_road_shut_a_house_asks_again_once_she_has_walked_a_tile_and_a_second_has_gone() {
    let mut street = a_house_burns();
    // The whole of the road's row past the stop.
    street.ways.shut = (7..80).map(|x| base::Cell::new(x, 2)).collect();
    street.step(0.1);
    assert!(street.manager.warnings().badges().is_empty());
    assert_eq!(sighted(&street), 1, "she saw it all the same");
    street.ways.shut.clear();
    street.step(2.0);
    assert!(
        street.manager.warnings().badges().is_empty(),
        "she has not walked"
    );
    street.her_at(Vec2::new(117.0, 48.0));
    street.step(0.1);
    assert_eq!(street.manager.warnings().badges().len(), 1);
    assert_eq!(sighted(&street), 1);
}

#[test]
fn an_engine_with_no_place_out_of_her_sight_is_withdrawn_and_called_again() {
    let mut street = a_house_burns();
    street.step(0.1);
    // Nowhere is out of her sight any more.
    let all = (0..700).map(|step| Vec2::new(200.0 + f64::from(step) * 8.0, 80.0));
    street.ways.refused = all.collect();
    let warned_for = street.row("fire_truck").warned_for();
    street.step(warned_for * 2.0);
    assert!(street.manager.warnings().badges().is_empty());
    assert_eq!(how_many_live(&street), 1);
    let notes = street.trace.take();
    assert!(notes.iter().any(|note| note.text.contains("withdrawn")));
    street.ways.refused.clear();
    street.step(0.1);
    assert_eq!(street.manager.warnings().badges().len(), 1);
}

/// The next walk's plans are looked at anew: what a house called before the day ended is not held against it.
#[test]
fn after_a_day_has_ended_a_house_calls_its_engine_again() {
    let mut street = a_house_burns();
    street.step(0.1);
    street.with(|manager, around| manager.clear(&mut around.on()));
    assert!(street.manager.warnings().badges().is_empty());
    street.step(0.1);
    assert_eq!(street.manager.warnings().badges().len(), 1);
    assert_eq!(sighted(&street), 2);
}

/// A house that burns in the middle of a long street, with a stop before it open both ways.
fn a_house_burns_with_two_roads(seed: i64) -> Street {
    let mut street = Street::new(dressed::nothing);
    street.run.header_mut().use_seed(seed);
    street.lay("burning_building", Vec2::new(1200.0, 48.0));
    street.her_at(Vec2::new(1150.0, 48.0));
    street.view.picture.position = Vec2::new(900.0, -200.0);
    let way = |out: Vec2| StopOnAWay {
        out,
        at: Vec2::new(1200.0, 80.0),
        furthest: Vec2::new(1200.0, 80.0),
    };
    street.dawn.stops = vec![FrontStop(vec![way(-EAST), way(EAST)])];
    street
}

#[test]
fn which_way_the_engine_comes_is_the_runs_own_coin() {
    let comes_from_the_east = |seed: i64| {
        let mut street = a_house_burns_with_two_roads(seed);
        street.step(0.1);
        street.manager.warnings().badges()[0].points_at.x() > 1200.0
    };
    let east = (1..30).filter(|&seed| comes_from_the_east(seed)).count();
    assert!((5..25).contains(&east), "{east}");
}

#[test]
fn the_engine_comes_in_level_with_her_or_further_up_and_drives_its_road() {
    let mut street = a_house_burns();
    street.her_at(Vec2::new(900.0, 48.0));
    street.step(0.1);
    let badges = street.manager.warnings().badges();
    assert!(
        badges[0].points_at.x() >= 900.0,
        "{:?}",
        badges[0].points_at
    );
    let warned_for = street.row("fire_truck").warned_for();
    street.step(warned_for + 0.1);
    let living = street.manager.living();
    let engine = living.now(LiveEvents::ids(living)[1]).expect("it lives");
    assert_eq!(engine.ways.first(), Some(&engine.place));
    assert_eq!(engine.ways.last().map(|end| end.x()), Some(200.0));
    let spawned = |one: &Told| matches!(one, Told::PelicanSpawned(..));
    assert!(!street.told.iter().any(spawned));
}

/// A house she is near but whose event is not in the world calls nobody, and one that has moved calls from where it is.
#[test]
fn a_house_calls_from_where_its_event_stands_and_only_while_it_is_in_the_world() {
    let mut street = Street::new(dressed::nothing);
    street.view.picture = street.view.picture.grow(4000.0);
    street.lay("burning_building", Vec2::new(2450.0, 48.0));
    street.step(0.1);
    assert_eq!((how_many_live(&street), sighted(&street)), (0, 0));

    let mut street = a_house_burns();
    street.view.picture = street.view.picture.grow(-100.0);
    let plan = street.plans.ids()[0];
    street.view.picture.position = Vec2::new(2000.0, 0.0);
    street.step(0.1);
    assert_eq!(sighted(&street), 0, "out of her view");
    let id = ports::EventsAtHand::of_plan(street.manager.living(), plan).expect("it is near");
    let moved_to = street.view.picture.position + Vec2::new(50.0, 48.0);
    street.tell(id, ports::EventWord::MoveTo(moved_to));
    street.step(0.1);
    assert_eq!(sighted(&street), 1);
}

#[test]
fn a_shut_way_down_is_no_road_and_nothing_is_warned() {
    let mut street = a_house_burns();
    // Far down the road, past every place the engine would be put.
    street.ways.shut = vec![base::Cell::new(9, 2)];
    street.step(0.1);
    assert!(street.manager.warnings().badges().is_empty());
    let notes = street.trace.take();
    assert!(
        notes.is_empty(),
        "nothing was put up to be withdrawn: {notes:?}"
    );
}

/// The warning of one house's engine is withdrawn: that house calls again, and no other.
#[test]
fn only_the_house_whose_warning_was_withdrawn_calls_again() {
    let mut street = a_house_burns();
    street.step(0.1);
    let warned_for = street.row("fire_truck").warned_for();
    street.step(warned_for + 0.1);
    assert_eq!(how_many_live(&street), 2);
    street.lay("burning_building", Vec2::new(210.0, 48.0));
    street.step(0.1);
    street.step(0.1);
    assert_eq!(street.manager.warnings().badges().len(), 1);
    let all = (0..700).map(|step| Vec2::new(200.0 + f64::from(step) * 8.0, 80.0));
    street.ways.refused = all.collect();
    street.step(warned_for * 2.0);
    assert!(street.manager.warnings().badges().is_empty());
    street.ways.refused.clear();
    street.her_at(Vec2::new(117.0, 48.0));
    street.step(2.0);
    street.step(warned_for + 0.1);
    street.step(warned_for + 0.1);
    let living = street.manager.living();
    let engines = LiveEvents::ids(living)
        .iter()
        .filter(|id| living.now(**id).expect("it lives").row.id() == "fire_truck")
        .count();
    assert_eq!(engines, 2);
}

/// What one day's house had not called yet is not asked of the next day's plan of the same number.
#[test]
fn a_cleared_day_forgets_who_was_to_call() {
    let mut street = a_house_burns();
    street.view.picture.position = Vec2::new(900.0, 0.0);
    street.step(0.1);
    street.with(|manager, around| manager.clear(&mut around.on()));
    street.plans = ports::FakePlans::default();
    street.lay("dog_walker", Vec2::new(200.0, 48.0));
    street.view.picture.position = Vec2::new(-300.0, -200.0);
    street.trace.take();
    street.step(0.1);
    assert!(street.trace.take().is_empty());
}

/// What was warned of comes in at the head of its way, along it, its warning behind it: but one who waits before he
/// charges is new, since his notice is given where she sees him.
#[test]
fn what_was_warned_of_comes_along_its_way_and_only_one_who_waits_comes_new() {
    use super::super::living::warned_to_come;
    let street = Street::new(dressed::nothing);
    let way = vec![Vec2::new(900.0, 48.0), Vec2::new(200.0, 48.0)];
    for (id, is_new) in [("charging_dog", true), ("fire_truck", false)] {
        let row = rows::EventDef::as_warned_first(&street.row(id));
        assert!(row.age_when_warned() > 0.0);
        let asked = warned_to_come(&row, way.clone(), &street.ground);
        assert_eq!((asked.at, &asked.route), (way[0], &way), "{id}");
        assert!(asked.was_warned);
        let aged = if is_new { 0.0 } else { row.age_when_warned() };
        assert_eq!(asked.aged, aged, "{id}");
    }
}
