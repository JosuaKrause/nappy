//! What a burning house calls in as she sees it. The stop lies 100 px east of the street's west end, and the road to it runs
//! east; the drawn city has one more road, shorter than any warning needs, the other way.

use super::{EAST, Street, dressed};
use base::Vec2;
use ports::{EventPhase, FrontStop, LiveEvents, StopOnAWay, Told};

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
