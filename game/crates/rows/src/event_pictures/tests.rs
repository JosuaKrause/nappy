use super::*;

/// A whole-scene seal is composed for each axis of street rather than one picture turned.
#[test]
fn a_wide_scene_faces_its_street() {
    let on_a_north_south_street = wide_scene_texture(Look::FallenTree, false);
    let on_an_east_west_street = wide_scene_texture(Look::FallenTree, true);
    assert_eq!(on_a_north_south_street, FALLEN_TREE);
    assert_eq!(on_an_east_west_street, FALLEN_TREE_VERTICAL);
    assert_ne!(on_a_north_south_street, on_an_east_west_street);
}
