use super::{SECTIONS, StepWriter, Value};

#[test]
fn a_step_is_as_long_as_its_things_say() {
    let mut file = StepWriter::default();
    let head = file.bytes().len();
    file.begin_step(241);
    for section in &SECTIONS {
        let things = if section.name == "camera" {
            vec![vec![
                Value::F32(3707.717),
                Value::F32(4422.004),
                Value::F64(12.0),
            ]]
        } else {
            Vec::new()
        };
        file.section(section.name, &things);
    }
    let camera = SECTIONS
        .iter()
        .find(|section| section.name == "camera")
        .expect("a camera");
    assert_eq!(
        file.bytes().len() - head,
        4 + 4 * SECTIONS.len() + camera.bytes()
    );
}

#[test]
#[should_panic(expected = "the quantities of her")]
fn a_thing_that_lacks_a_quantity_is_never_written() {
    let mut file = StepWriter::default();
    file.begin_step(0);
    file.section("her", &[vec![Value::F32(1.0)]]);
}

#[test]
fn no_section_and_no_quantity_of_one_has_a_name_twice() {
    for (line, section) in SECTIONS.iter().enumerate() {
        assert!(
            SECTIONS[..line]
                .iter()
                .all(|before| before.name != section.name),
            "{}",
            section.name
        );
        for (place, (name, _)) in section.quantities.iter().enumerate() {
            assert!(
                section.quantities[..place]
                    .iter()
                    .all(|(before, _)| before != name),
                "{name}"
            );
        }
    }
}
