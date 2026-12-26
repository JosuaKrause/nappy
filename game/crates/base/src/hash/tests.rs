use super::*;

/// These are what the engine answers, from the old game.
#[test]
fn names_and_numbers_hash_as_the_engine_does_it() {
    assert_eq!(hash_text("routes:4243:7"), 3_410_694_079);
    assert_eq!(hash_text("naïve ☂"), 179_407_424);
    assert_eq!(hash_whole(-5), 1_417_438_905);
    assert_eq!(hash_float(0.1), 3_628_020_638);
    assert_eq!(hash_cell(Cell::new(3, -9)), 85_625_938);
    assert_eq!(hash_vec2(Vec2::new(1.5, -2.25)), 1_074_381_154);
    let list = [Hashed::Whole(7), Hashed::Text("stone")];
    assert_eq!(hash_list(&list), 1_998_089_095);
}

#[test]
fn the_two_zeros_are_one() {
    assert_eq!(hash_float(-0.0), hash_float(0.0));
    assert_eq!(hash_vec2(Vec2::new(-0.0, 1.0)), hash_vec2(Vec2::DOWN));
}
