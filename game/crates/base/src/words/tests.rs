use super::*;

#[test]
fn a_number_is_written_with_a_point_and_no_more_digits_than_it_holds() {
    let written = [2.0, 0.1 + 0.2, -0.0, 1234.5, 1e15 + 0.5].map(float);
    assert_eq!(
        written,
        ["2.0", "0.3", "0.0", "1234.5", "1000000000000000.5"]
    );
}

#[test]
fn a_place_is_written_with_the_digits_of_32_bits() {
    assert_eq!(vec2(Vec2::new(123.456789, -2.0)), "(123.4568, -2.0)");
}

#[test]
fn half_way_goes_by_the_exact_value() {
    let written = [0.25, 0.35, 0.75, -0.0].map(|value| fixed(value, 1));
    assert_eq!(written, ["0.2", "0.3", "0.8", "-0.0"]);
    assert_eq!(fixed(2.5, 0), "2");
}
