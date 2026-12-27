use super::{Bounds, apart};
use crate::groups::place_of;
use ports::fingerprint::Value::{F32, F64, I32, Word};

const LIST: &str = "# her slide\n\nher\tplace.x\t0.25\nwalkers\tlane\t1\n";

#[test]
fn a_bound_lets_pass_what_is_no_further_than_it() {
    let bounds = Bounds::read(LIST).expect("a list");
    let her = place_of("her");
    let passes = |one: f32, two: f32| bounds.lets_pass(her, 0, F32(one), F32(two));
    assert!(passes(10.0, 10.25) && passes(10.25, 10.0));
    assert!(!passes(10.0, 10.250_001) && !passes(10.250_001, 10.0));
    assert!(bounds.lets_pass(place_of("walkers"), 5, I32(-1), I32(0)));
    assert!(!bounds.lets_pass(place_of("walkers"), 5, I32(-1), I32(1)));
}

#[test]
fn what_has_no_bound_is_held_to_the_bit() {
    let bounds = Bounds::read(LIST).expect("a list");
    let her = place_of("her");
    assert!(bounds.lets_pass(her, 1, F32(1.0), F32(1.0)));
    assert!(!bounds.lets_pass(her, 1, F32(1.0), F32(1.000_000_1)));
    assert!(!bounds.lets_pass(her, 1, F32(0.0), F32(-0.0)), "two zeros");
    assert!(bounds.lets_pass(her, 0, F32(0.0), F32(-0.0)), "no distance");
}

#[test]
fn a_number_that_is_none_is_near_itself_alone() {
    let bounds = Bounds::read(LIST).expect("a list");
    let her = place_of("her");
    let (none, endless) = (f32::NAN, f32::INFINITY);
    assert!(bounds.lets_pass(her, 0, F32(none), F32(none)));
    assert!(bounds.lets_pass(her, 0, F32(endless), F32(endless)));
    assert!(!bounds.lets_pass(her, 0, F32(none), F32(1.0)));
    assert!(!bounds.lets_pass(her, 0, F32(endless), F32(-endless)));
    assert_eq!(apart(F64(f64::NAN), F64(1.0)), None);
    assert_eq!(apart(Word(1), Word(2)), None);
}

/// The one difference it lets pass is that of the two zeros.
#[test]
fn a_bound_may_be_nothing() {
    let bounds = Bounds::read("her\tplace.x\t0\n").expect("a list");
    let her = place_of("her");
    assert!(bounds.lets_pass(her, 0, F32(0.0), F32(-0.0)));
    assert!(!bounds.lets_pass(her, 0, F32(1.0), F32(1.000_000_1)));
}

#[test]
fn a_line_that_bounds_nothing_is_refused_with_its_number() {
    for (line, why) in [
        ("her\tplace.x", "tabs between"),
        ("her\tplace.x\t1\t2", "tabs between"),
        ("she\tplace.x\t1", "no group \"she\""),
        ("her\tplace.z\t1", "no quantity \"place.z\""),
        ("told\tsignal\t1", "is a word"),
        ("her\tplace.x\t-1", "no bound"),
        ("her\tplace.x\tinf", "no bound"),
        ("her\tplace.x\tnear", "no bound"),
        ("her\tplace.x\t2", "two bounds"),
    ] {
        let said = Bounds::read(&format!("her\tplace.x\t1\n{line}\n"))
            .expect_err("it is refused")
            .to_string();
        assert!(said.contains(why) && said.starts_with("line 2:"), "{said}");
    }
}
