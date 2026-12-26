//! What she is shown and what she says: a picture no other row has, a silhouette for the badge that is there to draw,
//! and a thought for what is to be avoided.

use super::{EventCatalogue, catalogue, every, game, row};
use crate::barrier_kit::Force;
use crate::event_def::Look;
use crate::event_pictures::{icon_for, rolls_on_its_wheels, silhouette_of};
use crate::texts::{THING_NAMES, THING_SOUNDS};
use crate::thought_spec::ThoughtSpec;
use crate::{EventDef, EventDraft, picture_names, tutorial_lessons};
use std::rc::Rc;

/// No two rows draw the same picture: a shared one makes a complaint about one row a complaint about another. The
/// rows that draw nothing are named, since a row that forgets its picture is invisible and stops working unnoticed.
#[test]
fn every_row_has_a_picture_of_its_own() {
    let rows = catalogue();
    let invisible = ["playground", "curfew_announce"];
    let mut taken: Vec<(Look, &str)> = Vec::new();
    for row in every(&rows) {
        if row.picture() == Look::None {
            assert!(invisible.contains(&row.id()), "{} draws nothing", row.id());
            continue;
        }
        let shared = taken.iter().find(|(look, _)| *look == row.picture());
        assert!(
            shared.is_none(),
            "{} shares a picture: {shared:?}",
            row.id()
        );
        taken.push((row.picture(), row.id()));
    }
    assert!(taken.len() >= 25, "{} different pictures", taken.len());
    for id in invisible {
        assert_eq!(row(&rows, id).picture(), Look::None, "{id}");
    }
    let explosion = row(&rows, "finale_explosion");
    assert_eq!(explosion.picture(), Look::Explosion, "finale_explosion");
    assert!(!explosion.look().is_drawn_in_the_world());
}

/// The badge never shows a delivery van for a fire engine: every look has a silhouette no other has.
#[test]
fn every_row_has_a_silhouette_of_its_own() {
    let mut seen: Vec<(String, &str)> = Vec::new();
    for row in every(&catalogue()) {
        if row.picture() == Look::None {
            continue;
        }
        let icon = icon_for(row.picture(), Force::Police);
        assert!(!icon.is_empty(), "{} has no silhouette", row.id());
        let shared = seen.iter().find(|(other, _)| *other == icon);
        assert!(shared.is_none(), "{} draws {icon}, as {shared:?}", row.id());
        seen.push((icon, row.id()));
    }
}

/// The silhouette is the badge's body, and its wheels over it exactly where it rolls, each a picture that is there.
#[test]
fn every_silhouette_is_the_badges_body_and_wheels_and_is_drawn() {
    let art = crate::test_art::root().join("art");
    for row in every(&catalogue()) {
        if row.picture() == Look::None {
            continue;
        }
        let named = row.id();
        let names = silhouette_of(row.picture(), Force::Police);
        assert_eq!(
            names.first(),
            Some(&icon_for(row.picture(), Force::Police)),
            "{named}"
        );
        let parts = if rolls_on_its_wheels(row.picture()) {
            2
        } else {
            1
        };
        assert_eq!(names.len(), parts, "{named}");
        for name in &names {
            let there = ["svg", "png"]
                .iter()
                .any(|ending| art.join(format!("{name}.{ending}")).is_file());
            assert!(there, "{named}: there is no picture '{name}'");
        }
    }
}

/// Every row of the catalogue and every copy the game makes of one.
fn every_row_and_copy(rows: &EventCatalogue) -> Vec<Rc<EventDef>> {
    let mut found = Vec::new();
    for row in every(rows) {
        for level in 0..EventCatalogue::heat_levels() {
            found.push(rows.heated(&row, level));
        }
    }
    found.extend([
        rows.escape_roadblock(),
        Rc::clone(rows.escape_van()),
        Rc::clone(rows.task_guard()),
        Rc::clone(rows.task_guard_sent()),
        Rc::clone(rows.building_fire()),
        Rc::clone(rows.explosion_outside()),
        Rc::clone(rows.building_rat()),
        rows.neighbor_heading_home(),
        rows.mark_guard(),
        rows.door_guard(),
        rows.lesson_of(&row(rows, "charging_dog")),
    ]);
    found.extend(rows.mast());
    found
}

/// Every row says which thought a thing seen may raise, none included; a thought raised is of a thing she has a name
/// and a sound for; and every door she walks through says which it is.
#[test]
fn every_row_declares_its_thought() {
    let rows = catalogue();
    for row in every_row_and_copy(&rows) {
        let named = row.id();
        let thought = row.thought();
        assert!(thought.is_declared(), "{named} declares no thought");
        if thought.raises() {
            let called = thought.called_as();
            assert!(
                THING_NAMES.iter().any(|(key, _)| *key == called),
                "{named} is called '{called}', which she has no name for"
            );
            assert!(
                THING_SOUNDS.iter().any(|(key, _)| *key == called),
                "{named} has no sound she says"
            );
        }
        if row.detains_again() {
            assert_eq!(thought.called_as(), picture_names::HUT, "{named}");
        }
    }
    assert_eq!(
        row(&rows, "checkpoint_hut").thought().called_as(),
        picture_names::HUT
    );
    assert_eq!(
        ThoughtSpec::to_avoid()
            .called("dog")
            .crossed_for()
            .called_as(),
        "dog",
        "a refinement keeps the name"
    );
    let bare = EventDraft::new("bare_row", &game()).build();
    assert!(!bare.thought().is_declared() && !bare.thought().raises());
    let mut declared = EventDraft::new("declared_row", &game());
    declared.thought = ThoughtSpec::to_avoid().called("dog");
    assert!(
        declared.clone().build().thought().raises(),
        "a copy keeps it"
    );
}

/// The rows a lesson is taught on declare what the lesson needs: the dog walker and the man shouting are crossed for,
/// the food cart and the vans that shut her sidewalk raise no thought, the crash seal is only to avoid.
#[test]
fn the_rows_a_lesson_is_taught_on_declare_what_it_needs() {
    let rows = catalogue();
    let thought = |id: &str| row(&rows, id).thought().clone();
    for id in ["dog_walker", tutorial_lessons::PACES_HER_SIDEWALK] {
        assert!(thought(id).may_be_crossed_for(), "{id}");
    }
    for id in [
        tutorial_lessons::A_PINCH,
        tutorial_lessons::SHUTS_HER_FIRST_SIDEWALK,
        tutorial_lessons::SHUTS_HER_SIDEWALK,
    ] {
        assert!(!thought(id).raises(), "{id}");
    }
    let crash = thought("car_accident");
    assert!(crash.raises() && !crash.may_be_crossed_for());
}

/// A row that pursues, drives, ends the day, inspects her or is a boom has a warning or a thought of its own, and
/// declares no thought of the thing seen; nor do a passer-by and the neighbor.
#[test]
fn a_row_with_a_warning_of_its_own_raises_no_thought() {
    let rows = catalogue();
    let mut checked = 0;
    for row in every_row_and_copy(&rows) {
        if row.pursues()
            || row.drives()
            || row.ends_the_day()
            || row.detains_again()
            || row.is_a_boom()
        {
            checked += 1;
            assert!(!row.thought().raises(), "{}", row.id());
        }
    }
    assert!(
        checked > 20,
        "{checked} rows with a warning of their own were asked"
    );
    for id in ["neighbor", "chatting_mother"] {
        assert!(!row(&rows, id).thought().raises(), "{id}");
    }
    assert!(!rows.neighbor_heading_home().thought().raises());
}
