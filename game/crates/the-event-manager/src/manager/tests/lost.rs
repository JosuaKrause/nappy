//! Every way an event loses her the day: the line the lost day shows, the name the log and the counts give the one behind
//! it, and which live event that is.

use super::{EAST, Street, dressed};
use base::Vec2;
use ports::{EventWord, ExcitementSources, FakeLiveEvent, Landed, SourceId, Told};

fn lines(street: &Street) -> Vec<String> {
    let line = |one: &Told| match one {
        Told::HardFail(why) => Some(why.clone()),
        _ => None,
    };
    street.told.iter().filter_map(line).collect()
}

/// It ends her day everywhere and names the one behind it as no row is named.
fn a_named_striker(event: &mut FakeLiveEvent) {
    dressed::ends_her_day_everywhere(event);
    event.now.logged_name = "as_logged".to_owned();
    event.now.loss_name = "as_lost_to".to_owned();
}

/// A man a van let out has his catch named by his vehicle: the line is that one's, the name whatever he gives.
#[test]
fn the_line_is_the_rows_own_word_for_its_catch_and_the_name_is_the_events() {
    let mut street = Street::new(a_named_striker);
    let spec = rows::DaySpec::for_day(13, base::tuning::day_length(13));
    let van = std::rc::Rc::clone(street.rows.escape_van());
    let row = street.rows.man_out_of(&van, &spec);
    assert_eq!(row.loss_named_as(), van.id());
    assert_ne!(row.id(), van.id());
    let id = street.spawn_row(&ports::Spawn::at(&row, Vec2::new(200.0, 48.0), EAST));
    street.step(0.1);
    assert_eq!(lines(&street), [row.loss_named_as()]);
    assert_eq!(street.manager.struck_by(), Some((id, "as_lost_to")));
    let pelican = street
        .told
        .iter()
        .any(|one| matches!(one, Told::PelicanStruckHer(..)));
    assert!(!pelican, "only what is drawn as one");
}

#[test]
fn the_pelicans_catch_is_told_ahead_of_the_loss_it_makes() {
    let mut street = Street::new(dressed::a_pelican_that_strikes);
    let id = street.spawn("cyclist", Vec2::new(200.0, 48.0));
    street.step(0.1);
    let at = |wanted: &Told| street.told.iter().position(|one| one == wanted);
    let struck = at(&Told::PelicanStruckHer(id, "cyclist")).expect("told");
    let lost = at(&Told::HardFail("cyclist".to_owned())).expect("told");
    assert!(struck < lost);
}

/// One event whose reach ends her day stands until the day is cleared, and the next day can be lost to the next one.
#[test]
fn the_next_day_can_be_lost_again() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.step(0.1);
    street.with(|manager, around| manager.clear(&mut around.on()));
    assert!(street.manager.struck_by().is_none());
    let next = street.spawn("market_stall", Vec2::new(200.0, 48.0));
    street.step(0.1);
    assert_eq!(lines(&street), ["dog_walker", "market_stall"]);
    assert_eq!(street.manager.struck_by().map(|(id, _)| id), Some(next));
}

#[test]
fn a_struck_day_names_no_other_of_the_strikers_row() {
    let mut street = Street::new(dressed::ends_her_day_everywhere);
    let first = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let second = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    street.step(0.1);
    let mut told = Vec::new();
    let living = street.manager.living_mut();
    living.take_what_landed(SourceId::Event(second), 50.0, &mut told);
    assert_eq!(street.manager.behind_the_loss("dog-walker"), Some(first));
    street.tell(first, EventWord::TakeAway);
    assert_eq!(street.manager.behind_the_loss("dog-walker"), None);
}

/// Far to the east, one that charged her hard long ago and nothing lately.
fn one_that_is_done_with_her(event: &mut FakeLiveEvent) {
    if event.now.place.x() > 500.0 {
        event.landed = Landed {
            ever: 90.0,
            lately: 0.0,
        };
    }
}

#[test]
fn a_crying_day_goes_to_who_charged_her_lately_and_among_equals_to_the_first() {
    let mut street = Street::new(one_that_is_done_with_her);
    let done = street.spawn("dog_walker", Vec2::new(600.0, 48.0));
    let behind = |street: &Street| street.manager.behind_the_loss("dog-walker");
    assert_eq!(behind(&street), Some(done), "the only one of the name");
    let first = street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    let second = street.spawn("dog_walker", Vec2::new(300.0, 48.0));
    let other = street.spawn("loose_dog", Vec2::new(400.0, 48.0));
    let mut told = Vec::new();
    let living = street.manager.living_mut();
    for (id, points) in [(second, 10.0), (first, 10.0), (other, 30.0)] {
        living.take_what_landed(SourceId::Event(id), points, &mut told);
    }
    assert_eq!(behind(&street), Some(first));
    assert_eq!(street.manager.behind_the_loss("dog_walker"), None);
    assert_eq!(street.manager.behind_the_loss("loose-dog"), Some(other));
}

/// The day's end is told while its charges still run: each is cut short first, and none is caught.
#[test]
fn a_day_that_ends_by_something_else_cuts_the_charges_short() {
    let mut street = Street::new(dressed::nothing);
    street.spawn("dog_walker", Vec2::new(200.0, 48.0));
    street.spawn("loose_dog", Vec2::new(300.0, 48.0));
    street.told.clear();
    let mut told = Vec::new();
    street.manager.end_the_charges_still_running(&mut told);
    assert_eq!(
        told,
        [
            Told::PursuitCutShort("dog_walker"),
            Told::PursuitCutShort("loose_dog")
        ]
    );
}
