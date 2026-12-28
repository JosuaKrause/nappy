use super::*;
use crate::EventCatalogue;
use base::{CitySizes, Json, StreetLattice};
use std::collections::BTreeSet;
use std::rc::Rc;

/// A whole-scene seal is composed for each axis of street rather than one picture turned.
#[test]
fn a_wide_scene_faces_its_street() {
    let on_a_north_south_street = wide_scene_texture(Look::FallenTree, false);
    let on_an_east_west_street = wide_scene_texture(Look::FallenTree, true);
    assert_eq!(on_a_north_south_street, FALLEN_TREE);
    assert_eq!(on_an_east_west_street, FALLEN_TREE_VERTICAL);
    assert_ne!(on_a_north_south_street, on_an_east_west_street);
}

/// Carried over from `tests/test_atlas_events.gd`: what a row's look can draw from a picture drawn by hand or by
/// `rows`' own tables is on a page of the sheets, since a name no page has draws nothing. The figures of the models
/// are `ports`' (`modelled_figure`).
#[test]
fn every_picture_a_row_can_draw_is_on_a_page() {
    let file = crate::test_art::json("assets/atlases/membership.json");
    let groups = file.get("groups").and_then(Json::as_record).expect("groups");
    let mut on_a_page = BTreeSet::new();
    for group in groups.values() {
        for list in ["members", "members_png"] {
            let members = group.get(list).and_then(Json::as_list).unwrap_or(&[]);
            on_a_page.extend(members.iter().filter_map(Json::as_str).filter_map(|file| {
                let (name, _) = file.strip_prefix("art/")?.rsplit_once('.')?;
                Some(name.to_owned())
            }));
        }
    }
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let mut asked = 0;
    let mut absent = BTreeSet::new();
    for row in rows.all() {
        for picture in family_sources(row.picture()) {
            asked += 1;
            if !on_a_page.contains(&picture) {
                absent.insert(format!("{} of {}", picture, row.id()));
            }
        }
    }
    assert!(asked > 500, "only {asked} pictures asked about");
    assert!(absent.is_empty(), "on no page: {absent:?}");
}
