//! What each hint's bubble shows: the sign the player chose for it (`docs/GRAPHICS.md`, leafy-chipmunk).

use super::*;
use crate::testing::Ground;
use base::Vec2;

fn shown(ground: &Ground, kind: HintKind, row: Option<&EventDef>) -> Option<ThingSeen> {
    thing_of(&ground.around(), kind, row)
}

#[test]
fn a_hint_of_its_own_shows_its_own_sign() {
    let ground = Ground::new();
    for (kind, sign) in [
        (HintKind::WayToPark, ThingSign::Park),
        (HintKind::BackToRoute, ThingSign::Park),
        (HintKind::UseZebra, ThingSign::Crosswalk),
        (HintKind::CrossStreet, ThingSign::Crosswalk),
        (HintKind::TurnBack, ThingSign::ShutStreet),
        (HintKind::TurnHere, ThingSign::ShutStreet),
        (HintKind::ChalkMark, ThingSign::ChalkMark),
        (HintKind::HeadHome, ThingSign::Home),
        (HintKind::WalkThroughHut, ThingSign::Guardhouse),
    ] {
        assert_eq!(
            shown(&ground, kind, None),
            Some(ThingSeen::Sign(sign)),
            "{kind:?}"
        );
    }
}

/// Each thing by its row's name. One sign serves many of them, so that it is learned once, and every dog has the same.
#[test]
fn a_thing_she_has_seen_shows_the_sign_of_its_kind() {
    let ground = Ground::new();
    for (id, sign) in [
        ("dog_walker", ThingSign::Dog),
        ("loose_dog", ThingSign::Dog),
        ("homeless_yeller", ThingSign::Shouting),
        ("market_stall", ThingSign::Shouting),
        ("street_chase", ThingSign::Shouting),
        ("busker", ThingSign::Music),
        ("cafe_tables", ThingSign::LoudPeople),
        ("protest", ThingSign::LoudPeople),
        ("schoolchildren", ThingSign::Kids),
        ("pigeon_flock", ThingSign::Birds),
        ("leaf_blower", ThingSign::LoudMachine),
        ("loudspeaker", ThingSign::LoudMachine),
        ("basement_steam", ThingSign::LoudMachine),
        ("car_accident", ThingSign::Crash),
    ] {
        let row = ground.row(|row| row.id() == id);
        assert_eq!(
            shown(&ground, HintKind::WalkWide, Some(&*row)),
            Some(ThingSeen::Sign(sign)),
            "{id}"
        );
    }
    assert_eq!(shown(&ground, HintKind::WalkWide, None), None);
}

/// The player has not chosen a sign for a loud van, so the two that raise a thought are shown as the street draws them, and
/// only where the sheets have all of it.
#[test]
fn the_loud_vans_alone_are_shown_as_the_street_draws_them() {
    let mut ground = Ground::new();
    let has_no_sign = |row: &EventDef| row.thought().raises() && row.thought().sign().is_none();
    let vans: Vec<_> = ["ice_cream_van", "night_raid"]
        .map(|id| ground.row(|row| row.id() == id))
        .into_iter()
        .collect();
    let none = ground.row(has_no_sign);
    assert!(vans.iter().any(|van| van.id() == none.id()));
    for van in vans {
        assert!(has_no_sign(&van), "{}", van.id());
        assert_eq!(shown(&ground, HintKind::WalkWide, Some(&*van)), None);
        let names = event_pictures::silhouette_of(van.picture(), Force::Police);
        for name in &names {
            ground.picture(name, Vec2::new(150.0, 98.0));
        }
        let Some(ThingSeen::FromTheStreet { layers, size }) =
            shown(&ground, HintKind::WalkWide, Some(&*van))
        else {
            panic!("{} as the street draws it", van.id());
        };
        assert_eq!((layers, size), (names.as_slice(), Vec2::new(150.0, 98.0)));
    }
}
