use super::*;

#[test]
fn a_number_comes_back_to_the_bit() {
    for number in [
        0.0,
        -0.0,
        0.1,
        1.0 / 3.0,
        f64::INFINITY,
        f64::MIN_POSITIVE,
        1e300,
    ] {
        assert_eq!(
            from_bits(&bits(number)).map(f64::to_bits),
            Some(number.to_bits())
        );
    }
    assert_eq!(bits(1.0), Json::Text("3ff0000000000000".into()));
    assert_eq!(from_bits(&Json::Text("3ff".into())), None);
}

/// Every form that is a result has a name of its own, and no form names a field twice.
#[test]
fn a_form_names_each_field_once() {
    fn look(form: &Form) {
        for (at, field) in form.fields.iter().enumerate() {
            assert!(
                form.fields[..at]
                    .iter()
                    .all(|other| other.name != field.name),
                "{}.{}",
                form.name,
                field.name
            );
            inside(field.written);
        }
    }
    fn inside(written: Written) {
        match written {
            Written::Of(form) => look(form),
            Written::Maybe(one) | Written::List(one) => inside(*one),
            Written::Pairs(one, other) => {
                inside(*one);
                inside(*other);
            }
            _ => {}
        }
    }
    for (at, form) in RESULTS.iter().enumerate() {
        assert!(
            RESULTS[..at].iter().all(|other| other.name != form.name),
            "{}",
            form.name
        );
        look(form);
    }
}
