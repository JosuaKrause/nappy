use super::*;
use crate::city_kit::drawn_art;

/// Carried over from `tests/test_atlas_ground.gd`: the family's table says each piece's size, which the paving is laid
/// by.
#[test]
fn the_table_says_each_pieces_size() {
    let all = names();
    assert!(all.len() > 20, "only {} pieces", all.len());
    for name in all {
        let art = drawn_art::picture(&format!("{FOLDER}{name}"));
        assert_eq!(size_of(name), art.size(), "{name}");
    }
}
