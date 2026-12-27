use super::{ANSWERS, DRAWS, GIVEN, GROUPS, group_named, head_lines};
use ports::fingerprint::SECTIONS;

#[test]
fn a_step_has_every_section_of_ports_and_three_of_its_own() {
    let names: Vec<&str> = GROUPS.iter().map(|group| group.name).collect();
    let mut wanted = vec![GIVEN.name];
    wanted.extend(SECTIONS.iter().map(|section| section.name));
    wanted.extend([DRAWS.name, ANSWERS.name]);
    assert_eq!(names, wanted);
    for (at, name) in names.iter().enumerate() {
        assert_eq!(group_named(name), Some(at), "{name} stands once");
    }
}

/// The recorder in the old game reads its groups there, so the file and the code may not go apart.
#[test]
fn the_list_for_the_recorder_is_this_one() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../recordings/steps/groups.tsv"
    );
    let written = std::fs::read_to_string(file).expect("the list stands there");
    let own: String = head_lines().map(|line| line + "\n").collect();
    assert!(
        written == own,
        "write it anew: tools/game.sh steps groups > game/recordings/steps/groups.tsv"
    );
}
